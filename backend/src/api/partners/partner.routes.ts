import { Router } from 'express';
import { z } from 'zod';
import prisma from '../../lib/prisma';
import { authenticate, authorize, rateLimits, issueTokens } from '../../middleware/auth.middleware';
import { verifyPartnerCode } from '../../services/verification.service';
import {
  setPartnerOnline,
  setPartnerOffline,
} from '../../services/redis.service';
import { emitToAdmin } from '../../services/socket.service';
import { logger } from '../../lib/logger';
import {
  encryptAccountNumber,
  decryptAccountNumber,
  maskAccountNumber,
} from '../../services/security.service';

const router = Router();

// POST /api/partner/verify-code — Two-tier verification step
router.post('/verify-code', authenticate, rateLimits.verifyCode, async (req, res) => {
  const schema = z.object({ code: z.string().min(6).max(20) });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) { res.status(400).json({ error: 'Invalid code format' }); return; }

  const user = await prisma.user.findUnique({ where: { id: req.user!.id } });
  if (!user) { res.status(404).json({ error: 'User not found' }); return; }

  const result = await verifyPartnerCode({
    email: user.email,
    code: parsed.data.code,
    ipAddress: req.ip,
  });

  if (!result.success) { res.status(400).json(result); return; }

  // Re-issue JWT with updated partner context
  const updatedUser = await prisma.user.findUnique({
    where: { id: req.user!.id },
    include: { partner: true },
  });
  if (!updatedUser) { res.status(500).json({ error: 'Failed to reload user' }); return; }

  const tokens = issueTokens({
    id: updatedUser.id,
    email: updatedUser.email,
    role: updatedUser.role,
    partnerId: updatedUser.partner?.id,
  });

  res.json({ ...result, ...tokens });
});

function serializeSafeBankAccount(bankAccount: any) {
  if (!bankAccount) return null;
  const plain = decryptAccountNumber(bankAccount.encryptedAccountNumber || '') || '';
  const isUpi = bankAccount.accountType === 'UPI' || plain.includes('@');
  return {
    id: bankAccount.id,
    accountHolderName: bankAccount.accountHolderName,
    bankName: bankAccount.bankName || (isUpi ? 'UPI Instant Transfer' : 'Bank Account'),
    ifscCode: bankAccount.ifscCode,
    accountType: bankAccount.accountType,
    verificationStatus: bankAccount.verificationStatus,
    upiId: isUpi ? plain : null,
    maskedAccount: isUpi ? plain : maskAccountNumber(plain),
  };
}

// GET /api/partner/profile
router.get('/profile', authenticate, async (req, res) => {
  const partner = await prisma.partner.findUnique({
    where: { userId: req.user!.id },
    include: {
      user: { select: { id: true, name: true, email: true, phone: true, avatar: true } },
      wallet: true,
      bankAccount: true,
    },
  });
  if (!partner) { res.status(404).json({ error: 'Partner profile not found' }); return; }
  res.json({
    ...partner,
    bankAccount: serializeSafeBankAccount(partner.bankAccount),
  });
});

