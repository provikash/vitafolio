import { and, desc, eq, ilike, or, sql } from 'drizzle-orm';
import type { Database } from '../../db/index.js';
import { bugReports, type BugReportRecord } from '../../db/schema.js';
import { sha256Hex } from '../../utils/crypto.js';
import { AppError } from '../../utils/errors.js';
import type {
  CreateBugReportInput,
  ListBugsQuery,
  UpdateBugReportInput,
} from './bugs.schemas.js';

export class BugsService {
  constructor(private readonly db: Database) {}

  async reportBug(
    input: CreateBugReportInput,
    userId?: string,
  ): Promise<{ bug: BugReportRecord; deduplicated: boolean }> {
    const fingerprint = sha256Hex(
      `${input.source}:${input.context ?? ''}:${input.title}:${input.message.slice(0, 200)}`,
    );

    if (input.source === 'auto') {
      const existing = await this.db.query.bugReports.findFirst({
        where: and(
          eq(bugReports.fingerprint, fingerprint),
          or(
            eq(bugReports.status, 'open'),
            eq(bugReports.status, 'investigating'),
          ),
        ),
      });

      if (existing) {
        const [updated] = await this.db
          .update(bugReports)
          .set({
            occurrenceCount: existing.occurrenceCount + 1,
            lastOccurredAt: new Date(),
            updatedAt: new Date(),
            stackTrace: input.stackTrace ?? existing.stackTrace,
            appVersion: input.appVersion ?? existing.appVersion,
            platform: input.platform ?? existing.platform,
            deviceInfo: input.deviceInfo ?? existing.deviceInfo,
          })
          .where(eq(bugReports.id, existing.id))
          .returning();

        return { bug: updated, deduplicated: true };
      }
    }

    const [created] = await this.db
      .insert(bugReports)
      .values({
        title: input.title,
        message: input.message,
        stackTrace: input.stackTrace ?? null,
        context: input.context ?? null,
        severity: input.severity,
        status: 'open',
        source: input.source,
        appVersion: input.appVersion ?? null,
        platform: input.platform ?? null,
        deviceInfo: input.deviceInfo ?? null,
        userId: userId ?? null,
        userEmail: input.userEmail && input.userEmail.length > 0 ? input.userEmail : null,
        fingerprint,
        occurrenceCount: 1,
      })
      .returning();

    return { bug: created, deduplicated: false };
  }

  async listBugs(query: ListBugsQuery): Promise<BugReportRecord[]> {
    const conditions = [];
    if (query.status !== 'all') {
      conditions.push(eq(bugReports.status, query.status));
    }
    if (query.severity !== 'all') {
      conditions.push(eq(bugReports.severity, query.severity));
    }
    if (query.source !== 'all') {
      conditions.push(eq(bugReports.source, query.source));
    }
    if (query.search && query.search.length > 0) {
      const pattern = `%${query.search}%`;
      conditions.push(
        or(
          ilike(bugReports.title, pattern),
          ilike(bugReports.message, pattern),
          ilike(bugReports.context, pattern),
        )!,
      );
    }

    return this.db
      .select()
      .from(bugReports)
      .where(conditions.length > 0 ? and(...conditions) : undefined)
      .orderBy(desc(bugReports.lastOccurredAt), desc(bugReports.createdAt));
  }

  async updateBug(
    id: string,
    input: UpdateBugReportInput,
  ): Promise<BugReportRecord> {
    const existing = await this.db.query.bugReports.findFirst({
      where: eq(bugReports.id, id),
    });
    if (!existing) {
      throw new AppError(404, 'BUG_NOT_FOUND', 'Bug report not found.');
    }

    const [updated] = await this.db
      .update(bugReports)
      .set({
        status: input.status ?? existing.status,
        severity: input.severity ?? existing.severity,
        adminNotes:
          input.adminNotes === undefined
            ? existing.adminNotes
            : input.adminNotes,
        updatedAt: new Date(),
      })
      .where(eq(bugReports.id, id))
      .returning();

    return updated;
  }

  async deleteBug(id: string): Promise<void> {
    const existing = await this.db.query.bugReports.findFirst({
      where: eq(bugReports.id, id),
    });
    if (!existing) {
      throw new AppError(404, 'BUG_NOT_FOUND', 'Bug report not found.');
    }

    await this.db.delete(bugReports).where(eq(bugReports.id, id));
  }

  async getBugStats(): Promise<{
    total: number;
    open: number;
    investigating: number;
    resolved: number;
    criticalOpen: number;
  }> {
    const [row] = await this.db
      .select({
        total: sql<number>`count(*)::int`,
        open: sql<number>`count(*) filter (where ${bugReports.status} = 'open')::int`,
        investigating: sql<number>`count(*) filter (where ${bugReports.status} = 'investigating')::int`,
        resolved: sql<number>`count(*) filter (where ${bugReports.status} = 'resolved')::int`,
        criticalOpen: sql<number>`count(*) filter (where ${bugReports.severity} = 'critical' and ${bugReports.status} in ('open', 'investigating'))::int`,
      })
      .from(bugReports);

    return (
      row ?? {
        total: 0,
        open: 0,
        investigating: 0,
        resolved: 0,
        criticalOpen: 0,
      }
    );
  }
}
