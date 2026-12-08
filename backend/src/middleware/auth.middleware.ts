import type { FastifyReply, FastifyRequest } from 'fastify';
import type { TokenService } from '../services/token.service.js';
import { AppError } from '../utils/errors.js';

declare module 'fastify' {
  interface FastifyRequest {
    authUser?: {
      id: string;
      email: string;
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
