-- Migration: Update audit_logs table to match AuditLog entity
-- Version: V5
-- Description: Renames columns and adds missing fields to align with the AuditLog JPA entity definition.

-- Rename primary key column
ALTER TABLE audit_logs RENAME COLUMN log_id TO audit_id;

-- Rename timestamp column
ALTER TABLE audit_logs RENAME COLUMN created_at TO timestamp;

-- Add missing columns expected by the entity
ALTER TABLE audit_logs ADD COLUMN field_name VARCHAR(100);
ALTER TABLE audit_logs ADD COLUMN old_value TEXT;
ALTER TABLE audit_logs ADD COLUMN new_value TEXT;
ALTER TABLE audit_logs ADD COLUMN session_id VARCHAR(100);
ALTER TABLE audit_logs ADD COLUMN reason VARCHAR(200);

-- Update indexes to match new column names if necessary (Postgres handles rename, but we might want to standardize names)
-- idx_audit_logs_created will automatically point to timestamp column
