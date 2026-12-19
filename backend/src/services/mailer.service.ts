import nodemailer, { type Transporter } from 'nodemailer';
import type { AppEnv } from '../config/env.js';
import { AppError } from '../utils/errors.js';

export interface MailMessage {
  to: string;
  subject: string;
  text: string;
  html: string;
}

export interface MailerService {
  sendVerificationOtp(email: string, fullName: string, otp: string): Promise<void>;
  sendPasswordResetOtp(email: string, fullName: string, otp: string): Promise<void>;
}

export class AppMailerService implements MailerService {
  private readonly transporter: Transporter;

  constructor(private readonly env: AppEnv) {
    this.transporter = nodemailer.createTransport({
      host: env.SMTP_HOST,
      port: env.SMTP_PORT,
      secure: env.SMTP_SECURE,
      auth:
        env.SMTP_USER && env.SMTP_PASS
          ? { user: env.SMTP_USER, pass: env.SMTP_PASS }
          : undefined,
    });
  }

  async sendVerificationOtp(
    email: string,
    fullName: string,
    otp: string,
  ): Promise<void> {
    const subject = 'Verify your Vitafolio email';
    const text = `Hi ${fullName},\n\nYour Vitafolio verification code is: ${otp}\n\nThis code expires in 15 minutes.`;
    const html = `
      <div style="font-family: sans-serif; line-height: 1.5; max-width: 480px;">
        <h2>Verify your Vitafolio email</h2>
        <p>Hi ${escapeHtml(fullName)},</p>
        <p>Use this 6-digit verification code in the Vitafolio app:</p>
        <p style="font-size: 28px; font-weight: bold; letter-spacing: 6px; margin: 16px 0;">${escapeHtml(otp)}</p>
        <p>This code expires in 15 minutes. If you didn't request this, you can safely ignore this email.</p>
      </div>
    `;
    await this.send({ to: email, subject, text, html });
  }

  async sendPasswordResetOtp(
    email: string,
    fullName: string,
    otp: string,
  ): Promise<void> {
    const subject = 'Reset your Vitafolio password';
    const text = `Hi ${fullName},\n\nYour Vitafolio password reset code is: ${otp}\n\nThis code expires in 15 minutes.`;
    const html = `
      <div style="font-family: sans-serif; line-height: 1.5; max-width: 480px;">
        <h2>Reset your Vitafolio password</h2>
        <p>Hi ${escapeHtml(fullName)},</p>
        <p>Use this 6-digit code to reset your password:</p>
        <p style="font-size: 28px; font-weight: bold; letter-spacing: 6px; margin: 16px 0;">${escapeHtml(otp)}</p>
        <p>This code expires in 15 minutes. If you didn't request a password reset, you can safely ignore this email.</p>
      </div>
    `;
    await this.send({ to: email, subject, text, html });
  }

  private async send(message: MailMessage): Promise<void> {
    if (this.env.BREVO_API_KEY) {
      const sender = parseEmailAddress(this.env.EMAIL_FROM);
      const response = await fetch('https://api.brevo.com/v3/smtp/email', {
        method: 'POST',
        headers: {
          'api-key': this.env.BREVO_API_KEY,
          'Content-Type': 'application/json',
          Accept: 'application/json',
        },
        body: JSON.stringify({
          sender,
          to: [{ email: message.to }],
          subject: message.subject,
          textContent: message.text,
          htmlContent: message.html,
        }),
      });

      if (!response.ok) {
        const body = await response.text();
        throw new AppError(
          502,
          'EMAIL_DELIVERY_FAILED',
          `Brevo email delivery failed (${response.status}): ${body}`,
        );
      }
      return;
    }

    if (this.env.RESEND_API_KEY) {
      const response = await fetch('https://api.resend.com/emails', {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${this.env.RESEND_API_KEY}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          from: this.env.EMAIL_FROM,
          to: [message.to],
          subject: message.subject,
          text: message.text,
          html: message.html,
        }),
      });

      if (!response.ok) {
        const body = await response.text();
        if (
          response.status === 403 &&
          body.toLowerCase().includes('only send testing emails to your own email')
        ) {
          throw new AppError(
            403,
            'EMAIL_SANDBOX_RESTRICTION',
            'Resend sandbox mode only allows sending OTPs to your own Resend account email. Verify a domain in Resend to send to other emails.',
          );
        }
        throw new AppError(
          502,
          'EMAIL_DELIVERY_FAILED',
          `Email delivery failed (${response.status}). Check RESEND_API_KEY and EMAIL_FROM.`,
        );
      }
      return;
    }

    try {
      await this.transporter.sendMail({
        from: this.env.EMAIL_FROM,
        to: message.to,
        subject: message.subject,
        text: message.text,
        html: message.html,
      });
    } catch {
      throw new AppError(
        502,
        'EMAIL_DELIVERY_FAILED',
        'Unable to send verification email via SMTP. Configure RESEND_API_KEY or SMTP settings.',
      );
    }
  }
}

function parseEmailAddress(raw: string): { name?: string; email: string } {
  const match = /^(.*?)<([^>]+)>$/.exec(raw.trim());
  if (match) {
    const name = match[1].trim().replace(/^["']|["']$/g, '');
    const email = match[2].trim();
    return name ? { name, email } : { email };
  }
  return { email: raw.trim() };
}

function escapeHtml(input: string): string {
  return input
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}
