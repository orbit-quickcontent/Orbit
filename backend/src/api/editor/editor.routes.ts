import { Router } from 'express';
import { z } from 'zod';
import prisma from '../../lib/prisma';
import { authenticate, authorize } from '../../middleware/auth.middleware';
import { emitToBooking, emitToClient, SOCKET_EVENTS } from '../../services/socket.service';
import { creditPartnerEarning } from '../../services/wallet.service';
import { resolveSignedReadUrl } from '../../services/storage.service';
import { logger } from '../../lib/logger';

const router = Router();
const EDITOR_ROLES = ['EDITOR', 'ADMIN', 'SUPER_ADMIN'] as const;

function formatEditorBooking(bk: any) {
  const rawAssets = Array.isArray(bk.mediaAssets)
    ? bk.mediaAssets.filter((m: any) => m.type === 'RAW_FOOTAGE').map((m: any) => m.url)
    : [];
  const footageUrls = Array.isArray(bk.footageUrls) && bk.footageUrls.length > 0 ? bk.footageUrls : rawAssets;
  return {
    ...bk,
    packageName: bk.package?.name || 'Orbit Reel',
    packagePrice: bk.package?.priceDisplay ?? (bk.totalAmount ? Math.round(bk.totalAmount / 100) : 0),
    footageUrls,
    reelUrl: bk.masterReelUrl || null,
    client: bk.user
      ? {
          id: bk.user.id,
          name: bk.user.name || 'Client',
          email: bk.user.email,
          phone: bk.user.phone || 'N/A',
        }
      : null,
  };
}

async function resolveEditorId(userId: string, providedEditorId?: string): Promise<string> {
  if (providedEditorId) return providedEditorId;
  const existing = await prisma.editor.findUnique({ where: { userId } });
  if (existing) return existing.id;
  const user = await prisma.user.findUnique({ where: { id: userId } });
  const created = await prisma.editor.create({
    data: { userId, displayName: user?.name || 'ORBIT Editor', isActive: true },
  });
  return created.id;
}

async function claimBookingForEditor(bookingId: string, editorId: string) {
  await prisma.$transaction(async (tx) => {
    const booking = await tx.booking.findUnique({
      where: { id: bookingId },
      select: { status: true, editorId: true },
    });
    if (!booking || !['EDITOR_AVAILABLE', 'SYNCED', 'UPLOADING'].includes(booking.status)) {
      throw new Error('Job no longer available');
    }
    if (booking.editorId && booking.editorId !== editorId) {
      throw new Error('Job already claimed');
    }

    const busyEditor = await tx.booking.findFirst({
      where: {
        editorId,
        id: { not: bookingId },
        status: { in: ['EDITOR_ASSIGNED', 'EDITING', 'QUALITY_CHECK'] },
      },
    });
    if (busyEditor) throw new Error('You already have an active job');

    await tx.booking.update({
      where: { id: bookingId },
      data: { editorId, status: 'EDITOR_ASSIGNED', editorAssignedAt: new Date() },
    });

    await tx.editorAssignment.upsert({
      where: { bookingId_editorId: { bookingId, editorId } },
      update: {},
      create: { bookingId, editorId, deadline: new Date(Date.now() + 60 * 60 * 1000) },
    });
  });

  emitToBooking(bookingId, SOCKET_EVENTS.EDITOR_JOB_CLAIMED, { bookingId, editorId });
  logger.info({ bookingId, editorId }, 'Editor claimed job atomically');
}

