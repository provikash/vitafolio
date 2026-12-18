import { eq } from 'drizzle-orm';
import type { FastifyReply, FastifyRequest } from 'fastify';
import type { Database } from '../db/index.js';
import { users } from '../db/schema.js';
import type { TokenService } from '../services/token.service.js';
import { AppError } from '../utils/errors.js';

declare module 'fastify' {
  interface FastifyRequest {
    authUser?: {
      id: string;
      email: string;
      role?: 'user' | 'super_admin';
    };
  }
}

export function createAuthMiddleware(tokenService: TokenService) {
  return async function requireAuth(
    request: FastifyRequest,
    _reply: FastifyReply,
  ): Promise<void> {
    const authHeader = request.headers.authorization;
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      throw new AppError(401, 'UNAUTHORIZED', 'Missing or invalid authorization header');
    }

    const token = authHeader.slice('Bearer '.length).trim();
    if (!token) {
      throw new AppError(401, 'UNAUTHORIZED', 'Missing access token');
    }

    try {
      const payload = await tokenService.verifyAccessToken(token);
      request.authUser = {
        id: payload.sub,
        email: payload.email,
      };
    } catch {
      throw new AppError(401, 'INVALID_ACCESS_TOKEN', 'Access token is invalid or expired');
    }
  };
}

export function createSuperAdminMiddleware(
  tokenService: TokenService,
  db: Database,
) {
  const requireAuth = createAuthMiddleware(tokenService);

  return async function requireSuperAdmin(
    request: FastifyRequest,
    reply: FastifyReply,
  ): Promise<void> {
    await requireAuth(request, reply);
    const userId = request.authUser?.id;
    if (!userId) {
      throw new AppError(401, 'UNAUTHORIZED', 'Authentication required');
    }

    const user = await db.query.users.findFirst({
      where: eq(users.id, userId),
    });

    if (!user || user.role !== 'super_admin') {
      throw new AppError(
        403,
        'FORBIDDEN',
        'Super admin privileges are required for this action.',
      );
    }

    request.authUser = {
      id: user.id,
      email: user.email,
      role: user.role,
    };
  };
}
