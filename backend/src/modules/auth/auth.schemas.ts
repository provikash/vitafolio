import { z } from 'zod';

const emailSchema = z.string().trim().email('Valid email is required').max(255);

const passwordSchema = z
  .string()
  .min(8, 'Password must be at least 8 characters')
  .max(128, 'Password cannot exceed 128 characters')
  .regex(/[A-Za-z]/, 'Password must contain at least one letter')
  .regex(/[0-9]/, 'Password must contain at least one number');

const otpSchema = z
  .string()
  .trim()
  .regex(/^\d{6}$/, 'Verification code must be 6 digits');

export const registerSchema = z.object({
  fullName: z.string().trim().min(2, 'Full name is required').max(80),
  email: emailSchema,
  password: passwordSchema,
});

export const verifyEmailSchema = z.object({
  email: emailSchema,
  otp: otpSchema,
  deviceInfo: z.string().trim().max(200).optional(),
});

export const resendVerificationSchema = z.object({
  email: emailSchema,
});

export const loginSchema = z.object({
  email: emailSchema,
  password: z.string().min(1, 'Password is required').max(128),
  deviceInfo: z.string().trim().max(200).optional(),
});

export const googleLoginSchema = z.object({
  idToken: z
    .string()
    .trim()
    .min(10, 'Google ID token is required')
    .max(4096, 'Google ID token is too large'),
  deviceInfo: z.string().trim().max(200).optional(),
});

export const refreshSchema = z.object({
  refreshToken: z
    .string()
    .trim()
    .min(16, 'Refresh token is required')
    .max(512, 'Refresh token is invalid'),
  deviceInfo: z.string().trim().max(200).optional(),
});

export const logoutSchema = z.object({
  refreshToken: z
    .string()
    .trim()
    .min(16, 'Refresh token is required')
    .max(512, 'Refresh token is invalid'),
});

export const forgotPasswordSchema = z.object({
  email: emailSchema,
});

export const resetPasswordSchema = z.object({
  email: emailSchema,
  otp: otpSchema,
  newPassword: passwordSchema,
});

export const updateProfileSchema = z
  .object({
    fullName: z.string().trim().min(2, 'Full name must be at least 2 characters').max(80).optional(),
    currentPassword: z.string().min(1).max(128).optional(),
    newPassword: passwordSchema.optional(),
  })
  .refine(
    (data) => data.fullName !== undefined || data.newPassword !== undefined,
    { message: 'Provide fullName or newPassword to update.' },
  );

export type RegisterInput = z.infer<typeof registerSchema>;
export type VerifyEmailInput = z.infer<typeof verifyEmailSchema>;
export type ResendVerificationInput = z.infer<typeof resendVerificationSchema>;
export type LoginInput = z.infer<typeof loginSchema>;
export type GoogleLoginInput = z.infer<typeof googleLoginSchema>;
export type RefreshInput = z.infer<typeof refreshSchema>;
export type LogoutInput = z.infer<typeof logoutSchema>;
export type ForgotPasswordInput = z.infer<typeof forgotPasswordSchema>;
export type ResetPasswordInput = z.infer<typeof resetPasswordSchema>;
export type UpdateProfileInput = z.infer<typeof updateProfileSchema>;
