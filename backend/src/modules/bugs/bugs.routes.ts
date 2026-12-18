import type { FastifyInstance, preHandlerHookHandler } from 'fastify';
import { ZodError, type z, type ZodTypeAny } from 'zod';
import type { TokenService } from '../../services/token.service.js';
import { AppError } from '../../utils/errors.js';
import {
  createBugReportSchema,
  listBugsQuerySchema,
  updateBugReportSchema,
} from './bugs.schemas.js';
import type { BugsService } from './bugs.service.js';

function parseWith<S extends ZodTypeAny>(schema: S, data: unknown): z.output<S> {
  try {
    return schema.parse(data);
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

export function registerBugRoutes(
  app: FastifyInstance,
  bugsService: BugsService,
  tokenService: TokenService,
  requireSuperAdmin: preHandlerHookHandler,
): void {
  // App endpoint for automatic & user-submitted bug reports
  app.post(
    '/api/v1/bugs',
    {
      config: {
        rateLimit: {
          max: 30,
          timeWindow: '1 minute',
        },
      },
    },
    async (request, reply) => {
      const input = parseWith(createBugReportSchema, request.body);

      let userId: string | undefined;
      const authHeader = request.headers.authorization;
      if (authHeader && authHeader.startsWith('Bearer ')) {
        try {
          const payload = await tokenService.verifyAccessToken(
            authHeader.slice('Bearer '.length).trim(),
          );
          userId = payload.sub;
        } catch {
          // Allow anonymous bug reporting even if token is expired
        }
      }

      const result = await bugsService.reportBug(input, userId);
      return reply.status(result.deduplicated ? 200 : 201).send(result);
    },
  );

  // Super Admin bug management endpoints
  app.get(
    '/api/v1/admin/bugs',
    { preHandler: requireSuperAdmin },
    async (request) => {
      const query = parseWith(listBugsQuerySchema, request.query ?? {});
      const [bugs, stats] = await Promise.all([
        bugsService.listBugs(query),
        bugsService.getBugStats(),
      ]);
      return { bugs, stats };
    },
  );

  app.patch<{ Params: { id: string } }>(
    '/api/v1/admin/bugs/:id',
    { preHandler: requireSuperAdmin },
    async (request) => {
      const input = parseWith(updateBugReportSchema, request.body);
      const bug = await bugsService.updateBug(request.params.id, input);
      return { bug };
    },
  );

  app.delete<{ Params: { id: string } }>(
    '/api/v1/admin/bugs/:id',
    { preHandler: requireSuperAdmin },
    async (request, reply) => {
      await bugsService.deleteBug(request.params.id);
      return reply.status(204).send();
    },
  );
}
