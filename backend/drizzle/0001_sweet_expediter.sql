CREATE TYPE "public"."bug_severity" AS ENUM('low', 'medium', 'high', 'critical');--> statement-breakpoint
CREATE TYPE "public"."bug_source" AS ENUM('auto', 'user');--> statement-breakpoint
CREATE TYPE "public"."bug_status" AS ENUM('open', 'investigating', 'resolved', 'dismissed');--> statement-breakpoint
CREATE TYPE "public"."template_category" AS ENUM('ats', 'professional', 'executive', 'academic');--> statement-breakpoint
CREATE TYPE "public"."user_role" AS ENUM('user', 'super_admin');--> statement-breakpoint
CREATE TABLE "bug_reports" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"title" text NOT NULL,
	"message" text NOT NULL,
	"stack_trace" text,
	"context" text,
	"severity" "bug_severity" DEFAULT 'medium' NOT NULL,
	"status" "bug_status" DEFAULT 'open' NOT NULL,
	"source" "bug_source" DEFAULT 'auto' NOT NULL,
	"app_version" text,
	"platform" text,
	"device_info" text,
	"user_id" uuid,
	"user_email" text,
	"admin_notes" text,
	"fingerprint" text,
	"occurrence_count" integer DEFAULT 1 NOT NULL,
	"last_occurred_at" timestamp with time zone DEFAULT now() NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "resume_templates" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid() NOT NULL,
	"slug" text NOT NULL,
	"name" text NOT NULL,
	"description" text NOT NULL,
	"category" "template_category" DEFAULT 'professional' NOT NULL,
	"ats_rating" integer DEFAULT 5 NOT NULL,
	"accent_color_hex" text DEFAULT '#1565C0' NOT NULL,
	"base_renderer" text DEFAULT 'modern' NOT NULL,
	"layout_config" jsonb,
	"preview_image_base64" text NOT NULL,
	"preview_mime_type" text DEFAULT 'image/png' NOT NULL,
	"is_active" boolean DEFAULT true NOT NULL,
	"is_default" boolean DEFAULT false NOT NULL,
	"requires_profile_image" boolean DEFAULT false NOT NULL,
	"version" integer DEFAULT 1 NOT NULL,
	"created_by" uuid,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
ALTER TABLE "users" ADD COLUMN "role" "user_role" DEFAULT 'user' NOT NULL;--> statement-breakpoint
ALTER TABLE "bug_reports" ADD CONSTRAINT "bug_reports_user_id_users_id_fk" FOREIGN KEY ("user_id") REFERENCES "public"."users"("id") ON DELETE set null ON UPDATE no action;--> statement-breakpoint
ALTER TABLE "resume_templates" ADD CONSTRAINT "resume_templates_created_by_users_id_fk" FOREIGN KEY ("created_by") REFERENCES "public"."users"("id") ON DELETE set null ON UPDATE no action;--> statement-breakpoint
CREATE INDEX "bug_reports_status_idx" ON "bug_reports" USING btree ("status");--> statement-breakpoint
CREATE INDEX "bug_reports_severity_idx" ON "bug_reports" USING btree ("severity");--> statement-breakpoint
CREATE INDEX "bug_reports_fingerprint_idx" ON "bug_reports" USING btree ("fingerprint");--> statement-breakpoint
CREATE UNIQUE INDEX "resume_templates_slug_unique_idx" ON "resume_templates" USING btree ("slug");--> statement-breakpoint
CREATE INDEX "resume_templates_active_idx" ON "resume_templates" USING btree ("is_active");