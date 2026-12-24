-- Migration: Create rides table
-- Version: V13
-- Description: Creates the rides table to store ride offers as defined in Ride entity.

CREATE TABLE rides (
    ride_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    driver_id UUID NOT NULL REFERENCES user_accounts(user_id) ON DELETE CASCADE,
    
    -- Route Information
    start_latitude NUMERIC(10, 8) NOT NULL,
    start_longitude NUMERIC(11, 8) NOT NULL,
    start_address VARCHAR(500) NOT NULL,
    end_latitude NUMERIC(10, 8) NOT NULL,
    end_longitude NUMERIC(11, 8) NOT NULL,
    end_address VARCHAR(500) NOT NULL,
    
    -- Timing
    departure_time TIMESTAMP NOT NULL,
    actual_start_time TIMESTAMP,
    actual_end_time TIMESTAMP,
    
    -- Capacity and Constraints
    available_seats INTEGER NOT NULL,
    total_seats INTEGER NOT NULL,
    max_detour_km NUMERIC(3, 2) NOT NULL,
    
    -- Status and Fare
    status VARCHAR(20) NOT NULL,
    base_fare NUMERIC(10, 2),
    estimated_distance_km NUMERIC(6, 2),
    estimated_duration_minutes INTEGER,
    
    -- Additional Information
    notes VARCHAR(1000),
    
    -- Cancellation Information
    cancellation_reason VARCHAR(500),
    cancelled_at TIMESTAMP,
    cancelled_by UUID,
    
    -- AuditableEntity columns
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_by VARCHAR(50),
    updated_by VARCHAR(50)
);

-- Indexes for performance
CREATE INDEX idx_rides_driver_departure ON rides(driver_id, departure_time);
CREATE INDEX idx_rides_status_departure ON rides(status, departure_time);
CREATE INDEX idx_rides_coordinates ON rides(start_latitude, start_longitude, end_latitude, end_longitude);

COMMENT ON TABLE rides IS 'Stores ride offers created by drivers';
