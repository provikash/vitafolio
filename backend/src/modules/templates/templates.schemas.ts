import { z } from 'zod';

const slugRegex = /^[a-z0-9][a-z0-9_-]{1,62}[a-z0-9]$/;
const hexColorRegex = /^#[0-9a-fA-F]{6}$/;

export const templateCategorySchema = z.enum([
  'ats',
  'professional',
  'executive',
  'academic',
]);

export const baseRendererSchema = z.enum([
  'ats',
  'modern',
  'minimal',
  'executive',
  'creative',
]);

export const createTemplateSchema = z.object({
  slug: z
    .string()
    .trim()
    .toLowerCase()
    .regex(
      slugRegex,
      'Slug must be 3-64 lowercase letters, numbers, hyphens, or underscores.',
    ),
  name: z.string().trim().min(2, 'Template name must be at least 2 characters').max(80),
  description: z.string().trim().min(4, 'Description is required').max(500),
  category: templateCategorySchema.default('professional'),
  atsRating: z.coerce.number().int().min(1).max(5).default(5),
  accentColorHex: z
    .string()
    .trim()
    .regex(hexColorRegex, 'Accent color must be a 6-digit hex color like #1565C0')
    .default('#1565C0'),
  baseRenderer: baseRendererSchema.default('modern'),
  layoutConfig: z.record(z.unknown()).optional(),
  previewImageBase64: z
    .string()
    .min(16, 'Preview image is required')
    .max(8_000_000, 'Preview image is too large (max ~6MB)'),
  previewMimeType: z
    .enum(['image/png', 'image/jpeg', 'image/webp'])
    .default('image/png'),
  isActive: z.boolean().default(true),
  isDefault: z.boolean().default(false),
  requiresProfileImage: z.boolean().default(false),
});

export const updateTemplateSchema = z.object({
  name: z.string().trim().min(2).max(80).optional(),
  description: z.string().trim().min(4).max(500).optional(),
  category: templateCategorySchema.optional(),
  atsRating: z.coerce.number().int().min(1).max(5).optional(),
  accentColorHex: z.string().trim().regex(hexColorRegex).optional(),
  baseRenderer: baseRendererSchema.optional(),
  layoutConfig: z.record(z.unknown()).nullable().optional(),
  previewImageBase64: z.string().min(16).max(8_000_000).optional(),
  previewMimeType: z.enum(['image/png', 'image/jpeg', 'image/webp']).optional(),
  isActive: z.boolean().optional(),
  isDefault: z.boolean().optional(),
  requiresProfileImage: z.boolean().optional(),
});

export type CreateTemplateInput = z.infer<typeof createTemplateSchema>;
export type UpdateTemplateInput = z.infer<typeof updateTemplateSchema>;
