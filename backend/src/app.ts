import cors from '@fastify/cors';
import helmet from '@fastify/helmet';
import rateLimit from '@fastify/rate-limit';
import Fastify, { type FastifyInstance } from 'fastify';
import { sql } from 'drizzle-orm';
import type { AppEnv } from './config/env.js';
import type { Database } from './db/index.js';
import { createSuperAdminMiddleware } from './middleware/auth.middleware.js';
import { registerAdminRoutes } from './modules/admin/admin.routes.js';
import { registerAuthRoutes } from './modules/auth/auth.routes.js';
import { AuthService } from './modules/auth/auth.service.js';
import { registerBugRoutes } from './modules/bugs/bugs.routes.js';
import { BugsService } from './modules/bugs/bugs.service.js';
import { registerTemplateRoutes } from './modules/templates/templates.routes.js';
import { TemplatesService } from './modules/templates/templates.service.js';
import {
  GoogleAuthVerifier,
  type GoogleVerifier,
} from './services/google.service.js';
import {
  AppMailerService,
  type MailerService,
} from './services/mailer.service.js';
import { TokenService } from './services/token.service.js';
import { AppError } from './utils/errors.js';

export interface BuildAppOptions {
  env: AppEnv;
  db: Database;
  googleVerifier?: GoogleVerifier;
  mailer?: MailerService;
  logger?: boolean;
}

export async function buildApp(
  options: BuildAppOptions,
): Promise<FastifyInstance> {
  const { env, db } = options;

  const loggerConfig =
    options.logger === false || env.NODE_ENV === 'test'
      ? false
      : {
          redact: {
            paths: [
              'req.headers.authorization',
              'req.headers.cookie',
              '*.password',
              '*.newPassword',
              '*.refreshToken',
              '*.idToken',
              '*.otp',
            ],
            censor: '[REDACTED]',
          },
        };

  const app = Fastify({
    logger: loggerConfig,
    trustProxy: env.TRUST_PROXY,
    bodyLimit: 64 * 1024, // 64 KiB cap prevents oversized auth payload DoS
  });

  await app.register(helmet, {
    contentSecurityPolicy: false,
    crossOriginResourcePolicy: { policy: 'cross-origin' },
    hsts: env.NODE_ENV === 'production',
  });
  await app.register(cors, {
    origin:
      env.CORS_ORIGIN === '*'
        ? true
        : env.CORS_ORIGIN.split(',')
            .map((origin) => origin.trim())
            .filter(Boolean),
    credentials: true,
    methods: ['GET', 'POST', 'PATCH', 'PUT', 'DELETE', 'OPTIONS'],
    allowedHeaders: ['Content-Type', 'Authorization'],
  });
  await app.register(rateLimit, {
    global: true,
    max: 120,
    timeWindow: '1 minute',
  });

  app.setErrorHandler((error, _request, reply) => {
    if (error instanceof AppError) {
      return reply.status(error.statusCode).send({
        error: {
          code: error.code,
          message: error.message,
        },
      });
    }

    if (
      typeof error === 'object' &&
      error !== null &&
      'statusCode' in error &&
      (error as { statusCode?: number }).statusCode === 429
    ) {
      return reply.status(429).send({
        error: {
          code: 'RATE_LIMITED',
          message: 'Too many requests. Please wait a moment and try again.',
        },
      });
    }

    app.log.error(error);
    return reply.status(500).send({
      error: {
        code: 'INTERNAL_SERVER_ERROR',
        message: 'An unexpected server error occurred.',
      },
    });
  });

  app.get('/health', async (_request, reply) => {
    try {
      await db.execute(sql`SELECT 1`);
      return { status: 'ok', database: 'connected' };
    } catch {
      return reply.status(503).send({
        status: 'degraded',
        database: 'disconnected',
      });
    }
  });

  const tokenService = new TokenService(env);
  const googleVerifier =
    options.googleVerifier ?? new GoogleAuthVerifier(env.GOOGLE_CLIENT_IDS);
  const mailer = options.mailer ?? new AppMailerService(env);
  const authService = new AuthService(
    db,
    env,
    tokenService,
    googleVerifier,
    mailer,
  );

  const requireSuperAdmin = createSuperAdminMiddleware(tokenService, db);
  const templatesService = new TemplatesService(db);
  const bugsService = new BugsService(db);

  if (env.NODE_ENV !== 'test') {
    await authService.ensureSuperAdminSeeded();
  }

  registerAuthRoutes(app, authService, tokenService);
  registerTemplateRoutes(app, templatesService, requireSuperAdmin);
  registerBugRoutes(app, bugsService, tokenService, requireSuperAdmin);
  registerAdminRoutes(app, db, bugsService, requireSuperAdmin);

  return app;
}
