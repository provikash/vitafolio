import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import pg from 'pg';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const drizzleDir = path.resolve(__dirname, '..', 'drizzle');
const databaseUrl =
  process.env.DATABASE_URL ??
  'postgresql://vitafolio:vitafolio_dev@localhost:5432/vitafolio';

const journalPath = path.join(drizzleDir, 'meta', '_journal.json');
const journal = JSON.parse(fs.readFileSync(journalPath, 'utf8'));
const firstEntry = journal.entries[0];
if (!firstEntry) {
  throw new Error('No migration entries found in drizzle/meta/_journal.json');
}

const sqlPath = path.join(drizzleDir, `${firstEntry.tag}.sql`);
const sqlText = fs.readFileSync(sqlPath, 'utf8');
const hash = crypto.createHash('sha256').update(sqlText).digest('hex');

const pool = new pg.Pool({ connectionString: databaseUrl });

try {
  const tableCheck = await pool.query(
    `SELECT to_regclass('public.users') AS users_table,
            to_regclass('public.oauth_accounts') AS oauth_table,
            to_regclass('public.refresh_tokens') AS refresh_table,
            to_regclass('public.email_tokens') AS email_table`,
  );

  const row = tableCheck.rows[0];
  if (
    !row.users_table ||
    !row.oauth_table ||
    !row.refresh_table ||
    !row.email_table
  ) {
    throw new Error(
      'Cannot baseline: one or more expected tables do not exist yet. Run `npm run db:migrate` instead.',
    );
  }

  await pool.query('CREATE SCHEMA IF NOT EXISTS "drizzle"');
  await pool.query(`
    CREATE TABLE IF NOT EXISTS "drizzle"."__drizzle_migrations" (
      id SERIAL PRIMARY KEY,
      hash text NOT NULL,
      created_at bigint
    )
  `);

  const existing = await pool.query(
    'SELECT id FROM "drizzle"."__drizzle_migrations" LIMIT 1',
  );
  if (existing.rowCount && existing.rowCount > 0) {
    console.log('Database already has Drizzle migration history; skipping baseline.');
    process.exit(0);
  }

  await pool.query(
    'INSERT INTO "drizzle"."__drizzle_migrations" ("hash", "created_at") VALUES ($1, $2)',
    [hash, firstEntry.when],
  );
  console.log(
    `Safely baselined ${firstEntry.tag} (created_at=${firstEntry.when}) without altering data.`,
  );
} finally {
  await pool.end();
}
