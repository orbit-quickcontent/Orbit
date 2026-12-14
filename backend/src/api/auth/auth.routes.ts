import { Router } from 'express';
import { z } from 'zod';
import bcrypt from 'bcryptjs';
import prisma from '../../lib/prisma';
import { sendOTP, verifyOTP } from '../../services/otp.service';
import { authenticate, issueTokens, verifyRefreshToken, rateLimits } from '../../middleware/auth.middleware';
import { logger } from '../../lib/logger';
import { AuthService } from '../../services/auth.service';

const router = Router();

function buildRoleProfileCreate(role: string, displayName: string) {
  if (role === 'PARTNER') {
    return {
      partner: {
        create: {
          displayName,
          status: 'ACTIVE' as const,
          verificationStatus: 'VERIFIED' as const,
          isOnline: false,
          isAvailable: true,
          canAcceptBookings: true,
        },
      },
    };
  }
  if (role === 'EDITOR') {
    return {
      editor: {
        create: {
          displayName,
          isActive: true,
        },
      },
    };
  }
  return {};
}

async function ensureRoleWallet(user: { partner?: { id: string } | null }) {
  if (user.partner) {
    await prisma.partnerWallet.upsert({
      where: { partnerId: user.partner.id },
      update: {},
      create: {
        partnerId: user.partner.id,
        available: 0,
        reserved: 0,
        totalEarned: 0,
        totalWithdrawn: 0,
      },
    });
  }
}

async function ensureRoleProfile(
  user: any,
  role: string,
  displayName: string
) {
  let updated = false;
  if (role === 'PARTNER' && !isPrivilegedRole(user.role) && user.role !== 'PARTNER') {
    await prisma.user.update({
      where: { id: user.id },
      data: { role: 'PARTNER' },
    });
    user.role = 'PARTNER';
  }
  if (role === 'PARTNER' && !user.partner) {
    const partner = await prisma.partner.create({
      data: {
        userId: user.id,
        displayName: user.name || displayName,
        status: 'ACTIVE',
        verificationStatus: 'VERIFIED',
        isOnline: false,
        isAvailable: true,
        canAcceptBookings: true,
      },
    });
    user.partner = partner;
    updated = true;
  }
  if (role === 'EDITOR' && !user.editor) {
    const editor = await prisma.editor.create({
      data: {
        userId: user.id,
        displayName: user.name || displayName,
        isActive: true,
      },
    });
    user.editor = editor;
    updated = true;
  }
  if (updated) {
    await ensureRoleWallet(user);
  }
  return user;
}

function isPrivilegedRole(role: string): boolean {
  return role === 'ADMIN' || role === 'SUPER_ADMIN' || role === 'EDITOR';
}

function normalizeLoginEmail(rawIdentifier: string): string {
  return rawIdentifier.includes('@')
    ? rawIdentifier.trim().toLowerCase()
    : `${rawIdentifier.trim().toLowerCase().replace(/\s+/g, '')}@orbit-user.com`;
}

function buildAuthPayload(user: {
  id: string;
  email: string;
  name: string | null;
  role: any;
  partner?: any;
  editor?: any;
}) {
  const tokens = issueTokens({
    id: user.id,
    email: user.email,
    role: user.role,
    partnerId: user.partner?.id,
    editorId: user.editor?.id,
  });
  return {
    ...tokens,
    user: { id: user.id, email: user.email, name: user.name, role: user.role },
    ...(user.partner ? { partner: user.partner } : {}),
    ...(user.editor ? { editor: user.editor } : {}),
  };
}

// ── POST /api/auth/register — Username/Email & Password Registration ────────
router.post('/register', rateLimits.sendOtp, async (req, res) => {
  const schema = z.object({
    email: z.string().min(1, 'Username or Email is required'),
    password: z.string().min(4, 'Password must be at least 4 characters'),
    name: z.string().optional(),
    role: z.enum(['CLIENT', 'PARTNER']).optional().default('CLIENT'),
  });

  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: parsed.error.issues[0].message });
    return;
  }

  const { email: rawIdentifier, password, name, role } = parsed.data;
  const normalizedEmail = normalizeLoginEmail(rawIdentifier);
  const displayName = name?.trim() || rawIdentifier.split('@')[0] || 'Orbit User';

  let user = await prisma.user.findUnique({
    where: { email: normalizedEmail },
    include: { partner: true, editor: true },
  });

  if (user) {
    res.status(409).json({
      error: 'An account with this email already exists. Please sign in instead.',
    });
    return;
  }

  const passwordHash = await bcrypt.hash(password, 10);
  user = await prisma.user.create({
    data: {
      email: normalizedEmail,
      name: displayName,
      passwordHash,
      role,
      isActive: true,
      ...buildRoleProfileCreate(role, displayName),
    },
    include: { partner: true, editor: true },
  });

  await ensureRoleWallet(user);

  logger.info({ userId: user.id, role: user.role }, 'User registered');
  res.status(201).json(buildAuthPayload(user));
});

