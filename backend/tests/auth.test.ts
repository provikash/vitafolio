import { SignJWT } from 'jose';
import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { sql } from 'drizzle-orm';
import { buildApp } from '../src/app.js';
import { loadEnv } from '../src/config/env.js';
import { createDatabase } from '../src/db/index.js';
import type {
  GoogleVerifier,
  VerifiedGoogleProfile,
} from '../src/services/google.service.js';
import type { MailerService } from '../src/services/mailer.service.js';
import { TokenService } from '../src/services/token.service.js';

class FakeMailer implements MailerService {
  public verificationOtps = new Map<string, string>();
  public resetOtps = new Map<string, string>();

  async sendVerificationOtp(
    email: string,
    _fullName: string,
    otp: string,
  ): Promise<void> {
    this.verificationOtps.set(email, otp);
  }

  async sendPasswordResetOtp(
    email: string,
    _fullName: string,
    otp: string,
  ): Promise<void> {
    this.resetOtps.set(email, otp);
  }
}

class FakeGoogleVerifier implements GoogleVerifier {
  public tokens = new Map<string, VerifiedGoogleProfile>();

  async verifyIdToken(idToken: string): Promise<VerifiedGoogleProfile> {
    const profile = this.tokens.get(idToken);
    if (!profile) {
      throw new Error('Invalid Google token');
    }
    return profile;
  }
}

