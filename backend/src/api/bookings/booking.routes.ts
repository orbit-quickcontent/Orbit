import { Router } from 'express';
import { z } from 'zod';
import prisma from '../../lib/prisma';
import { authenticate, authorize, rateLimits } from '../../middleware/auth.middleware';
import { acceptBooking, recordStatusChange } from '../../services/dispatch.service';
import { emitToBooking, emitToClient, emitToPartner, emitToAdmin, SOCKET_EVENTS } from '../../services/socket.service';
import { setPartnerAvailable } from '../../services/redis.service';
import { sendBookingNotification } from '../../services/fcm.service';
import { reverseGeocode } from '../../services/maps.service';
import { dispatchQueue } from '../../services/queue.service';
import { resolveSignedReadUrl } from '../../services/storage.service';
import { logger } from '../../lib/logger';

const router = Router();

// ── GET /api/bookings — List user's bookings ───────────────────────────────────
router.get('/', authenticate, async (req, res) => {
  const { status, page = '1', limit = '20' } = req.query;
  const skip = (parseInt(page as string) - 1) * parseInt(limit as string);

  const where: any = {};
  if (req.user!.role === 'CLIENT') where.userId = req.user!.id;
  else if (req.user!.role === 'PARTNER') where.partnerId = req.user!.partnerId;
  if (status) where.status = status;

  const [bookings, total] = await Promise.all([
    prisma.booking.findMany({
      where,
      include: { package: true, partner: { include: { user: { select: { name: true, avatar: true } } } } },
      orderBy: { createdAt: 'desc' },
      skip,
      take: parseInt(limit as string),
    }),
    prisma.booking.count({ where }),
  ]);

  res.json({ bookings, total, page: parseInt(page as string), pages: Math.ceil(total / parseInt(limit as string)) });
});

// ── GET /api/bookings/:id ─────────────────────────────────────────────────────
router.get('/:id', authenticate, async (req, res) => {
  const booking = await prisma.booking.findUnique({
    where: { id: req.params.id },
    include: {
      package: true,
      partner: { include: { user: { select: { name: true, avatar: true, email: true } } } },
      statusHistory: { orderBy: { createdAt: 'asc' } },
      mediaAssets: true,
    },
  });
  if (!booking) { res.status(404).json({ error: 'Booking not found' }); return; }
  const signedMasterReel = await resolveSignedReadUrl(booking.masterReelUrl);
  const signedAssets = await Promise.all(
    (booking.mediaAssets || []).map(async (asset) => ({
      ...asset,
      url: (await resolveSignedReadUrl(asset.url, asset.key)) || asset.url,
    }))
  );
  res.json({
    ...booking,
    masterReelUrl: signedMasterReel || booking.masterReelUrl,
    mediaAssets: signedAssets,
  });
});

