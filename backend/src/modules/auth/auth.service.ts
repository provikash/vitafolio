import { randomUUID } from 'node:crypto';
import { and, eq, gt, isNull } from 'drizzle-orm';
import type { AppEnv } from '../../config/env.js';
import type { Database } from '../../db/index.js';
import {
  emailTokens,
  oauthAccounts,
  refreshTokens,
  users,
  type UserRecord,
} from '../../db/schema.js';
import type { GoogleVerifier } from '../../services/google.service.js';
import type { MailerService } from '../../services/mailer.service.js';
import { hashPassword, verifyPassword } from '../../services/password.service.js';
import type { TokenService } from '../../services/token.service.js';
import {
  generateNumericOtp,
  generateOpaqueToken,
  normalizeEmail,
  sha256Hex,
} from '../../utils/crypto.js';
import { AppError } from '../../utils/errors.js';
import type {
  ForgotPasswordInput,
  GoogleLoginInput,
  LoginInput,
  LogoutInput,
  RefreshInput,
  RegisterInput,
  ResendVerificationInput,
  ResetPasswordInput,
  UpdateProfileInput,
  VerifyEmailInput,
} from './auth.schemas.js';

export interface PublicUser {
  id: string;
  email: string;
  fullName: string;
  avatarUrl: string | null;
  role: 'user' | 'super_admin';
  emailVerified: boolean;
  hasPassword: boolean;
  providers: string[];
}

export interface AuthSessionResult {
  accessToken: string;
  refreshToken: string;
  expiresInSeconds: number;
  user: PublicUser;
}

const OTP_TTL_MS = 15 * 60 * 1000;
const DUMMY_ARGON2_HASH =
  '$argon2id$v=19$m=65536,t=3,p=1$c29tZXNhbHRmb3JkdW1teQ$6b+qP1W7J2Y+qQ7Y7Z7Y7Z7Y7Z7Y7Z7Y7Z7Y7Z7Y7Z8';

export class AuthService {
  constructor(
    private readonly db: Database,
    private readonly env: AppEnv,
    private readonly tokenService: TokenService,
    private readonly googleVerifier: GoogleVerifier,
    private readonly mailer: MailerService,
  ) {}

  async register(input: RegisterInput): Promise<{
    requiresVerification: true;
    email: string;
    message: string;
  }> {
    const email = normalizeEmail(input.email);
    const fullName = input.fullName.trim();
    const passwordHash = await hashPassword(input.password);

    const existing = await this.db.query.users.findFirst({
      where: eq(users.email, email),
    });

    let userId: string;
    if (existing) {
      if (existing.emailVerifiedAt) {
        throw new AppError(
          409,
          'EMAIL_ALREADY_REGISTERED',
          'An account with this email already exists. Please sign in.',
        );
      }
      // Allow re-registering an unverified account by updating credentials and sending a fresh OTP.
      const [updated] = await this.db
        .update(users)
        .set({
          fullName,
          passwordHash,
          updatedAt: new Date(),
        })
        .where(eq(users.id, existing.id))
        .returning({ id: users.id });
      userId = updated.id;
    } else {
      const [created] = await this.db
        .insert(users)
        .values({
          email,
          fullName,
          passwordHash,
        })
        .returning({ id: users.id });
      userId = created.id;
    }

    const otp = await this.createEmailOtp(userId, 'verify_email');
    await this.mailer.sendVerificationOtp(email, fullName, otp);

    return {
      requiresVerification: true,
      email,
      message: 'Verification code sent to your email.',
    };
  }

  async resendVerification(
    input: ResendVerificationInput,
  ): Promise<{ message: string }> {
    const email = normalizeEmail(input.email);
    const user = await this.db.query.users.findFirst({
      where: eq(users.email, email),
    });

    if (user && !user.emailVerifiedAt) {
      const otp = await this.createEmailOtp(user.id, 'verify_email');
      await this.mailer.sendVerificationOtp(email, user.fullName, otp);
    }

    return {
      message:
        'If an unverified account exists for this email, a new verification code has been sent.',
    };
  }

