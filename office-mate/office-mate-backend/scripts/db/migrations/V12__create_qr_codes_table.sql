-- Migration: Create qr_codes table
-- Version: V12
-- Description: Creates the qr_codes table for driver payment QR codes as defined in QRCode entity.

CREATE TABLE qr_codes (
    qr_code_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    wallet_id UUID NOT NULL REFERENCES wallets(wallet_id) ON DELETE CASCADE,
    qr_code_data VARCHAR(500) NOT NULL UNIQUE,
    qr_code_image_url VARCHAR(500),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes for performance
CREATE INDEX idx_qr_codes_wallet ON qr_codes(wallet_id);
-- idx_qr_codes_code is handled by the UNIQUE constraint on qr_code_data

COMMENT ON TABLE qr_codes IS 'Stores generated QR codes for driver payment processing';
