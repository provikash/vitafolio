import 'dotenv/config';
import { z } from 'zod';

const INSECURE_SECRET_MARKERS = [
  'change-this',
  'change-me',
  'local-dev',
  'test-secret',
  'vitafolio-local',
  'secret-key',
];

const envSchema = z
  .object({
    NODE_ENV: z
      .enum(['development', 'test', 'production'])
      .default('development'),
    PORT: z.coerce.number().int().positive().default(3000),
    HOST: z.string().min(1).default('0.0.0.0'),
    TRUST_PROXY: z
      .string()
      .default('false')
      .transform((v) => v === 'true'),
    DATABASE_URL: z.string().min(1),
    JWT_ACCESS_SECRET: z
      .string()
      .min(32, 'JWT_ACCESS_SECRET must be at least 32 characters'),
    JWT_ISSUER: z.string().min(1).default('vitafolio-api'),
    JWT_AUDIENCE: z.string().min(1).default('vitafolio-app'),
    ACCESS_TOKEN_TTL_SECONDS: z.coerce.number().int().positive().default(3600),
    REFRESH_TOKEN_TTL_DAYS: z.coerce.number().int().positive().default(180),
    GOOGLE_CLIENT_IDS: z
      .string()
      .default('')
      .transform((v) =>
        v
          .split(',')
          .map((item) => item.trim())
          .filter(Boolean),
      ),
    CORS_ORIGIN: z.string().default('*'),
    EMAIL_FROM: z
      .string()
      .min(1)
      .default('Vitafolio <no-reply@vitafolio.local>'),
    SMTP_HOST: z.string().default('localhost'),
    SMTP_PORT: z.coerce.number().int().positive().default(1025),
    SMTP_SECURE: z
      .string()
      .default('false')
      .transform((v) => v === 'true'),
    SMTP_USER: z.string().optional().default(''),
    SMTP_PASS: z.string().optional().default(''),
    BREVO_API_KEY: z.string().optional().default(''),
    RESEND_API_KEY: z.string().optional().default(''),
    SUPER_ADMIN_EMAIL: z.string().optional().default(''),
    SUPER_ADMIN_PASSWORD: z.string().optional().default(''),
  })
  .superRefine((val, ctx) => {
    if (val.NODE_ENV !== 'production') {
      return;
    }

    const loweredSecret = val.JWT_ACCESS_SECRET.toLowerCase();
    const hasPlaceholder = INSECURE_SECRET_MARKERS.some((marker) =>
      loweredSecret.includes(marker),
    );
    const uniqueChars = new Set(val.JWT_ACCESS_SECRET).size;
    if (hasPlaceholder || uniqueChars < 10) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        path: ['JWT_ACCESS_SECRET'],
        message:
          'JWT_ACCESS_SECRET must be a strong, rotated random secret in production',
      });
    }

    if (val.CORS_ORIGIN.trim() === '*') {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        path: ['CORS_ORIGIN'],
        message: 'CORS_ORIGIN cannot be "*" in production',
      });
    }

    const isLocalSmtp =
      val.SMTP_HOST === 'localhost' || val.SMTP_HOST === '127.0.0.1';
    if (!val.BREVO_API_KEY && !val.RESEND_API_KEY && isLocalSmtp) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        path: ['SMTP_HOST'],
        message:
          'Production requires BREVO_API_KEY, RESEND_API_KEY, or a non-localhost SMTP_HOST',
      });
    }
  });

export type AppEnv = z.infer<typeof envSchema>;

export function loadEnv(raw: NodeJS.ProcessEnv = process.env): AppEnv {
  return envSchema.parse(raw);
}

export const env = loadEnv();