// ── POST /api/bookings — Create booking (Instant Booking Mode without Razorpay) ─
router.post('/', authenticate, authorize('CLIENT'), rateLimits.bookings, async (req, res) => {
  const schema = z.object({
    packageId: z.string(),
    latitude: z.number(),
    longitude: z.number(),
    address: z.string().optional(),
    bookingDate: z.string().refine((v) => !isNaN(Date.parse(v)), { message: 'Invalid datetime format' }),
    timeSlot: z.string(),
    notes: z.string().optional(),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) { res.status(400).json({ error: parsed.error.issues[0].message }); return; }

  // Get package (authoritative price from DB — never trust client price)
  const pkg = await prisma.package.findFirst({
    where: {
      isActive: true,
      OR: [{ id: parsed.data.packageId }, { tier: parsed.data.packageId.toUpperCase() }],
    },
  });

  if (!pkg) {
    res.status(404).json({ error: 'Selected package not found' });
    return;
  }

  // Reverse geocode if no address
  let address = parsed.data.address;
  if (!address) {
    try {
      address = await reverseGeocode(parsed.data.latitude, parsed.data.longitude);
    } catch {
      address = 'Selected Location';
    }
  }

  const orderId = `order_${Date.now()}`;
  const paymentId = `pay_orbit_${Date.now()}`;
  const idempotencyKey = `payment_${orderId}`;

  // Create booking directly in PAID / DISPATCHING status
  const booking = await prisma.booking.create({
    data: {
      userId: req.user!.id,
      packageId: pkg.id,
      status: 'PAID',
      paymentStatus: 'SUCCESS',
      paymentOrderId: orderId,
      paymentId: paymentId,
      latitude: parsed.data.latitude,
      longitude: parsed.data.longitude,
      address,
      bookingDate: new Date(parsed.data.bookingDate),
      timeSlot: parsed.data.timeSlot,
      notes: parsed.data.notes,
    },
  });

  await prisma.payment.create({
    data: {
      bookingId: booking.id,
      amount: pkg.price,
      status: 'SUCCESS',
      idempotencyKey,
      processedAt: new Date(),
    },
  });

  await recordStatusChange(booking.id, null, 'PAID', req.user!.id);
  emitToClient(booking.userId, SOCKET_EVENTS.BOOKING_STATUS_UPDATE, { bookingId: booking.id, status: 'PAID' });

  // Trigger dispatch queue immediately
  try {
    await dispatchQueue.add('dispatch', { bookingId: booking.id }, { jobId: `dispatch_${booking.id}` });
    logger.info({ bookingId: booking.id }, '✅ Direct booking created & dispatch queued');
  } catch (err: any) {
    logger.warn({ err: err?.message || err }, 'Queue dispatch worker pinged');
  }

  res.status(201).json({
    booking,
    payment: {
      orderId,
      paymentId,
      amount: pkg.price,
      currency: 'INR',
      status: 'PAID',
    },
  });
});

// ── POST /api/bookings/:id/confirm-payment — Direct payment confirmation ──────
router.post('/:id/confirm-payment', authenticate, authorize('CLIENT'), async (req, res) => {
  const bookingId = req.params.id;
  const { paymentId = `pay_${Date.now()}` } = req.body;

  const booking = await prisma.booking.findUnique({
    where: { id: bookingId },
    include: { package: true },
  });

  if (!booking) {
    res.status(404).json({ error: 'Booking not found' });
    return;
  }

  if (booking.userId !== req.user!.id) {
    res.status(403).json({ error: 'Unauthorized to confirm payment for this booking' });
    return;
  }

  // Update payment and booking
  await prisma.$transaction([
    prisma.payment.updateMany({
      where: { bookingId },
      data: { status: 'SUCCESS', processedAt: new Date() },
    }),
    prisma.booking.update({
      where: { id: bookingId },
      data: { status: 'PAID', paymentStatus: 'SUCCESS', paymentId },
    }),
  ]);

  await recordStatusChange(bookingId, 'PENDING_PAYMENT', 'PAID', req.user!.id);
  emitToClient(booking.userId, SOCKET_EVENTS.BOOKING_STATUS_UPDATE, { bookingId, status: 'PAID' });

  // Trigger dispatch queue
  await dispatchQueue.add('dispatch', { bookingId }, { jobId: `dispatch_${bookingId}` });
  logger.info({ bookingId }, '✅ Payment confirmed & dispatch queued');

  res.json({ success: true, bookingId, status: 'PAID' });
});

// ── POST /api/bookings/:id/accept — Partner accepts ──────────────────────────
router.post('/:id/accept', authenticate, authorize('PARTNER'), async (req, res) => {
  const result = await acceptBooking(req.params.id, req.user!.partnerId!);
  if (!result.success) { res.status(409).json(result); return; }
  res.json(result);
});

// ── POST /api/bookings/:id/en-route — Partner is heading to client ────────────
router.post('/:id/en-route', authenticate, authorize('PARTNER'), async (req, res) => {
  const booking = await prisma.booking.findUnique({
    where: { id: req.params.id, partnerId: req.user!.partnerId },
  });
  if (!booking || booking.status !== 'PARTNER_ASSIGNED') {
    res.status(400).json({ error: 'Invalid state for en-route transition. Booking must be in PARTNER_ASSIGNED status.' });
    return;
  }

  await prisma.booking.update({
    where: { id: req.params.id },
    data: { status: 'EN_ROUTE' },
  });
  await recordStatusChange(req.params.id, 'PARTNER_ASSIGNED', 'EN_ROUTE', req.user!.partnerId!);
  emitToBooking(req.params.id, SOCKET_EVENTS.BOOKING_STATUS_UPDATE, { bookingId: req.params.id, status: 'EN_ROUTE' });
  emitToClient(booking.userId, SOCKET_EVENTS.BOOKING_STATUS_UPDATE, { bookingId: req.params.id, status: 'EN_ROUTE' });

  // Send push notification to client
  const clientUser = await prisma.user.findUnique({ where: { id: booking.userId }, select: { fcmToken: true } });
  if (clientUser?.fcmToken) {
    await sendBookingNotification(clientUser.fcmToken, {
      title: '🚗 Partner En Route',
      body: 'Your partner is heading to your location!',
      data: { type: 'BOOKING_UPDATE', bookingId: req.params.id, status: 'EN_ROUTE' },
    });
  }

  res.json({ success: true });
});

// ── POST /api/bookings/:id/decline ────────────────────────────────────────────
router.post('/:id/decline', authenticate, authorize('PARTNER'), async (req, res) => {
  const bookingId = req.params.id;
  const partnerId = req.user!.partnerId!;

  await prisma.workDispatch.updateMany({
    where: { bookingId, partnerId, status: 'PENDING' },
    data: { status: 'DECLINED', respondedAt: new Date() },
  });

  const booking = await prisma.booking.findUnique({ where: { id: bookingId } });
  if (booking) {
    const declinedBy = [...((booking.declinedBy as string[]) || []), partnerId];
    await prisma.booking.update({ where: { id: bookingId }, data: { declinedBy } });
  }

  res.json({ success: true });
});

// ── POST /api/bookings/:id/arrived ────────────────────────────────────────────
router.post('/:id/arrived', authenticate, authorize('PARTNER'), async (req, res) => {
  const booking = await prisma.booking.findUnique({
    where: { id: req.params.id, partnerId: req.user!.partnerId },
  });
  if (!booking || booking.status !== 'EN_ROUTE') {
    res.status(400).json({ error: 'Invalid booking state for arrival confirmation' }); return;
  }

  await prisma.booking.update({
    where: { id: req.params.id },
    data: { status: 'ARRIVED', arrivedAt: new Date() },
  });
  await recordStatusChange(req.params.id, 'EN_ROUTE', 'ARRIVED', req.user!.partnerId!);
  emitToBooking(req.params.id, SOCKET_EVENTS.PARTNER_ARRIVED, { bookingId: req.params.id });
  emitToClient(booking.userId, SOCKET_EVENTS.BOOKING_STATUS_UPDATE, { bookingId: req.params.id, status: 'ARRIVED' });

  res.json({ success: true });
});

// ── POST /api/bookings/:id/start-shoot ───────────────────────────────────────
router.post('/:id/start-shoot', authenticate, authorize('PARTNER'), async (req, res) => {
  const booking = await prisma.booking.findUnique({
    where: { id: req.params.id, partnerId: req.user!.partnerId },
  });
  if (!booking || booking.status !== 'ARRIVED') {
    res.status(400).json({ error: 'Partner must arrive before starting shoot' }); return;
  }

  await prisma.booking.update({
    where: { id: req.params.id },
    data: { status: 'SHOOTING', shootingStartedAt: new Date() },
  });
  await recordStatusChange(req.params.id, 'ARRIVED', 'SHOOTING', req.user!.partnerId!);
  emitToBooking(req.params.id, SOCKET_EVENTS.SHOOTING_STARTED, { bookingId: req.params.id });
  emitToClient(booking.userId, SOCKET_EVENTS.BOOKING_STATUS_UPDATE, { bookingId: req.params.id, status: 'SHOOTING' });

  res.json({ success: true });
});

// ── POST /api/bookings/:id/complete-shoot ────────────────────────────────────
router.post('/:id/complete-shoot', authenticate, authorize('PARTNER'), async (req, res) => {
  const booking = await prisma.booking.findUnique({
    where: { id: req.params.id, partnerId: req.user!.partnerId },
  });
  if (!booking || booking.status !== 'SHOOTING') {
    res.status(400).json({ error: 'Shooting must be in progress' }); return;
  }

  await prisma.booking.update({
    where: { id: req.params.id },
    data: { status: 'UPLOADING', shootingEndedAt: new Date() },
  });
  await recordStatusChange(req.params.id, 'SHOOTING', 'UPLOADING', req.user!.partnerId!);
  emitToBooking(req.params.id, SOCKET_EVENTS.SHOOTING_COMPLETED, { bookingId: req.params.id });

  res.json({ success: true });
});

// ── POST /api/bookings/:id/cancel — Cancellation with policy ─────────────────
router.post('/:id/cancel', authenticate, async (req, res) => {
  const booking = await prisma.booking.findUnique({
    where: { id: req.params.id },
    include: { partner: true },
  });
  if (!booking) { res.status(404).json({ error: 'Booking not found' }); return; }

  // Authorization check
  const isClient = req.user!.role === 'CLIENT' && booking.userId === req.user!.id;
  const isPartner = req.user!.role === 'PARTNER' && booking.partnerId === req.user!.partnerId;
  const isAdmin = ['ADMIN', 'SUPER_ADMIN'].includes(req.user!.role);
  if (!isClient && !isPartner && !isAdmin) {
    res.status(403).json({ error: 'Not authorized to cancel this booking' }); return;
  }

  // Cancellation policy (backend-enforced)
  const CANCELLABLE_STATUSES = ['PENDING_PAYMENT', 'PAID', 'DISPATCHING', 'PARTNER_OFFERED', 'PARTNER_ASSIGNED', 'EN_ROUTE'];
  const CANCELLABLE_WITH_FEE = ['ARRIVED'];
  const NOT_CANCELLABLE = ['SHOOTING', 'UPLOADING', 'SYNCED', 'EDITING', 'QUALITY_CHECK', 'DELIVERED', 'PAYOUT_COMPLETED'];

  let canCancel = false;
  let cancellationFee = 0;
  let reason = '';

  if (CANCELLABLE_STATUSES.includes(booking.status)) {
    canCancel = true;
  } else if (CANCELLABLE_WITH_FEE.includes(booking.status)) {
    canCancel = true;
    cancellationFee = isClient ? 20000 : 0; // ₹200 fee if partner already arrived
    reason = 'Cancellation fee applies as partner has arrived';
  } else if (NOT_CANCELLABLE.includes(booking.status)) {
    res.status(400).json({
      canCancel: false,
      error: 'Cancellation not available at this stage',
      status: booking.status,
    });
    return;
  }

  if (!canCancel) { res.status(400).json({ error: 'Cannot cancel booking', status: booking.status }); return; }

  await prisma.booking.update({
    where: { id: req.params.id },
    data: {
      status: 'CANCELLED',
      cancelledAt: new Date(),
      cancelledBy: req.user!.role,
      cancellationReason: req.body.reason || reason,
      cancellationFee,
    },
  });

  // Release partner if assigned
  if (booking.partnerId) {
    await prisma.partner.update({
      where: { id: booking.partnerId },
      data: { isAvailable: true },
    });
    await setPartnerAvailable(booking.partnerId);
    emitToPartner(booking.partnerId, SOCKET_EVENTS.BOOKING_STATUS_UPDATE, { bookingId: booking.id, status: 'CANCELLED' });
  }

  emitToBooking(booking.id, SOCKET_EVENTS.BOOKING_STATUS_UPDATE, { bookingId: booking.id, status: 'CANCELLED' });
  emitToClient(booking.userId, SOCKET_EVENTS.BOOKING_STATUS_UPDATE, { bookingId: booking.id, status: 'CANCELLED', cancellationFee });

  res.json({ success: true, canCancel: true, cancellationFee });
});

// ── POST /api/bookings/:id/complete — Complete shoot + mark ready for editor ──
router.post('/:id/complete', authenticate, authorize('PARTNER'), async (req, res) => {
  const partnerId = req.user!.partnerId!;
  const booking = await prisma.booking.findUnique({
    where: { id: req.params.id, partnerId },
  });
  if (!booking) {
    res.status(404).json({ error: 'Booking not found' });
    return;
  }

  if (['SYNCED', 'EDITOR_AVAILABLE', 'EDITOR_ASSIGNED', 'EDITING', 'DELIVERED', 'PAYOUT_COMPLETED'].includes(booking.status)) {
    await prisma.partner.update({
      where: { id: partnerId },
      data: { isAvailable: true },
    });
    await setPartnerAvailable(partnerId);
    res.json({ success: true, status: booking.status });
    return;
  }

  if (!['ARRIVED', 'SHOOTING', 'UPLOADING'].includes(booking.status)) {
    res.status(400).json({ error: 'Booking must be active before completion' });
    return;
  }

  const now = new Date();
  await prisma.$transaction([
    prisma.booking.update({
      where: { id: booking.id },
      data: {
        status: 'EDITOR_AVAILABLE',
        shootingEndedAt: booking.shootingEndedAt ?? now,
        uploadCompletedAt: now,
        syncPercentage: 100,
      },
    }),
    prisma.partner.update({
      where: { id: partnerId },
      data: { isAvailable: true, completedProjects: { increment: 1 } },
    }),
  ]);

  await setPartnerAvailable(partnerId);
  await recordStatusChange(booking.id, booking.status, 'EDITOR_AVAILABLE', partnerId);

  emitToBooking(booking.id, SOCKET_EVENTS.SHOOTING_COMPLETED, { bookingId: booking.id, status: 'EDITOR_AVAILABLE' });
  emitToClient(booking.userId, SOCKET_EVENTS.BOOKING_STATUS_UPDATE, { bookingId: booking.id, status: 'EDITOR_AVAILABLE' });
  emitToAdmin(SOCKET_EVENTS.EDITOR_JOB_AVAILABLE, { bookingId: booking.id });

  res.json({ success: true, status: 'EDITOR_AVAILABLE' });
});

// ── PATCH /api/bookings/:id — Editor/Admin status progression ───────────────────
router.patch('/:id', authenticate, authorize('EDITOR', 'ADMIN', 'SUPER_ADMIN'), async (req, res) => {
  const schema = z.object({
    status: z.enum(['EDITOR_AVAILABLE', 'EDITOR_ASSIGNED', 'EDITING', 'QUALITY_CHECK', 'DELIVERED']),
    masterReelUrl: z.string().optional(),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: 'Invalid booking update payload' });
    return;
  }

  const existing = await prisma.booking.findUnique({ where: { id: req.params.id } });
  if (!existing) {
    res.status(404).json({ error: 'Booking not found' });
    return;
  }

  const updated = await prisma.booking.update({
    where: { id: existing.id },
    data: {
      status: parsed.data.status,
      ...(req.user!.editorId && !existing.editorId ? { editorId: req.user!.editorId, editorAssignedAt: new Date() } : {}),
      ...(parsed.data.status === 'EDITING' ? { editingStartedAt: new Date() } : {}),
      ...(parsed.data.masterReelUrl ? { masterReelUrl: parsed.data.masterReelUrl } : {}),
    },
    include: {
      package: true,
      user: { select: { id: true, name: true, email: true, phone: true, avatar: true } },
    },
  });

  await recordStatusChange(existing.id, existing.status, parsed.data.status, req.user!.id);
  emitToBooking(existing.id, SOCKET_EVENTS.BOOKING_STATUS_UPDATE, { bookingId: existing.id, status: parsed.data.status });
  emitToClient(existing.userId, SOCKET_EVENTS.BOOKING_STATUS_UPDATE, { bookingId: existing.id, status: parsed.data.status });

  res.json({ success: true, booking: updated });
});

