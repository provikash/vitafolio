import { OAuth2Client } from 'google-auth-library';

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
      throw new Error('Google OAuth client IDs are not configured on the server');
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