describe('Auth API integration', () => {
  const env = loadEnv({
    ...process.env,
    NODE_ENV: 'test',
    DATABASE_URL:
      process.env.DATABASE_URL ??
      'postgresql://vitafolio:vitafolio_dev@localhost:5432/vitafolio',
    JWT_ACCESS_SECRET:
      process.env.JWT_ACCESS_SECRET ??
      'vitafolio-test-secret-minimum-32-bytes-long-value',
  });

  const { pool, db } = createDatabase(env.DATABASE_URL);
  const fakeMailer = new FakeMailer();
  const fakeGoogle = new FakeGoogleVerifier();
  let app: Awaited<ReturnType<typeof buildApp>>;

  beforeAll(async () => {
    app = await buildApp({
      env,
      db,
      mailer: fakeMailer,
      googleVerifier: fakeGoogle,
      logger: false,
    });
    await app.ready();
  });

  beforeEach(async () => {
    fakeMailer.verificationOtps.clear();
    fakeMailer.resetOtps.clear();
    fakeGoogle.tokens.clear();
    await db.execute(
      sql`TRUNCATE TABLE email_tokens, refresh_tokens, oauth_accounts, users CASCADE`,
    );
  });

  afterAll(async () => {
    await app.close();
    await pool.end();
  });

  it('reports healthy database connection', async () => {
    const res = await app.inject({ method: 'GET', url: '/health' });
    expect(res.statusCode).toBe(200);
    expect(res.json()).toEqual({ status: 'ok', database: 'connected' });
  });

  it('registers, blocks unverified login, verifies email, logs in, and accesses /me', async () => {
    const registerRes = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/register',
      payload: {
        fullName: 'Vikash Sharma',
        email: 'Vikash@Example.com',
        password: 'Password123',
      },
    });
    expect(registerRes.statusCode).toBe(201);
    expect(registerRes.json().requiresVerification).toBe(true);

    const otp = fakeMailer.verificationOtps.get('vikash@example.com');
    expect(otp).toMatch(/^\d{6}$/);

    // Login before verification must fail with 403
    const unverifiedLogin = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/login',
      payload: {
        email: 'vikash@example.com',
        password: 'Password123',
      },
    });
    expect(unverifiedLogin.statusCode).toBe(403);
    expect(unverifiedLogin.json().error.code).toBe('EMAIL_NOT_VERIFIED');

    // Verify email
    const verifyRes = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/verify-email',
      payload: {
        email: 'vikash@example.com',
        otp,
      },
    });
    expect(verifyRes.statusCode).toBe(200);
    const verifyBody = verifyRes.json();
    expect(verifyBody.accessToken).toBeTruthy();
    expect(verifyBody.refreshToken).toBeTruthy();
    expect(verifyBody.user.emailVerified).toBe(true);

    // Duplicate registration of verified account must fail with 409
    const duplicateRes = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/register',
      payload: {
        fullName: 'Vikash Duplicate',
        email: 'vikash@example.com',
        password: 'Password123',
      },
    });
    expect(duplicateRes.statusCode).toBe(409);

    // /me with access token
    const meRes = await app.inject({
      method: 'GET',
      url: '/api/v1/auth/me',
      headers: {
        authorization: `Bearer ${verifyBody.accessToken}`,
      },
    });
    expect(meRes.statusCode).toBe(200);
    expect(meRes.json().user.email).toBe('vikash@example.com');
  });

  it('rotates refresh tokens and revokes token family on reuse', async () => {
    await app.inject({
      method: 'POST',
      url: '/api/v1/auth/register',
      payload: {
        fullName: 'Token User',
        email: 'token@example.com',
        password: 'Password123',
      },
    });
    const otp = fakeMailer.verificationOtps.get('token@example.com')!;
    const verifyRes = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/verify-email',
      payload: { email: 'token@example.com', otp },
    });
    const firstRefresh = verifyRes.json().refreshToken as string;

    // First rotation succeeds
    const refreshRes = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/refresh',
      payload: { refreshToken: firstRefresh },
    });
    expect(refreshRes.statusCode).toBe(200);
    const secondRefresh = refreshRes.json().refreshToken as string;
    expect(secondRefresh).not.toBe(firstRefresh);

    // Reusing the old refresh token triggers family revocation
    const reuseRes = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/refresh',
      payload: { refreshToken: firstRefresh },
    });
    expect(reuseRes.statusCode).toBe(401);
    expect(reuseRes.json().error.code).toBe('REFRESH_TOKEN_REUSED');

    // The newer token in the same family must now also be revoked
    const revokedNewRes = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/refresh',
      payload: { refreshToken: secondRefresh },
    });
    expect(revokedNewRes.statusCode).toBe(401);
  });

  it('handles Google login, links verified accounts, and blocks unverified linking', async () => {
    fakeGoogle.tokens.set('valid-google-token', {
      sub: 'google-sub-123',
      email: 'googleuser@example.com',
      emailVerified: true,
      fullName: 'Google User',
      avatarUrl: 'https://example.com/avatar.png',
    });

    const googleRes = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/google',
      payload: { idToken: 'valid-google-token' },
    });
    expect(googleRes.statusCode).toBe(200);
    expect(googleRes.json().user.providers).toEqual(['google']);
    expect(googleRes.json().user.hasPassword).toBe(false);

    // Invalid token rejected
    const invalidGoogle = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/google',
      payload: { idToken: 'bad-token-value-12345' },
    });
    expect(invalidGoogle.statusCode).toBe(401);

    // Unverified password account cannot be hijacked via Google login
    await app.inject({
      method: 'POST',
      url: '/api/v1/auth/register',
      payload: {
        fullName: 'Victim User',
        email: 'victim@example.com',
        password: 'Password123',
      },
    });
    fakeGoogle.tokens.set('victim-google-token', {
      sub: 'google-sub-999',
      email: 'victim@example.com',
      emailVerified: true,
      fullName: 'Attacker Name',
      avatarUrl: null,
    });
    const hijackAttempt = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/google',
      payload: { idToken: 'victim-google-token' },
    });
    expect(hijackAttempt.statusCode).toBe(409);
    expect(hijackAttempt.json().error.code).toBe('ACCOUNT_REQUIRES_VERIFICATION');
  });

  it('resets password and invalidates existing refresh tokens', async () => {
    await app.inject({
      method: 'POST',
      url: '/api/v1/auth/register',
      payload: {
        fullName: 'Reset User',
        email: 'reset@example.com',
        password: 'OldPassword123',
      },
    });
    const verifyOtp = fakeMailer.verificationOtps.get('reset@example.com')!;
    const verifyRes = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/verify-email',
      payload: { email: 'reset@example.com', otp: verifyOtp },
    });
    const oldRefresh = verifyRes.json().refreshToken as string;

    const forgotRes = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/forgot-password',
      payload: { email: 'reset@example.com' },
    });
    expect(forgotRes.statusCode).toBe(200);
    const resetOtp = fakeMailer.resetOtps.get('reset@example.com')!;

    const resetRes = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/reset-password',
      payload: {
        email: 'reset@example.com',
        otp: resetOtp,
        newPassword: 'NewPassword456',
      },
    });
    expect(resetRes.statusCode).toBe(200);

    // Old refresh token should now be revoked
    const oldRefreshRes = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/refresh',
      payload: { refreshToken: oldRefresh },
    });
    expect(oldRefreshRes.statusCode).toBe(401);

    // Login with new password works
    const newLoginRes = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/login',
      payload: {
        email: 'reset@example.com',
        password: 'NewPassword456',
      },
    });
    expect(newLoginRes.statusCode).toBe(200);
  });

  it('supports resend-verification, logout, and logout-all across sessions', async () => {
    await app.inject({
      method: 'POST',
      url: '/api/v1/auth/register',
      payload: {
        fullName: 'Session User',
        email: 'sessions@example.com',
        password: 'Password123',
      },
    });
    const firstOtp = fakeMailer.verificationOtps.get('sessions@example.com')!;

    const resendRes = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/resend-verification',
      payload: { email: 'sessions@example.com' },
    });
    expect(resendRes.statusCode).toBe(200);
    const secondOtp = fakeMailer.verificationOtps.get('sessions@example.com')!;
    expect(secondOtp).toMatch(/^\d{6}$/);

    // First OTP should be invalidated if a new OTP was issued (or fail if different)
    if (firstOtp !== secondOtp) {
      const staleVerify = await app.inject({
        method: 'POST',
        url: '/api/v1/auth/verify-email',
        payload: { email: 'sessions@example.com', otp: firstOtp },
      });
      expect(staleVerify.statusCode).toBe(400);
    }

    const verifyRes = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/verify-email',
      payload: { email: 'sessions@example.com', otp: secondOtp },
    });
    expect(verifyRes.statusCode).toBe(200);
    const session1Refresh = verifyRes.json().refreshToken as string;

    // Second login creates a second session
    const login2Res = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/login',
      payload: { email: 'sessions@example.com', password: 'Password123' },
    });
    expect(login2Res.statusCode).toBe(200);
    const session2Access = login2Res.json().accessToken as string;
    const session2Refresh = login2Res.json().refreshToken as string;

    // Logout single session
    const logoutRes = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/logout',
      payload: { refreshToken: session1Refresh },
    });
    expect(logoutRes.statusCode).toBe(200);

    const revokedSession1 = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/refresh',
      payload: { refreshToken: session1Refresh },
    });
    expect(revokedSession1.statusCode).toBe(401);

    // Session 2 still valid before logout-all
    const validSession2 = await app.inject({
      method: 'GET',
      url: '/api/v1/auth/me',
      headers: { authorization: `Bearer ${session2Access}` },
    });
    expect(validSession2.statusCode).toBe(200);

    // Logout all revokes remaining refresh tokens
    const logoutAllRes = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/logout-all',
      headers: { authorization: `Bearer ${session2Access}` },
    });
    expect(logoutAllRes.statusCode).toBe(200);

    const revokedSession2 = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/refresh',
      payload: { refreshToken: session2Refresh },
    });
    expect(revokedSession2.statusCode).toBe(401);
  });

  it('enforces validation errors and auth rate limits (429)', async () => {
    const weakPassword = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/register',
      payload: {
        fullName: 'Weak Pass',
        email: 'weak@example.com',
        password: 'abc',
      },
    });
    expect(weakPassword.statusCode).toBe(400);
    expect(weakPassword.json().error.code).toBe('VALIDATION_ERROR');

    // Auth endpoints allow max 10 requests/minute per IP+email; 11th+ returns 429
    let lastStatus = 200;
    for (let i = 0; i < 12; i++) {
      const res = await app.inject({
        method: 'POST',
        url: '/api/v1/auth/login',
        payload: { email: 'nobody@example.com', password: 'WrongPassword1' },
      });
      lastStatus = res.statusCode;
      if (lastStatus === 429) {
        expect(res.json().error.code).toBe('RATE_LIMITED');
        break;
      }
    }
    expect(lastStatus).toBe(429);
  });

  it('rate-limits OTP brute-force attempts on /verify-email after 5 requests', async () => {
    let lastStatus = 400;
    for (let i = 0; i < 6; i++) {
      const res = await app.inject({
        method: 'POST',
        url: '/api/v1/auth/verify-email',
        payload: { email: 'otp-target@example.com', otp: '000000' },
      });
      lastStatus = res.statusCode;
    }
    expect(lastStatus).toBe(429);
  });

  it('rejects tampered JWTs and enforces strict production env validation', async () => {
    const tokenService = new TokenService(env);
    const wrongSecretToken = await new SignJWT({ email: 'victim@example.com' })
      .setProtectedHeader({ alg: 'HS256', typ: 'JWT' })
      .setSubject('user-1')
      .setIssuer(env.JWT_ISSUER)
      .setAudience(env.JWT_AUDIENCE)
      .setExpirationTime('15m')
      .sign(new TextEncoder().encode('wrong-secret-key-at-least-32-chars-long'));

    await expect(
      tokenService.verifyAccessToken(wrongSecretToken),
    ).rejects.toThrow();

    // Production env rejects placeholder secret, wildcard CORS, and localhost SMTP
    expect(() =>
      loadEnv({
        NODE_ENV: 'production',
        DATABASE_URL: 'postgresql://user:pass@db.example.com:5432/vitafolio',
        JWT_ACCESS_SECRET: 'change-this-to-a-long-random-secret-in-production-min-32-chars',
        CORS_ORIGIN: 'https://vitafolio.app',
        RESEND_API_KEY: 're_test_key',
      }),
    ).toThrow(/JWT_ACCESS_SECRET/);

    expect(() =>
      loadEnv({
        NODE_ENV: 'production',
        DATABASE_URL: 'postgresql://user:pass@db.example.com:5432/vitafolio',
        JWT_ACCESS_SECRET: 'f9a8e7c6b5d4a39281706f5e4d3c2b1a9f8e7d6c5b4a3928',
        CORS_ORIGIN: '*',
        RESEND_API_KEY: 're_test_key',
      }),
    ).toThrow(/CORS_ORIGIN/);

    expect(() =>
      loadEnv({
        NODE_ENV: 'production',
        DATABASE_URL: 'postgresql://user:pass@db.example.com:5432/vitafolio',
        JWT_ACCESS_SECRET: 'f9a8e7c6b5d4a39281706f5e4d3c2b1a9f8e7d6c5b4a3928',
        CORS_ORIGIN: 'https://vitafolio.app',
        SMTP_HOST: 'localhost',
      }),
    ).toThrow(/SMTP_HOST/);

    const validProd = loadEnv({
      NODE_ENV: 'production',
      DATABASE_URL: 'postgresql://user:pass@db.example.com:5432/vitafolio',
      JWT_ACCESS_SECRET: 'f9a8e7c6b5d4a39281706f5e4d3c2b1a9f8e7d6c5b4a3928',
      CORS_ORIGIN: 'https://vitafolio.app',
      RESEND_API_KEY: 're_test_key',
      TRUST_PROXY: 'true',
    });
    expect(validProd.TRUST_PROXY).toBe(true);
  });
});
