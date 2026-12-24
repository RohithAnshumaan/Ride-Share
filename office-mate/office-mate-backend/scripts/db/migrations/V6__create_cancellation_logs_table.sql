-- Migration: Create cancellation_logs table
-- Version: V6
-- Description: Creates the cancellation_logs table to track ride cancellations and enforce suspension policies as defined in CancellationLog entity.

CREATE TABLE cancellation_logs (
    cancellation_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES user_accounts(user_id) ON DELETE CASCADE,
    ride_id UUID,
    cancellation_type VARCHAR(20) NOT NULL,
    cancellation_reason VARCHAR(200),
    timestamp TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    cancellation_month INTEGER NOT NULL,
    cancellation_year INTEGER NOT NULL,
    minutes_before_ride INTEGER,
    penalty_applied BOOLEAN DEFAULT FALSE,
    penalty_type VARCHAR(50),
    penalty_duration_days INTEGER,
    penalty_start_date TIMESTAMP,
    penalty_end_date TIMESTAMP,
    ip_address VARCHAR(45),
    user_agent VARCHAR(500),
    additional_notes TEXT
);

-- Indexes for performance
CREATE INDEX idx_cancellation_user_id ON cancellation_logs(user_id);
CREATE INDEX idx_cancellation_timestamp ON cancellation_logs(timestamp);
CREATE INDEX idx_cancellation_month_year ON cancellation_logs(cancellation_month, cancellation_year);
CREATE INDEX idx_cancellation_type ON cancellation_logs(cancellation_type);

COMMENT ON TABLE cancellation_logs IS 'Tracks driver cancellations to enforce 3-month suspension after 5 cancellations per month';
