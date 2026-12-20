import type { FastifyInstance, FastifyRequest } from 'fastify';
import { ZodError, type ZodType } from 'zod';
import { createAuthMiddleware } from '../../middleware/auth.middleware.js';
import type { TokenService } from '../../services/token.service.js';
import { AppError } from '../../utils/errors.js';
import {
  forgotPasswordSchema,
  googleLoginSchema,
  loginSchema,
  logoutSchema,
  refreshSchema,
  registerSchema,
  resendVerificationSchema,
  resetPasswordSchema,
  updateProfileSchema,
  verifyEmailSchema,
} from './auth.schemas.js';
import type { AuthService } from './auth.service.js';

function emailAwareRateLimitKey(request: FastifyRequest): string {
  const body = request.body as Record<string, unknown> | undefined;
  const rawEmail = typeof body?.email === 'string' ? body.email.trim().toLowerCase() : '';
  const route = request.routeOptions.url ?? request.url;
  return rawEmail ? `${route}:${request.ip}:${rawEmail}` : `${route}:${request.ip}`;
}

function otpTargetRateLimitKey(request: FastifyRequest): string {
  const body = request.body as Record<string, unknown> | undefined;
  const rawEmail = typeof body?.email === 'string' ? body.email.trim().toLowerCase() : '';
  const route = request.routeOptions.url ?? request.url;
  return rawEmail ? `${route}:${rawEmail}` : `${route}:${request.ip}`;
}

function parseBody<T>(schema: ZodType<T>, body: unknown): T {
  try {
    return schema.parse(body);
  } catch (error) {
    if (error instanceof ZodError) {
      const firstIssue = error.issues[0];
      throw new AppError(
        400,
        'VALIDATION_ERROR',
        firstIssue?.message ?? 'Invalid request payload.',
      );
    }
    throw error;
  }
}

export function registerAuthRoutes(
  app: FastifyInstance,
  authService: AuthService,
  tokenService: TokenService,
): void {
  const requireAuth = createAuthMiddleware(tokenService);

  const credentialRateLimit = {
    config: {
      rateLimit: {
        max: 10,
        timeWindow: '1 minute',
        keyGenerator: emailAwareRateLimitKey,
      },
    },
  };

  const otpRateLimit = {
    config: {
      rateLimit: {
        max: 5,
        timeWindow: '15 minutes',
        keyGenerator: otpTargetRateLimitKey,
      },
    },
  };

  const tokenRateLimit = {
    config: {
      rateLimit: {
        max: 20,
        timeWindow: '1 minute',
      },
    },
  };

  app.post('/api/v1/auth/register', credentialRateLimit, async (request, reply) => {
    const input = parseBody(registerSchema, request.body);
    const result = await authService.register(input);
    return reply.status(201).send(result);
  });

  app.post('/api/v1/auth/verify-email', otpRateLimit, async (request) => {
    const input = parseBody(verifyEmailSchema, request.body);
    return authService.verifyEmail(input);
  });

  app.post(
    '/api/v1/auth/resend-verification',
    credentialRateLimit,
    async (request) => {
      const input = parseBody(resendVerificationSchema, request.body);
      return authService.resendVerification(input);
    },
  );

  app.post('/api/v1/auth/login', credentialRateLimit, async (request) => {
    const input = parseBody(loginSchema, request.body);
    return authService.login(input);
  });

  app.post('/api/v1/auth/google', tokenRateLimit, async (request) => {
    const input = parseBody(googleLoginSchema, request.body);
    return authService.googleLogin(input);
  });

  app.post('/api/v1/auth/refresh', tokenRateLimit, async (request) => {
    const input = parseBody(refreshSchema, request.body);
    return authService.refresh(input);
  });

  app.post('/api/v1/auth/logout', async (request) => {
    const input = parseBody(logoutSchema, request.body);
    return authService.logout(input);
  });

  app.post(
    '/api/v1/auth/logout-all',
    { preHandler: requireAuth },
    async (request) => {
      return authService.logoutAll(request.authUser!.id);
    },
  );

  app.post(
    '/api/v1/auth/forgot-password',
    credentialRateLimit,
    async (request) => {
      const input = parseBody(forgotPasswordSchema, request.body);
      return authService.forgotPassword(input);
    },
  );

  app.post(
    '/api/v1/auth/reset-password',
    otpRateLimit,
    async (request) => {
      const input = parseBody(resetPasswordSchema, request.body);
      return authService.resetPassword(input);
    },
  );

  app.get('/api/v1/auth/me', { preHandler: requireAuth }, async (request) => {
    const user = await authService.getMe(request.authUser!.id);
    return { user };
  });

  app.patch('/api/v1/auth/me', { preHandler: requireAuth }, async (request) => {
    const input = parseBody(updateProfileSchema, request.body);
    const user = await authService.updateProfile(request.authUser!.id, input);
    return { user };
  });
}
