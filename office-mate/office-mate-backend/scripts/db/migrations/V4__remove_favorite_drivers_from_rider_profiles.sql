-- Migration: Remove favorite_drivers column from rider_profiles table
-- Version: V4
-- Description: Removes the favorite_drivers column from rider_profiles as this functionality has been moved to a separate service/table or is no longer needed in this format.

-- Remove favorite_drivers column from rider_profiles table
ALTER TABLE rider_profiles DROP COLUMN IF EXISTS favorite_drivers;
