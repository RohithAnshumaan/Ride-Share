-- Migration: Create location_shares table
-- Version: V11
-- Description: Creates the location_shares table for real-time location sharing as defined in LocationShare entity.

CREATE TABLE location_shares (
    share_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES user_accounts(user_id) ON DELETE CASCADE,
    ride_id UUID,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    current_latitude DOUBLE PRECISION,
    current_longitude DOUBLE PRECISION,
    last_location_update TIMESTAMP,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ended_at TIMESTAMP,
    share_token VARCHAR(100) UNIQUE
);

-- Indexes for performance
CREATE INDEX idx_location_shares_user ON location_shares(user_id);
CREATE INDEX idx_location_shares_ride ON location_shares(ride_id);
CREATE INDEX idx_location_shares_status ON location_shares(is_active);

COMMENT ON TABLE location_shares IS 'Tracks real-time location sharing sessions for users';
