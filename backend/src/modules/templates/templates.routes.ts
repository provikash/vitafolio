import type { FastifyInstance, preHandlerHookHandler } from 'fastify';
import { ZodError, type z, type ZodTypeAny } from 'zod';
import { AppError } from '../../utils/errors.js';
import {
  createTemplateSchema,
  updateTemplateSchema,
} from './templates.schemas.js';
import type { TemplatesService } from './templates.service.js';

function parseBody<S extends ZodTypeAny>(schema: S, body: unknown): z.output<S> {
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

export function registerTemplateRoutes(
  app: FastifyInstance,
  templatesService: TemplatesService,
  requireSuperAdmin: preHandlerHookHandler,
): void {
  // Public endpoint for Flutter app offline sync
  app.get('/api/v1/templates', async () => {
    const templates = await templatesService.listActiveTemplates();
    return { templates };
  });

  // Public preview image endpoint for offline caching
  app.get<{ Params: { slug: string } }>(
    '/api/v1/templates/:slug/preview',
    async (request, reply) => {
      const preview = await templatesService.getTemplatePreviewBySlug(
        request.params.slug,
      );
      reply.header('Content-Type', preview.mimeType);
      reply.header('Cache-Control', 'public, max-age=86400');
      reply.header('ETag', `"${request.params.slug}-v${preview.version}"`);
      return reply.send(preview.buffer);
    },
  );

  // Super Admin template management endpoints
  app.get(
    '/api/v1/admin/templates',
    { preHandler: requireSuperAdmin },
    async () => {
      const templates = await templatesService.listAllTemplates();
      return { templates };
    },
  );

  app.post(
    '/api/v1/admin/templates',
    {
      preHandler: requireSuperAdmin,
      bodyLimit: 10 * 1024 * 1024, // 10 MiB for base64 template preview images
    },
    async (request, reply) => {
      const input = parseBody(createTemplateSchema, request.body);
      const created = await templatesService.createTemplate(
        input,
        request.authUser!.id,
      );
      return reply.status(201).send({ template: created });
    },
  );

  app.patch<{ Params: { id: string } }>(
    '/api/v1/admin/templates/:id',
    {
      preHandler: requireSuperAdmin,
      bodyLimit: 10 * 1024 * 1024,
    },
    async (request) => {
      const input = parseBody(updateTemplateSchema, request.body);
      const updated = await templatesService.updateTemplate(
        request.params.id,
        input,
      );
      return { template: updated };
    },
  );

  app.delete<{ Params: { id: string } }>(
    '/api/v1/admin/templates/:id',
    { preHandler: requireSuperAdmin },
    async (request, reply) => {
      await templatesService.deleteTemplate(request.params.id);
      return reply.status(204).send();
    },
  );
}
