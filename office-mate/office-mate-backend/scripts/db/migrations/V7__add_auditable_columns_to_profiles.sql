-- Migration: Add created_by and updated_by columns to auditable tables
-- Version: V7
-- Description: Adds created_by and updated_by columns to tables that extend AuditableEntity (user_accounts, user_profiles, driver_profiles, rider_profiles).

-- Add columns to user_accounts
ALTER TABLE user_accounts ADD COLUMN IF NOT EXISTS created_by VARCHAR(50);
ALTER TABLE user_accounts ADD COLUMN IF NOT EXISTS updated_by VARCHAR(50);

-- Add columns to user_profiles
ALTER TABLE user_profiles ADD COLUMN IF NOT EXISTS created_by VARCHAR(50);
ALTER TABLE user_profiles ADD COLUMN IF NOT EXISTS updated_by VARCHAR(50);

-- Add columns to driver_profiles
ALTER TABLE driver_profiles ADD COLUMN IF NOT EXISTS created_by VARCHAR(50);
ALTER TABLE driver_profiles ADD COLUMN IF NOT EXISTS updated_by VARCHAR(50);

-- Add columns to rider_profiles
ALTER TABLE rider_profiles ADD COLUMN IF NOT EXISTS created_by VARCHAR(50);
ALTER TABLE rider_profiles ADD COLUMN IF NOT EXISTS updated_by VARCHAR(50);
