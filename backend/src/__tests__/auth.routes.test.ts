import http from 'http';
import express from 'express';
import bcrypt from 'bcryptjs';

const mockUsers = new Map<string, any>();

const mockPrisma = {
  user: {
    findUnique: jest.fn(async ({ where }: any) => {
      if (where?.email) return mockUsers.get(where.email) || null;
      if (where?.id) {
        for (const u of mockUsers.values()) {
          if (u.id === where.id) return u;
        }
      }
      return null;
    }),
    create: jest.fn(async ({ data }: any) => {
      const created = {
        id: `usr_${mockUsers.size + 1}`,
        email: data.email,
        name: data.name ?? null,
        passwordHash: data.passwordHash ?? null,
        role: data.role ?? 'CLIENT',
        isActive: data.isActive ?? true,
        partner: data.partner?.create
          ? { id: `prt_${mockUsers.size + 1}`, ...data.partner.create }
          : null,
        editor: data.editor?.create
          ? { id: `edt_${mockUsers.size + 1}`, ...data.editor.create }
          : null,
      };
      mockUsers.set(created.email, created);
      return created;
    }),
    update: jest.fn(async ({ where, data }: any) => {
      let existing: any = null;
      for (const u of mockUsers.values()) {
        if (u.id === where.id) {
          existing = u;
          break;
        }
      }
      if (!existing) throw new Error('User not found');
      const updated = { ...existing, ...data };
      mockUsers.set(updated.email, updated);
      return updated;
    }),
  },
  partner: {
    create: jest.fn(async ({ data }: any) => ({ id: 'prt_created', ...data })),
  },
  editor: {
    create: jest.fn(async ({ data }: any) => ({ id: 'edt_created', ...data })),
  },
  partnerWallet: {
    upsert: jest.fn(async () => ({})),
  },
};

jest.mock('../lib/prisma', () => ({
  __esModule: true,
  default: mockPrisma,
}));

jest.mock('../lib/logger', () => ({
  logger: {
    info: jest.fn(),
    warn: jest.fn(),
    error: jest.fn(),
  },
}));

jest.mock('../services/otp.service', () => ({
  sendOTP: jest.fn(),
  verifyOTP: jest.fn(),
}));

jest.mock('../services/auth.service', () => ({
  AuthService: {
    generateTotpSecret: jest.fn(),
    verifyTotpToken: jest.fn(),
    enable2FA: jest.fn(),
  },
}));

import authRouter from '../api/auth/auth.routes';
import { sendOTP, verifyOTP } from '../services/otp.service';

