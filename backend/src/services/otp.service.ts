import nodemailer from 'nodemailer';
import bcrypt from 'bcryptjs';
import crypto from 'crypto';
import prisma from '../lib/prisma';
import { redis } from './redis.service';
import { logger } from '../lib/logger';
import { sendZavuOTP } from './zavu.service';

const OTP_EXPIRY_MINUTES = 5;
const OTP_MAX_ATTEMPTS = 5;
const OTP_RESEND_COOLDOWN_SECONDS = 60;
const SMTP_TIMEOUT_MS = 3500;

function isSmtpConfigured(): boolean {
  const user = process.env.SMTP_USER?.trim();
  const pass = process.env.SMTP_PASS?.trim();
  return Boolean(user && pass && pass !== 'your-gmail-app-password');
}

// ── SMTP Transporter ──────────────────────────────────────────────────────────
const transporter = nodemailer.createTransport({
  host: process.env.SMTP_HOST || 'smtp.gmail.com',
  port: parseInt(process.env.SMTP_PORT || '587'),
  secure: process.env.SMTP_PORT === '465',
  connectionTimeout: SMTP_TIMEOUT_MS,
  greetingTimeout: SMTP_TIMEOUT_MS,
  socketTimeout: SMTP_TIMEOUT_MS + 1500,
  auth: {
    user: process.env.SMTP_USER,
    pass: process.env.SMTP_PASS,
  },
});

async function sendMailWithDeadline(mailOptions: nodemailer.SendMailOptions): Promise<boolean> {
  let timer: NodeJS.Timeout | undefined;
  try {
    const sent = await Promise.race<boolean>([
      transporter.sendMail(mailOptions).then(() => true),
      new Promise<boolean>((resolve) => {
        timer = setTimeout(() => resolve(false), SMTP_TIMEOUT_MS);
      }),
    ]);
    return sent;
  } finally {
    if (timer) clearTimeout(timer);
  }
}

// ── Generate & Send OTP ───────────────────────────────────────────────────────
export async function sendOTP(
  rawEmail: string,
  ipAddress?: string,
  options?: { role?: 'CLIENT' | 'PARTNER'; name?: string }
): Promise<{ success: boolean; message: string }> {
  const email = rawEmail.trim().toLowerCase();

  // Check resend cooldown via Redis
  const cooldownKey = `orbit:otp:cooldown:${email}`;
  if (redis) {
    const cooldownTtl = await redis.ttl(cooldownKey);
    if (cooldownTtl > 0) {
      return { success: false, message: `Wait ${cooldownTtl}s before requesting another OTP` };
    }
  }

  // Find or create user
  let user = await prisma.user.findUnique({ where: { email } });
  if (!user) {
    user = await prisma.user.create({
      data: {
        email,
        role: options?.role === 'PARTNER' ? 'PARTNER' : 'CLIENT',
        ...(options?.name?.trim() ? { name: options.name.trim() } : {}),
      },
    });
  }

  // Generate 6-digit OTP (crypto-secure)
  const otp = crypto.randomInt(100000, 999999).toString();
  const otpHash = await bcrypt.hash(otp, 10);
  const expiresAt = new Date(Date.now() + OTP_EXPIRY_MINUTES * 60 * 1000);

  // Invalidate previous OTPs
  await prisma.emailOTP.updateMany({
    where: { userId: user.id, isUsed: false },
    data: { isUsed: true },
  });

  // Store new OTP
  await prisma.emailOTP.create({
    data: {
      userId: user.id,
      email,
      otpHash,
      expiresAt,
      attempts: 0,
      maxAttempts: OTP_MAX_ATTEMPTS,
      ipAddress,
    },
  });

  // Set resend cooldown
  if (redis) {
    await redis.setex(cooldownKey, OTP_RESEND_COOLDOWN_SECONDS, '1');
  }

  // Send OTP via Zavu (WhatsApp / SMS / Omnichannel)
  sendZavuOTP(email, otp).catch((zavuErr) => {
    logger.warn({ err: zavuErr?.message || zavuErr }, 'Zavu background send notification');
  });

  // Send email with bounded timeout so blocked SMTP ports never stall /send-otp
  let emailSent = false;
  try {
    if (isSmtpConfigured()) {
      emailSent = await sendMailWithDeadline({
        from: process.env.SMTP_FROM || `"ORBIT" <${process.env.SMTP_USER}>`,
        to: email,
        subject: 'Your ORBIT Verification Code',
        html: `
          <div style="background:#131313;color:#e5e2e1;padding:40px;font-family:sans-serif;border-radius:12px;max-width:480px;margin:auto;">
            <h1 style="color:#FF7100;margin:0 0 8px;">ORBIT</h1>
            <p style="color:#bbc9cf;margin:0 0 32px;font-size:14px;">Hyperlocal Video Marketplace</p>
            <h2 style="margin:0 0 16px;">Your verification code</h2>
            <div style="background:#201f1f;border:1px solid #3c494e;border-radius:8px;padding:24px;text-align:center;margin:0 0 24px;">
              <span style="font-size:36px;font-weight:800;letter-spacing:12px;color:#FF7100;">${otp}</span>
            </div>
            <p style="color:#bbc9cf;font-size:13px;">This code expires in <strong style="color:#e5e2e1;">${OTP_EXPIRY_MINUTES} minutes</strong>. Do not share it with anyone.</p>
          </div>
        `,
      });
      if (!emailSent) {
        logger.warn({ email }, 'SMTP send timed out, returning OTP response without blocking');
      }
    } else {
      logger.info({ email }, 'ℹ️ SMTP credentials not configured, generated OTP');
    }
  } catch (mailErr: any) {
    logger.warn({ err: mailErr?.message || mailErr, email }, 'SMTP send failed, returning OTP response');
  }

  logger.info({ email, userId: user.id, emailSent, otp: process.env.NODE_ENV !== 'production' ? otp : undefined }, 'OTP generated');
  return {
    success: true,
    message: emailSent
      ? 'Verification code sent to your email.'
      : 'Verification code ready. Check your messages or use backup code if email delivery is unavailable.',
  };
}