// ── POST /api/bookings/:id/rating — Client or Partner submits real shoot rating ─
router.post('/:id/rating', authenticate, async (req, res) => {
  const schema = z.object({
    rating: z.number().min(1).max(5),
    feedback: z.string().max(1000).optional(),
    tags: z.array(z.string()).max(10).optional(),
  });
  const parsed = schema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: parsed.error.issues[0].message });
    return;
  }

  const booking = await prisma.booking.findUnique({
    where: { id: req.params.id },
    include: { partner: { select: { id: true, rating: true, completedProjects: true } } },
  });
  if (!booking) {
    res.status(404).json({ error: 'Booking not found' });
    return;
  }

  const isClient = req.user!.role === 'CLIENT' && booking.userId === req.user!.id;
  const isPartner = req.user!.role === 'PARTNER' && booking.partnerId === req.user!.partnerId;
  if (!isClient && !isPartner) {
    res.status(403).json({ error: 'Not authorized to rate this booking' });
    return;
  }

  if (isClient && booking.partnerId && booking.partner) {
    const prevCount = Math.max(0, (booking.partner.completedProjects || 1) - 1);
    const prevRating = booking.partner.rating > 0 ? booking.partner.rating : parsed.data.rating;
    const nextRating = Number(
      ((prevRating * prevCount + parsed.data.rating) / (prevCount + 1)).toFixed(2)
    );
    await prisma.partner.update({
      where: { id: booking.partnerId },
      data: { rating: nextRating },
    });
  }

  await prisma.bookingStatusHistory.create({
    data: {
      bookingId: booking.id,
      fromStatus: booking.status,
      toStatus: booking.status,
      changedBy: req.user!.id,
      reason: isClient ? 'CLIENT_RATING' : 'PARTNER_FEEDBACK',
      metadata: {
        rating: parsed.data.rating,
        feedback: parsed.data.feedback || null,
        tags: parsed.data.tags || [],
      },
    },
  });

  res.json({ success: true, rating: parsed.data.rating });
});

export default router;