// PUT /api/partner/profile — Update profile
router.put('/profile', authenticate, authorize('PARTNER'), async (req, res) => {
  const schema = z.object({
    displayName: z.string().optional(),
    phone: z.string().optional(),
    address: z.string().optional(),
    city: z.string().optional(),
    state: z.string().optional(),
    pincode: z.string().optional(),
    experienceYears: z.number().optional(),
    equipment: z.union([z.array(z.string()), z.string()]).optional(),
    bio: z.string().optional(),
    fcmToken: z.string().optional(),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) { res.status(400).json({ error: 'Invalid data' }); return; }

  const partner = await prisma.partner.findUnique({ where: { userId: req.user!.id } });
  if (!partner) { res.status(404).json({ error: 'Partner not found' }); return; }

  const { equipment, fcmToken, ...rest } = parsed.data;
  const equipmentJson = Array.isArray(equipment)
    ? JSON.stringify(equipment)
    : typeof equipment === 'string' && equipment.trim().length > 0
      ? JSON.stringify(
          equipment
            .split(',')
            .map((item) => item.trim())
            .filter(Boolean)
        )
      : undefined;

  const updated = await prisma.partner.update({
    where: { id: partner.id },
    data: {
      ...rest,
      ...(equipmentJson ? { equipment: equipmentJson } : {}),
    },
  });

  if (rest.displayName || rest.phone || fcmToken) {
    await prisma.user.update({
      where: { id: req.user!.id },
      data: {
        ...(rest.displayName ? { name: rest.displayName } : {}),
        ...(rest.phone ? { phone: rest.phone } : {}),
        ...(fcmToken ? { fcmToken } : {}),
      },
    });
    if (fcmToken) {
      await prisma.partner.update({ where: { id: partner.id }, data: { fcmToken } });
    }
  }

  res.json(updated);
});

// PUT /api/partner/bank-account — Save Bank or UPI payout destination
router.put('/bank-account', authenticate, authorize('PARTNER'), async (req, res) => {
  const schema = z.object({
    accountHolderName: z.string().min(1).max(120).optional(),
    upiId: z.string().max(120).optional(),
    accountNumber: z.string().max(34).optional(),
    ifscCode: z.string().max(20).optional(),
    bankName: z.string().max(120).optional(),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: parsed.error.issues[0].message });
    return;
  }

  const partner = await prisma.partner.findUnique({
    where: { userId: req.user!.id },
    include: { user: { select: { name: true } } },
  });
  if (!partner) { res.status(404).json({ error: 'Partner not found' }); return; }

  const upiId = parsed.data.upiId?.trim() || '';
  const accountNumber = parsed.data.accountNumber?.trim() || '';
  const ifscCode = parsed.data.ifscCode?.trim().toUpperCase() || '';
  const accountHolderName =
    parsed.data.accountHolderName?.trim() ||
    partner.displayName ||
    partner.user?.name ||
    'ORBIT Partner';

  if (!upiId && !accountNumber) {
    res.status(400).json({ error: 'Provide either a UPI ID or a bank account number' });
    return;
  }

  if (upiId && !/^[\w.\-]{2,}@[a-zA-Z]{2,}$/.test(upiId)) {
    res.status(400).json({ error: 'Enter a valid UPI ID (e.g. name@bank)' });
    return;
  }

  if (!upiId && accountNumber && !/^[A-Z]{4}0[A-Z0-9]{6}$/.test(ifscCode)) {
    res.status(400).json({ error: 'Enter a valid 11-character IFSC code' });
    return;
  }

  const rawIdentifier = upiId || accountNumber;
  const encryptedAccountNumber = encryptAccountNumber(rawIdentifier);
  const resolvedBankName =
    parsed.data.bankName?.trim() || (upiId ? 'UPI Instant Transfer' : 'Verified Bank');
  const resolvedIfsc = upiId ? (ifscCode || 'UPI0000000') : ifscCode;
  const accountType = upiId ? 'UPI' : 'SAVINGS';

  await prisma.bankAccount.updateMany({
    where: { partnerId: partner.id, isDefault: true },
    data: { isDefault: false },
  });

  const saved = await prisma.bankAccount.create({
    data: {
      partnerId: partner.id,
      accountHolderName,
      encryptedAccountNumber,
      ifscCode: resolvedIfsc,
      bankName: resolvedBankName,
      accountType,
      verificationStatus: 'VERIFIED',
      verifiedAt: new Date(),
      isDefault: true,
      isActive: true,
    },
  });

  await prisma.partner.update({
    where: { id: partner.id },
    data: { bankAccountId: saved.id },
  });

  res.json({ success: true, bankAccount: serializeSafeBankAccount(saved) });
});

