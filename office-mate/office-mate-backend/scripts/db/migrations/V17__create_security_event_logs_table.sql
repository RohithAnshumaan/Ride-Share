-- Migration: Create security_event_logs table
-- Version: V17
-- Description: Creates the security_event_logs table to track security-related events as defined in SecurityEventLog entity.

CREATE TABLE security_event_logs (
    event_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID,
    phone_number VARCHAR(20),
    corporate_email VARCHAR(255),
    event_type VARCHAR(50) NOT NULL,
    event_description VARCHAR(500) NOT NULL,
    ip_address VARCHAR(45),
    user_agent VARCHAR(500),
    session_id VARCHAR(100),
    timestamp TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    severity VARCHAR(20),
    additional_data TEXT,
    resolved BOOLEAN NOT NULL DEFAULT FALSE,
    resolved_at TIMESTAMP,
    resolved_by VARCHAR(50)
);

-- Indexes for performance
CREATE INDEX idx_security_user_id ON security_event_logs(user_id);
CREATE INDEX idx_security_event_type ON security_event_logs(event_type);
CREATE INDEX idx_security_timestamp ON security_event_logs(timestamp);
CREATE INDEX idx_security_ip_address ON security_event_logs(ip_address);
CREATE INDEX idx_security_phone_number ON security_event_logs(phone_number);

COMMENT ON TABLE security_event_logs IS 'Tracks security-related events like failed logins and suspicious activity';
