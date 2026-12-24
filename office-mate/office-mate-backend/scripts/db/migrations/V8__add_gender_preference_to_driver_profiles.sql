-- Migration: Add gender_preference column to driver_profiles table
-- Version: V8
-- Description: Adds the gender_preference column to driver_profiles table to support driver-specific gender preferences.

-- Add gender_preference column to driver_profiles
ALTER TABLE driver_profiles ADD COLUMN IF NOT EXISTS gender_preference VARCHAR(20);

-- Add index for gender_preference (optional but good for filtering)
-- CREATE INDEX idx_driver_profiles_gender_pref ON driver_profiles(gender_preference);