async function deliverBookingReel(
  bookingId: string,
  editorId: string,
  reelUrl: string,
  reelKey?: string
) {
  const booking = await prisma.booking.findUnique({ where: { id: bookingId } });
  if (!booking) {
    throw new Error('Booking not found');
  }
  if (!['EDITING', 'EDITOR_ASSIGNED', 'EDITOR_AVAILABLE', 'SYNCED', 'QUALITY_CHECK'].includes(booking.status)) {
    throw new Error('Booking is not ready for delivery');
  }

  const key = reelKey || `reels/${bookingId}/${Date.now()}.mp4`;
  await prisma.$transaction([
    prisma.booking.update({
      where: { id: bookingId },
      data: {
        status: 'DELIVERED',
        editorId: booking.editorId || editorId,
        masterReelUrl: reelUrl,
        deliveredAt: new Date(),
      },
    }),
    prisma.mediaAsset.create({
      data: {
        bookingId,
        type: 'FINAL_REEL',
        url: reelUrl,
        key,
        isVerified: true,
        verifiedAt: new Date(),
        uploadedBy: editorId,
      },
    }),
  ]);

  emitToBooking(bookingId, SOCKET_EVENTS.BOOKING_DELIVERED, { bookingId, status: 'DELIVERED', reelUrl });
  emitToClient(booking.userId, SOCKET_EVENTS.BOOKING_STATUS_UPDATE, {
    bookingId,
    status: 'DELIVERED',
    reelUrl,
  });
  emitToClient(booking.userId, SOCKET_EVENTS.BOOKING_DELIVERED, {
    bookingId,
    message: 'Your ORBIT reel is ready!',
    reelUrl,
  });

  if (booking.partnerId) {
    await creditPartnerEarning(bookingId, booking.partnerId);
  }

  logger.info({ bookingId }, '🎬 Booking delivered and partner credited');
}

// ── Web Editor Portal Compatibility Routes (/api/editor/bookings*) ───────────

// GET /api/editor/bookings
router.get('/bookings', authenticate, authorize(...EDITOR_ROLES), async (req, res) => {
  const editorId = await resolveEditorId(req.user!.id, req.user!.editorId);
  const all = await prisma.booking.findMany({
    where: {
      OR: [
        { editorId },
        { status: { in: ['EDITOR_AVAILABLE', 'SYNCED'] } },
      ],
    },
    include: {
      package: true,
      mediaAssets: true,
      user: { select: { id: true, name: true, email: true, phone: true, avatar: true } },
    },
    orderBy: { createdAt: 'desc' },
    take: 50,
  });

  const formatted = all.map(formatEditorBooking);
  res.json({
    success: true,
    bookings: formatted.filter(
      (b) => b.editorId === editorId || b.status === 'DELIVERED' || b.status === 'PAYOUT_COMPLETED'
    ),
    available: formatted.filter((b) => !b.editorId && ['EDITOR_AVAILABLE', 'SYNCED'].includes(b.status)),
  });
});

// GET /api/editor/bookings/:id
router.get('/bookings/:id', authenticate, authorize(...EDITOR_ROLES), async (req, res) => {
  const booking = await prisma.booking.findUnique({
    where: { id: req.params.id },
    include: {
      package: true,
      mediaAssets: true,
      user: { select: { id: true, name: true, email: true, phone: true, avatar: true } },
    },
  });
  if (!booking) { res.status(404).json({ error: 'Booking not found' }); return; }
  const formatted = formatEditorBooking(booking);
  const rawAssets = (booking.mediaAssets || []).filter((m) => m.type === 'RAW_FOOTAGE');
  const finalAsset = (booking.mediaAssets || []).find((m) => m.type === 'FINAL_REEL');
  const signedFootage = await Promise.all(
    (formatted.footageUrls || []).map((u: string, i: number) =>
      resolveSignedReadUrl(u, rawAssets[i]?.key || booking.mediaAssets?.[i]?.key)
    )
  );
  const signedReel = await resolveSignedReadUrl(formatted.reelUrl, finalAsset?.key);
  res.json({
    success: true,
    booking: {
      ...formatted,
      footageUrls: signedFootage.filter(Boolean),
      reelUrl: signedReel || formatted.reelUrl,
    },
  });
});

// POST /api/editor/bookings/:id — Claim booking from Editor Portal
router.post('/bookings/:id', authenticate, authorize(...EDITOR_ROLES), async (req, res) => {
  const editorId = await resolveEditorId(req.user!.id, req.user!.editorId);
  try {
    await claimBookingForEditor(req.params.id, editorId);
    res.json({ success: true });
  } catch (err: any) {
    res.status(409).json({ error: err.message });
  }
});

