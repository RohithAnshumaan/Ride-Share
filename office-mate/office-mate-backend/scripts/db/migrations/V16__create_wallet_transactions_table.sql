-- Migration: Create wallet_transactions table
-- Version: V16
-- Description: Creates the wallet_transactions table to track financial operations as defined in WalletTransaction entity.

CREATE TABLE wallet_transactions (
    transaction_id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    wallet_id UUID NOT NULL REFERENCES wallets(wallet_id) ON DELETE CASCADE,
    transaction_type VARCHAR(20) NOT NULL,
    amount NUMERIC(10, 2) NOT NULL,
    balance_after NUMERIC(10, 2) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'PENDING',
    payment_method_id UUID REFERENCES payment_methods(method_id),
    description VARCHAR(500),
    external_reference_id VARCHAR(255),
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Indexes for performance
CREATE INDEX idx_wallet_transactions_wallet ON wallet_transactions(wallet_id);
CREATE INDEX idx_wallet_transactions_type ON wallet_transactions(transaction_type);
CREATE INDEX idx_wallet_transactions_created ON wallet_transactions(created_at);

COMMENT ON TABLE wallet_transactions IS 'Tracks all wallet operations including deposits, withdrawals, and payments';
