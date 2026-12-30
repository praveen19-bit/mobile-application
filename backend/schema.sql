-- Used Craft Track — PostgreSQL Schema (Neon / Postgres 14+)
-- Mirrors the offline-first SQLite schema (v14) for cloud sync & REST API.

CREATE TABLE IF NOT EXISTS users (
  id TEXT PRIMARY KEY,
  full_name TEXT NOT NULL,
  email TEXT NOT NULL UNIQUE,
  phone TEXT DEFAULT '',
  password_salt TEXT NOT NULL,
  password_hash TEXT NOT NULL,
  role TEXT NOT NULL DEFAULT 'customer' CHECK (role IN ('customer', 'agent', 'admin')),
  city TEXT DEFAULT '',
  address TEXT DEFAULT '',
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS vehicles (
  id BIGSERIAL PRIMARY KEY,
  vehicle_type TEXT NOT NULL CHECK (vehicle_type IN ('two_wheeler', 'car', 'commercial')),
  reg_number TEXT NOT NULL UNIQUE,
  make TEXT NOT NULL,
  model TEXT NOT NULL,
  year INTEGER NOT NULL,
  rc_number TEXT NOT NULL,
  chassis_number TEXT NOT NULL,
  engine_number TEXT NOT NULL,
  fuel_type TEXT NOT NULL DEFAULT 'petrol',
  owner_name TEXT NOT NULL,
  owner_phone TEXT DEFAULT '',
  rc_expiry_date TIMESTAMPTZ,
  insurance_expiry_date TIMESTAMPTZ,
  rc_status TEXT NOT NULL DEFAULT 'pending' CHECK (rc_status IN ('pending', 'verified', 'flagged')),
  notes TEXT DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_pg_vehicles_type ON vehicles(vehicle_type);

CREATE TABLE IF NOT EXISTS party_profiles (
  id BIGSERIAL PRIMARY KEY,
  party_type TEXT NOT NULL CHECK (party_type IN ('buyer', 'seller', 'both')),
  full_name TEXT NOT NULL,
  phone TEXT NOT NULL,
  email TEXT DEFAULT '',
  address_line TEXT DEFAULT '',
  city TEXT DEFAULT '',
  state TEXT DEFAULT '',
  postal_code TEXT DEFAULT '',
  id_doc_type TEXT NOT NULL DEFAULT 'aadhaar',
  id_doc_number_encrypted TEXT DEFAULT '',
  id_doc_status TEXT NOT NULL DEFAULT 'pending' CHECK (id_doc_status IN ('pending', 'verified', 'rejected')),
  id_doc_note TEXT DEFAULT '',
  notes TEXT DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS transfer_cases (
  id BIGSERIAL PRIMARY KEY,
  application_id TEXT NOT NULL UNIQUE,
  vehicle_id BIGINT NOT NULL REFERENCES vehicles(id) ON DELETE RESTRICT,
  vehicle_label TEXT NOT NULL,
  buyer_id BIGINT NOT NULL REFERENCES party_profiles(id) ON DELETE RESTRICT,
  buyer_name TEXT NOT NULL,
  seller_id BIGINT NOT NULL REFERENCES party_profiles(id) ON DELETE RESTRICT,
  seller_name TEXT NOT NULL,
  rto_office TEXT NOT NULL,
  transfer_type TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'initiated' CHECK (status IN ('initiated', 'docs_verified', 'rto_submitted', 'rto_processing', 'completed', 'cancelled')),
  assigned_agent_name TEXT DEFAULT '',
  fee_amount NUMERIC(12,2) NOT NULL DEFAULT 0,
  notes TEXT DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_pg_cases_status ON transfer_cases(status);

CREATE TABLE IF NOT EXISTS transfer_case_events (
  id BIGSERIAL PRIMARY KEY,
  transfer_case_id BIGINT NOT NULL REFERENCES transfer_cases(id) ON DELETE CASCADE,
  stage TEXT NOT NULL,
  actor_name TEXT NOT NULL,
  note TEXT DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS vault_documents (
  id BIGSERIAL PRIMARY KEY,
  title TEXT NOT NULL,
  category TEXT NOT NULL,
  file_name TEXT NOT NULL,
  extension TEXT NOT NULL,
  size_bytes BIGINT NOT NULL,
  sha256_hash TEXT NOT NULL,
  storage_key TEXT DEFAULT '',
  linked_label TEXT DEFAULT '',
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'verified', 'rejected')),
  notes TEXT DEFAULT '',
  uploaded_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS rto_appointments (
  id BIGSERIAL PRIMARY KEY,
  transfer_case_id BIGINT REFERENCES transfer_cases(id) ON DELETE SET NULL,
  application_id TEXT NOT NULL,
  vehicle_label TEXT NOT NULL,
  rto_office TEXT NOT NULL,
  visit_date TIMESTAMPTZ NOT NULL,
  time_slot TEXT NOT NULL,
  reminder_enabled BOOLEAN NOT NULL DEFAULT TRUE,
  reminder_minutes_before INTEGER NOT NULL DEFAULT 60,
  status TEXT NOT NULL DEFAULT 'scheduled',
  counter_note TEXT DEFAULT '',
  cancellation_reason TEXT DEFAULT '',
  reschedule_count INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS payment_transactions (
  id BIGSERIAL PRIMARY KEY,
  order_id TEXT NOT NULL UNIQUE,
  payment_id TEXT DEFAULT '',
  receipt_number TEXT NOT NULL UNIQUE,
  transfer_case_id BIGINT REFERENCES transfer_cases(id) ON DELETE SET NULL,
  application_id TEXT NOT NULL,
  customer_name TEXT NOT NULL,
  service_label TEXT NOT NULL,
  amount_inr NUMERIC(12,2) NOT NULL,
  refunded_amount_inr NUMERIC(12,2) NOT NULL DEFAULT 0,
  currency TEXT NOT NULL DEFAULT 'INR',
  method TEXT NOT NULL DEFAULT 'upi',
  status TEXT NOT NULL DEFAULT 'pending',
  refund_id TEXT DEFAULT '',
  refund_reason TEXT DEFAULT '',
  is_test_mode BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS app_notifications (
  id BIGSERIAL PRIMARY KEY,
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  category TEXT NOT NULL,
  channels TEXT NOT NULL,
  reference_id TEXT DEFAULT '',
  delivery_note TEXT DEFAULT '',
  is_read BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS support_tickets (
  id BIGSERIAL PRIMARY KEY,
  ticket_number TEXT NOT NULL UNIQUE,
  subject TEXT NOT NULL,
  category TEXT NOT NULL,
  description TEXT DEFAULT '',
  customer_name TEXT NOT NULL,
  assigned_agent_name TEXT DEFAULT '',
  status TEXT NOT NULL DEFAULT 'open',
  priority TEXT NOT NULL DEFAULT 'normal',
  reference_id TEXT DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS chat_messages (
  id BIGSERIAL PRIMARY KEY,
  ticket_id BIGINT REFERENCES support_tickets(id) ON DELETE CASCADE,
  sender_name TEXT NOT NULL,
  sender_role TEXT NOT NULL,
  text TEXT NOT NULL,
  attachment_name TEXT DEFAULT '',
  attachment_ext TEXT DEFAULT '',
  attachment_size_bytes BIGINT NOT NULL DEFAULT 0,
  storage_key TEXT DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS security_audit_logs (
  id BIGSERIAL PRIMARY KEY,
  event_type TEXT NOT NULL,
  actor_name TEXT NOT NULL,
  actor_role TEXT NOT NULL,
  target TEXT DEFAULT '',
  detail TEXT NOT NULL,
  severity TEXT NOT NULL DEFAULT 'info' CHECK (severity IN ('info', 'warning', 'critical')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_pg_audit_created ON security_audit_logs(created_at DESC);
