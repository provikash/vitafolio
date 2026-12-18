import { sql } from 'drizzle-orm';
import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { buildApp } from '../src/app.js';
import { loadEnv } from '../src/config/env.js';
import { createDatabase } from '../src/db/index.js';
import { users } from '../src/db/schema.js';
import { hashPassword } from '../src/services/password.service.js';
import type { MailerService } from '../src/services/mailer.service.js';

class NoopMailer implements MailerService {
  async sendVerificationOtp(): Promise<void> {}
  async sendPasswordResetOtp(): Promise<void> {}
}

// 1x1 transparent PNG in base64 (valid binary > 32 bytes)
const SAMPLE_PNG_BASE64 =
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

describe('Super Admin, Templates & Bug Reporting API', () => {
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
  let app: Awaited<ReturnType<typeof buildApp>>;
  let adminToken: string;
  let regularUserToken: string;

  beforeAll(async () => {
    app = await buildApp({
      env,
      db,
      mailer: new NoopMailer(),
      logger: false,
    });
  });

  beforeEach(async () => {
    await db.execute(
      sql`TRUNCATE TABLE bug_reports, resume_templates, email_tokens, refresh_tokens, oauth_accounts, users RESTART IDENTITY CASCADE`,
    );

    const passwordHash = await hashPassword('Admin@123456');
    await db.insert(users).values([
      {
        email: 'admin@vitafolio.local',
        fullName: 'Super Admin',
        passwordHash,
        role: 'super_admin',
        emailVerifiedAt: new Date(),
      },
      {
        email: 'user@vitafolio.local',
        fullName: 'Regular User',
        passwordHash,
        role: 'user',
        emailVerifiedAt: new Date(),
      },
    ]);

    const adminLogin = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/login',
      payload: { email: 'admin@vitafolio.local', password: 'Admin@123456' },
    });
    adminToken = adminLogin.json().accessToken;

    const userLogin = await app.inject({
      method: 'POST',
      url: '/api/v1/auth/login',
      payload: { email: 'user@vitafolio.local', password: 'Admin@123456' },
    });
    regularUserToken = userLogin.json().accessToken;
  });

  afterAll(async () => {
    await app.close();
    await pool.end();
  });

  it('serves the Super Admin web panel at GET /admin and enforces super_admin role on APIs', async () => {
    const htmlRes = await app.inject({ method: 'GET', url: '/admin' });
    expect(htmlRes.statusCode).toBe(200);
    expect(htmlRes.body).toContain('Vitafolio');
    expect(htmlRes.body).toContain('Super Admin');

    const deniedRes = await app.inject({
      method: 'GET',
      url: '/api/v1/admin/overview',
      headers: { authorization: `Bearer ${regularUserToken}` },
    });
    expect(deniedRes.statusCode).toBe(403);

    const allowedRes = await app.inject({
      method: 'GET',
      url: '/api/v1/admin/overview',
      headers: { authorization: `Bearer ${adminToken}` },
    });
    expect(allowedRes.statusCode).toBe(200);
    expect(allowedRes.json().usersCount).toBe(2);
  });

  it('allows super admin to upload, toggle, serve preview for offline cache, and delete resume templates', async () => {
    const createRes = await app.inject({
      method: 'POST',
      url: '/api/v1/admin/templates',
      headers: { authorization: `Bearer ${adminToken}` },
      payload: {
        slug: 'aurora-exec',
        name: 'Aurora Executive',
        description: 'Executive layout uploaded from super admin panel',
        category: 'executive',
        atsRating: 5,
        accentColorHex: '#1565C0',
        baseRenderer: 'executive',
        previewImageBase64: `data:image/png;base64,${SAMPLE_PNG_BASE64}`,
        previewMimeType: 'image/png',
        isActive: true,
      },
    });
    expect(createRes.statusCode).toBe(201);
    const createdId = createRes.json().template.id;

    // App fetches active templates
    const publicList = await app.inject({
      method: 'GET',
      url: '/api/v1/templates',
    });
    expect(publicList.statusCode).toBe(200);
    expect(publicList.json().templates).toHaveLength(1);
    expect(publicList.json().templates[0].slug).toBe('aurora-exec');

    // App downloads preview binary for offline caching
    const previewRes = await app.inject({
      method: 'GET',
      url: '/api/v1/templates/aurora-exec/preview',
    });
    expect(previewRes.statusCode).toBe(200);
    expect(previewRes.headers['content-type']).toContain('image/png');
    expect(previewRes.rawPayload.length).toBeGreaterThan(20);

    // Disable template hides it from public /api/v1/templates
    const disableRes = await app.inject({
      method: 'PATCH',
      url: `/api/v1/admin/templates/${createdId}`,
      headers: { authorization: `Bearer ${adminToken}` },
      payload: { isActive: false },
    });
    expect(disableRes.statusCode).toBe(200);
    expect(disableRes.json().template.isActive).toBe(false);

    const afterDisableList = await app.inject({
      method: 'GET',
      url: '/api/v1/templates',
    });
    expect(afterDisableList.json().templates).toHaveLength(0);

    // Delete template
    const deleteRes = await app.inject({
      method: 'DELETE',
      url: `/api/v1/admin/templates/${createdId}`,
      headers: { authorization: `Bearer ${adminToken}` },
    });
    expect(deleteRes.statusCode).toBe(204);
  });

  it('captures app bug reports, deduplicates auto reports, and allows admin resolution', async () => {
    const firstReport = await app.inject({
      method: 'POST',
      url: '/api/v1/bugs',
      payload: {
        title: '[PdfService] Null check operator used on a null value',
        message: 'Null check operator used on a null value',
        stackTrace: 'at PdfService.generate (pdf_service.dart:42)',
        context: 'PdfService',
        severity: 'high',
        source: 'auto',
        platform: 'android',
        appVersion: '1.0.0+1',
      },
    });
    expect(firstReport.statusCode).toBe(201);
    const bugId = firstReport.json().bug.id;

    // Identical auto error increments occurrenceCount instead of duplicating
    const secondReport = await app.inject({
      method: 'POST',
      url: '/api/v1/bugs',
      payload: {
        title: '[PdfService] Null check operator used on a null value',
        message: 'Null check operator used on a null value',
        context: 'PdfService',
        severity: 'high',
        source: 'auto',
      },
    });
    expect(secondReport.statusCode).toBe(200);
    expect(secondReport.json().deduplicated).toBe(true);
    expect(secondReport.json().bug.occurrenceCount).toBe(2);

    const adminList = await app.inject({
      method: 'GET',
      url: '/api/v1/admin/bugs?status=open',
      headers: { authorization: `Bearer ${adminToken}` },
    });
    expect(adminList.statusCode).toBe(200);
    expect(adminList.json().bugs).toHaveLength(1);
    expect(adminList.json().stats.open).toBe(1);

    const resolveRes = await app.inject({
      method: 'PATCH',
      url: `/api/v1/admin/bugs/${bugId}`,
      headers: { authorization: `Bearer ${adminToken}` },
      payload: { status: 'resolved', adminNotes: 'Fixed null guard in v1.0.1' },
    });
    expect(resolveRes.statusCode).toBe(200);
    expect(resolveRes.json().bug.status).toBe('resolved');
  });
});
