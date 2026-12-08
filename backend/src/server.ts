import { buildApp } from './app.js';
import { env } from './config/env.js';
import { createDatabase } from './db/index.js';

async function start() {
  const { pool, db } = createDatabase(env.DATABASE_URL);
  const app = await buildApp({ env, db });

  const shutdown = async (signal: string) => {
    app.log.info(`Received ${signal}, shutting down...`);
    await app.close();
    await pool.end();
    process.exit(0);
  };

  process.on('SIGINT', () => void shutdown('SIGINT'));
  process.on('SIGTERM', () => void shutdown('SIGTERM'));

  try {
    await app.listen({ port: env.PORT, host: env.HOST });
  } catch (err) {
    app.log.error(err);
    await pool.end();
    process.exit(1);
  }
}

void start();