  async verifyEmail(input: VerifyEmailInput): Promise<AuthSessionResult> {
    const email = normalizeEmail(input.email);
    const user = await this.db.query.users.findFirst({
      where: eq(users.email, email),
    });

    if (!user) {
      throw new AppError(400, 'INVALID_OTP', 'Invalid or expired verification code.');
    }

    const tokenHash = this.hashEmailOtp(user.id, input.otp);
    const now = new Date();

    const verifiedUser = await this.db.transaction(async (tx) => {
      const tokenRow = await tx.query.emailTokens.findFirst({
        where: and(
          eq(emailTokens.userId, user.id),
          eq(emailTokens.type, 'verify_email'),
          eq(emailTokens.tokenHash, tokenHash),
          isNull(emailTokens.usedAt),
          gt(emailTokens.expiresAt, now),
        ),
      });

      if (!tokenRow) {
        throw new AppError(
          400,
          'INVALID_OTP',
          'Invalid or expired verification code.',
        );
      }

      await tx
        .update(emailTokens)
        .set({ usedAt: now })
        .where(eq(emailTokens.id, tokenRow.id));

      const [updatedUser] = await tx
        .update(users)
        .set({
          emailVerifiedAt: user.emailVerifiedAt ?? now,
          updatedAt: now,
        })
        .where(eq(users.id, user.id))
        .returning();

      return updatedUser;
    });

    return this.issueSession(verifiedUser, input.deviceInfo);
  }

  async login(input: LoginInput): Promise<AuthSessionResult> {
    const email = normalizeEmail(input.email);
    const user = await this.db.query.users.findFirst({
      where: eq(users.email, email),
    });

    if (!user || !user.passwordHash) {
      // Mitigate timing discrepancy when account does not exist or has no password.
      await verifyPassword(DUMMY_ARGON2_HASH, input.password);
      throw new AppError(
        401,
        'INVALID_CREDENTIALS',
        'Invalid email or password.',
      );
    }

    const validPassword = await verifyPassword(user.passwordHash, input.password);
    if (!validPassword) {
      throw new AppError(
        401,
        'INVALID_CREDENTIALS',
        'Invalid email or password.',
      );
    }

    if (!user.emailVerifiedAt) {
      throw new AppError(
        403,
        'EMAIL_NOT_VERIFIED',
        'Please verify your email address before signing in.',
      );
    }

    return this.issueSession(user, input.deviceInfo);
  }

  async googleLogin(input: GoogleLoginInput): Promise<AuthSessionResult> {
    let profile;
    try {
      profile = await this.googleVerifier.verifyIdToken(input.idToken);
    } catch (error) {
      throw new AppError(
        401,
        'INVALID_GOOGLE_TOKEN',
        error instanceof Error ? error.message : 'Invalid Google ID token.',
      );
    }

    if (!profile.emailVerified) {
      throw new AppError(
        403,
        'GOOGLE_EMAIL_NOT_VERIFIED',
        'Your Google account email must be verified.',
      );
    }

    const user = await this.db.transaction(async (tx) => {
      const existingOAuth = await tx.query.oauthAccounts.findFirst({
        where: and(
          eq(oauthAccounts.provider, 'google'),
          eq(oauthAccounts.providerUserId, profile.sub),
        ),
      });

      if (existingOAuth) {
        const linkedUser = await tx.query.users.findFirst({
          where: eq(users.id, existingOAuth.userId),
        });
        if (!linkedUser) {
          throw new AppError(404, 'USER_NOT_FOUND', 'Linked user not found.');
        }
        return linkedUser;
      }

      const existingByEmail = await tx.query.users.findFirst({
        where: eq(users.email, profile.email),
      });

      if (existingByEmail) {
        if (!existingByEmail.emailVerifiedAt) {
          throw new AppError(
            409,
            'ACCOUNT_REQUIRES_VERIFICATION',
            'An unverified account exists for this email. Verify your email first before linking Google.',
          );
        }

        await tx.insert(oauthAccounts).values({
          userId: existingByEmail.id,
          provider: 'google',
          providerUserId: profile.sub,
        });

        if (!existingByEmail.avatarUrl && profile.avatarUrl) {
          const [updated] = await tx
            .update(users)
            .set({ avatarUrl: profile.avatarUrl, updatedAt: new Date() })
            .where(eq(users.id, existingByEmail.id))
            .returning();
          return updated;
        }
        return existingByEmail;
      }

      const [newUser] = await tx
        .insert(users)
        .values({
          email: profile.email,
          emailVerifiedAt: new Date(),
          passwordHash: null,
          fullName: profile.fullName,
          avatarUrl: profile.avatarUrl,
        })
        .returning();

      await tx.insert(oauthAccounts).values({
        userId: newUser.id,
        provider: 'google',
        providerUserId: profile.sub,
      });

      return newUser;
    });

    return this.issueSession(user, input.deviceInfo);
  }