describe('Auth routes security hardening', () => {
  let server: http.Server;
  let baseUrl = '';

  beforeAll(async () => {
    process.env.JWT_SECRET = 'test_jwt_secret_value';
    process.env.JWT_REFRESH_SECRET = 'test_jwt_refresh_secret_value';

    const app = express();
    app.use(express.json());
    app.use('/api/auth', authRouter);

    await new Promise<void>((resolve) => {
      server = app.listen(0, '127.0.0.1', () => {
        const addr = server.address() as { port: number };
        baseUrl = `http://127.0.0.1:${addr.port}/api/auth`;
        resolve();
      });
    });
  });

  afterAll(async () => {
    await new Promise<void>((resolve, reject) => {
      server.close((err) => (err ? reject(err) : resolve()));
    });
  });

  beforeEach(async () => {
    mockUsers.clear();
    jest.clearAllMocks();

    const adminHash = await bcrypt.hash('CorrectAdminPass!99', 4);
    mockUsers.set('admin@orbit-platform.com', {
      id: 'usr_admin',
      email: 'admin@orbit-platform.com',
      name: 'ORBIT Admin',
      passwordHash: adminHash,
      role: 'ADMIN',
      isActive: true,
      partner: null,
      editor: null,
    });

    const editorHash = await bcrypt.hash('CorrectEditorPass!99', 4);
    mockUsers.set('editor@orbit-platform.com', {
      id: 'usr_editor',
      email: 'editor@orbit-platform.com',
      name: 'Orbit Studio Editor',
      passwordHash: editorHash,
      role: 'EDITOR',
      isActive: true,
      partner: null,
      editor: { id: 'edt_1', displayName: 'Orbit Studio Editor', isActive: true },
    });

    mockUsers.set('oauthonly@example.com', {
      id: 'usr_oauth',
      email: 'oauthonly@example.com',
      name: 'OAuth Client',
      passwordHash: null,
      role: 'CLIENT',
      isActive: true,
      partner: null,
      editor: null,
    });
  });

  async function post(path: string, body: Record<string, unknown>) {
    const res = await fetch(`${baseUrl}${path}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(body),
    });
    const data = (await res.json()) as Record<string, any>;
    return { status: res.status, data };
  }

  it('rejects duplicate registration with 409 and never overwrites passwordHash', async () => {
    const beforeHash = mockUsers.get('admin@orbit-platform.com').passwordHash;
    const res = await post('/register', {
      email: 'admin@orbit-platform.com',
      password: 'attacker-password',
    });

    expect(res.status).toBe(409);
    expect(res.data.accessToken).toBeUndefined();
    expect(mockPrisma.user.update).not.toHaveBeenCalled();
    expect(mockUsers.get('admin@orbit-platform.com').passwordHash).toBe(beforeHash);
  });

  it('rejects EDITOR self-registration via /register', async () => {
    const res = await post('/register', {
      email: 'neweditor@example.com',
      password: 'StrongPassword123',
      role: 'EDITOR',
    });
    expect(res.status).toBe(400);
    expect(mockUsers.has('neweditor@example.com')).toBe(false);
  });

  it('returns 401 on wrong password and never overwrites passwordHash', async () => {
    const beforeHash = mockUsers.get('admin@orbit-platform.com').passwordHash;
    const res = await post('/login', {
      email: 'admin@orbit-platform.com',
      password: 'WrongPassword123',
    });

    expect(res.status).toBe(401);
    expect(res.data.accessToken).toBeUndefined();
    expect(mockPrisma.user.update).not.toHaveBeenCalled();
    expect(mockUsers.get('admin@orbit-platform.com').passwordHash).toBe(beforeHash);
  });

  it('returns 401 when passwordHash is null on an existing account', async () => {
    const res = await post('/login', {
      email: 'oauthonly@example.com',
      password: 'any-random-password',
    });

    expect(res.status).toBe(401);
    expect(res.data.accessToken).toBeUndefined();
  });

  it('rejects non-existent EDITOR accounts on /login instead of auto-creating', async () => {
    const res = await post('/login', {
      email: 'stranger@example.com',
      password: 'any-password',
      role: 'EDITOR',
    });

    expect(res.status).toBe(401);
    expect(mockUsers.has('stranger@example.com')).toBe(false);
  });

  it('rejects CLIENT attempting to log in as EDITOR with 403', async () => {
    const clientHash = await bcrypt.hash('ClientPass123!', 4);
    mockUsers.set('client@example.com', {
      id: 'usr_client',
      email: 'client@example.com',
      name: 'Client User',
      passwordHash: clientHash,
      role: 'CLIENT',
      isActive: true,
      partner: null,
      editor: null,
    });

    const res = await post('/login', {
      email: 'client@example.com',
      password: 'ClientPass123!',
      role: 'EDITOR',
    });

    expect(res.status).toBe(403);
    expect(mockPrisma.editor.create).not.toHaveBeenCalled();
  });

  it('allows ADMIN and EDITOR login with the matching password', async () => {
    const adminRes = await post('/login', {
      email: 'admin@orbit-platform.com',
      password: 'CorrectAdminPass!99',
    });
    expect(adminRes.status).toBe(200);
    expect(adminRes.data.user.role).toBe('ADMIN');
    expect(adminRes.data.accessToken).toBeTruthy();

    const editorRes = await post('/login', {
      email: 'editor@orbit-platform.com',
      password: 'CorrectEditorPass!99',
      role: 'EDITOR',
    });
    expect(editorRes.status).toBe(200);
    expect(editorRes.data.user.role).toBe('EDITOR');
    expect(editorRes.data.accessToken).toBeTruthy();
  });

  it('blocks /oauth impersonation of privileged ADMIN and EDITOR accounts', async () => {
    const adminOAuth = await post('/oauth', {
      provider: 'google',
      email: 'admin@orbit-platform.com',
      role: 'CLIENT',
    });
    expect(adminOAuth.status).toBe(403);

    const editorOAuth = await post('/oauth', {
      provider: 'google',
      email: 'editor@orbit-platform.com',
      role: 'CLIENT',
    });
    expect(editorOAuth.status).toBe(403);
  });

  it('provisions PARTNER profile and role when verifying OTP for partner app', async () => {
    (verifyOTP as jest.Mock).mockResolvedValueOnce({
      success: true,
      message: 'OTP verified',
      userId: 'usr_oauth',
    });

    const res = await post('/verify-otp', {
      email: 'OAuthOnly@Example.com',
      otp: '123456',
      role: 'PARTNER',
      name: 'Partner OTP Creator',
    });

    expect(res.status).toBe(200);
    expect(res.data.user.role).toBe('PARTNER');
    expect(res.data.partner).toBeTruthy();
    expect(mockPrisma.partner.create).toHaveBeenCalledTimes(1);
    expect(mockPrisma.partnerWallet.upsert).toHaveBeenCalledTimes(1);
  });

  it('passes normalized email and role to sendOTP', async () => {
    (sendOTP as jest.Mock).mockResolvedValueOnce({
      success: true,
      message: 'Verification code ready.',
    });

    const res = await post('/send-otp', {
      email: 'Creator.User@Example.COM',
      role: 'PARTNER',
      name: 'Creator User',
    });

    expect(res.status).toBe(200);
    expect(sendOTP).toHaveBeenCalledWith(
      'creator.user@example.com',
      expect.anything(),
      { role: 'PARTNER', name: 'Creator User' }
    );
  });
});
