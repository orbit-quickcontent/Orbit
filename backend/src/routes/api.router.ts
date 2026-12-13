import fs from 'fs';
import os from 'os';
import path from 'path';
import express, { Router } from 'express';
import authRouter from '../api/auth/auth.routes';
import partnerRouter from '../api/partners/partner.routes';
import bookingRouter from '../api/bookings/booking.routes';
import walletRouter from '../api/wallet/wallet.routes';
import mapsRouter from '../api/maps/maps.routes';
import mediaRouter from '../api/media/media.routes';
import editorRouter from '../api/editor/editor.routes';
import adminRouter from '../api/admin/admin.routes';
import { authenticate, authorize } from '../middleware/auth.middleware';
import { pollChannelEvents } from '../services/socket.service';
import { uploadBufferToStorage, resolveSignedReadUrl } from '../services/storage.service';
import prisma from '../lib/prisma';

const LOCAL_UPLOAD_DIR = process.env.LOCAL_UPLOAD_DIR || path.join(os.tmpdir(), 'orbit-uploads');

const router = Router();

import { authRateLimiter } from '../middleware/rate-limiter';

// ── Auth ──────────────────────────────────────────────────────────────────────
router.use('/auth', authRateLimiter, authRouter);

// ── Partner ───────────────────────────────────────────────────────────────────
router.use('/partner', partnerRouter);

// ── Bookings ──────────────────────────────────────────────────────────────────
router.use('/bookings', bookingRouter);

// ── Wallet ────────────────────────────────────────────────────────────────────
router.use('/wallet', walletRouter);

// ── Maps & Location ───────────────────────────────────────────────────────────
router.use('/maps', mapsRouter);
router.use('/location', mapsRouter); // Alias for /api/location/update

// ── Media (R2 Upload) ─────────────────────────────────────────────────────────
router.use('/media', mediaRouter);

// ── Editor ────────────────────────────────────────────────────────────────────
router.use('/editor', editorRouter);

// ── Admin ─────────────────────────────────────────────────────────────────────
router.use('/admin', adminRouter);

// ── Internal Serverless Jobs (QStash) ─────────────────────────────────────────
import jobsRouter from './jobs.router';
router.use('/internal/jobs', jobsRouter);

// ── Packages ──────────────────────────────────────────────────────────────────
router.get('/packages', async (_req, res) => {
  try {
    let packages = await prisma.package.findMany({
      where: { isActive: true },
      orderBy: { priceDisplay: 'asc' },
    });

    if (!packages || packages.length === 0) {
      // Auto-seed packages if none exist
      packages = await Promise.all([
        prisma.package.upsert({
          where: { tier: 'QUICK' },
          update: {},
          create: {
            name: 'Quick Reel',
            tier: 'QUICK',
            price: 99900,
            priceDisplay: 999,
            partnerPayout: 400,
            focus: '1 High-Impact 9:16 Reel',
            deliveryTime: '60 min delivery',
            features: ['1 Short-form Reel (30-60s)', 'Basic Color Grading', 'Trending Audio Sync', '1080p MP4 Export'],
            popular: false,
            isActive: true,
          },
        }),
        prisma.package.upsert({
          where: { tier: 'PERSONALIZED' },
          update: {},
          create: {
            name: 'Creator Standard',
            tier: 'PERSONALIZED',
            price: 199900,
            priceDisplay: 1999,
            partnerPayout: 500,
            focus: '3 Polished Reels + B-Roll',
            deliveryTime: '120 min delivery',
            features: ['3 Short-form Reels', 'Advanced Color Grading', 'Motion Captions', '4K Master Export'],
            popular: true,
            isActive: true,
          },
        }),
        prisma.package.upsert({
          where: { tier: 'PROFESSIONAL' },
          update: {},
          create: {
            name: 'Brand Premium',
            tier: 'PROFESSIONAL',
            price: 499900,
            priceDisplay: 4999,
            partnerPayout: 1000,
            focus: '6 Cinematic Reels + Brand Kit',
            deliveryTime: 'Same Day delivery',
            features: ['6 Master Reels', 'Motion Graphics & Text', 'Sound Design & VO', 'Custom Brand Kit'],
            popular: false,
            isActive: true,
          },
        }),
      ]);
    }

    res.json(packages);
  } catch (err) {
    res.status(503).json({ error: 'Unable to load packages right now. Please retry.' });
  }
});