  async refresh(input: RefreshInput): Promise<AuthSessionResult> {
    const tokenHash = sha256Hex(input.refreshToken);
    const now = new Date();

    const existingToken = await this.db.query.refreshTokens.findFirst({
      where: eq(refreshTokens.tokenHash, tokenHash),
    });

    if (!existingToken) {
      throw new AppError(401, 'INVALID_REFRESH_TOKEN', 'Invalid refresh token.');
    }

    if (existingToken.revokedAt) {
      // Refresh token reuse detected: revoke entire token family immediately.
      await this.db
        .update(refreshTokens)
        .set({ revokedAt: now })
        .where(
          and(
            eq(refreshTokens.familyId, existingToken.familyId),
            isNull(refreshTokens.revokedAt),
          ),
        );
      throw new AppError(
        401,
        'REFRESH_TOKEN_REUSED',
        'Session revoked due to token reuse. Please sign in again.',
      );
    }

    if (existingToken.expiresAt <= now) {
      await this.db
        .update(refreshTokens)
        .set({ revokedAt: now })
        .where(eq(refreshTokens.id, existingToken.id));
      throw new AppError(401, 'REFRESH_TOKEN_EXPIRED', 'Refresh token expired.');
    }

    const user = await this.db.query.users.findFirst({
      where: eq(users.id, existingToken.userId),
    });
    if (!user) {
      throw new AppError(401, 'USER_NOT_FOUND', 'User no longer exists.');
    }

    await this.db
      .update(refreshTokens)
      .set({ revokedAt: now })
      .where(eq(refreshTokens.id, existingToken.id));

    return this.issueSession(
      user,
      input.deviceInfo ?? existingToken.deviceInfo ?? undefined,
      existingToken.familyId,
    );
  }

  async logout(input: LogoutInput): Promise<{ message: string }> {
    const tokenHash = sha256Hex(input.refreshToken);
    await this.db
      .update(refreshTokens)
      .set({ revokedAt: new Date() })
      .where(
        and(
          eq(refreshTokens.tokenHash, tokenHash),
          isNull(refreshTokens.revokedAt),
        ),
      );

    return { message: 'Signed out successfully.' };
  }

  async logoutAll(userId: string): Promise<{ message: string }> {
    await this.db
      .update(refreshTokens)
      .set({ revokedAt: new Date() })
      .where(
        and(eq(refreshTokens.userId, userId), isNull(refreshTokens.revokedAt)),
      );

    return { message: 'Signed out from all devices.' };
  }

  async forgotPassword(
    input: ForgotPasswordInput,
  ): Promise<{ message: string }> {
    const email = normalizeEmail(input.email);
    const user = await this.db.query.users.findFirst({
      where: eq(users.email, email),
    });

    if (user && user.emailVerifiedAt) {
      const otp = await this.createEmailOtp(user.id, 'reset_password');
      await this.mailer.sendPasswordResetOtp(email, user.fullName, otp);
    }

    return {
      message:
        'If an account exists for that email, a password reset code has been sent.',
    };
  }

  async resetPassword(input: ResetPasswordInput): Promise<{ message: string }> {
    const email = normalizeEmail(input.email);
    const user = await this.db.query.users.findFirst({
      where: eq(users.email, email),
    });

    if (!user) {
      throw new AppError(400, 'INVALID_OTP', 'Invalid or expired reset code.');
    }

    const tokenHash = this.hashEmailOtp(user.id, input.otp);
    const now = new Date();
    const newPasswordHash = await hashPassword(input.newPassword);

    await this.db.transaction(async (tx) => {
      const tokenRow = await tx.query.emailTokens.findFirst({
        where: and(
          eq(emailTokens.userId, user.id),
          eq(emailTokens.type, 'reset_password'),
          eq(emailTokens.tokenHash, tokenHash),
          isNull(emailTokens.usedAt),
          gt(emailTokens.expiresAt, now),
        ),
      });

      if (!tokenRow) {
        throw new AppError(400, 'INVALID_OTP', 'Invalid or expired reset code.');
      }

      await tx
        .update(emailTokens)
        .set({ usedAt: now })
        .where(eq(emailTokens.id, tokenRow.id));

      await tx
        .update(users)
        .set({ passwordHash: newPasswordHash, updatedAt: now })
        .where(eq(users.id, user.id));

      await tx
        .update(refreshTokens)
        .set({ revokedAt: now })
        .where(
          and(
            eq(refreshTokens.userId, user.id),
            isNull(refreshTokens.revokedAt),
          ),
        );
    });

    return { message: 'Password updated successfully. Please sign in.' };
  }

  async getMe(userId: string): Promise<PublicUser> {
    const user = await this.db.query.users.findFirst({
      where: eq(users.id, userId),
    });

    if (!user) {
      throw new AppError(404, 'USER_NOT_FOUND', 'User not found.');
    }

    return this.toPublicUser(user);
  }