// ── POST /api/auth/login — Username/Email & Password Sign In ─────────────────
router.post('/login', rateLimits.verifyOtp, async (req, res) => {
  const schema = z.object({
    email: z.string().min(1, 'Username or Email is required'),
    password: z.string().min(1, 'Password is required'),
    role: z.enum(['CLIENT', 'PARTNER', 'EDITOR']).optional().default('CLIENT'),
  });

  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: parsed.error.issues[0].message });
    return;
  }

  const { email: rawIdentifier, password, role } = parsed.data;
  const normalizedEmail = normalizeLoginEmail(rawIdentifier);
  const fallbackName = rawIdentifier.split('@')[0] || 'Orbit User';

  let user = await prisma.user.findUnique({
    where: { email: normalizedEmail },
    include: { partner: true, editor: true },
  });

  if (!user) {
    // Privileged accounts must already exist; never self-provision EDITOR on login.
    if (role === 'EDITOR') {
      res.status(401).json({ error: 'Invalid email or password' });
      return;
    }

    // Auto-create unprivileged CLIENT/PARTNER accounts on first mobile onboarding login.
    const passwordHash = await bcrypt.hash(password, 10);
    user = await prisma.user.create({
      data: {
        email: normalizedEmail,
        name: fallbackName,
        passwordHash,
        role,
        isActive: true,
        ...buildRoleProfileCreate(role, fallbackName),
      },
      include: { partner: true, editor: true },
    });
    await ensureRoleWallet(user);
  } else {
    if (!user.isActive) {
      res.status(403).json({ error: 'Account is disabled' });
      return;
    }
    if (!user.passwordHash) {
      res.status(401).json({
        error: 'Password sign-in is not configured for this account. Please sign in with OTP or social login.',
      });
      return;
    }

    const isMatch = await bcrypt.compare(password, user.passwordHash);
    if (!isMatch) {
      logger.warn({ userId: user.id, role: user.role }, 'Failed password login attempt');
      res.status(401).json({ error: 'Invalid email or password' });
      return;
    }

    if (role === 'EDITOR' && !isPrivilegedRole(user.role)) {
      res.status(403).json({ error: 'This account does not have Editor access.' });
      return;
    }

    if (role === 'PARTNER' || (role === 'EDITOR' && isPrivilegedRole(user.role))) {
      await ensureRoleProfile(user, role, fallbackName);
    }
  }

  logger.info({ userId: user.id, role: user.role }, 'User logged in via password');
  res.json(buildAuthPayload(user));
});

// ── POST /api/auth/oauth — Google & Apple Social Login ───────────────────────
router.post('/oauth', rateLimits.verifyOtp, async (req, res) => {
  const schema = z.object({
    provider: z.enum(['google', 'apple']),
    email: z.string().email(),
    name: z.string().optional(),
    avatar: z.string().optional(),
    idToken: z.string().optional(),
    role: z.enum(['CLIENT', 'PARTNER']).optional().default('CLIENT'),
  });

  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: parsed.error.issues[0].message });
    return;
  }

  const { provider, email, name, avatar, role } = parsed.data;
  const normalizedEmail = email.trim().toLowerCase();

  let user = await prisma.user.findUnique({
    where: { email: normalizedEmail },
    include: { partner: true, editor: true },
  });

  if (!user) {
    const defaultName = name || (provider === 'google' ? 'Google User' : 'Apple User');
    user = await prisma.user.create({
      data: {
        email: normalizedEmail,
        name: defaultName,
        avatar,
        role,
        isActive: true,
        ...buildRoleProfileCreate(role, defaultName),
      },
      include: { partner: true, editor: true },
    });

    await ensureRoleWallet(user);
  } else {
    if (!user.isActive) {
      res.status(403).json({ error: 'Account is disabled' });
      return;
    }
    if (isPrivilegedRole(user.role)) {
      res.status(403).json({
        error: 'Privileged accounts must sign in with email and password.',
      });
      return;
    }
    if ((!user.name && name) || (!user.avatar && avatar)) {
      user = await prisma.user.update({
        where: { id: user.id },
        data: {
          ...(!user.name && name ? { name } : {}),
          ...(!user.avatar && avatar ? { avatar } : {}),
        },
        include: { partner: true, editor: true },
      });
    }
    await ensureRoleProfile(user, role, name || normalizedEmail.split('@')[0] || 'Orbit User');
  }

  logger.info({ userId: user.id, role: user.role, provider }, 'User authenticated via OAuth');
  res.json(buildAuthPayload(user));
});

// POST /api/auth/send-otp
router.post('/send-otp', rateLimits.sendOtp, async (req, res) => {
  const schema = z.object({
    email: z.string().optional(),
    phone: z.string().optional(),
    to: z.string().optional(),
    channel: z.enum(['whatsapp', 'sms', 'auto']).optional(),
    role: z.enum(['CLIENT', 'PARTNER']).optional().default('CLIENT'),
    name: z.string().optional(),
  });

  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: parsed.error.issues[0].message });
    return;
  }

  const rawTarget = parsed.data.to || parsed.data.email || parsed.data.phone;
  if (!rawTarget || !rawTarget.trim()) {
    res.status(400).json({ error: 'Please provide a phone number or email address' });
    return;
  }

  const target = rawTarget.includes('@')
    ? rawTarget.trim().toLowerCase()
    : rawTarget.trim();

  const result = await sendOTP(target, req.ip, {
    role: parsed.data.role,
    name: parsed.data.name,
  });
  res.json(result);
});

