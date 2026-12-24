-- Migration: Create sos_alerts table
-- Version: V15
-- Description: Creates the sos_alerts table for emergency notifications as defined in SOSAlert entity.

CREATE TABLE sos_alerts (
    alert_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES user_accounts(user_id) ON DELETE CASCADE,
    ride_id UUID,
    status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
    latitude DOUBLE PRECISION NOT NULL,
    longitude DOUBLE PRECISION NOT NULL,
    message VARCHAR(500),
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    resolved_at TIMESTAMP,
    resolved_by UUID,
    resolution_notes VARCHAR(1000)
);

-- Indexes for performance
CREATE INDEX idx_sos_alerts_user ON sos_alerts(user_id);
CREATE INDEX idx_sos_alerts_status ON sos_alerts(status);
CREATE INDEX idx_sos_alerts_created ON sos_alerts(created_at);

COMMENT ON TABLE sos_alerts IS 'Tracks SOS emergency alerts triggered by users';
