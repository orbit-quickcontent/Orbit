import rateLimit, {
  IncrementResponse,
  MemoryStore,
  Options,
  Store,
} from 'express-rate-limit';
import RedisStore from 'rate-limit-redis';
import { getRedisClient, isRedisAvailable } from '../services/redis.service';
import { logger } from '../lib/logger';

/**
 * Rate-limit store that prefers Redis when connected and falls back cleanly
 * to express-rate-limit's in-memory store when Redis is unavailable.
 */
class ResilientRateLimitStore implements Store {
  private memory = new MemoryStore();
  private redisStore: RedisStore | null = null;
  private options?: Options;
  readonly prefix: string;

  constructor(prefix: string) {
    this.prefix = prefix;
  }

  init(options: Options): void {
    this.options = options;
    this.memory.init(options);
  }

  private getActiveRedisStore(): RedisStore | null {
    const client = getRedisClient();
    if (!client || !isRedisAvailable()) {
      this.redisStore = null;
      return null;
    }

    if (!this.redisStore) {
      this.redisStore = new RedisStore({
        prefix: this.prefix,
        sendCommand: (...args: string[]) =>
          client.call(args[0], ...args.slice(1)) as any,
      });
      if (this.options) {
        this.redisStore.init(this.options);
      }
      logger.info({ prefix: this.prefix }, 'Using Redis store for rate limiting');
    }

    return this.redisStore;
  }

  async increment(key: string): Promise<IncrementResponse> {
    const store = this.getActiveRedisStore();
    if (store) {
      try {
        return await store.increment(key);
      } catch (err: any) {
        logger.debug({ err: err?.message }, 'Redis rate limit failed, falling back to memory store');
      }
    }
    return this.memory.increment(key);
  }

  async decrement(key: string): Promise<void> {
    const store = this.getActiveRedisStore();
    if (store) {
      try {
        await store.decrement(key);
        return;
      } catch { }
    }
    this.memory.decrement(key);
  }

  async resetKey(key: string): Promise<void> {
    const store = this.getActiveRedisStore();
    if (store) {
      try {
        await store.resetKey(key);
        return;
      } catch { }
    }
    this.memory.resetKey(key);
  }

  async resetAll(): Promise<void> {
    this.memory.resetAll();
  }
}

// Generic API Rate Limiter
export const apiRateLimiter = rateLimit({
  validate: false,
  windowMs: 15 * 60 * 1000, // 15 minutes
  max: 1000,
  standardHeaders: true,
  legacyHeaders: false,
  skip: (req) =>
    req.path === '/' ||
    req.path === '/health' ||
    req.path === '/api/health' ||
    req.path.startsWith('/api/events/poll'),
  store: new ResilientRateLimitStore('rl:api:'),
  message: {
    error: 'Too many requests from this IP, please try again after 15 minutes',
  },
});

// Stricter Rate Limiter for Authentication endpoints (allows retries without locking real users for 1hr)
export const authRateLimiter = rateLimit({
  validate: false,
  windowMs: 15 * 60 * 1000, // 15 minutes
  max: 120,
  standardHeaders: true,
  legacyHeaders: false,
  skip: (req) => req.path === '/me' || req.path === '/refresh',
  store: new ResilientRateLimitStore('rl:auth:'),
  message: {
    error: 'Too many authentication attempts from this IP, please try again in a few minutes',
  },
});
