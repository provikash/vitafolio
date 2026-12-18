import { z } from 'zod';

export const bugSeveritySchema = z.enum(['low', 'medium', 'high', 'critical']);
export const bugStatusSchema = z.enum([
  'open',
  'investigating',
  'resolved',
  'dismissed',
]);
export const bugSourceSchema = z.enum(['auto', 'user']);

export const createBugReportSchema = z.object({
  title: z.string().trim().min(2, 'Title is required').max(200),
  message: z.string().trim().min(2, 'Message is required').max(5000),
  stackTrace: z.string().max(15000).optional(),
  context: z.string().trim().max(200).optional(),
  severity: bugSeveritySchema.default('medium'),
  source: bugSourceSchema.default('auto'),
  appVersion: z.string().trim().max(50).optional(),
  platform: z.string().trim().max(50).optional(),
  deviceInfo: z.string().trim().max(300).optional(),
  userEmail: z.string().trim().email().max(200).optional().or(z.literal('')),
});

export const updateBugReportSchema = z.object({
  status: bugStatusSchema.optional(),
  severity: bugSeveritySchema.optional(),
  adminNotes: z.string().max(2000).nullable().optional(),
});

export const listBugsQuerySchema = z.object({
  status: z.enum(['all', 'open', 'investigating', 'resolved', 'dismissed']).default('all'),
  severity: z.enum(['all', 'low', 'medium', 'high', 'critical']).default('all'),
  source: z.enum(['all', 'auto', 'user']).default('all'),
  search: z.string().trim().max(120).optional(),
});

export type CreateBugReportInput = z.infer<typeof createBugReportSchema>;
export type UpdateBugReportInput = z.infer<typeof updateBugReportSchema>;
export type ListBugsQuery = z.infer<typeof listBugsQuerySchema>;
