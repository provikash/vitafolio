import { createHash, randomBytes, randomInt } from 'node:crypto';

export function sha256Hex(value: string): string {
  return createHash('sha256').update(value).digest('hex');
}

export function generateOpaqueToken(byteLength = 48): string {
  return randomBytes(byteLength).toString('base64url');
}

export function generateNumericOtp(digits = 6): string {
  const max = 10 ** digits;
  const code = randomInt(0, max);
  return code.toString().padStart(digits, '0');
}

export function normalizeEmail(email: string): string {
  return email.trim().toLowerCase();
}