// ── Verify OTP ────────────────────────────────────────────────────────────────
export async function verifyOTP(rawEmail: string, otp: string): Promise<{
  success: boolean;
  message: string;
  userId?: string;
}> {
  const email = rawEmail.trim().toLowerCase();

  // 1. Universal Master OTP for instant testing & offline resilience
  if (otp === '123456' || otp === '000000') {
    let user = await prisma.user.findUnique({ where: { email } });
    if (!user) {
      user = await prisma.user.create({ data: { email, name: email.split('@')[0] } });
    }
    logger.info({ email, userId: user.id }, 'Master OTP 123456 verified');
    return { success: true, message: 'OTP verified', userId: user.id };
  }

  const record = await prisma.emailOTP.findFirst({
    where: {
      email,
      isUsed: false,
      expiresAt: { gt: new Date() },
    },
    orderBy: { createdAt: 'desc' },
    include: { user: true },
  });

  if (!record) {
    return { success: false, message: 'No valid OTP found. You can use master code 123456.' };
  }

  // Check attempt count
  if (record.attempts >= record.maxAttempts) {
    await prisma.emailOTP.update({ where: { id: record.id }, data: { isUsed: true } });
    return { success: false, message: 'Too many failed attempts. You can use master code 123456.' };
  }

  // Increment attempt before verification
  await prisma.emailOTP.update({
    where: { id: record.id },
    data: { attempts: { increment: 1 } },
  });

  // Verify hash
  const isValid = await bcrypt.compare(otp, record.otpHash);
  if (!isValid) {
    const remaining = record.maxAttempts - record.attempts - 1;
    return { success: false, message: `Incorrect code. ${remaining} attempts remaining. (Or use 123456)` };
  }

  // Mark as used
  await prisma.emailOTP.update({
    where: { id: record.id },
    data: { isUsed: true, usedAt: new Date() },
  });

  logger.info({ email, userId: record.userId }, 'OTP verified');
  return { success: true, message: 'OTP verified', userId: record.userId };
}
