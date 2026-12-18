import { desc, eq, sql } from 'drizzle-orm';
import type { FastifyInstance, preHandlerHookHandler } from 'fastify';
import { z } from 'zod';
import type { Database } from '../../db/index.js';
import { bugReports, resumeTemplates, users } from '../../db/schema.js';
import { AppError } from '../../utils/errors.js';
import type { BugsService } from '../bugs/bugs.service.js';
import { ADMIN_PANEL_HTML } from './admin.ui.js';

const updateUserRoleSchema = z.object({
  role: z.enum(['user', 'super_admin']),
});

export function registerAdminRoutes(
  app: FastifyInstance,
  db: Database,
  bugsService: BugsService,
  requireSuperAdmin: preHandlerHookHandler,
): void {
  // Serve the Super Admin web panel
  app.get('/admin', async (_request, reply) => {
    reply.header('Content-Type', 'text/html; charset=utf-8');
    return reply.send(ADMIN_PANEL_HTML);
  });

  app.get(
    '/api/v1/admin/overview',
    { preHandler: requireSuperAdmin },
    async () => {
      const [usersCountRow] = await db
        .select({ count: sql<number>`count(*)::int` })
        .from(users);
      const [templatesCountRow] = await db
        .select({
          total: sql<number>`count(*)::int`,
          active: sql<number>`count(*) filter (where ${resumeTemplates.isActive} = true)::int`,
        })
        .from(resumeTemplates);

      const bugStats = await bugsService.getBugStats();
      const recentBugs = await db
        .select()
        .from(bugReports)
        .orderBy(desc(bugReports.lastOccurredAt))
        .limit(8);

      return {
        usersCount: usersCountRow?.count ?? 0,
        templatesCount: templatesCountRow?.total ?? 0,
        activeTemplatesCount: templatesCountRow?.active ?? 0,
        bugStats,
        recentBugs,
      };
    },
  );

  app.get(
    '/api/v1/admin/users',
    { preHandler: requireSuperAdmin },
    async () => {
      const list = await db
        .select({
          id: users.id,
          email: users.email,
          fullName: users.fullName,
          role: users.role,
          emailVerifiedAt: users.emailVerifiedAt,
          createdAt: users.createdAt,
        })
        .from(users)
        .orderBy(desc(users.createdAt));

      return { users: list };
    },
  );

  app.patch<{ Params: { id: string } }>(
    '/api/v1/admin/users/:id/role',
    { preHandler: requireSuperAdmin },
    async (request) => {
      const parsed = updateUserRoleSchema.safeParse(request.body);
      if (!parsed.success) {
        throw new AppError(400, 'VALIDATION_ERROR', 'Invalid role value.');
      }

      if (request.params.id === request.authUser?.id && parsed.data.role !== 'super_admin') {
        throw new AppError(
          400,
          'CANNOT_DEMOTE_SELF',
          'You cannot remove your own super_admin role.',
        );
      }

      const [updated] = await db
        .update(users)
        .set({ role: parsed.data.role, updatedAt: new Date() })
        .where(eq(users.id, request.params.id))
        .returning({
          id: users.id,
          email: users.email,
          fullName: users.fullName,
          role: users.role,
          emailVerifiedAt: users.emailVerifiedAt,
          createdAt: users.createdAt,
        });

      if (!updated) {
        throw new AppError(404, 'USER_NOT_FOUND', 'User not found.');
      }

      return { user: updated };
    },
  );
}
