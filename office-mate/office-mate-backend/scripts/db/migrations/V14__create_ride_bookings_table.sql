-- Migration: Create ride_bookings table
-- Version: V14
-- Description: Creates the ride_bookings table to store ride booking requests as defined in RideBooking entity.

CREATE TABLE ride_bookings (
    booking_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    ride_id UUID NOT NULL REFERENCES rides(ride_id) ON DELETE CASCADE,
    rider_id UUID NOT NULL REFERENCES user_accounts(user_id) ON DELETE CASCADE,
    
    -- Pickup Information
    pickup_latitude NUMERIC(10, 8) NOT NULL,
    pickup_longitude NUMERIC(11, 8) NOT NULL,
    pickup_address VARCHAR(500) NOT NULL,
    
    -- Dropoff Information
    dropoff_latitude NUMERIC(10, 8) NOT NULL,
    dropoff_longitude NUMERIC(11, 8) NOT NULL,
    dropoff_address VARCHAR(500) NOT NULL,
    
    -- Status and Timing
    status VARCHAR(20) NOT NULL,
    confirmed_at TIMESTAMP,
    picked_up_at TIMESTAMP,
    dropped_off_at TIMESTAMP,
    
    -- Fare and Detour Information
    fare_amount NUMERIC(10, 2) NOT NULL,
    pickup_detour_km NUMERIC(4, 3),
    dropoff_detour_km NUMERIC(4, 3),
    total_detour_km NUMERIC(4, 3),
    
    -- Additional Information
    rider_notes VARCHAR(500),
    preferred_seat VARCHAR(50),
    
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
CREATE INDEX idx_bookings_rider_status ON ride_bookings(rider_id, status);
CREATE INDEX idx_bookings_ride_status ON ride_bookings(ride_id, status);
CREATE INDEX idx_bookings_created_at ON ride_bookings(created_at);

COMMENT ON TABLE ride_bookings IS 'Stores booking requests and confirmations for rides';