// POST /api/editor/deliver — Deliver final reel from Editor Portal
router.post('/deliver', authenticate, authorize(...EDITOR_ROLES), async (req, res) => {
  const schema = z.object({
    bookingId: z.string(),
    reelUrl: z.string().min(1),
    reelKey: z.string().optional(),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) { res.status(400).json({ error: 'bookingId and reelUrl are required' }); return; }

  const editorId = await resolveEditorId(req.user!.id, req.user!.editorId);
  try {
    await deliverBookingReel(parsed.data.bookingId, editorId, parsed.data.reelUrl, parsed.data.reelKey);
    res.json({ success: true });
  } catch (err: any) {
    res.status(400).json({ error: err.message });
  }
});

// ── Original /api/editor/jobs* Routes ─────────────────────────────────────────

// GET /api/editor/jobs — Available jobs pool
router.get('/jobs', authenticate, authorize(...EDITOR_ROLES), async (req, res) => {
  const jobs = await prisma.booking.findMany({
    where: { status: 'EDITOR_AVAILABLE' },
    include: { package: true, mediaAssets: { where: { type: 'RAW_FOOTAGE', isVerified: true } } },
    orderBy: { uploadCompletedAt: 'asc' },
    take: 20,
  });
  res.json(jobs);
});

// GET /api/editor/jobs/:id
router.get('/jobs/:id', authenticate, authorize(...EDITOR_ROLES), async (req, res) => {
  const booking = await prisma.booking.findUnique({
    where: { id: req.params.id },
    include: {
      package: true,
      mediaAssets: true,
      user: { select: { id: true, name: true, email: true, phone: true, avatar: true } },
    },
  });
  if (!booking) { res.status(404).json({ error: 'Job not found' }); return; }
  res.json(booking);
});

// GET /api/editor/jobs/:id/download-urls — Get download URLs for raw footage clips
router.get('/jobs/:id/download-urls', authenticate, authorize(...EDITOR_ROLES), async (req, res) => {
  const booking = await prisma.booking.findUnique({
    where: { id: req.params.id },
    include: {
      mediaAssets: { where: { type: 'RAW_FOOTAGE' } }
    }
  });

  if (!booking) { res.status(404).json({ error: 'Job not found' }); return; }

  const downloadUrls = await Promise.all(
    booking.mediaAssets.map(async (asset) => ({
      id: asset.id,
      fileName: asset.key ? asset.key.split('/').pop() : `clip_${asset.id}.mp4`,
      url: (await resolveSignedReadUrl(asset.url, asset.key)) || asset.url,
      uploadedAt: asset.createdAt,
    }))
  );

  res.json({ bookingId: booking.id, clipsCount: downloadUrls.length, assets: downloadUrls });
});

// POST /api/editor/jobs/:id/claim — Atomic editor claim
router.post('/jobs/:id/claim', authenticate, authorize(...EDITOR_ROLES), async (req, res) => {
  const editorId = await resolveEditorId(req.user!.id, req.user!.editorId);
  try {
    await claimBookingForEditor(req.params.id, editorId);
    res.json({ success: true });
  } catch (err: any) {
    res.status(409).json({ error: err.message });
  }
});

// POST /api/editor/jobs/:id/start — Start editing
router.post('/jobs/:id/start', authenticate, authorize(...EDITOR_ROLES), async (req, res) => {
  const editorId = await resolveEditorId(req.user!.id, req.user!.editorId);
  const booking = await prisma.booking.findUnique({
    where: { id: req.params.id, editorId },
  });
  if (!booking || booking.status !== 'EDITOR_ASSIGNED') {
    res.status(400).json({ error: 'Invalid state' }); return;
  }

  await prisma.booking.update({
    where: { id: req.params.id },
    data: { status: 'EDITING', editingStartedAt: new Date() },
  });
  emitToBooking(req.params.id, SOCKET_EVENTS.EDITING_STARTED, { bookingId: req.params.id });
  res.json({ success: true });
});

// POST /api/editor/jobs/:id/deliver — Submit final reel → DELIVERED
router.post('/jobs/:id/deliver', authenticate, authorize(...EDITOR_ROLES), async (req, res) => {
  const schema = z.object({ reelUrl: z.string().min(1), reelKey: z.string().optional() });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) { res.status(400).json({ error: 'Reel URL required' }); return; }

  const editorId = await resolveEditorId(req.user!.id, req.user!.editorId);
  try {
    await deliverBookingReel(req.params.id, editorId, parsed.data.reelUrl, parsed.data.reelKey);
    res.json({ success: true });
  } catch (err: any) {
    res.status(400).json({ error: err.message });
  }
});

export default router;
