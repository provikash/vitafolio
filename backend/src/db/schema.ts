import {
  boolean,
  index,
  integer,
  jsonb,
  pgEnum,
  pgTable,
  text,
  timestamp,
  uniqueIndex,
  uuid,
} from 'drizzle-orm/pg-core';

export const oauthProviderEnum = pgEnum('oauth_provider', ['google']);
export const emailTokenTypeEnum = pgEnum('email_token_type', [
  'verify_email',
  'reset_password',
]);
export const userRoleEnum = pgEnum('user_role', ['user', 'super_admin']);
export const templateCategoryEnum = pgEnum('template_category', [
  'ats',
  'professional',
  'executive',
  'academic',
]);
export const bugSeverityEnum = pgEnum('bug_severity', [
  'low',
  'medium',
  'high',
  'critical',
]);
export const bugStatusEnum = pgEnum('bug_status', [
  'open',
  'investigating',
  'resolved',
  'dismissed',
]);
export const bugSourceEnum = pgEnum('bug_source', ['auto', 'user']);

export const users = pgTable(
  'users',
  {
    id: uuid('id').defaultRandom().primaryKey(),
    email: text('email').notNull(),
    emailVerifiedAt: timestamp('email_verified_at', { withTimezone: true }),
    passwordHash: text('password_hash'),
    fullName: text('full_name').notNull(),
    avatarUrl: text('avatar_url'),
    role: userRoleEnum('role').default('user').notNull(),
    createdAt: timestamp('created_at', { withTimezone: true })
      .defaultNow()
      .notNull(),
    updatedAt: timestamp('updated_at', { withTimezone: true })
      .defaultNow()
      .notNull(),
  },
  (table) => [uniqueIndex('users_email_unique_idx').on(table.email)],
);

export const oauthAccounts = pgTable(
  'oauth_accounts',
  {
    id: uuid('id').defaultRandom().primaryKey(),
    userId: uuid('user_id')
      .notNull()
      .references(() => users.id, { onDelete: 'cascade' }),
    provider: oauthProviderEnum('provider').notNull(),
    providerUserId: text('provider_user_id').notNull(),
    createdAt: timestamp('created_at', { withTimezone: true })
      .defaultNow()
      .notNull(),
  },
  (table) => [
    uniqueIndex('oauth_provider_user_unique_idx').on(
      table.provider,
      table.providerUserId,
    ),
    index('oauth_accounts_user_id_idx').on(table.userId),
  ],
);

export const refreshTokens = pgTable(
  'refresh_tokens',
  {
    id: uuid('id').defaultRandom().primaryKey(),
    userId: uuid('user_id')
      .notNull()
      .references(() => users.id, { onDelete: 'cascade' }),
    tokenHash: text('token_hash').notNull(),
    familyId: uuid('family_id').notNull(),
    deviceInfo: text('device_info'),
    expiresAt: timestamp('expires_at', { withTimezone: true }).notNull(),
    revokedAt: timestamp('revoked_at', { withTimezone: true }),
    createdAt: timestamp('created_at', { withTimezone: true })
      .defaultNow()
      .notNull(),
  },
  (table) => [
    uniqueIndex('refresh_tokens_hash_unique_idx').on(table.tokenHash),
    index('refresh_tokens_user_id_idx').on(table.userId),
    index('refresh_tokens_family_id_idx').on(table.familyId),
  ],
);

export const emailTokens = pgTable(
  'email_tokens',
  {
    id: uuid('id').defaultRandom().primaryKey(),
    userId: uuid('user_id')
      .notNull()
      .references(() => users.id, { onDelete: 'cascade' }),
    tokenHash: text('token_hash').notNull(),
    type: emailTokenTypeEnum('type').notNull(),
    expiresAt: timestamp('expires_at', { withTimezone: true }).notNull(),
    usedAt: timestamp('used_at', { withTimezone: true }),
    createdAt: timestamp('created_at', { withTimezone: true })
      .defaultNow()
      .notNull(),
  },
  (table) => [
    index('email_tokens_user_type_idx').on(table.userId, table.type),
    index('email_tokens_hash_idx').on(table.tokenHash),
  ],
);

export const resumeTemplates = pgTable(
  'resume_templates',
  {
    id: uuid('id').defaultRandom().primaryKey(),
    slug: text('slug').notNull(),
    name: text('name').notNull(),
    description: text('description').notNull(),
    category: templateCategoryEnum('category').default('professional').notNull(),
    atsRating: integer('ats_rating').default(5).notNull(),
    accentColorHex: text('accent_color_hex').default('#1565C0').notNull(),
    baseRenderer: text('base_renderer').default('modern').notNull(),
    layoutConfig: jsonb('layout_config').$type<Record<string, unknown>>(),
    previewImageBase64: text('preview_image_base64').notNull(),
    previewMimeType: text('preview_mime_type').default('image/png').notNull(),
    isActive: boolean('is_active').default(true).notNull(),
    isDefault: boolean('is_default').default(false).notNull(),
    requiresProfileImage: boolean('requires_profile_image')
      .default(false)
      .notNull(),
    version: integer('version').default(1).notNull(),
    createdBy: uuid('created_by').references(() => users.id, {
      onDelete: 'set null',
    }),
    createdAt: timestamp('created_at', { withTimezone: true })
      .defaultNow()
      .notNull(),
    updatedAt: timestamp('updated_at', { withTimezone: true })
      .defaultNow()
      .notNull(),
  },
  (table) => [
    uniqueIndex('resume_templates_slug_unique_idx').on(table.slug),
    index('resume_templates_active_idx').on(table.isActive),
  ],
);

export const bugReports = pgTable(
  'bug_reports',
  {
    id: uuid('id').defaultRandom().primaryKey(),
    title: text('title').notNull(),
    message: text('message').notNull(),
    stackTrace: text('stack_trace'),
    context: text('context'),
    severity: bugSeverityEnum('severity').default('medium').notNull(),
    status: bugStatusEnum('status').default('open').notNull(),
    source: bugSourceEnum('source').default('auto').notNull(),
    appVersion: text('app_version'),
    platform: text('platform'),
    deviceInfo: text('device_info'),
    userId: uuid('user_id').references(() => users.id, {
      onDelete: 'set null',
    }),
    userEmail: text('user_email'),
    adminNotes: text('admin_notes'),
    fingerprint: text('fingerprint'),
    occurrenceCount: integer('occurrence_count').default(1).notNull(),
    lastOccurredAt: timestamp('last_occurred_at', { withTimezone: true })
      .defaultNow()
      .notNull(),
    createdAt: timestamp('created_at', { withTimezone: true })
      .defaultNow()
      .notNull(),
    updatedAt: timestamp('updated_at', { withTimezone: true })
      .defaultNow()
      .notNull(),
  },
  (table) => [
    index('bug_reports_status_idx').on(table.status),
    index('bug_reports_severity_idx').on(table.severity),
    index('bug_reports_fingerprint_idx').on(table.fingerprint),
  ],
);

export type UserRecord = typeof users.$inferSelect;
export type NewUserRecord = typeof users.$inferInsert;
export type OAuthAccountRecord = typeof oauthAccounts.$inferSelect;
export type RefreshTokenRecord = typeof refreshTokens.$inferSelect;
export type EmailTokenRecord = typeof emailTokens.$inferSelect;
export type ResumeTemplateRecord = typeof resumeTemplates.$inferSelect;
export type BugReportRecord = typeof bugReports.$inferSelect;
