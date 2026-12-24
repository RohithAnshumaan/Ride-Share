-- Migration: Update email_change_audit_logs table to match EmailChangeAuditLog entity
-- Version: V9
-- Description: Renames columns and adds missing fields to align with the EmailChangeAuditLog JPA entity definition.

-- Rename primary key column
ALTER TABLE email_change_audit_logs RENAME COLUMN log_id TO audit_id;

-- Rename timestamp column
ALTER TABLE email_change_audit_logs RENAME COLUMN created_at TO changed_at;

-- Add missing columns expected by the entity
ALTER TABLE email_change_audit_logs ADD COLUMN change_type VARCHAR(20) NOT NULL DEFAULT 'UPDATE';
ALTER TABLE email_change_audit_logs ADD COLUMN user_agent VARCHAR(500);
ALTER TABLE email_change_audit_logs ADD COLUMN mobile_otp_verified BOOLEAN DEFAULT FALSE;
ALTER TABLE email_change_audit_logs ADD COLUMN email_otp_verified BOOLEAN DEFAULT FALSE;
ALTER TABLE email_change_audit_logs ADD COLUMN status VARCHAR(20) NOT NULL DEFAULT 'INITIATED';
ALTER TABLE email_change_audit_logs ADD COLUMN notes VARCHAR(1000);

-- Adjust column length for change_reason if needed (V1 says 255, entity says 500)
ALTER TABLE email_change_audit_logs ALTER COLUMN change_reason TYPE VARCHAR(500);

-- Update index for renamed column
DROP INDEX IF EXISTS idx_email_change_logs_created;
CREATE INDEX idx_email_audit_timestamp ON email_change_audit_logs(changed_at);
