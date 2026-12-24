-- Migration: Create favorite_drivers table
-- Version: V10
-- Description: Creates the favorite_drivers table to link riders to their preferred drivers, as defined in FavoriteDriver entity.

CREATE TABLE favorite_drivers (
    favorite_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    rider_id UUID NOT NULL REFERENCES user_accounts(user_id) ON DELETE CASCADE,
    driver_id UUID NOT NULL REFERENCES user_accounts(user_id) ON DELETE CASCADE,
    added_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    notify_on_rides BOOLEAN DEFAULT TRUE,
    
    -- AuditableEntity columns
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_by VARCHAR(50),
    updated_by VARCHAR(50),

    CONSTRAINT uk_rider_driver UNIQUE (rider_id, driver_id)
);

-- Indexes for performance
CREATE INDEX idx_favorites_rider ON favorite_drivers(rider_id);
CREATE INDEX idx_favorites_driver ON favorite_drivers(driver_id);

COMMENT ON TABLE favorite_drivers IS 'Links riders to their preferred drivers for prioritized search results';