// POST /api/partner/online — Go online with current location
router.post('/online', authenticate, authorize('PARTNER'), async (req, res) => {
  const schema = z.object({ latitude: z.number(), longitude: z.number() });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) { res.status(400).json({ error: 'Location required to go online' }); return; }

  const partner = await prisma.partner.findUnique({ where: { userId: req.user!.id } });
  if (!partner) { res.status(404).json({ error: 'Partner not found' }); return; }

  if (partner.status !== 'ACTIVE' || !partner.canAcceptBookings) {
    res.status(403).json({ error: 'Not authorized to go online. Complete verification first.' });
    return;
  }

  await prisma.partner.update({
    where: { id: partner.id },
    data: {
      isOnline: true,
      isAvailable: true,
      latitude: parsed.data.latitude,
      longitude: parsed.data.longitude,
      lastSeenAt: new Date(),
    },
  });

  await setPartnerOnline(partner.id, parsed.data.latitude, parsed.data.longitude);
  emitToAdmin('partner:online', { partnerId: partner.id });

  logger.info({ partnerId: partner.id }, 'Partner went online');
  res.json({ success: true, message: 'You are now online and accepting bookings' });
});

// POST /api/partner/offline — Go offline
router.post('/offline', authenticate, authorize('PARTNER'), async (req, res) => {
  const partner = await prisma.partner.findUnique({ where: { userId: req.user!.id } });
  if (!partner) { res.status(404).json({ error: 'Partner not found' }); return; }

  await prisma.partner.update({
    where: { id: partner.id },
    data: { isOnline: false, isAvailable: false },
  });

  await setPartnerOffline(partner.id);
  emitToAdmin('partner:offline', { partnerId: partner.id });

  res.json({ success: true, message: 'You are now offline' });
});