  async updateProfile(
    userId: string,
    input: UpdateProfileInput,
  ): Promise<PublicUser> {
    const user = await this.db.query.users.findFirst({
      where: eq(users.id, userId),
    });

    if (!user) {
      throw new AppError(404, 'USER_NOT_FOUND', 'User not found.');
    }

    let nextPasswordHash = user.passwordHash;
    if (input.newPassword !== undefined) {
      if (user.passwordHash) {
        if (!input.currentPassword) {
          throw new AppError(
            400,
            'CURRENT_PASSWORD_REQUIRED',
            'Please enter your current password to set a new password.',
          );
        }
        const valid = await verifyPassword(
          user.passwordHash,
          input.currentPassword,
        );
        if (!valid) {
          throw new AppError(
            401,
            'INVALID_CURRENT_PASSWORD',
            'Current password is incorrect.',
          );
        }
      }
      nextPasswordHash = await hashPassword(input.newPassword);
    }

    const [updated] = await this.db
      .update(users)
      .set({
        fullName: input.fullName?.trim() || user.fullName,
        passwordHash: nextPasswordHash,
        updatedAt: new Date(),
      })
      .where(eq(users.id, userId))
      .returning();

    return this.toPublicUser(updated);
  }

  private async createEmailOtp(
    userId: string,
    type: 'verify_email' | 'reset_password',
  ): Promise<string> {
    const otp = generateNumericOtp(6);
    const tokenHash = this.hashEmailOtp(userId, otp);
    const now = new Date();
    const expiresAt = new Date(now.getTime() + OTP_TTL_MS);

    await this.db.transaction(async (tx) => {
      // Invalidate previous active tokens of this type for the user.
      await tx
        .update(emailTokens)
        .set({ usedAt: now })
        .where(
          and(
            eq(emailTokens.userId, userId),
            eq(emailTokens.type, type),
            isNull(emailTokens.usedAt),
          ),
        );

      await tx.insert(emailTokens).values({
        userId,
        tokenHash,
        type,
        expiresAt,
      });
    });

    return otp;
  }

  private hashEmailOtp(userId: string, otp: string): string {
    return sha256Hex(`${userId}:${otp.trim()}`);
  }

  private async issueSession(
    user: UserRecord,
    deviceInfo?: string,
    existingFamilyId?: string,
  ): Promise<AuthSessionResult> {
    const accessToken = await this.tokenService.signAccessToken({
      sub: user.id,
      email: user.email,
    });

    const rawRefreshToken = generateOpaqueToken(48);
    const refreshExpiresAt = new Date(
      Date.now() + this.env.REFRESH_TOKEN_TTL_DAYS * 24 * 60 * 60 * 1000,
    );

    await this.db.insert(refreshTokens).values({
      userId: user.id,
      tokenHash: sha256Hex(rawRefreshToken),
      familyId: existingFamilyId ?? randomUUID(),
      deviceInfo: deviceInfo ?? null,
      expiresAt: refreshExpiresAt,
    });

    return {
      accessToken,
      refreshToken: rawRefreshToken,
      expiresInSeconds: this.env.ACCESS_TOKEN_TTL_SECONDS,
      user: await this.toPublicUser(user),
    };
  }

  private async toPublicUser(user: UserRecord): Promise<PublicUser> {
    const linked = await this.db
      .select({ provider: oauthAccounts.provider })
      .from(oauthAccounts)
      .where(eq(oauthAccounts.userId, user.id));

    return {
      id: user.id,
      email: user.email,
      fullName: user.fullName,
      avatarUrl: user.avatarUrl,
      role: user.role,
      emailVerified: Boolean(user.emailVerifiedAt),
      hasPassword: Boolean(user.passwordHash),
      providers: linked.map((row) => row.provider),
    };
  }

  async ensureSuperAdminSeeded(): Promise<void> {
    const rawEmail =
      this.env.SUPER_ADMIN_EMAIL.trim() ||
      (this.env.NODE_ENV === 'development' ? 'admin@vitafolio.local' : '');
    const rawPassword =
      this.env.SUPER_ADMIN_PASSWORD ||
      (this.env.NODE_ENV === 'development' ? 'Admin@123456' : '');

    if (!rawEmail || !rawPassword) {
      return;
    }

    const email = normalizeEmail(rawEmail);
    const existing = await this.db.query.users.findFirst({
      where: eq(users.email, email),
    });

    if (existing) {
      if (existing.role !== 'super_admin' || !existing.emailVerifiedAt) {
        await this.db
          .update(users)
          .set({
            role: 'super_admin',
            emailVerifiedAt: existing.emailVerifiedAt ?? new Date(),
            updatedAt: new Date(),
          })
          .where(eq(users.id, existing.id));
      }
      return;
    }

    const passwordHash = await hashPassword(rawPassword);
    await this.db.insert(users).values({
      email,
      fullName: 'Vitafolio Super Admin',
      passwordHash,
      role: 'super_admin',
      emailVerifiedAt: new Date(),
    });
  }
}
