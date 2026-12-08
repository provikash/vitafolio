import { jwtVerify, SignJWT } from 'jose';
import type { AppEnv } from '../config/env.js';

export interface AccessTokenPayload {
  sub: string;
  email: string;
}

export class TokenService {
  private readonly secretKey: Uint8Array;

  constructor(private readonly env: AppEnv) {
    this.secretKey = new TextEncoder().encode(env.JWT_ACCESS_SECRET);
  }

  async signAccessToken(payload: AccessTokenPayload): Promise<string> {
    return new SignJWT({ email: payload.email })
      .setProtectedHeader({ alg: 'HS256', typ: 'JWT' })
      .setSubject(payload.sub)
      .setIssuer(this.env.JWT_ISSUER)
      .setAudience(this.env.JWT_AUDIENCE)
      .setIssuedAt()
      .setExpirationTime(`${this.env.ACCESS_TOKEN_TTL_SECONDS}s`)
      .sign(this.secretKey);
  }

  async verifyAccessToken(token: string): Promise<AccessTokenPayload> {
    const { payload } = await jwtVerify(token, this.secretKey, {
      algorithms: ['HS256'],
      issuer: this.env.JWT_ISSUER,
      audience: this.env.JWT_AUDIENCE,
      requiredClaims: ['sub', 'email'],
    });

    if (typeof payload.sub !== 'string' || typeof payload.email !== 'string') {
      throw new Error('Invalid access token claims');
    }

    return {
      sub: payload.sub,
      email: payload.email,
    };
  }
}