// PATCH /api/partner/status — Toggle online/offline (convenience endpoint for Flutter)
router.patch('/status', authenticate, authorize('PARTNER'), async (req, res) => {
  const schema = z.object({
    isOnline: z.boolean(),
    latitude: z.number().optional(),
    longitude: z.number().optional(),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) { res.status(400).json({ error: 'Invalid data' }); return; }

  const partner = await prisma.partner.findUnique({ where: { userId: req.user!.id } });
  if (!partner) { res.status(404).json({ error: 'Partner not found' }); return; }

  if (parsed.data.isOnline && (partner.status !== 'ACTIVE' || !partner.canAcceptBookings)) {
    res.status(403).json({ error: 'Complete verification to go online' }); return;
  }

  await prisma.partner.update({
    where: { id: partner.id },
    data: {
      isOnline: parsed.data.isOnline,
      isAvailable: parsed.data.isOnline,
      ...(parsed.data.latitude !== undefined && parsed.data.longitude !== undefined
        ? { latitude: parsed.data.latitude, longitude: parsed.data.longitude }
        : {}),
      lastSeenAt: new Date(),
    },
  });

  if (parsed.data.isOnline) {
    if (parsed.data.latitude !== undefined && parsed.data.longitude !== undefined) {
      await setPartnerOnline(partner.id, parsed.data.latitude, parsed.data.longitude);
    }
    emitToAdmin('partner:online', { partnerId: partner.id });
  } else {
    await setPartnerOffline(partner.id);
    emitToAdmin('partner:offline', { partnerId: partner.id });
  }

  res.json({ success: true, isOnline: parsed.data.isOnline });
});

// GET /api/partner/dispatches/pending — Get pending dispatch offers for this partner
router.get('/dispatches/pending', authenticate, authorize('PARTNER'), async (req, res) => {
  const partner = await prisma.partner.findUnique({ where: { userId: req.user!.id } });
  if (!partner) { res.status(404).json({ error: 'Partner not found' }); return; }

  const dispatches = await prisma.workDispatch.findMany({
    where: { partnerId: partner.id, status: 'PENDING' },
    include: {
      booking: {
        include: {
          package: true,
          user: { select: { name: true, avatar: true } },
        },
      },
    },
    orderBy: { createdAt: 'desc' },
    take: 10,
  });

  res.json(dispatches);
});

// GET /api/partner/available-jobs — Open dispatches, active shoot + unassigned paid bookings
router.get('/available-jobs', authenticate, authorize('PARTNER'), async (req, res) => {
  const partner = await prisma.partner.findUnique({ where: { userId: req.user!.id } });
  if (!partner) { res.status(404).json({ error: 'Partner not found' }); return; }

  const [activeBooking, pendingDispatches, openBookings] = await Promise.all([
    prisma.booking.findFirst({
      where: {
        partnerId: partner.id,
        status: { in: ['PARTNER_ASSIGNED', 'EN_ROUTE', 'ARRIVED', 'SHOOTING', 'UPLOADING'] },
      },
      include: {
        package: true,
        user: { select: { name: true, avatar: true } },
      },
      orderBy: { updatedAt: 'desc' },
    }),
    prisma.workDispatch.findMany({
      where: { partnerId: partner.id, status: 'PENDING', offerExpiresAt: { gt: new Date() } },
      include: {
        booking: {
          include: {
            package: true,
            user: { select: { name: true, avatar: true } },
          },
        },
      },
      orderBy: { createdAt: 'desc' },
      take: 10,
    }),
    prisma.booking.findMany({
      where: {
        status: { in: ['PAID', 'DISPATCHING', 'PARTNER_OFFERED'] },
        partnerId: null,
      },
      include: {
        package: true,
        user: { select: { name: true, avatar: true } },
      },
      orderBy: { createdAt: 'desc' },
      take: 20,
    }),
  ]);

  const seenIds = new Set<string>();
  const jobs: any[] = [];

  for (const dispatch of pendingDispatches) {
    const bk = dispatch.booking;
    if (!bk || seenIds.has(bk.id)) continue;
    seenIds.add(bk.id);
    jobs.push({
      id: bk.id,
      dispatchId: dispatch.id,
      clientName: bk.user?.name || 'ORBIT Client',
      category: bk.package.name,
      shootType: bk.package.focus,
      price: bk.package.priceDisplay,
      payout: bk.package.partnerPayout,
      distanceKm: dispatch.distanceKm ?? null,
      etaMin: dispatch.etaMinutes ?? null,
      address: bk.address || 'Confirmed Shoot Location',
      latitude: bk.latitude,
      longitude: bk.longitude,
      bookingDate: bk.bookingDate,
      timeSlot: bk.timeSlot,
      status: bk.status,
      isLiveClient: true,
    });
  }

  for (const bk of openBookings) {
    if (seenIds.has(bk.id)) continue;
    seenIds.add(bk.id);
    jobs.push({
      id: bk.id,
      clientName: bk.user?.name || 'ORBIT Client',
      category: bk.package.name,
      shootType: bk.package.focus,
      price: bk.package.priceDisplay,
      payout: bk.package.partnerPayout,
      address: bk.address || 'Confirmed Shoot Location',
      latitude: bk.latitude,
      longitude: bk.longitude,
      bookingDate: bk.bookingDate,
      timeSlot: bk.timeSlot,
      status: bk.status,
      isLiveClient: true,
    });
  }

  res.json({
    activeJob: activeBooking
      ? {
          id: activeBooking.id,
          bookingId: activeBooking.id,
          status: activeBooking.status,
          packageName: activeBooking.package.name,
          clientName: activeBooking.user?.name || 'ORBIT Client',
          address: activeBooking.address,
          latitude: activeBooking.latitude,
          longitude: activeBooking.longitude,
        }
      : null,
    jobs,
  });
});

// GET /api/partner/history — Completed & active shoot history for My Shoots tab
router.get('/history', authenticate, authorize('PARTNER'), async (req, res) => {
  const partner = await prisma.partner.findUnique({ where: { userId: req.user!.id } });
  if (!partner) { res.status(404).json({ error: 'Partner not found' }); return; }

  const bookings = await prisma.booking.findMany({
    where: { partnerId: partner.id },
    include: {
      package: true,
      user: { select: { name: true } },
    },
    orderBy: { createdAt: 'desc' },
    take: 50,
  });

  const jobs = bookings.map((bk) => {
    const durationMin =
      bk.shootingStartedAt && bk.shootingEndedAt
        ? Math.max(
            1,
            Math.round((bk.shootingEndedAt.getTime() - bk.shootingStartedAt.getTime()) / 60000)
          )
        : null;

    return {
      id: bk.id,
      clientName: bk.user?.name || 'ORBIT Client',
      status: bk.status,
      earning: bk.package.partnerPayout,
      payout: bk.package.partnerPayout,
      totalPayout: bk.package.partnerPayout,
      rating: partner.rating > 0 ? partner.rating : null,
      durationMin,
      origin: partner.city || 'Creator Base',
      originAddress: partner.city || 'Creator Base',
      originTime: bk.timeSlot,
      startTime: bk.shootingStartedAt ? bk.shootingStartedAt.toISOString() : bk.timeSlot,
      endTime: bk.shootingEndedAt ? bk.shootingEndedAt.toISOString() : null,
      address: bk.address || 'Confirmed Venue',
      venue: bk.address || 'Confirmed Venue',
      venueTime: bk.deliveredAt ? bk.deliveredAt.toISOString() : bk.timeSlot,
      completedAt: (bk.deliveredAt || bk.uploadCompletedAt || bk.updatedAt).toISOString(),
      packageName: bk.package.name,
      period: Date.now() - bk.createdAt.getTime() < 86_400_000 ? 'Today' : 'This Week',
      createdAt: bk.createdAt,
    };
  });

  res.json({ jobs });
});

// GET /api/partner/earnings/summary — Wallet, daily breakdown & payout destination for Partner App
router.get('/earnings/summary', authenticate, authorize('PARTNER'), async (req, res) => {
  const partner = await prisma.partner.findUnique({
    where: { userId: req.user!.id },
    include: { wallet: true, bankAccount: true },
  });
  if (!partner) { res.status(404).json({ error: 'Partner not found' }); return; }

  const now = new Date();
  const startOfDay = new Date(now);
  startOfDay.setHours(0, 0, 0, 0);

  const sevenDaysAgo = new Date(startOfDay);
  sevenDaysAgo.setDate(sevenDaysAgo.getDate() - 6);

  const [weekBookings, recentTransactions] = await Promise.all([
    prisma.booking.findMany({
      where: {
        partnerId: partner.id,
        status: {
          in: [
            'UPLOADING',
            'SYNCED',
            'EDITOR_AVAILABLE',
            'EDITOR_ASSIGNED',
            'EDITING',
            'QUALITY_CHECK',
            'DELIVERED',
            'PAYOUT_COMPLETED',
          ],
        },
        updatedAt: { gte: sevenDaysAgo },
      },
      include: { package: true },
    }),
    prisma.walletTransaction.findMany({
      where: { partnerId: partner.id },
      orderBy: { createdAt: 'desc' },
      take: 20,
    }),
  ]);

  const todayBookings = weekBookings.filter((bk) => bk.updatedAt >= startOfDay);
  const todayEarnings = todayBookings.reduce(
    (sum, bk) => sum + (bk.package?.partnerPayout || 0),
    0
  );

  const dayNames = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  const weeklyEarnings = Array.from({ length: 7 }, (_, i) => {
    const dayDate = new Date(sevenDaysAgo);
    dayDate.setDate(sevenDaysAgo.getDate() + i);
    const nextDate = new Date(dayDate);
    nextDate.setDate(dayDate.getDate() + 1);

    const amount = weekBookings
      .filter((bk) => bk.updatedAt >= dayDate && bk.updatedAt < nextDate)
      .reduce((sum, bk) => sum + (bk.package?.partnerPayout || 0), 0);

    return {
      day: dayNames[dayDate.getDay()],
      date: String(dayDate.getDate()),
      amount,
      isoDate: dayDate.toISOString().slice(0, 10),
    };
  });

  res.json({
    todayEarnings,
    completedToday: todayBookings.length,
    completedProjects: partner.completedProjects,
    rating: partner.rating,
    availableBalance: Math.round((partner.wallet?.available || 0) / 100),
    reservedBalance: Math.round((partner.wallet?.reserved || 0) / 100),
    totalEarned: Math.round((partner.wallet?.totalEarned || 0) / 100),
    totalWithdrawn: Math.round((partner.wallet?.totalWithdrawn || 0) / 100),
    weeklyEarnings,
    bankAccount: serializeSafeBankAccount(partner.bankAccount),
    recentTransactions: recentTransactions.map((t) => ({
      id: t.id,
      type: t.type,
      amount: Math.round(t.amount / 100),
      balanceAfter: Math.round(t.balanceAfter / 100),
      status: t.status,
      description: t.description,
      createdAt: t.createdAt,
    })),
  });
});

export default router;