// POST /api/auth/verify-otp
router.post('/verify-otp', rateLimits.verifyOtp, async (req, res) => {
  const schema = z.object({ 
    email: z.string().optional(),
    phone: z.string().optional(),
    to: z.string().optional(),
    otp: z.string().length(6),
    totp: z.string().length(6).optional(),
    role: z.enum(['CLIENT', 'PARTNER']).optional().default('CLIENT'),
    name: z.string().optional(),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) { res.status(400).json({ error: 'Invalid request' }); return; }

  const rawTarget = parsed.data.to || parsed.data.email || parsed.data.phone;
  if (!rawTarget || !rawTarget.trim()) {
    res.status(400).json({ error: 'Please provide the phone number or email to verify' });
    return;
  }

  const target = rawTarget.includes('@')
    ? rawTarget.trim().toLowerCase()
    : rawTarget.trim();

  const result = await verifyOTP(target, parsed.data.otp);
  if (!result.success) { res.status(400).json(result); return; }

  let user = await prisma.user.findUnique({
    where: { id: result.userId! },
    include: { partner: true, editor: true },
  });
  if (!user) { res.status(404).json({ error: 'User not found' }); return; }
  if (!user.isActive) { res.status(403).json({ error: 'Account is disabled' }); return; }

  // Check 2FA if enabled
  if (user.twoFactorEnabled) {
    if (!parsed.data.totp) {
      res.status(403).json({ error: '2FA token required', requires2FA: true });
      return;
    }
    const isValid = AuthService.verifyTotpToken(parsed.data.totp, user.twoFactorSecret!);
    if (!isValid) {
      res.status(401).json({ error: 'Invalid 2FA token' });
      return;
    }
  }

  if (parsed.data.role === 'PARTNER') {
    if (isPrivilegedRole(user.role)) {
      res.status(403).json({
        error: 'Privileged accounts must sign in with email and password.',
      });
      return;
    }
    user = await ensureRoleProfile(
      user,
      'PARTNER',
      parsed.data.name?.trim() || user.name || target.split('@')[0] || 'Orbit Partner'
    );
  }

  logger.info({ userId: user.id, role: user.role }, 'User logged in via OTP');
  res.json(buildAuthPayload(user));
});

// GET /api/auth/2fa/generate
router.get('/2fa/generate', authenticate, async (req, res) => {
  const user = await prisma.user.findUnique({ where: { id: req.user!.id } });
  if (!user) { res.status(404).json({ error: 'User not found' }); return; }
  
  const { secret, qrCodeUrl } = await AuthService.generateTotpSecret(user.email);
  res.json({ secret, qrCodeUrl });
});

// POST /api/auth/2fa/enable
router.post('/2fa/enable', authenticate, async (req, res) => {
  const schema = z.object({ secret: z.string(), token: z.string().length(6) });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) { res.status(400).json({ error: 'Invalid request' }); return; }

  const isValid = AuthService.verifyTotpToken(parsed.data.token, parsed.data.secret);
  if (!isValid) {
    res.status(400).json({ error: 'Invalid 2FA token' });
    return;
  }

  await AuthService.enable2FA(req.user!.id, parsed.data.secret);
  res.json({ success: true });
});

// POST /api/auth/refresh
router.post('/refresh', async (req, res) => {
  const { refreshToken } = req.body;
  if (!refreshToken) { res.status(400).json({ error: 'Refresh token required' }); return; }

  const payload = verifyRefreshToken(refreshToken);
  if (!payload) { res.status(401).json({ error: 'Invalid or expired refresh token' }); return; }

  const user = await prisma.user.findUnique({
    where: { id: payload.id },
    include: { partner: true, editor: true },
  });
  if (!user || !user.isActive) { res.status(401).json({ error: 'Account not found or inactive' }); return; }

  const tokens = issueTokens({
    id: user.id,
    email: user.email,
    role: user.role,
    partnerId: user.partner?.id,
    editorId: user.editor?.id,
  });

  res.json(tokens);
});

// GET /api/auth/me
router.get('/me', authenticate, async (req, res) => {
  const user = await prisma.user.findUnique({
    where: { id: req.user!.id },
    select: { id: true, email: true, name: true, phone: true, role: true, avatar: true, createdAt: true },
  });
  res.json(user);
});

// POST /api/auth/logout (client-side token removal; FCM token cleanup)
router.post('/logout', authenticate, async (req, res) => {
  const { fcmToken } = req.body;
  if (fcmToken) {
    await prisma.user.update({
      where: { id: req.user!.id },
      data: { fcmToken: null },
    });
  }
  res.json({ success: true });
});

export default router;