// ── Real Delivered Showcase Reels ─────────────────────────────────────────────
router.get('/showcase', async (_req, res) => {
  try {
    const delivered = await prisma.booking.findMany({
      where: {
        status: { in: ['DELIVERED', 'PAYOUT_COMPLETED'] },
        masterReelUrl: { not: null },
      },
      include: {
        package: { select: { name: true, focus: true, deliveryTime: true } },
        partner: {
          select: {
            displayName: true,
            rating: true,
            user: { select: { name: true } },
          },
        },
        mediaAssets: {
          where: { type: { in: ['FINAL_REEL', 'THUMBNAIL'] } },
          orderBy: { createdAt: 'desc' },
          take: 2,
        },
      },
      orderBy: { deliveredAt: 'desc' },
      take: 12,
    });

    const reels = await Promise.all(
      delivered.map(async (bk) => {
        const videoAsset = bk.mediaAssets.find((a) => a.type === 'FINAL_REEL');
        const thumbAsset = bk.mediaAssets.find((a) => a.type === 'THUMBNAIL');
        const masterUrl =
          (await resolveSignedReadUrl(bk.masterReelUrl, videoAsset?.key)) || bk.masterReelUrl;
        const thumbnailUrl = thumbAsset
          ? (await resolveSignedReadUrl(thumbAsset.url, thumbAsset.key)) || thumbAsset.url
          : null;

        return {
          id: bk.id,
          title: bk.package.focus || bk.package.name,
          category: bk.package.name,
          duration: videoAsset?.duration
            ? `0:${String(videoAsset.duration).padStart(2, '0')}`
            : bk.package.deliveryTime,
          rating: bk.partner?.rating && bk.partner.rating > 0 ? bk.partner.rating : null,
          creatorName: bk.partner?.user?.name || bk.partner?.displayName || 'Verified Creator',
          videoUrl: masterUrl,
          thumbnailUrl,
          deliveredAt: bk.deliveredAt,
        };
      })
    );

    res.json({ reels });
  } catch {
    res.json({ reels: [] });
  }
});

// ── Users Profile (Client App Personal Info) ─────────────────────────────────
router.get('/users/me', authenticate, async (req, res) => {
  const user = await prisma.user.findUnique({
    where: { id: req.user!.id },
    select: { id: true, email: true, name: true, phone: true, role: true, avatar: true, createdAt: true },
  });
  if (!user) { res.status(404).json({ error: 'User not found' }); return; }
  res.json(user);
});

router.put('/users/me', authenticate, async (req, res) => {
  const { name, phone, avatar } = req.body || {};
  const updated = await prisma.user.update({
    where: { id: req.user!.id },
    data: {
      ...(typeof name === 'string' && name.trim() ? { name: name.trim() } : {}),
      ...(typeof phone === 'string' ? { phone: phone.trim() } : {}),
      ...(typeof avatar === 'string' ? { avatar } : {}),
    },
    select: { id: true, email: true, name: true, phone: true, role: true, avatar: true },
  });
  res.json({ success: true, user: updated });
});

// ── Realtime Polling Compatibility Routes (Client App + Partner App) ──────────
router.get('/events/poll', async (req, res) => {
  const channel = String(req.query.channel || '').trim();
  const since = typeof req.query.since === 'string' ? req.query.since : undefined;
  if (!channel) { res.status(400).json({ error: 'channel required' }); return; }
  res.json(await pollChannelEvents(channel, since));
});

router.get('/events/poll/booking/:id', async (req, res) => {
  const since = typeof req.query.since === 'string' ? req.query.since : undefined;
  res.json(await pollChannelEvents(`booking:${req.params.id}`, since));
});

router.get('/events/poll/partner/:id', async (req, res) => {
  const since = typeof req.query.since === 'string' ? req.query.since : undefined;
  res.json(await pollChannelEvents(`partner:${req.params.id}`, since));
});

// ── Media Upload Endpoint (R2 when configured, local disk fallback otherwise) ─
router.put(
  ['/upload/mock-s3', '/upload/direct'],
  authenticate,
  authorize('EDITOR', 'PARTNER', 'ADMIN', 'SUPER_ADMIN'),
  express.raw({ type: '*/*', limit: '250mb' }),
  async (req, res) => {
    const rawKey = String(req.query.key || '').replace(/\\/g, '/').replace(/^\/+/, '');
    if (!rawKey || rawKey.includes('..')) {
      res.status(400).json({ error: 'Invalid upload key' });
      return;
    }

    const bodyBuffer = Buffer.isBuffer(req.body) ? req.body : Buffer.from(req.body || '');
    const contentType = String(req.headers['content-type'] || 'video/mp4');

    const r2Result = await uploadBufferToStorage({
      key: rawKey,
      body: bodyBuffer,
      contentType,
    });
    if (r2Result) {
      res.json({ success: true, key: r2Result.key, url: r2Result.publicUrl, provider: r2Result.provider });
      return;
    }

    const targetPath = path.resolve(LOCAL_UPLOAD_DIR, rawKey);
    const baseResolved = path.resolve(LOCAL_UPLOAD_DIR);
    if (!targetPath.startsWith(baseResolved + path.sep)) {
      res.status(400).json({ error: 'Invalid upload path' });
      return;
    }
    fs.mkdirSync(path.dirname(targetPath), { recursive: true });
    fs.writeFileSync(targetPath, bodyBuffer);
    res.json({ success: true, key: rawKey, url: `/upload/${rawKey}`, provider: 'local' });
  }
);

// ── Notifications ─────────────────────────────────────────────────────────────
router.get('/notifications', authenticate, async (req, res) => {
  const notifications = await prisma.notification.findMany({
    where: { userId: req.user!.id },
    orderBy: { createdAt: 'desc' },
    take: 50,
  });
  res.json(notifications);
});

router.patch('/notifications/:id/read', authenticate, async (req, res) => {
  await prisma.notification.updateMany({
    where: { id: req.params.id, userId: req.user!.id },
    data: { isRead: true, readAt: new Date() },
  });
  res.json({ success: true });
});

router.patch('/notifications/read-all', authenticate, async (req, res) => {
  await prisma.notification.updateMany({
    where: { userId: req.user!.id, isRead: false },
    data: { isRead: true, readAt: new Date() },
  });
  res.json({ success: true });
});

export default router;
