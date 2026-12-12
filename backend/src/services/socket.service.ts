import { randomUUID } from 'crypto';
import { logger } from '../lib/logger';
import { firestore } from './firebase-admin';
import { redis, REDIS_KEYS } from './redis.service';

export interface RealtimeEvent {
  id: string;
  channel: string;
  event: string;
  payload: any;
  createdAt: string;
}

const MAX_CHANNEL_EVENTS = 200;
const CHANNEL_TTL_SECONDS = 3600;
const memoryChannelEvents = new Map<string, RealtimeEvent[]>();
const isFirebaseConfigured = Boolean(
  process.env.FIREBASE_PROJECT_ID &&
    process.env.FIREBASE_CLIENT_EMAIL &&
    process.env.FIREBASE_PRIVATE_KEY
);

export function initSocketService() {
  logger.info('✅ Realtime event bus initialized (Redis/Memory polling + optional Firestore)');
  return true;
}

// ── Emit & Persist Helpers ───────────────────────────────────────────────────

async function recordEvent(channelName: string, event: string, payload: any) {
  const evt: RealtimeEvent = {
    id: `evt_${randomUUID()}`,
    channel: channelName,
    event,
    payload,
    createdAt: new Date().toISOString(),
  };

  // Always retain a fast local ring buffer for instant polling
  const list = memoryChannelEvents.get(channelName) || [];
  list.push(evt);
  if (list.length > MAX_CHANNEL_EVENTS) {
    list.splice(0, list.length - MAX_CHANNEL_EVENTS);
  }
  memoryChannelEvents.set(channelName, list);

  if (redis) {
    try {
      const key = `${REDIS_KEYS.bookingDispatch(channelName)}:events`;
      await redis
        .pipeline()
        .rpush(key, JSON.stringify(evt))
        .ltrim(key, -MAX_CHANNEL_EVENTS, -1)
        .expire(key, CHANNEL_TTL_SECONDS)
        .exec();
    } catch (err: any) {
      logger.debug({ channelName, err: err?.message }, 'Redis event cache skipped');
    }
  }

  if (isFirebaseConfigured) {
    try {
      await firestore.collection('realtime_events').add({
        channel: evt.channel,
        event: evt.event,
        payload: evt.payload,
        createdAt: evt.createdAt,
      });
    } catch (err: any) {
      logger.warn({ channelName, event, err: err?.message }, 'Failed to mirror event to Firestore');
    }
  }
}

export async function pollChannelEvents(
  channelName: string,
  since?: string
): Promise<{ serverTime: string; events: RealtimeEvent[] }> {
  const serverTime = new Date().toISOString();
  let sourceEvents: RealtimeEvent[] = [];

  if (redis) {
    try {
      const key = `${REDIS_KEYS.bookingDispatch(channelName)}:events`;
      const raw = await redis.lrange(key, 0, -1);
      if (raw && raw.length > 0) {
        sourceEvents = raw.map((item) => JSON.parse(item) as RealtimeEvent);
      }
    } catch (err: any) {
      logger.debug({ channelName, err: err?.message }, 'Falling back to memory channel buffer');
    }
  }

  if (sourceEvents.length === 0) {
    sourceEvents = memoryChannelEvents.get(channelName) || [];
  }

  const sinceMs = since ? Date.parse(since) : NaN;
  const filtered = Number.isNaN(sinceMs)
    ? sourceEvents
    : sourceEvents.filter((e) => Date.parse(e.createdAt) > sinceMs);

  return { serverTime, events: filtered };
}

export function emitToBooking(bookingId: string, event: string, data: any) {
  void recordEvent(`booking:${bookingId}`, event, data);
}

export function emitToPartner(partnerId: string, event: string, data: any) {
  void recordEvent(`partner:${partnerId}`, event, data);
}

export function emitToClient(clientId: string, event: string, data: any) {
  void recordEvent(`client:${clientId}`, event, data);
}

export function emitToEditor(editorId: string, event: string, data: any) {
  void recordEvent(`editor:${editorId}`, event, data);
}

export function emitToAdmin(event: string, data: any) {
  void recordEvent('admin:ops', event, data);
}

// ── Typed Event Names ─────────────────────────────────────────────────────────
export const SOCKET_EVENTS = {
  DISPATCH_NEW: 'dispatch:new',
  DISPATCH_EXPIRED: 'dispatch:expired',
  DISPATCH_ACCEPTED: 'dispatch:accepted',
  BOOKING_STATUS_UPDATE: 'booking:status-update',
  PARTNER_LOCATION: 'partner:location',
  PARTNER_ARRIVED: 'partner:arrived',
  SHOOTING_STARTED: 'shooting:started',
  SHOOTING_COMPLETED: 'shooting:completed',
  UPLOAD_PROGRESS: 'upload:progress',
  UPLOAD_COMPLETED: 'upload:completed',
  EDITOR_JOB_AVAILABLE: 'editor:job-available',
  EDITOR_JOB_CLAIMED: 'editor:job-claimed',
  EDITING_STARTED: 'editing:started',
  EDITING_COMPLETED: 'editing:completed',
  BOOKING_DELIVERED: 'booking:delivered',
  WALLET_CREDITED: 'wallet:credited',
  PAYOUT_REQUESTED: 'payout:requested',
  PAYOUT_COMPLETED: 'payout:completed',
  PAYOUT_FAILED: 'payout:failed',
} as const;
