-- Create databases for each service
CREATE DATABASE evolution;
CREATE DATABASE n8n;

-- Create conversation history table in the default database
CREATE TABLE IF NOT EXISTS conversations (
    id SERIAL PRIMARY KEY,
    phone_number VARCHAR(20) NOT NULL,
    role VARCHAR(10) NOT NULL CHECK (role IN ('user', 'assistant')),
    message TEXT NOT NULL,
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_conversations_phone ON conversations(phone_number);
CREATE INDEX idx_conversations_created ON conversations(created_at);

-- Auto-cleanup: delete messages older than 7 days
CREATE OR REPLACE FUNCTION cleanup_old_conversations()
RETURNS void AS $$
BEGIN
    DELETE FROM conversations WHERE created_at < NOW() - INTERVAL '7 days';
END;
$$ LANGUAGE plpgsql;

-- Escalation pause table (when human takes over)
CREATE TABLE IF NOT EXISTS escalation_pauses (
    phone_number VARCHAR(20) PRIMARY KEY,
    paused_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    reason TEXT,
    attendant_notified BOOLEAN DEFAULT FALSE
);
