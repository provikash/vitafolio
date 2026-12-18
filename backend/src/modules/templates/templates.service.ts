import { desc, eq } from 'drizzle-orm';
import type { Database } from '../../db/index.js';
import {
  resumeTemplates,
  type ResumeTemplateRecord,
} from '../../db/schema.js';
import { AppError } from '../../utils/errors.js';
import type {
  CreateTemplateInput,
  UpdateTemplateInput,
} from './templates.schemas.js';

export interface PublicTemplateDto {
  id: string;
  slug: string;
  name: string;
  description: string;
  category: 'ats' | 'professional' | 'executive' | 'academic';
  atsRating: number;
  accentColorHex: string;
  baseRenderer: string;
  layoutConfig: Record<string, unknown> | null;
  previewUrl: string;
  previewMimeType: string;
  isActive: boolean;
  isDefault: boolean;
  requiresProfileImage: boolean;
  version: number;
  updatedAt: string;
}

function stripDataUrlPrefix(raw: string): { base64: string; mime?: string } {
  const match = /^data:(image\/[a-zA-Z0-9+.-]+);base64,(.+)$/.exec(raw.trim());
  if (match) {
    return { mime: match[1], base64: match[2] };
  }
  return { base64: raw.trim() };
}

export class TemplatesService {
  constructor(private readonly db: Database) {}

  async listActiveTemplates(): Promise<PublicTemplateDto[]> {
    const rows = await this.db
      .select()
      .from(resumeTemplates)
      .where(eq(resumeTemplates.isActive, true))
      .orderBy(desc(resumeTemplates.updatedAt));

    return rows.map((row) => this.toDto(row));
  }

  async listAllTemplates(): Promise<PublicTemplateDto[]> {
    const rows = await this.db
      .select()
      .from(resumeTemplates)
      .orderBy(desc(resumeTemplates.updatedAt));

    return rows.map((row) => this.toDto(row));
  }

  async getTemplatePreviewBySlug(slug: string): Promise<{
    buffer: Buffer;
    mimeType: string;
    version: number;
  }> {
    const record = await this.db.query.resumeTemplates.findFirst({
      where: eq(resumeTemplates.slug, slug),
    });

    if (!record) {
      throw new AppError(404, 'TEMPLATE_NOT_FOUND', 'Resume template not found.');
    }

    const { base64 } = stripDataUrlPrefix(record.previewImageBase64);
    const buffer = Buffer.from(base64, 'base64');
    if (buffer.length === 0) {
      throw new AppError(404, 'PREVIEW_NOT_FOUND', 'Template preview is empty.');
    }

    return {
      buffer,
      mimeType: record.previewMimeType,
      version: record.version,
    };
  }

  async createTemplate(
    input: CreateTemplateInput,
    adminUserId: string,
  ): Promise<PublicTemplateDto> {
    const existing = await this.db.query.resumeTemplates.findFirst({
      where: eq(resumeTemplates.slug, input.slug),
    });
    if (existing) {
      throw new AppError(
        409,
        'TEMPLATE_SLUG_EXISTS',
        `A template with slug "${input.slug}" already exists.`,
      );
    }

    const parsedImage = stripDataUrlPrefix(input.previewImageBase64);
    const buffer = Buffer.from(parsedImage.base64, 'base64');
    if (buffer.length < 32) {
      throw new AppError(
        400,
        'INVALID_PREVIEW_IMAGE',
        'Invalid base64 preview image payload.',
      );
    }

    if (input.isDefault) {
      await this.db
        .update(resumeTemplates)
        .set({ isDefault: false, updatedAt: new Date() });
    }

    const [created] = await this.db
      .insert(resumeTemplates)
      .values({
        slug: input.slug,
        name: input.name,
        description: input.description,
        category: input.category,
        atsRating: input.atsRating,
        accentColorHex: input.accentColorHex,
        baseRenderer: input.baseRenderer,
        layoutConfig: input.layoutConfig ?? null,
        previewImageBase64: parsedImage.base64,
        previewMimeType: parsedImage.mime ?? input.previewMimeType,
        isActive: input.isActive,
        isDefault: input.isDefault,
        requiresProfileImage: input.requiresProfileImage,
        version: 1,
        createdBy: adminUserId,
      })
      .returning();

    return this.toDto(created);
  }

  async updateTemplate(
    id: string,
    input: UpdateTemplateInput,
  ): Promise<PublicTemplateDto> {
    const existing = await this.db.query.resumeTemplates.findFirst({
      where: eq(resumeTemplates.id, id),
    });
    if (!existing) {
      throw new AppError(404, 'TEMPLATE_NOT_FOUND', 'Resume template not found.');
    }

    let nextBase64 = existing.previewImageBase64;
    let nextMime = existing.previewMimeType;
    if (input.previewImageBase64) {
      const parsed = stripDataUrlPrefix(input.previewImageBase64);
      const buffer = Buffer.from(parsed.base64, 'base64');
      if (buffer.length < 32) {
        throw new AppError(
          400,
          'INVALID_PREVIEW_IMAGE',
          'Invalid base64 preview image payload.',
        );
      }
      nextBase64 = parsed.base64;
      nextMime = parsed.mime ?? input.previewMimeType ?? existing.previewMimeType;
    }

    if (input.isDefault === true) {
      await this.db
        .update(resumeTemplates)
        .set({ isDefault: false, updatedAt: new Date() });
    }

    const [updated] = await this.db
      .update(resumeTemplates)
      .set({
        name: input.name ?? existing.name,
        description: input.description ?? existing.description,
        category: input.category ?? existing.category,
        atsRating: input.atsRating ?? existing.atsRating,
        accentColorHex: input.accentColorHex ?? existing.accentColorHex,
        baseRenderer: input.baseRenderer ?? existing.baseRenderer,
        layoutConfig:
          input.layoutConfig === undefined
            ? existing.layoutConfig
            : input.layoutConfig,
        previewImageBase64: nextBase64,
        previewMimeType: nextMime,
        isActive: input.isActive ?? existing.isActive,
        isDefault: input.isDefault ?? existing.isDefault,
        requiresProfileImage:
          input.requiresProfileImage ?? existing.requiresProfileImage,
        version: existing.version + 1,
        updatedAt: new Date(),
      })
      .where(eq(resumeTemplates.id, id))
      .returning();

    return this.toDto(updated);
  }

  async deleteTemplate(id: string): Promise<void> {
    const existing = await this.db.query.resumeTemplates.findFirst({
      where: eq(resumeTemplates.id, id),
    });
    if (!existing) {
      throw new AppError(404, 'TEMPLATE_NOT_FOUND', 'Resume template not found.');
    }

    await this.db.delete(resumeTemplates).where(eq(resumeTemplates.id, id));
  }

  private toDto(record: ResumeTemplateRecord): PublicTemplateDto {
    return {
      id: record.id,
      slug: record.slug,
      name: record.name,
      description: record.description,
      category: record.category,
      atsRating: record.atsRating,
      accentColorHex: record.accentColorHex,
      baseRenderer: record.baseRenderer,
      layoutConfig: record.layoutConfig,
      previewUrl: `/api/v1/templates/${record.slug}/preview?v=${record.version}`,
      previewMimeType: record.previewMimeType,
      isActive: record.isActive,
      isDefault: record.isDefault,
      requiresProfileImage: record.requiresProfileImage,
      version: record.version,
      updatedAt: record.updatedAt.toISOString(),
    };
  }
}
