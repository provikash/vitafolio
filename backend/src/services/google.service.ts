import { OAuth2Client } from 'google-auth-library';
import { AppError } from '../utils/errors.js';

export interface VerifiedGoogleProfile {
  sub: string;
  email: string;
  emailVerified: boolean;
  fullName: string;
  avatarUrl: string | null;
}

export interface GoogleVerifier {
  verifyIdToken(idToken: string): Promise<VerifiedGoogleProfile>;
}

export class GoogleAuthVerifier implements GoogleVerifier {
  private readonly client = new OAuth2Client();

  constructor(private readonly allowedClientIds: string[]) {}

  async verifyIdToken(idToken: string): Promise<VerifiedGoogleProfile> {
    if (this.allowedClientIds.length === 0) {
      throw new AppError(
        503,
        'GOOGLE_NOT_CONFIGURED',
        'Google Sign-In is not configured on the server (GOOGLE_CLIENT_IDS is empty).',
      );
    }

    const ticket = await this.client.verifyIdToken({
      idToken,
      audience: this.allowedClientIds,
    });

    const payload = ticket.getPayload();
    if (!payload || !payload.sub || !payload.email) {
      throw new Error('Google ID token missing required claims');
    }

    return {
      sub: payload.sub,
      email: payload.email.trim().toLowerCase(),
      emailVerified: Boolean(payload.email_verified),
      fullName: payload.name?.trim() || payload.email.split('@')[0] || 'User',
      avatarUrl: payload.picture ?? null,
    };
  }
}
