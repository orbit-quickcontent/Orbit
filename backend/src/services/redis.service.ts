import Redis from 'ioredis';
import { logger } from '../lib/logger';

const rawRedisUrl = (process.env.VALKEY_URL || process.env.REDIS_URL || '').trim();
const engineName = process.env.VALKEY_URL ? 'Valkey' : 'Redis/Valkey';

function parseValidRedisUrl(urlStr: string): URL | null {
  if (!urlStr || /\s/.test(urlStr) || /\*{4,}/.test(urlStr)) return null;
  try {
    const parsed = new URL(urlStr);
    if (parsed.protocol !== 'redis:' && parsed.protocol !== 'rediss:') return null;
    if (
      process.env.VERCEL === '1' &&
      (parsed.hostname === 'localhost' || parsed.hostname === '127.0.0.1')
    ) {
      return null;
    }
    return parsed;
  } catch {
    return null;
  }
}

const parsedRedisUrl = parseValidRedisUrl(rawRedisUrl);
const redisUrl = parsedRedisUrl ? rawRedisUrl : '';
const isRedisConfigured = Boolean(parsedRedisUrl);

export let redis: Redis | null = null;

// Only initialize Redis/Valkey if explicitly configured with a valid URL
if (isRedisConfigured) {
  try {
    const isTls = redisUrl!.startsWith('rediss://');
    const client = new Redis(redisUrl!, {
      maxRetriesPerRequest: 2,
      enableOfflineQueue: false,
      retryStrategy: (times: number) => (times > 3 ? null : Math.min(times * 200, 1000)),
      lazyConnect: true,
      tls: isTls ? { rejectUnauthorized: false } : undefined,
    });

    client.on('connect', () => logger.info(`✅ ${engineName} connected`));
    client.on('error', (err) => logger.warn({ err: err?.message }, `⚠️ ${engineName} error`));
    client.on('end', () => {
      if (redis === client) {
        redis = null;
      }
    });

    redis = client;

    // Try to connect; detach cleanly on failure so requests never hang or spam reconnects
    client.connect().catch((err) => {
      logger.warn({ err: err?.message }, `⚠️ ${engineName} connection failed, operating in serverless mode`);
      if (redis === client) {
        redis = null;
      }
      client.disconnect(false);
    });
  } catch (err: any) {
    logger.warn({ err: err.message }, `⚠️ Failed to initialize ${engineName} client`);
    redis = null;
  }
} else {
  logger.info('ℹ️ Valkey/Redis not configured (neither VALKEY_URL nor REDIS_URL set), using in-memory storage');
}

export function isRedisAvailable(): boolean {
  return redis !== null && redis.status === 'ready';
}

export function getRedisClient(): Redis | null {
  return redis;
}



// ── Key patterns ──────────────────────────────────────────────────────────────
export const REDIS_KEYS = {
  // Partner geo location set
  PARTNERS_GEO: 'orbit:partners:geo',

  // Individual partner location data
  partnerLocation: (partnerId: string) => `orbit:partner:${partnerId}:location`,

  // Partner online status
  partnerStatus: (partnerId: string) => `orbit:partner:${partnerId}:status`,

  // Booking dispatch lock (atomic acceptance)
  bookingDispatchLock: (bookingId: string) => `orbit:booking:${bookingId}:dispatch:lock`,

  // Active dispatch state
  bookingDispatch: (bookingId: string) => `orbit:booking:${bookingId}:dispatch`,

  // Partner busy state
  partnerBusy: (partnerId: string) => `orbit:partner:${partnerId}:busy`,

  // Wallet cache
  walletCache: (partnerId: string) => `orbit:wallet:${partnerId}`,

  // OTP rate limit
  otpRateLimit: (email: string) => `orbit:otp:ratelimit:${email}`,
  otpResendCooldown: (email: string) => `orbit:otp:cooldown:${email}`,
} as const;

export const LOCATION_TTL = parseInt(process.env.PARTNER_LOCATION_TTL_SECONDS || '60', 10);

// ── Partner Location ──────────────────────────────────────────────────────────

export async function updatePartnerLocation(
  partnerId: string,
  lat: number,
  lng: number,
  metadata?: Record<string, string>
) {
  if (!redis) return;

  const pipeline = redis.pipeline();

  // Update GEO index
  pipeline.geoadd(REDIS_KEYS.PARTNERS_GEO, lng, lat, partnerId);

  // Store full location metadata with TTL
  const locationData = {
    lat: lat.toString(),
    lng: lng.toString(),
    updatedAt: Date.now().toString(),
    ...metadata,
  };
  pipeline.hset(REDIS_KEYS.partnerLocation(partnerId), locationData);
  pipeline.expire(REDIS_KEYS.partnerLocation(partnerId), LOCATION_TTL);

  await pipeline.exec();
}

export async function removePartnerFromGeo(partnerId: string) {
  if (!redis) return;

  await redis.pipeline()
    .zrem(REDIS_KEYS.PARTNERS_GEO, partnerId)
    .del(REDIS_KEYS.partnerLocation(partnerId))
    .del(REDIS_KEYS.partnerStatus(partnerId))
    .exec();
}

export async function findNearbyPartners(
  lat: number,
  lng: number,
  radiusKm: number
): Promise<{ id: string; distanceKm: number }[]> {
  if (!redis) return [];

  // GEORADIUS returns [member, distance] pairs
  const results = await redis.georadius(
    REDIS_KEYS.PARTNERS_GEO,
    lng,
    lat,
    radiusKm,
    'km',
    'WITHCOORD',
    'WITHDIST',
    'ASC',
    'COUNT',
    50
  ) as any[];

  return results.map((r: any) => ({
    id: r[0] as string,
    distanceKm: parseFloat(r[1] as string),
  }));
}

export async function getPartnerLocation(partnerId: string) {
  if (!redis) return {};

  return redis.hgetall(REDIS_KEYS.partnerLocation(partnerId));
}

export async function setPartnerOnline(partnerId: string, lat: number, lng: number) {
  if (!redis) return;

  await Promise.all([
    updatePartnerLocation(partnerId, lat, lng),
    redis.setex(REDIS_KEYS.partnerStatus(partnerId), LOCATION_TTL * 5, 'online'),
  ]);
}

export async function setPartnerOffline(partnerId: string) {
  await removePartnerFromGeo(partnerId);
}

export async function setPartnerBusy(partnerId: string, bookingId: string) {
  if (!redis) return;

  await redis.setex(REDIS_KEYS.partnerBusy(partnerId), 7200, bookingId); // 2hr max
}

export async function setPartnerAvailable(partnerId: string) {
  if (!redis) return;

  await redis.del(REDIS_KEYS.partnerBusy(partnerId));
}

export async function isPartnerBusy(partnerId: string): Promise<boolean> {
  if (!redis) return false;

  const v = await redis.get(REDIS_KEYS.partnerBusy(partnerId));
  return v !== null;
}

export default redis;
