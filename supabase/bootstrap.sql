-- ECOBRIDGES — CANONICAL SUPABASE BOOTSTRAP
-- Generated for a fresh Supabase project. Safe to re-run where migrations are idempotent.
-- Source order: core schema, compatibility schema, then numbered migrations 02–14.

-- ==============================================================================
-- BOOTSTRAP SECTION: 01_core_schema.sql
-- ==============================================================================

-- ==============================================================================
-- E-WASTE MANAGEMENT PLATFORM - CORE DATABASE SCHEMA
-- MIGRATION 01: CORE TABLES, ENUMS, CONSTRAINTS & LOT ID GENERATION
-- ==============================================================================

-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "postgis";

-- ------------------------------------------------------------------------------
-- ENUMS
-- ------------------------------------------------------------------------------
DO $$ BEGIN
    CREATE TYPE lot_status_enum AS ENUM (
        'CREATED',
        'AI_ANALYZED',
        'WAITING_FOR_QUOTE',
        'AGGREGATOR_REVIEW',
        'COLLECTOR_MATCHED',
        'COLLECTION_ASSIGNED',
        'COLLECTOR_ACCEPTED',
        'ON_THE_WAY',
        'ARRIVED',
        'MATERIAL_VERIFIED',
        'COLLECTED',
        'AT_AGGREGATOR',
        'RECYCLER_MATCHED',
        'QUOTE_RECEIVED',
        'HANDOVER_PENDING',
        'HANDOVER_COMPLETED',
        'PAYMENT_PENDING',
        'PAID',
        'COMPLETED',
        'CANCELLED',
        'REJECTED',
        'DISPUTED',
        'FLAGGED',
        'FAILED'
    );
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

-- ------------------------------------------------------------------------------
-- 1. PROFILES (Extends Supabase auth.users)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    phone VARCHAR(20) UNIQUE NOT NULL,
    email VARCHAR(255) UNIQUE,
    full_name VARCHAR(150) NOT NULL,
    preferred_language VARCHAR(10) DEFAULT 'en' CHECK (preferred_language IN ('en', 'hi', 'mr', 'ta', 'te', 'kn', 'bn')),
    avatar_url TEXT,
    is_active BOOLEAN DEFAULT true,
    is_verified BOOLEAN DEFAULT false,
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 2. ROLES (Persisted Role Definitions)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.roles (
    id SERIAL PRIMARY KEY,
    name VARCHAR(50) UNIQUE NOT NULL, -- 'USER', 'INFORMAL_AGGREGATOR', 'COLLECTION_COLLECTOR', 'AUTHORIZED_RECYCLER', 'GOVERNMENT_ADMIN'
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 3. USER_ROLES (Role Assignment mapping table)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.user_roles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    role_id INT NOT NULL REFERENCES public.roles(id) ON DELETE CASCADE,
    assigned_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
    UNIQUE(user_id, role_id)
);

-- ------------------------------------------------------------------------------
-- 4. AGGREGATORS (Informal scrap godowns / local yards)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.aggregators (
    id UUID PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
    business_name VARCHAR(200) NOT NULL,
    yard_address TEXT NOT NULL,
    city VARCHAR(100) NOT NULL,
    state VARCHAR(100) NOT NULL,
    pincode VARCHAR(10) NOT NULL,
    operating_pincodes VARCHAR(10)[] DEFAULT '{}',
    location GEOGRAPHY(Point, 4326) NOT NULL,
    storage_capacity_sqft NUMERIC(10, 2) DEFAULT 500.0,
    is_formalized_partner BOOLEAN DEFAULT false,
    rating NUMERIC(3, 2) DEFAULT 5.00,
    total_collections_handled INT DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 5. COLLECTORS (Field kabadiwalas & collection agents)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.collectors (
    id UUID PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
    aggregator_id UUID REFERENCES public.aggregators(id) ON DELETE SET NULL,
    vehicle_type VARCHAR(50) DEFAULT 'BICYCLE' CHECK (vehicle_type IN ('BICYCLE', 'MOTORCYCLE', 'AUTO_RICKSHAW', 'MINI_TRUCK', 'ON_FOOT')),
    vehicle_registration_no VARCHAR(30),
    current_location GEOGRAPHY(Point, 4326),
    service_radius_km NUMERIC(5, 2) DEFAULT 10.00,
    is_available BOOLEAN DEFAULT true,
    active_jobs_count INT DEFAULT 0,
    completion_rate NUMERIC(5, 2) DEFAULT 100.00,
    rating NUMERIC(3, 2) DEFAULT 5.00,
    total_pickups_completed INT DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 6. RECYCLERS (Authorized formal recycling facilities)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.recyclers (
    id UUID PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
    company_name VARCHAR(255) NOT NULL,
    facility_address TEXT NOT NULL,
    city VARCHAR(100) NOT NULL,
    state VARCHAR(100) NOT NULL,
    pincode VARCHAR(10) NOT NULL,
    cpcb_authorization_number VARCHAR(100) UNIQUE NOT NULL,
    cpcb_valid_upto DATE NOT NULL,
    is_cpcb_authorized BOOLEAN DEFAULT true,
    authorized_schedule_codes TEXT[] DEFAULT '{"ITEW1", "ITEW2", "CEEW1", "CEEW2"}',
    annual_capacity_metric_tons NUMERIC(12, 2) NOT NULL DEFAULT 5000.0,
    location GEOGRAPHY(Point, 4326) NOT NULL,
    compliance_score NUMERIC(3, 2) DEFAULT 5.00,
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 7. MATERIAL_CATEGORIES (Top-level taxonomy)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.material_categories (
    id SERIAL PRIMARY KEY,
    code VARCHAR(50) UNIQUE NOT NULL,
    name VARCHAR(100) NOT NULL,
    display_names JSONB NOT NULL DEFAULT '{"en": "Category", "hi": "श्रेणी", "mr": "प्रवर्ग"}',
    is_hazardous BOOLEAN DEFAULT false,
    cpcb_schedule_code VARCHAR(50),
    icon_name VARCHAR(50),
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 8. MATERIALS (Specific materials & item subcategories)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.materials (
    id SERIAL PRIMARY KEY,
    category_id INT REFERENCES public.material_categories(id) ON DELETE CASCADE,
    code VARCHAR(80) UNIQUE NOT NULL,
    name VARCHAR(120) NOT NULL,
    display_names JSONB NOT NULL DEFAULT '{"en": "Material", "hi": "सामग्री", "mr": "साहित्य"}',
    hazardous BOOLEAN DEFAULT false,
    unit VARCHAR(20) DEFAULT 'kg',
    base_price_per_kg NUMERIC(10, 2) DEFAULT 0.00,
    average_unit_weight_kg NUMERIC(8, 2) DEFAULT 1.0,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- LOT ID GENERATION STRATEGY (Database-side Sequence + Function)
-- ------------------------------------------------------------------------------
CREATE SEQUENCE IF NOT EXISTS lot_code_seq START WITH 1;

CREATE OR REPLACE FUNCTION generate_lot_code()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.lot_code IS NULL OR NEW.lot_code = '' THEN
        NEW.lot_code := 'EW-' || TO_CHAR(CURRENT_DATE, 'YYYY') || '-' || LPAD(nextval('lot_code_seq')::TEXT, 6, '0');
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- ------------------------------------------------------------------------------
-- 9. MATERIAL_LOTS (Central lifecycle tracking entity)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.material_lots (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    lot_code VARCHAR(30) UNIQUE NOT NULL, -- EW-2026-000001
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
    category_id INT REFERENCES public.material_categories(id) ON DELETE RESTRICT,
    material_id INT REFERENCES public.materials(id) ON DELETE RESTRICT,
    description TEXT,
    condition VARCHAR(30) DEFAULT 'INTACT' CHECK (condition IN ('INTACT', 'PARTIAL_DISASSEMBLED', 'DAMAGED_CRUSHED', 'SCRAP_BURNT')),
    estimated_weight_kg NUMERIC(8, 2),
    verified_weight_kg NUMERIC(8, 2),
    pickup_address TEXT NOT NULL,
    pickup_pincode VARCHAR(10),
    pickup_location GEOGRAPHY(Point, 4326) NOT NULL,
    status lot_status_enum NOT NULL DEFAULT 'CREATED',
    ai_estimated_min_value NUMERIC(10, 2),
    ai_estimated_max_value NUMERIC(10, 2),
    agreed_purchase_price NUMERIC(10, 2),
    final_recycler_price NUMERIC(10, 2),
    assigned_aggregator_id UUID REFERENCES public.aggregators(id) ON DELETE SET NULL,
    assigned_collector_id UUID REFERENCES public.collectors(id) ON DELETE SET NULL,
    matched_recycler_id UUID REFERENCES public.recyclers(id) ON DELETE SET NULL,
    pickup_otp VARCHAR(6),
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Attach trigger for auto-generating human-readable Lot Code
DROP TRIGGER IF EXISTS trigger_generate_lot_code ON public.material_lots;
CREATE TRIGGER trigger_generate_lot_code
BEFORE INSERT ON public.material_lots
FOR EACH ROW
EXECUTE FUNCTION generate_lot_code();

-- ------------------------------------------------------------------------------
-- 10. LOT_IMAGES (Verification and computer vision image references)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.lot_images (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    lot_id UUID NOT NULL REFERENCES public.material_lots(id) ON DELETE CASCADE,
    stage VARCHAR(30) NOT NULL CHECK (stage IN ('USER_UPLOAD', 'COLLECTOR_VERIFICATION', 'AGGREGATOR_INTAKE', 'RECYCLER_RECEIPT')),
    storage_path TEXT NOT NULL,
    captured_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    latitude NUMERIC(10, 7),
    longitude NUMERIC(10, 7),
    captured_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 11. PRICE_RECORDS (Micro-transactional pricing points)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.price_records (
    id BIGSERIAL PRIMARY KEY,
    lot_id UUID REFERENCES public.material_lots(id) ON DELETE SET NULL,
    category_id INT REFERENCES public.material_categories(id) ON DELETE RESTRICT,
    material_id INT REFERENCES public.materials(id) ON DELETE SET NULL,
    location_district VARCHAR(100),
    price_per_kg NUMERIC(10, 2) NOT NULL,
    price_type VARCHAR(30) NOT NULL CHECK (price_type IN ('AI_ESTIMATE', 'AGGREGATOR_OFFER', 'COLLECTOR_PAYOUT', 'RECYCLER_PURCHASE')),
    recorded_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 12. COLLECTOR_ASSIGNMENTS (Job dispatch and route tracking)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.collector_assignments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    lot_id UUID NOT NULL REFERENCES public.material_lots(id) ON DELETE CASCADE,
    collector_id UUID NOT NULL REFERENCES public.collectors(id) ON DELETE CASCADE,
    assigned_by_aggregator_id UUID REFERENCES public.aggregators(id) ON DELETE SET NULL,
    status VARCHAR(30) DEFAULT 'OFFERED' CHECK (status IN ('OFFERED', 'ACCEPTED', 'REJECTED', 'EN_ROUTE', 'ARRIVED', 'COMPLETED', 'CANCELLED')),
    payout_amount NUMERIC(10, 2) NOT NULL,
    assigned_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
    responded_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ
);

-- ------------------------------------------------------------------------------
-- 13. RECYCLER_QUOTES (B2B wholesale purchase bids)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.recycler_quotes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    lot_id UUID NOT NULL REFERENCES public.material_lots(id) ON DELETE CASCADE,
    recycler_id UUID NOT NULL REFERENCES public.recyclers(id) ON DELETE CASCADE,
    offered_rate_per_kg NUMERIC(10, 2) NOT NULL,
    total_quote_value NUMERIC(12, 2) NOT NULL,
    valid_until TIMESTAMPTZ NOT NULL,
    status VARCHAR(30) DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'ACCEPTED', 'REJECTED', 'EXPIRED')),
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 14. TRANSACTIONS (Financial settlements & escrow records)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.transactions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    lot_id UUID NOT NULL REFERENCES public.material_lots(id) ON DELETE RESTRICT,
    payer_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
    recipient_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
    transaction_type VARCHAR(40) NOT NULL CHECK (transaction_type IN ('AGGREGATOR_TO_USER', 'AGGREGATOR_TO_COLLECTOR', 'RECYCLER_TO_AGGREGATOR', 'PLATFORM_FEE')),
    amount NUMERIC(12, 2) NOT NULL,
    payment_method VARCHAR(30) NOT NULL CHECK (payment_method IN ('CASH', 'UPI', 'NEFT_RTGS')),
    external_reference_id VARCHAR(100),
    status VARCHAR(30) DEFAULT 'INITIATED' CHECK (status IN ('INITIATED', 'SETTLED', 'DISPUTED', 'REFUNDED')),
    settled_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 15. PAYMENTS (Detailed payment gateway/cash reconciliation records)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.payments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    transaction_id UUID NOT NULL REFERENCES public.transactions(id) ON DELETE CASCADE,
    lot_id UUID NOT NULL REFERENCES public.material_lots(id) ON DELETE CASCADE,
    amount NUMERIC(12, 2) NOT NULL,
    method VARCHAR(30) NOT NULL CHECK (method IN ('CASH', 'UPI', 'NEFT_RTGS')),
    status VARCHAR(30) DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'SUCCESS', 'FAILED', 'REFUNDED')),
    gateway_order_id VARCHAR(100),
    payment_reference VARCHAR(100),
    paid_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 16. EARNINGS_LEDGER (Double-entry balance records for field workers)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.earnings_ledger (
    id BIGSERIAL PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    entry_type VARCHAR(10) NOT NULL CHECK (entry_type IN ('CREDIT', 'DEBIT')),
    amount NUMERIC(12, 2) NOT NULL,
    balance_after NUMERIC(12, 2) NOT NULL,
    reference_lot_id UUID REFERENCES public.material_lots(id) ON DELETE SET NULL,
    reference_transaction_id UUID REFERENCES public.transactions(id) ON DELETE SET NULL,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 17. TRACEABILITY_EVENTS (Cryptographic immutable audit chain)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.traceability_events (
    id BIGSERIAL PRIMARY KEY,
    lot_id UUID NOT NULL REFERENCES public.material_lots(id) ON DELETE CASCADE,
    event_type VARCHAR(50) NOT NULL,
    from_status VARCHAR(40),
    to_status VARCHAR(40),
    actor_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
    actor_role VARCHAR(50) NOT NULL,
    location GEOGRAPHY(Point, 4326),
    signature_hash VARCHAR(128) NOT NULL,
    metadata JSONB DEFAULT '{}',
    timestamp TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 18. NOTIFICATIONS (Omnichannel alerts)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.notifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    recipient_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    channel VARCHAR(20) DEFAULT 'IN_APP' CHECK (channel IN ('IN_APP', 'SMS', 'WEB_PUSH', 'WHATSAPP')),
    title VARCHAR(200) NOT NULL,
    body TEXT NOT NULL,
    data JSONB DEFAULT '{}',
    is_read BOOLEAN DEFAULT false,
    sent_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 19. SAFETY_GUIDANCE (Material hazard directives & vernacular media)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.safety_guidance (
    id SERIAL PRIMARY KEY,
    category_id INT REFERENCES public.material_categories(id) ON DELETE CASCADE,
    hazard_level VARCHAR(20) DEFAULT 'LOW' CHECK (hazard_level IN ('LOW', 'MEDIUM', 'HIGH', 'SEVERE_CRITICAL')),
    title JSONB NOT NULL,
    do_instructions JSONB NOT NULL,
    dont_instructions JSONB NOT NULL,
    audio_url TEXT,
    icon_asset_key VARCHAR(100),
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 20. COMPLAINTS (Grievance and discrepancy mechanism)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.complaints (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    lot_id UUID REFERENCES public.material_lots(id) ON DELETE SET NULL,
    filed_by_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    against_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    issue_type VARCHAR(50) NOT NULL CHECK (issue_type IN ('WEIGHT_DISCREPANCY', 'PRICE_REFUSAL', 'DAMAGE_OR_SPILL', 'MISBEHAVIOR', 'OTHER')),
    status VARCHAR(30) DEFAULT 'OPEN' CHECK (status IN ('OPEN', 'INVESTIGATING', 'RESOLVED', 'ESCALATED')),
    description TEXT NOT NULL,
    resolution_notes TEXT,
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 21. REVIEWS (Reputation and performance ratings)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.reviews (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    lot_id UUID NOT NULL REFERENCES public.material_lots(id) ON DELETE CASCADE,
    reviewer_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    reviewee_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    rating INT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    comment TEXT,
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 22. AI_PREDICTIONS (Inference logs from Python microservice)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.ai_predictions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    lot_id UUID NOT NULL REFERENCES public.material_lots(id) ON DELETE CASCADE,
    model_version VARCHAR(50) NOT NULL,
    predicted_category VARCHAR(80) NOT NULL,
    predicted_material VARCHAR(80),
    confidence_score NUMERIC(5, 4) NOT NULL,
    raw_classification JSONB,
    suggested_weight_kg NUMERIC(8, 2),
    suggested_min_price NUMERIC(10, 2),
    suggested_max_price NUMERIC(10, 2),
    user_corrected BOOLEAN DEFAULT false,
    user_corrected_category VARCHAR(80),
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 23. ANOMALY_ALERTS (Automated AI/Rule fraud and hazard alerts)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.anomaly_alerts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    lot_id UUID REFERENCES public.material_lots(id) ON DELETE CASCADE,
    transaction_id UUID REFERENCES public.transactions(id) ON DELETE SET NULL,
    risk_level VARCHAR(20) NOT NULL CHECK (risk_level IN ('LOW', 'MEDIUM', 'HIGH', 'CRITICAL')),
    detector_type VARCHAR(50) NOT NULL CHECK (detector_type IN ('PRICE_OUTLIER', 'WEIGHT_MISMATCH', 'HAZARDOUS_MISHANDLING', 'SUSPICIOUS_VELOCITY')),
    expected_value_range JSONB,
    actual_value JSONB,
    deviation_percentage NUMERIC(6, 2),
    reason TEXT NOT NULL,
    is_reviewed_by_admin BOOLEAN DEFAULT false,
    admin_action_taken VARCHAR(50),
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 24. AUDIT_LOGS (Exact structure specified by requirement 18)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.audit_logs (
    id BIGSERIAL PRIMARY KEY,
    actor_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    actor_role VARCHAR(50),
    action VARCHAR(100) NOT NULL,
    entity_type VARCHAR(100) NOT NULL,
    entity_id VARCHAR(100) NOT NULL,
    old_data JSONB,
    new_data JSONB,
    lot_id UUID REFERENCES public.material_lots(id) ON DELETE SET NULL,
    transaction_id UUID REFERENCES public.transactions(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- INDEXES
-- ------------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_material_lots_status ON public.material_lots(status);
CREATE INDEX IF NOT EXISTS idx_material_lots_user_id ON public.material_lots(user_id);
CREATE INDEX IF NOT EXISTS idx_material_lots_aggregator_id ON public.material_lots(assigned_aggregator_id);
CREATE INDEX IF NOT EXISTS idx_material_lots_collector_id ON public.material_lots(assigned_collector_id);
CREATE INDEX IF NOT EXISTS idx_material_lots_location ON public.material_lots USING GIST(pickup_location);
CREATE INDEX IF NOT EXISTS idx_aggregators_location ON public.aggregators USING GIST(location);
CREATE INDEX IF NOT EXISTS idx_collectors_location ON public.collectors USING GIST(current_location);
CREATE INDEX IF NOT EXISTS idx_recyclers_location ON public.recyclers USING GIST(location);
CREATE INDEX IF NOT EXISTS idx_traceability_lot ON public.traceability_events(lot_id, timestamp);
CREATE INDEX IF NOT EXISTS idx_anomaly_risk ON public.anomaly_alerts(risk_level, is_reviewed_by_admin);
CREATE INDEX IF NOT EXISTS idx_audit_logs_actor ON public.audit_logs(actor_id, created_at);


-- ==============================================================================
-- BOOTSTRAP SECTION: 01_initial_schema.sql
-- ==============================================================================

-- ==============================================================================
-- E-WASTE MANAGEMENT PLATFORM - DATABASE SCHEMA
-- MIGRATION 01: INITIAL SCHEMA & TABLE DEFINITIONS
-- ==============================================================================

-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "postgis";

-- ------------------------------------------------------------------------------
-- 1. PROFILES (Master user table extending auth.users)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    phone VARCHAR(20) UNIQUE NOT NULL,
    email VARCHAR(255) UNIQUE,
    role VARCHAR(30) NOT NULL CHECK (role IN (
        'USER', 
        'INFORMAL_AGGREGATOR', 
        'COLLECTION_COLLECTOR', 
        'AUTHORIZED_RECYCLER', 
        'GOVERNMENT_ADMIN'
    )),
    full_name VARCHAR(150) NOT NULL,
    preferred_language VARCHAR(10) DEFAULT 'en' CHECK (preferred_language IN ('en', 'hi', 'mr', 'ta', 'te', 'kn', 'bn')),
    avatar_url TEXT,
    is_active BOOLEAN DEFAULT true,
    is_verified BOOLEAN DEFAULT false,
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 2. USER_PROFILES (Citizen / Consumer specific metadata)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.user_profiles (
    id UUID PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
    user_type VARCHAR(30) DEFAULT 'INDIVIDUAL' CHECK (user_type IN ('INDIVIDUAL', 'BULK_CONSUMER', 'INSTITUTION', 'COMMERCIAL')),
    address_line TEXT,
    city VARCHAR(100),
    state VARCHAR(100),
    pincode VARCHAR(10),
    location GEOGRAPHY(Point, 4326),
    reward_points INT DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 3. AGGREGATORS (Informal scrap godowns / local yards)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.aggregators (
    id UUID PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
    business_name VARCHAR(200) NOT NULL,
    yard_address TEXT NOT NULL,
    city VARCHAR(100) NOT NULL,
    state VARCHAR(100) NOT NULL,
    pincode VARCHAR(10) NOT NULL,
    operating_pincodes VARCHAR(10)[] DEFAULT '{}',
    location GEOGRAPHY(Point, 4326) NOT NULL,
    storage_capacity_sqft NUMERIC(10, 2) DEFAULT 500.0,
    is_formalized_partner BOOLEAN DEFAULT false,
    rating NUMERIC(3, 2) DEFAULT 5.00,
    total_collections_handled INT DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 4. COLLECTORS (Field kabadiwalas & logistics agents)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.collectors (
    id UUID PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
    aggregator_id UUID REFERENCES public.aggregators(id) ON DELETE SET NULL,
    vehicle_type VARCHAR(50) DEFAULT 'BICYCLE' CHECK (vehicle_type IN ('BICYCLE', 'MOTORCYCLE', 'AUTO_RICKSHAW', 'MINI_TRUCK', 'ON_FOOT')),
    vehicle_registration_no VARCHAR(30),
    current_location GEOGRAPHY(Point, 4326),
    service_radius_km NUMERIC(5, 2) DEFAULT 10.00,
    is_available BOOLEAN DEFAULT true,
    active_jobs_count INT DEFAULT 0,
    completion_rate NUMERIC(5, 2) DEFAULT 100.00,
    rating NUMERIC(3, 2) DEFAULT 5.00,
    total_pickups_completed INT DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 5. RECYCLERS (Authorized formal recycling facilities)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.recyclers (
    id UUID PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
    company_name VARCHAR(255) NOT NULL,
    facility_address TEXT NOT NULL,
    city VARCHAR(100) NOT NULL,
    state VARCHAR(100) NOT NULL,
    pincode VARCHAR(10) NOT NULL,
    cpcb_authorization_number VARCHAR(100) UNIQUE NOT NULL,
    cpcb_valid_upto DATE NOT NULL,
    is_cpcb_authorized BOOLEAN DEFAULT true,
    authorized_schedule_codes TEXT[] DEFAULT '{"ITEW1", "ITEW2", "CEEW1", "CEEW2"}',
    annual_capacity_metric_tons NUMERIC(12, 2) NOT NULL DEFAULT 5000.0,
    location GEOGRAPHY(Point, 4326) NOT NULL,
    compliance_score NUMERIC(3, 2) DEFAULT 5.00,
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 6. MATERIAL_CATEGORIES (Top-level e-waste classification taxonomy)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.material_categories (
    id SERIAL PRIMARY KEY,
    code VARCHAR(50) UNIQUE NOT NULL,
    name VARCHAR(100) NOT NULL,
    display_names JSONB NOT NULL DEFAULT '{"en": "Category", "hi": "श्रेणी", "mr": "प्रवर्ग"}',
    is_hazardous BOOLEAN DEFAULT false,
    cpcb_schedule_code VARCHAR(50),
    icon_name VARCHAR(50),
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 7. MATERIAL_SUBTYPES (Specific device & component classes)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.material_subtypes (
    id SERIAL PRIMARY KEY,
    category_id INT REFERENCES public.material_categories(id) ON DELETE CASCADE,
    code VARCHAR(80) UNIQUE NOT NULL,
    name VARCHAR(120) NOT NULL,
    display_names JSONB NOT NULL DEFAULT '{"en": "Subtype", "hi": "उपप्रकार", "mr": "उपप्रकार"}',
    default_density_kg_m3 NUMERIC(8, 2),
    average_unit_weight_kg NUMERIC(8, 2) DEFAULT 1.0,
    recyclable_materials JSONB DEFAULT '["copper", "plastics", "aluminum"]',
    hazardous_components JSONB DEFAULT '[]',
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 8. COMMODITY_INDEXES (Global & domestic scrap market spot rates)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.commodity_indexes (
    id SERIAL PRIMARY KEY,
    commodity VARCHAR(50) NOT NULL, -- 'COPPER_SCRAP', 'ALUMINUM_SCRAP', 'GOLD_INDEX', 'MIXED_PLASTIC'
    price_per_kg_inr NUMERIC(10, 2) NOT NULL,
    effective_date DATE NOT NULL DEFAULT CURRENT_DATE,
    source VARCHAR(100) DEFAULT 'MCX_INDIA',
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
    UNIQUE(commodity, effective_date)
);

-- ------------------------------------------------------------------------------
-- 9. MATERIAL_LOTS (Central lifecycle entity)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.material_lots (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    lot_code VARCHAR(30) UNIQUE NOT NULL, -- EW-YYYY-XXXXXX
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
    category_id INT REFERENCES public.material_categories(id) ON DELETE RESTRICT,
    subtype_id INT REFERENCES public.material_subtypes(id) ON DELETE RESTRICT,
    description TEXT,
    condition VARCHAR(30) DEFAULT 'INTACT' CHECK (condition IN ('INTACT', 'PARTIAL_DISASSEMBLED', 'DAMAGED_CRUSHED', 'SCRAP_BURNT')),
    estimated_weight_kg NUMERIC(8, 2),
    verified_weight_kg NUMERIC(8, 2),
    pickup_address TEXT NOT NULL,
    pickup_pincode VARCHAR(10),
    pickup_location GEOGRAPHY(Point, 4326) NOT NULL,
    status VARCHAR(40) NOT NULL DEFAULT 'CREATED' CHECK (status IN (
        'CREATED',
        'AI_ANALYZED',
        'AGGREGATOR_REVIEW',
        'COLLECTOR_ASSIGNED',
        'COLLECTOR_ACCEPTED',
        'ON_THE_WAY',
        'ARRIVED',
        'MATERIAL_VERIFIED',
        'COLLECTED',
        'AT_AGGREGATOR',
        'RECYCLER_MATCHED',
        'QUOTE_ACCEPTED',
        'HANDOVER_PENDING',
        'HANDOVER_COMPLETED',
        'PAYMENT_SETTLED',
        'COMPLETED',
        'CANCELLED',
        'DISPUTED',
        'FLAGGED',
        'REJECTED'
    )),
    ai_estimated_min_value NUMERIC(10, 2),
    ai_estimated_max_value NUMERIC(10, 2),
    agreed_purchase_price NUMERIC(10, 2),
    final_recycler_price NUMERIC(10, 2),
    assigned_aggregator_id UUID REFERENCES public.aggregators(id) ON DELETE SET NULL,
    assigned_collector_id UUID REFERENCES public.collectors(id) ON DELETE SET NULL,
    matched_recycler_id UUID REFERENCES public.recyclers(id) ON DELETE SET NULL,
    pickup_otp VARCHAR(6), -- 4 or 6 digit verification PIN
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 10. LOT_IMAGES (Verification and computer vision image assets)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.lot_images (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    lot_id UUID NOT NULL REFERENCES public.material_lots(id) ON DELETE CASCADE,
    stage VARCHAR(30) NOT NULL CHECK (stage IN ('USER_UPLOAD', 'COLLECTOR_VERIFICATION', 'AGGREGATOR_INTAKE', 'RECYCLER_RECEIPT')),
    storage_path TEXT NOT NULL,
    captured_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    latitude NUMERIC(10, 7),
    longitude NUMERIC(10, 7),
    captured_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 11. AI_PREDICTIONS (Inference logs from Python microservice)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.ai_predictions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    lot_id UUID NOT NULL REFERENCES public.material_lots(id) ON DELETE CASCADE,
    model_version VARCHAR(50) NOT NULL,
    predicted_category VARCHAR(80) NOT NULL,
    predicted_subtype VARCHAR(80),
    confidence_score NUMERIC(5, 4) NOT NULL,
    raw_classification JSONB,
    suggested_weight_kg NUMERIC(8, 2),
    suggested_min_price NUMERIC(10, 2),
    suggested_max_price NUMERIC(10, 2),
    user_corrected BOOLEAN DEFAULT false,
    user_corrected_category VARCHAR(80),
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 12. PRICE_RECORDS (Micro-transaction price feed for intelligence calculations)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.price_records (
    id BIGSERIAL PRIMARY KEY,
    lot_id UUID REFERENCES public.material_lots(id) ON DELETE SET NULL,
    category_id INT REFERENCES public.material_categories(id) ON DELETE RESTRICT,
    subtype_id INT REFERENCES public.material_subtypes(id) ON DELETE SET NULL,
    location_district VARCHAR(100),
    price_per_kg NUMERIC(10, 2) NOT NULL,
    price_type VARCHAR(30) NOT NULL CHECK (price_type IN ('AI_ESTIMATE', 'AGGREGATOR_OFFER', 'COLLECTOR_PAYOUT', 'RECYCLER_PURCHASE')),
    recorded_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 13. COLLECTOR_ASSIGNMENTS (Job dispatch and route tracking)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.collector_assignments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    lot_id UUID NOT NULL REFERENCES public.material_lots(id) ON DELETE CASCADE,
    collector_id UUID NOT NULL REFERENCES public.collectors(id) ON DELETE CASCADE,
    assigned_by_aggregator_id UUID REFERENCES public.aggregators(id) ON DELETE SET NULL,
    status VARCHAR(30) DEFAULT 'OFFERED' CHECK (status IN ('OFFERED', 'ACCEPTED', 'REJECTED', 'EN_ROUTE', 'ARRIVED', 'COMPLETED', 'CANCELLED')),
    payout_amount NUMERIC(10, 2) NOT NULL,
    assigned_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
    responded_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ
);

-- ------------------------------------------------------------------------------
-- 14. RECYCLER_QUOTES (B2B wholesale purchase bids)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.recycler_quotes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    lot_id UUID NOT NULL REFERENCES public.material_lots(id) ON DELETE CASCADE,
    recycler_id UUID NOT NULL REFERENCES public.recyclers(id) ON DELETE CASCADE,
    offered_rate_per_kg NUMERIC(10, 2) NOT NULL,
    total_quote_value NUMERIC(12, 2) NOT NULL,
    valid_until TIMESTAMPTZ NOT NULL,
    status VARCHAR(30) DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'ACCEPTED', 'REJECTED', 'EXPIRED')),
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 15. TRANSACTIONS (Financial settlements & escrow)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.transactions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    lot_id UUID NOT NULL REFERENCES public.material_lots(id) ON DELETE RESTRICT,
    payer_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
    recipient_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
    transaction_type VARCHAR(40) NOT NULL CHECK (transaction_type IN ('AGGREGATOR_TO_USER', 'AGGREGATOR_TO_COLLECTOR', 'RECYCLER_TO_AGGREGATOR', 'PLATFORM_FEE')),
    amount NUMERIC(12, 2) NOT NULL,
    payment_method VARCHAR(30) NOT NULL CHECK (payment_method IN ('CASH', 'UPI', 'NEFT_RTGS')),
    external_reference_id VARCHAR(100),
    status VARCHAR(30) DEFAULT 'INITIATED' CHECK (status IN ('INITIATED', 'SETTLED', 'DISPUTED', 'REFUNDED')),
    settled_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 16. TRACEABILITY_EVENTS (Cryptographic immutable audit chain)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.traceability_events (
    id BIGSERIAL PRIMARY KEY,
    lot_id UUID NOT NULL REFERENCES public.material_lots(id) ON DELETE CASCADE,
    event_type VARCHAR(50) NOT NULL,
    from_status VARCHAR(40),
    to_status VARCHAR(40),
    actor_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
    actor_role VARCHAR(30) NOT NULL,
    location GEOGRAPHY(Point, 4326),
    signature_hash VARCHAR(128) NOT NULL, -- SHA-256 (prev_hash + payload)
    metadata JSONB DEFAULT '{}',
    timestamp TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 17. EARNINGS_LEDGER (Double-entry balance records for field workers)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.earnings_ledger (
    id BIGSERIAL PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    entry_type VARCHAR(10) NOT NULL CHECK (entry_type IN ('CREDIT', 'DEBIT')),
    amount NUMERIC(12, 2) NOT NULL,
    balance_after NUMERIC(12, 2) NOT NULL,
    reference_lot_id UUID REFERENCES public.material_lots(id) ON DELETE SET NULL,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 18. NOTIFICATIONS (Omnichannel alerts)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.notifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    recipient_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    channel VARCHAR(20) DEFAULT 'IN_APP' CHECK (channel IN ('IN_APP', 'SMS', 'WEB_PUSH', 'WHATSAPP')),
    title VARCHAR(200) NOT NULL,
    body TEXT NOT NULL,
    data JSONB DEFAULT '{}',
    is_read BOOLEAN DEFAULT false,
    sent_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 19. SAFETY_GUIDELINES (Material hazard directives & vernacular audio)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.safety_guidelines (
    id SERIAL PRIMARY KEY,
    category_id INT REFERENCES public.material_categories(id) ON DELETE CASCADE,
    hazard_level VARCHAR(20) DEFAULT 'LOW' CHECK (hazard_level IN ('LOW', 'MEDIUM', 'HIGH', 'SEVERE_CRITICAL')),
    title JSONB NOT NULL,
    do_instructions JSONB NOT NULL,
    dont_instructions JSONB NOT NULL,
    audio_asset_path TEXT,
    icon_name VARCHAR(50),
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 20. COMPLAINTS (Grievance and discrepancy mechanism)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.complaints (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    lot_id UUID REFERENCES public.material_lots(id) ON DELETE SET NULL,
    filed_by_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    against_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    issue_type VARCHAR(50) NOT NULL CHECK (issue_type IN ('WEIGHT_DISCREPANCY', 'PRICE_REFUSAL', 'DAMAGE_OR_SPILL', 'MISBEHAVIOR', 'OTHER')),
    status VARCHAR(30) DEFAULT 'OPEN' CHECK (status IN ('OPEN', 'INVESTIGATING', 'RESOLVED', 'ESCALATED')),
    description TEXT NOT NULL,
    resolution_notes TEXT,
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 21. REVIEWS (Reputation and performance ratings)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.reviews (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    lot_id UUID NOT NULL REFERENCES public.material_lots(id) ON DELETE CASCADE,
    reviewer_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    reviewee_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    rating INT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    comment TEXT,
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 22. ANOMALY_ALERTS (Automated AI/Rule fraud and hazard alerts)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.anomaly_alerts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    lot_id UUID NOT NULL REFERENCES public.material_lots(id) ON DELETE CASCADE,
    risk_level VARCHAR(20) NOT NULL CHECK (risk_level IN ('LOW', 'MEDIUM', 'HIGH', 'CRITICAL')),
    detector_type VARCHAR(50) NOT NULL CHECK (detector_type IN ('PRICE_OUTLIER', 'WEIGHT_MISMATCH', 'HAZARDOUS_MISHANDLING', 'SUSPICIOUS_VELOCITY')),
    expected_value_range JSONB,
    actual_value JSONB,
    deviation_percentage NUMERIC(6, 2),
    reason TEXT NOT NULL,
    is_reviewed_by_admin BOOLEAN DEFAULT false,
    admin_action_taken VARCHAR(50),
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 23. DIGITAL_MANIFESTS (Form 6 Hazardous & E-Waste Transfer Consignments)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.digital_manifests (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    manifest_number VARCHAR(60) UNIQUE NOT NULL, -- MAN-YYYY-XXXXXX
    lot_id UUID NOT NULL REFERENCES public.material_lots(id) ON DELETE CASCADE,
    consignor_aggregator_id UUID NOT NULL REFERENCES public.aggregators(id) ON DELETE RESTRICT,
    transporter_collector_id UUID NOT NULL REFERENCES public.collectors(id) ON DELETE RESTRICT,
    consignee_recycler_id UUID NOT NULL REFERENCES public.recyclers(id) ON DELETE RESTRICT,
    cpcb_form6_data JSONB NOT NULL,
    digital_signatures JSONB DEFAULT '{}',
    is_cpcb_synced BOOLEAN DEFAULT false,
    status VARCHAR(30) DEFAULT 'GENERATED' CHECK (status IN ('GENERATED', 'IN_TRANSIT', 'RECEIVED_AT_FACILITY', 'VERIFIED_AND_SIGNED')),
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- 24. AUDIT_LOGS (System-wide non-repudiation audit table)
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.audit_logs (
    id BIGSERIAL PRIMARY KEY,
    actor_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    action VARCHAR(100) NOT NULL,
    resource VARCHAR(100) NOT NULL,
    resource_id VARCHAR(100) NOT NULL,
    ip_address INET,
    user_agent TEXT,
    old_values JSONB,
    new_values JSONB,
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ------------------------------------------------------------------------------
-- INDEXES FOR PERFORMANCE & GEOSPATIAL SEARCHES
-- ------------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_profiles_role ON public.profiles(role);
CREATE INDEX IF NOT EXISTS idx_material_lots_status ON public.material_lots(status);
CREATE INDEX IF NOT EXISTS idx_material_lots_user_id ON public.material_lots(user_id);
CREATE INDEX IF NOT EXISTS idx_material_lots_aggregator_id ON public.material_lots(assigned_aggregator_id);
CREATE INDEX IF NOT EXISTS idx_material_lots_collector_id ON public.material_lots(assigned_collector_id);
CREATE INDEX IF NOT EXISTS idx_material_lots_recycler_id ON public.material_lots(matched_recycler_id);
CREATE INDEX IF NOT EXISTS idx_material_lots_location ON public.material_lots USING GIST(pickup_location);
CREATE INDEX IF NOT EXISTS idx_aggregators_location ON public.aggregators USING GIST(location);
CREATE INDEX IF NOT EXISTS idx_collectors_location ON public.collectors USING GIST(current_location);
CREATE INDEX IF NOT EXISTS idx_recyclers_location ON public.recyclers USING GIST(location);
CREATE INDEX IF NOT EXISTS idx_price_records_cat ON public.price_records(category_id, recorded_at);
CREATE INDEX IF NOT EXISTS idx_traceability_lot ON public.traceability_events(lot_id, timestamp);
CREATE INDEX IF NOT EXISTS idx_anomaly_risk ON public.anomaly_alerts(risk_level, is_reviewed_by_admin);


-- ==============================================================================
-- BOOTSTRAP SECTION: 02_auth_and_roles_triggers.sql
-- ==============================================================================

-- ==============================================================================
-- E-WASTE MANAGEMENT PLATFORM - AUTH & ROLES SETUP
-- MIGRATION 02: ROLE SEEDING, AUTH TRIGGERS, & ROLE HELPER FUNCTIONS
-- ==============================================================================

-- ------------------------------------------------------------------------------
-- 1. SEED DEFAULT ROLES
-- ------------------------------------------------------------------------------
INSERT INTO public.roles (name, description)
VALUES 
    ('USER', 'Citizen or consumer who generates e-waste and requests pickups'),
    ('INFORMAL_AGGREGATOR', 'Scrap godown/yard manager who coordinates collection, pricing, and formal sales'),
    ('COLLECTION_COLLECTOR', 'Field collector / kabadiwala who conducts pickups, weighing, and physical handovers'),
    ('AUTHORIZED_RECYCLER', 'CPCB/SPCB certified formal recycling and dismantling facility'),
    ('GOVERNMENT_ADMIN', 'Central/State pollution control board or municipal regulatory administrator')
ON CONFLICT (name) DO UPDATE 
SET description = EXCLUDED.description;

-- ------------------------------------------------------------------------------
-- 2. HELPER FUNCTIONS TO QUERY ROLES
-- ------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_user_role(target_user_id UUID)
RETURNS VARCHAR AS $$
DECLARE
    user_role VARCHAR;
BEGIN
    SELECT r.name INTO user_role
    FROM public.user_roles ur
    JOIN public.roles r ON ur.role_id = r.id
    WHERE ur.user_id = target_user_id
    LIMIT 1;

    RETURN COALESCE(user_role, 'USER');
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION public.has_role(target_user_id UUID, check_role VARCHAR)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1
        FROM public.user_roles ur
        JOIN public.roles r ON ur.role_id = r.id
        WHERE ur.user_id = target_user_id AND r.name = check_role
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ------------------------------------------------------------------------------
-- 3. HANDLE NEW AUTH USER TRIGGER
-- Automatically copies new auth.users entries into public.profiles & public.user_roles
-- ------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
DECLARE
    assigned_role_name VARCHAR;
    target_role_id INT;
BEGIN
    -- Extract role from metadata (defaulting to USER)
    assigned_role_name := COALESCE(NEW.raw_user_meta_data->>'role', 'USER');

    -- Insert profile
    INSERT INTO public.profiles (
        id,
        phone,
        email,
        role,
        full_name,
        preferred_language,
        avatar_url,
        is_active,
        is_verified
    ) VALUES (
        NEW.id,
        COALESCE(NEW.phone, NEW.raw_user_meta_data->>'phone', 'NA_' || SUBSTRING(NEW.id::TEXT, 1, 10)),
        NEW.email,
        assigned_role_name,
        COALESCE(NEW.raw_user_meta_data->>'full_name', 'Citizen User'),
        COALESCE(NEW.raw_user_meta_data->>'preferred_language', 'en'),
        NEW.raw_user_meta_data->>'avatar_url',
        true,
        false
    )
    ON CONFLICT (id) DO UPDATE SET
        email = EXCLUDED.email,
        phone = EXCLUDED.phone,
        full_name = EXCLUDED.full_name;

    -- Lookup role id
    SELECT id INTO target_role_id FROM public.roles WHERE name = assigned_role_name;
    IF target_role_id IS NOT NULL THEN
        INSERT INTO public.user_roles (user_id, role_id)
        VALUES (NEW.id, target_role_id)
        ON CONFLICT (user_id, role_id) DO NOTHING;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Bind trigger to auth.users
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();


-- ==============================================================================
-- BOOTSTRAP SECTION: 03_storage_buckets_and_policies.sql
-- ==============================================================================

-- ==============================================================================
-- E-WASTE MANAGEMENT PLATFORM - SUPABASE STORAGE
-- MIGRATION 03: STORAGE BUCKETS & ACCESS POLICIES
-- ==============================================================================

-- 1. Create Buckets
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES 
    ('ewaste-images', 'ewaste-images', false, 10485760, ARRAY['image/jpeg', 'image/png', 'image/webp']),
    ('collection-proof', 'collection-proof', false, 10485760, ARRAY['image/jpeg', 'image/png', 'image/webp']),
    ('handover-proof', 'handover-proof', false, 10485760, ARRAY['image/jpeg', 'image/png', 'image/webp']),
    ('recycler-documents', 'recycler-documents', false, 15728640, ARRAY['image/jpeg', 'image/png', 'application/pdf']),
    ('safety-media', 'safety-media', true, 20971520, ARRAY['image/svg+xml', 'image/png', 'image/webp', 'audio/mpeg', 'audio/mp3', 'audio/wav', 'audio/ogg'])
ON CONFLICT (id) DO UPDATE SET
    public = EXCLUDED.public,
    file_size_limit = EXCLUDED.file_size_limit,
    allowed_mime_types = EXCLUDED.allowed_mime_types;

-- 2. Storage Policies for 'safety-media' (Publicly Accessible)
CREATE POLICY "Public read access for safety media"
ON storage.objects FOR SELECT
USING (bucket_id = 'safety-media');

CREATE POLICY "Admin write access for safety media"
ON storage.objects FOR INSERT
WITH CHECK (
    bucket_id = 'safety-media' AND
    EXISTS (
        SELECT 1 FROM public.profiles 
        WHERE id = auth.uid() AND role = 'GOVERNMENT_ADMIN'
    )
);

-- 3. Storage Policies for 'ewaste-images'
CREATE POLICY "Users and Agents can upload ewaste images"
ON storage.objects FOR INSERT
WITH CHECK (
    bucket_id = 'ewaste-images' AND
    auth.role() = 'authenticated'
);

CREATE POLICY "Authorized parties can view ewaste images"
ON storage.objects FOR SELECT
USING (
    bucket_id = 'ewaste-images' AND
    auth.role() = 'authenticated'
);

-- 4. Storage Policies for 'collection-proof'
CREATE POLICY "Collectors and Aggregators upload collection proofs"
ON storage.objects FOR INSERT
WITH CHECK (
    bucket_id = 'collection-proof' AND
    auth.role() = 'authenticated'
);

CREATE POLICY "Authorized parties can view collection proof"
ON storage.objects FOR SELECT
USING (
    bucket_id = 'collection-proof' AND
    auth.role() = 'authenticated'
);

-- 5. Storage Policies for 'handover-proof'
CREATE POLICY "Aggregators and Recyclers upload handover proof"
ON storage.objects FOR INSERT
WITH CHECK (
    bucket_id = 'handover-proof' AND
    auth.role() = 'authenticated'
);

CREATE POLICY "Authorized parties can view handover proof"
ON storage.objects FOR SELECT
USING (
    bucket_id = 'handover-proof' AND
    auth.role() = 'authenticated'
);

-- 6. Storage Policies for 'recycler-documents'
CREATE POLICY "Recyclers and Admins upload recycler documents"
ON storage.objects FOR INSERT
WITH CHECK (
    bucket_id = 'recycler-documents' AND
    auth.role() = 'authenticated'
);

CREATE POLICY "Recyclers and Admins view recycler documents"
ON storage.objects FOR SELECT
USING (
    bucket_id = 'recycler-documents' AND
    (
        auth.uid()::text = (storage.foldername(name))[1] OR
        EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'GOVERNMENT_ADMIN')
    )
);


-- ==============================================================================
-- BOOTSTRAP SECTION: 04_row_level_security.sql
-- ==============================================================================

-- ==============================================================================
-- E-WASTE MANAGEMENT PLATFORM - ROW LEVEL SECURITY (RLS)
-- MIGRATION 04: RLS POLICIES FOR ALL CORE TABLES
-- ==============================================================================

-- Enable RLS on core tables
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.roles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.aggregators ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.collectors ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.recyclers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.material_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.materials ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.material_lots ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.lot_images ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.price_records ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.collector_assignments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.recycler_quotes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.traceability_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.earnings_ledger ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.safety_guidance ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.complaints ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ai_predictions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.anomaly_alerts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;

-- ------------------------------------------------------------------------------
-- 1. PROFILES POLICIES
-- ------------------------------------------------------------------------------
CREATE POLICY "Public profile reading for authenticated users"
ON public.profiles FOR SELECT
TO authenticated
USING (true);

CREATE POLICY "Users can update their own profile"
ON public.profiles FOR UPDATE
TO authenticated
USING (auth.uid() = id)
WITH CHECK (auth.uid() = id);

-- ------------------------------------------------------------------------------
-- 2. ROLES & USER_ROLES POLICIES
-- ------------------------------------------------------------------------------
CREATE POLICY "Authenticated users can read roles"
ON public.roles FOR SELECT
TO authenticated
USING (true);

CREATE POLICY "Users can read their own assigned roles"
ON public.user_roles FOR SELECT
TO authenticated
USING (user_id = auth.uid() OR public.has_role(auth.uid(), 'GOVERNMENT_ADMIN'));

-- ------------------------------------------------------------------------------
-- 3. MATERIAL CATEGORIES & MATERIALS & SAFETY (Public Reference Data)
-- ------------------------------------------------------------------------------
CREATE POLICY "Everyone can read categories"
ON public.material_categories FOR SELECT
TO authenticated, anon
USING (true);

CREATE POLICY "Everyone can read materials"
ON public.materials FOR SELECT
TO authenticated, anon
USING (true);

CREATE POLICY "Everyone can read safety guidance"
ON public.safety_guidance FOR SELECT
TO authenticated, anon
USING (true);

-- ------------------------------------------------------------------------------
-- 4. MATERIAL LOTS POLICIES
-- ------------------------------------------------------------------------------
-- SELECT
CREATE POLICY "Role-based material lot visibility"
ON public.material_lots FOR SELECT
TO authenticated
USING (
    -- User sees their own lots
    user_id = auth.uid()
    -- Assigned aggregator or any aggregator in available review phase
    OR (assigned_aggregator_id = auth.uid() OR (status = 'AGGREGATOR_REVIEW' AND public.has_role(auth.uid(), 'INFORMAL_AGGREGATOR')))
    -- Assigned collector
    OR assigned_collector_id = auth.uid()
    -- Matched recycler
    OR matched_recycler_id = auth.uid()
    -- Government Admin sees all
    OR public.has_role(auth.uid(), 'GOVERNMENT_ADMIN')
);

-- INSERT
CREATE POLICY "Users and Aggregators can create lots"
ON public.material_lots FOR INSERT
TO authenticated
WITH CHECK (
    user_id = auth.uid() OR public.has_role(auth.uid(), 'INFORMAL_AGGREGATOR')
);

-- UPDATE
CREATE POLICY "Authorized participants can update lots"
ON public.material_lots FOR UPDATE
TO authenticated
USING (
    user_id = auth.uid()
    OR assigned_aggregator_id = auth.uid()
    OR assigned_collector_id = auth.uid()
    OR matched_recycler_id = auth.uid()
    OR public.has_role(auth.uid(), 'GOVERNMENT_ADMIN')
);

-- ------------------------------------------------------------------------------
-- 5. COLLECTOR ASSIGNMENTS POLICIES
-- ------------------------------------------------------------------------------
CREATE POLICY "Collectors see their own assignments"
ON public.collector_assignments FOR SELECT
TO authenticated
USING (
    collector_id = auth.uid()
    OR assigned_by_aggregator_id = auth.uid()
    OR public.has_role(auth.uid(), 'GOVERNMENT_ADMIN')
);

CREATE POLICY "Aggregators can assign collectors"
ON public.collector_assignments FOR INSERT
TO authenticated
WITH CHECK (
    public.has_role(auth.uid(), 'INFORMAL_AGGREGATOR')
    OR public.has_role(auth.uid(), 'GOVERNMENT_ADMIN')
);

CREATE POLICY "Collectors can update job status"
ON public.collector_assignments FOR UPDATE
TO authenticated
USING (
    collector_id = auth.uid()
    OR assigned_by_aggregator_id = auth.uid()
    OR public.has_role(auth.uid(), 'GOVERNMENT_ADMIN')
);

-- ------------------------------------------------------------------------------
-- 6. RECYCLER QUOTES POLICIES
-- ------------------------------------------------------------------------------
CREATE POLICY "Recyclers manage their quotes"
ON public.recycler_quotes FOR ALL
TO authenticated
USING (
    recycler_id = auth.uid()
    OR public.has_role(auth.uid(), 'GOVERNMENT_ADMIN')
    OR EXISTS (
        SELECT 1 FROM public.material_lots ml
        WHERE ml.id = lot_id AND ml.assigned_aggregator_id = auth.uid()
    )
);

-- ------------------------------------------------------------------------------
-- 7. TRANSACTIONS & PAYMENTS POLICIES
-- ------------------------------------------------------------------------------
CREATE POLICY "Involved parties can view transactions"
ON public.transactions FOR SELECT
TO authenticated
USING (
    payer_id = auth.uid()
    OR recipient_id = auth.uid()
    OR public.has_role(auth.uid(), 'GOVERNMENT_ADMIN')
);

CREATE POLICY "Involved parties can view payments"
ON public.payments FOR SELECT
TO authenticated
USING (
    EXISTS (
        SELECT 1 FROM public.transactions t
        WHERE t.id = transaction_id AND (t.payer_id = auth.uid() OR t.recipient_id = auth.uid())
    )
    OR public.has_role(auth.uid(), 'GOVERNMENT_ADMIN')
);

-- ------------------------------------------------------------------------------
-- 8. EARNINGS LEDGER POLICIES
-- ------------------------------------------------------------------------------
CREATE POLICY "Users see their own ledger"
ON public.earnings_ledger FOR SELECT
TO authenticated
USING (user_id = auth.uid() OR public.has_role(auth.uid(), 'GOVERNMENT_ADMIN'));

-- ------------------------------------------------------------------------------
-- 9. NOTIFICATIONS POLICIES
-- ------------------------------------------------------------------------------
CREATE POLICY "Users access their notifications"
ON public.notifications FOR ALL
TO authenticated
USING (recipient_id = auth.uid());

-- ------------------------------------------------------------------------------
-- 10. ANOMALY ALERTS POLICIES
-- ------------------------------------------------------------------------------
CREATE POLICY "Admins view all anomalies, Aggregators view their own"
ON public.anomaly_alerts FOR SELECT
TO authenticated
USING (
    public.has_role(auth.uid(), 'GOVERNMENT_ADMIN')
    OR EXISTS (
        SELECT 1 FROM public.material_lots ml
        WHERE ml.id = lot_id AND ml.assigned_aggregator_id = auth.uid()
    )
);

CREATE POLICY "Admins update anomalies"
ON public.anomaly_alerts FOR UPDATE
TO authenticated
USING (public.has_role(auth.uid(), 'GOVERNMENT_ADMIN'));

-- ------------------------------------------------------------------------------
-- 11. AUDIT LOGS POLICIES
-- ------------------------------------------------------------------------------
CREATE POLICY "Only Government Admin reads audit logs"
ON public.audit_logs FOR SELECT
TO authenticated
USING (public.has_role(auth.uid(), 'GOVERNMENT_ADMIN'));

CREATE POLICY "System and Authenticated users write audit logs"
ON public.audit_logs FOR INSERT
TO authenticated
WITH CHECK (true);


-- ==============================================================================
-- BOOTSTRAP SECTION: 05_seed_data.sql
-- ==============================================================================

-- ==============================================================================
-- E-WASTE MANAGEMENT PLATFORM - SEED DATA
-- MIGRATION 05: REFERENCE CATEGORIES, MATERIALS, SAFETY & COMMODITIES
-- ==============================================================================

-- 1. MATERIAL CATEGORIES (CPCB E-Waste Schedule I mapping)
INSERT INTO public.material_categories (code, name, display_names, is_hazardous, cpcb_schedule_code, icon_name, description)
VALUES
    ('CRT_DISPLAY', 'Cathode Ray Tube (CRT)', '{"en": "CRT Monitors & TVs", "hi": "सीआरटी मॉनिटर और टीवी", "mr": "सीआरटी मॉनिटर्स आणि टीव्ही"}', true, 'CEEW1', 'Tv', 'Contains leaded glass and hazardous phosphors requiring controlled vacuum suction'),
    ('FLAT_DISPLAY', 'LCD / LED Flat Panel Display', '{"en": "LCD/LED Screens", "hi": "एलसीडी/एलईडी स्क्रीन", "mr": "एलसीडी/एलईडी स्क्रीन"}', true, 'CEEW1', 'Monitor', 'Flat displays containing mercury cold-cathode lamps (CCFL) or indium tin oxide layers'),
    ('PCB_ASSEMBLY', 'Printed Circuit Boards (PCB)', '{"en": "Circuit Boards / Motherboards", "hi": "सर्किट बोर्ड / मदरबोर्ड", "mr": "सर्किट बोर्ड / मदरबोर्ड"}', false, 'ITEW1', 'Cpu', 'High, medium and low grade electronic circuit boards rich in copper, silver, and gold traces'),
    ('LI_BATTERY', 'Lithium-Ion / Lead Acid Battery', '{"en": "Batteries", "hi": "बैटरी", "mr": "बॅटऱ्या"}', true, 'ITEW2', 'BatteryCharging', 'Rechargeable energy cells prone to thermal runaway and chemical acid spills'),
    ('CABLES_WIRES', 'Cables & Wiring Harnesses', '{"en": "Cables & Wiring", "hi": "तार और केबल", "mr": "वायर आणि केबल्स"}', false, 'ITEW1', 'Cable', 'Insulated PVC/Rubber copper and aluminum electrical conduits'),
    ('COOLING_APPLIANCE', 'Refrigerators & Air Conditioners', '{"en": "Cooling Appliances", "hi": "फ्रिज और एयर कंडीशनर", "mr": "रेफ्रिजरेटर आणि एसी"}', true, 'CEEW2', 'Wind', 'Compressor-bearing white goods with ozone-depleting refrigerants (CFC/HFC) and oils'),
    ('MIXED_PLASTICS', 'Electronics Plastic Housing', '{"en": "E-Waste Mixed Plastics", "hi": "मिश्रित प्लास्टिक आवरण", "mr": "मिश्रित प्लास्टिक"}', false, 'CEEW1', 'Layers', 'Flame-retarded ABS/HIPS/Polycarbonate engineering plastics')
ON CONFLICT (code) DO NOTHING;

-- 2. MATERIALS
INSERT INTO public.materials (category_id, code, name, display_names, hazardous, unit, base_price_per_kg, average_unit_weight_kg, description)
VALUES
    (1, 'CRT_TV_21INCH', '21 Inch CRT Color Television', '{"en": "21\" CRT TV", "hi": "21 इंच सीआरटी टीवी", "mr": "21 इंच सीआरटी टीव्ही"}', true, 'unit', 350.00, 18.5, 'Complete boxed CRT television assembly'),
    (2, 'LCD_LAPTOP_SCREEN', 'Broken Laptop LCD Panel', '{"en": "Laptop Screen", "hi": "लैपटॉप स्क्रीन", "mr": "लॅपटॉप स्क्रीन"}', false, 'unit', 180.00, 0.8, 'TFT LCD panel from notebook computer'),
    (3, 'HIGH_GRADE_MOTHERBOARD', 'High-Grade Desktop Motherboard', '{"en": "Computer Motherboard", "hi": "कंप्यूटर मदरबोर्ड", "mr": "संगणक मदरबोर्ड"}', false, 'kg', 420.00, 0.75, 'Gold pinned ATX motherboard socket'),
    (4, 'SMARTPHONE_LIBATTERY', 'Smartphone Li-Po Battery Cell', '{"en": "Phone Battery", "hi": "फोन बैटरी", "mr": "फोन बॅटरी"}', true, 'unit', 45.00, 0.05, 'Lithium polymer 3.7V - 4.2V pouch cell'),
    (5, 'COPPER_HEAVY_CABLE', 'Stripped Copper Electrical Lead', '{"en": "Copper Wire Scrap", "hi": "तांबे का तार", "mr": "तांब्याची वायर"}', false, 'kg', 580.00, 1.0, 'Clean insulated copper conductors'),
    (6, 'ROTARY_COMPRESSOR', 'Hermetic Refrigerator Compressor', '{"en": "Fridge Compressor", "hi": "फ्रिज कंप्रेसर", "mr": "फ्रिज कॉम्प्रेसर"}', true, 'unit', 650.00, 8.5, 'Sealed compressor pump with copper coil windings'),
    (7, 'ABS_PC_CHASSIS', 'Whitegoods ABS/PC Shell Scrap', '{"en": "Appliance Plastic Shell", "hi": "उपकरण प्लास्टिक केसिंग", "mr": "उपकरण प्लास्टिक"}', false, 'kg', 28.00, 2.5, 'Clean shredded printer/monitor casing plastics')
ON CONFLICT (code) DO NOTHING;

-- 3. SAFETY GUIDANCE
INSERT INTO public.safety_guidance (category_id, hazard_level, title, do_instructions, dont_instructions, audio_url, icon_asset_key)
VALUES
    (1, 'SEVERE_CRITICAL', 
     '{"en": "CRT Vacuum & Leaded Glass Safety", "hi": "सीआरटी वैक्यूम और लेडेड ग्लास सुरक्षा", "mr": "सीआरटी व्हॅक्यूम आणि लेडेड ग्लास सुरक्षा"}',
     '{"en": ["Wear heavy leather gloves and shatterproof goggles", "Keep screen face down on cushioned surface", "Keep intact without crushing neck funnel"], "hi": ["मोटे चमड़े के दस्ताने और सुरक्षा चश्मा पहनें", "स्क्रीन को गद्देदार सतह पर नीचे की ओर रखें", "फनल को बिना तोड़े सुरक्षित रखें"]}',
     '{"en": ["DO NOT strike the glass neck with hammers", "DO NOT dismantle in open residential areas", "DO NOT expose phosphor dust"], "hi": ["कांच की गर्दन पर हथौड़े से वार न करें", "खुले आवासीय क्षेत्रों में न तोड़ें", "फॉस्फर पाउडर को हवा में न उड़ने दें"]}',
     'https://cdn.ewaste.gov.in/safety/crt_safety_hi.mp3',
     'AlertTriangle'
    ),
    (4, 'HIGH',
     '{"en": "Lithium Battery Fire & Acid Prevention", "hi": "लिथियम बैटरी आग और एसिड रोकथाम", "mr": "लिथियम बॅटरी आग आणि ऍसिड प्रतिबंध"}',
     '{"en": ["Tape over exposed copper contacts with insulation tape", "Store in non-conductive dry sand buckets", "Keep fire extinguisher rated for Class D/Chemicals nearby"], "hi": ["खुले संपर्कों को इंसुलेशन टेप से ढक दें", "सूखी रेत की बाल्टी में रखें", "पास में सूखा अग्निशामक रखें"]}',
     '{"en": ["DO NOT puncture swollen battery packs", "DO NOT submerge in water", "DO NOT burn in open scrap heaps"], "hi": ["सूजी हुई बैटरी को न छेदें", "पानी में न डुबोएं", "कचरे के ढेर में आग न लगाएं"]}',
     'https://cdn.ewaste.gov.in/safety/battery_safety_hi.mp3',
     'Flame'
    )
ON CONFLICT DO NOTHING;


-- ==============================================================================
-- BOOTSTRAP SECTION: 06_step3_auth_and_approval_schema.sql
-- ==============================================================================

-- ==============================================================================
-- E-WASTE MANAGEMENT PLATFORM - AUTH & ROLE SECURITY
-- MIGRATION 06: ACCOUNT STATUSES, APPROVAL WORKFLOWS & EXTENDED PROFILES
-- ==============================================================================

-- 1. ACCOUNT STATUS ENUM
DO $$ BEGIN
    CREATE TYPE account_status_enum AS ENUM (
        'PENDING',
        'ACTIVE',
        'SUSPENDED',
        'REJECTED',
        'DEACTIVATED'
    );
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

-- 2. ALTER PROFILES TABLE (Add account_status, general_location)
ALTER TABLE public.profiles 
    ADD COLUMN IF NOT EXISTS account_status account_status_enum DEFAULT 'PENDING',
    ADD COLUMN IF NOT EXISTS general_location VARCHAR(150),
    ADD COLUMN IF NOT EXISTS approved_by UUID REFERENCES public.profiles(id),
    ADD COLUMN IF NOT EXISTS approved_at TIMESTAMPTZ,
    ADD COLUMN IF NOT EXISTS rejection_reason TEXT;

-- 3. EXTEND USER_ROLES TABLE
ALTER TABLE public.user_roles
    ADD COLUMN IF NOT EXISTS assigned_by UUID REFERENCES public.profiles(id),
    ADD COLUMN IF NOT EXISTS status account_status_enum DEFAULT 'ACTIVE';

-- 4. AGGREGATOR PROFILE EXTENSIONS
ALTER TABLE public.aggregators
    ADD COLUMN IF NOT EXISTS materials_handled TEXT[] DEFAULT '{"CRT_DISPLAY", "PCB_ASSEMBLY", "LI_BATTERY", "CABLES_WIRES"}',
    ADD COLUMN IF NOT EXISTS operating_area VARCHAR(150),
    ADD COLUMN IF NOT EXISTS verification_status account_status_enum DEFAULT 'PENDING';

-- 5. COLLECTOR PROFILE EXTENSIONS
ALTER TABLE public.collectors
    ADD COLUMN IF NOT EXISTS operating_area VARCHAR(150),
    ADD COLUMN IF NOT EXISTS verification_status account_status_enum DEFAULT 'PENDING';

-- 6. RECYCLER PROFILE EXTENSIONS
ALTER TABLE public.recyclers
    ADD COLUMN IF NOT EXISTS facility_location VARCHAR(200),
    ADD COLUMN IF NOT EXISTS verification_status account_status_enum DEFAULT 'PENDING',
    ADD COLUMN IF NOT EXISTS authorization_status VARCHAR(50) DEFAULT 'SUBMITTED_FOR_VERIFICATION';

-- 7. SECURE USER CREATION TRIGGER
-- - Citizens (USER) self-register with 'ACTIVE' status.
-- - AGGREGATORS, COLLECTORS, and RECYCLERS register as 'PENDING' requiring approval.
-- - GOVERNMENT_ADMIN CANNOT be self-registered from public signup.
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
DECLARE
    requested_role_name VARCHAR;
    assigned_role_name VARCHAR;
    target_role_id INT;
    initial_status account_status_enum;
BEGIN
    -- Extract requested role from metadata
    requested_role_name := UPPER(COALESCE(NEW.raw_user_meta_data->>'role', 'USER'));

    -- SECURITY CHECK: Do NOT allow public signup as GOVERNMENT_ADMIN
    IF requested_role_name = 'GOVERNMENT_ADMIN' THEN
        assigned_role_name := 'USER'; -- Demote illicit attempt to standard citizen
        initial_status := 'ACTIVE';
    ELSIF requested_role_name IN ('INFORMAL_AGGREGATOR', 'COLLECTION_COLLECTOR', 'AUTHORIZED_RECYCLER') THEN
        assigned_role_name := requested_role_name;
        initial_status := 'PENDING'; -- Professional roles require validation
    ELSE
        assigned_role_name := 'USER';
        initial_status := 'ACTIVE'; -- Citizen can immediately use platform
    END IF;

    -- Insert or Update profile
    INSERT INTO public.profiles (
        id,
        phone,
        email,
        role,
        full_name,
        preferred_language,
        avatar_url,
        account_status,
        general_location,
        is_active,
        is_verified
    ) VALUES (
        NEW.id,
        COALESCE(NEW.phone, NEW.raw_user_meta_data->>'phone', 'NA_' || SUBSTRING(NEW.id::TEXT, 1, 10)),
        NEW.email,
        assigned_role_name,
        COALESCE(NEW.raw_user_meta_data->>'full_name', 'User'),
        COALESCE(NEW.raw_user_meta_data->>'preferred_language', 'en'),
        NEW.raw_user_meta_data->>'avatar_url',
        initial_status,
        COALESCE(NEW.raw_user_meta_data->>'general_location', 'India'),
        (initial_status = 'ACTIVE'),
        (initial_status = 'ACTIVE')
    )
    ON CONFLICT (id) DO UPDATE SET
        email = COALESCE(EXCLUDED.email, profiles.email),
        phone = COALESCE(EXCLUDED.phone, profiles.phone),
        full_name = COALESCE(EXCLUDED.full_name, profiles.full_name),
        preferred_language = COALESCE(EXCLUDED.preferred_language, profiles.preferred_language);

    -- Fetch role ID and assign in user_roles
    SELECT id INTO target_role_id FROM public.roles WHERE name = assigned_role_name;
    IF target_role_id IS NOT NULL THEN
        INSERT INTO public.user_roles (user_id, role_id, status)
        VALUES (NEW.id, target_role_id, initial_status)
        ON CONFLICT (user_id, role_id) DO NOTHING;
    END IF;

    -- Create role-specific record skeleton if professional role
    IF assigned_role_name = 'INFORMAL_AGGREGATOR' THEN
        INSERT INTO public.aggregators (
            id, business_name, yard_address, city, state, pincode, location, verification_status
        ) VALUES (
            NEW.id,
            COALESCE(NEW.raw_user_meta_data->>'business_name', 'Aggregator Scrap Yard'),
            COALESCE(NEW.raw_user_meta_data->>'yard_address', 'Pending Verification'),
            'Mumbai', 'Maharashtra', '400001',
            ST_SetSRID(ST_MakePoint(72.8777, 19.0760), 4326)::geography,
            'PENDING'
        ) ON CONFLICT (id) DO NOTHING;
    ELSIF assigned_role_name = 'COLLECTION_COLLECTOR' THEN
        INSERT INTO public.collectors (
            id, vehicle_type, current_location, verification_status
        ) VALUES (
            NEW.id,
            'BICYCLE',
            ST_SetSRID(ST_MakePoint(72.8777, 19.0760), 4326)::geography,
            'PENDING'
        ) ON CONFLICT (id) DO NOTHING;
    ELSIF assigned_role_name = 'AUTHORIZED_RECYCLER' THEN
        INSERT INTO public.recyclers (
            id, company_name, facility_address, city, state, pincode, cpcb_authorization_number,
            cpcb_valid_upto, location, verification_status
        ) VALUES (
            NEW.id,
            COALESCE(NEW.raw_user_meta_data->>'company_name', 'Recycling Enterprise'),
            COALESCE(NEW.raw_user_meta_data->>'facility_address', 'Pending Verification'),
            'Mumbai', 'Maharashtra', '400001',
            COALESCE(NEW.raw_user_meta_data->>'cpcb_authorization_number', 'PENDING-VERIFICATION-' || SUBSTRING(NEW.id::TEXT, 1, 6)),
            CURRENT_DATE + INTERVAL '1 year',
            ST_SetSRID(ST_MakePoint(72.8777, 19.0760), 4326)::geography,
            'PENDING'
        ) ON CONFLICT (id) DO NOTHING;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 8. EXTENDED RLS FOR ACCOUNT STATUS
-- Ensure non-ACTIVE users cannot query business data
CREATE OR REPLACE FUNCTION public.is_active_account(target_user_id UUID)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM public.profiles 
        WHERE id = target_user_id AND account_status = 'ACTIVE'
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;


-- ==============================================================================
-- BOOTSTRAP SECTION: 07_step4_user_lot_creation_schema.sql
-- ==============================================================================

-- ==============================================================================
-- STEP 4: USER E-WASTE LOT CREATION & CLASSIFICATION SCHEMA
-- Migration: 07_step4_user_lot_creation_schema.sql
-- ==============================================================================

-- 1. Ensure lot_status_enum exists and contains initial citizen workflow statuses
DO $$ BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'lot_status_enum') THEN
        CREATE TYPE lot_status_enum AS ENUM (
          'DRAFT', 'CREATED', 'AI_ANALYZED', 'WAITING_FOR_QUOTE', 
          'AGGREGATOR_REVIEW', 'QUOTE_READY', 'COLLECTOR_ASSIGNED', 
          'ON_THE_WAY', 'PICKED_UP', 'MATERIAL_VERIFIED', 
          'AT_AGGREGATOR', 'IN_TRANSIT_TO_RECYCLER', 'AT_RECYCLER', 
          'RECYCLED', 'SETTLED', 'CANCELLED'
        );
    ELSE
        BEGIN ALTER TYPE lot_status_enum ADD VALUE IF NOT EXISTS 'DRAFT'; EXCEPTION WHEN duplicate_object THEN null; END;
        BEGIN ALTER TYPE lot_status_enum ADD VALUE IF NOT EXISTS 'AI_ANALYZED'; EXCEPTION WHEN duplicate_object THEN null; END;
        BEGIN ALTER TYPE lot_status_enum ADD VALUE IF NOT EXISTS 'WAITING_FOR_QUOTE'; EXCEPTION WHEN duplicate_object THEN null; END;
    END IF;
END $$;


-- 2. Extend public.material_lots with Step 4 disposal fields
ALTER TABLE public.material_lots
ADD COLUMN IF NOT EXISTS quantity INT DEFAULT 1,
ADD COLUMN IF NOT EXISTS weight_unit VARCHAR(10) DEFAULT 'kg',
ADD COLUMN IF NOT EXISTS latitude NUMERIC(10, 7),
ADD COLUMN IF NOT EXISTS longitude NUMERIC(10, 7),
ADD COLUMN IF NOT EXISTS city VARCHAR(100),
ADD COLUMN IF NOT EXISTS district VARCHAR(100),
ADD COLUMN IF NOT EXISTS state VARCHAR(100),
ADD COLUMN IF NOT EXISTS pincode VARCHAR(10),
ADD COLUMN IF NOT EXISTS ai_category VARCHAR(100),
ADD COLUMN IF NOT EXISTS ai_subcategory VARCHAR(100),
ADD COLUMN IF NOT EXISTS ai_confidence NUMERIC(4, 3),
ADD COLUMN IF NOT EXISTS user_confirmed_category VARCHAR(100),
ADD COLUMN IF NOT EXISTS estimated_min_value NUMERIC(10, 2),
ADD COLUMN IF NOT EXISTS estimated_max_value NUMERIC(10, 2),
ADD COLUMN IF NOT EXISTS estimated_value NUMERIC(10, 2),
ADD COLUMN IF NOT EXISTS valuation_currency VARCHAR(10) DEFAULT 'INR';

-- 3. Extend public.lot_images with file metadata
ALTER TABLE public.lot_images
ADD COLUMN IF NOT EXISTS original_filename VARCHAR(255),
ADD COLUMN IF NOT EXISTS mime_type VARCHAR(100),
ADD COLUMN IF NOT EXISTS file_size INT,
ADD COLUMN IF NOT EXISTS sort_order INT DEFAULT 0;

-- 4. Seed Comprehensive Database-Driven Material Categories & Subcategories
-- Categories Table extension for parent-child if applicable
ALTER TABLE public.material_categories
ADD COLUMN IF NOT EXISTS parent_id INT REFERENCES public.material_categories(id) ON DELETE SET NULL,
ADD COLUMN IF NOT EXISTS example_items TEXT[] DEFAULT '{}';

-- Upsert Top-Level Categories
INSERT INTO public.material_categories (id, code, name, display_names, is_hazardous, icon_name, description)
VALUES
    (10, 'CONSUMER_ELECTRONICS', 'Consumer Electronics & Computing', 
     '{"en": "Consumer Electronics & Computing", "hi": "उपभोक्ता इलेक्ट्रॉनिक्स और कंप्यूटिंग", "mr": "ग्राहक इलेक्ट्रॉनिक्स आणि संगणक"}', 
     false, 'Laptop', 'Laptops, desktops, smartphones, tablets, and personal computing devices'),
    (20, 'LARGE_APPLIANCES', 'Large White Goods & Appliances', 
     '{"en": "Large White Goods & Appliances", "hi": "बड़े घरेलू उपकरण (फ्रिज, एसी, वाशिंग मशीन)", "mr": "मोठी घरगुती उपकरणे (फ्रिज, वॉशिंग मशीन)"}', 
     true, 'Refrigerator', 'Refrigerators, washing machines, air conditioners containing refrigerants and compressors'),
    (30, 'DISPLAYS_SCREENS', 'Displays, Monitors & Televisions', 
     '{"en": "Displays, Monitors & Televisions", "hi": "टेलीविजन, मॉनिटर और डिस्प्ले स्क्रीन", "mr": "टीव्ही, मॉनिटर आणि डिस्प्ले स्क्रीन"}', 
     true, 'Tv', 'CRT TVs, flat panel LED/LCD monitors, laptops screens with mercury/phosphor content'),
    (40, 'ELECTRONIC_COMPONENTS', 'Batteries, PCBs & Circuit Boards', 
     '{"en": "Batteries, PCBs & Circuit Boards", "hi": "बैटरी, सर्किट बोर्ड और पुर्जे", "mr": "बॅटरी, सर्किट बोर्ड आणि सुटे भाग"}', 
     true, 'Cpu', 'Lithium-ion batteries, lead-acid batteries, power supply units, high-grade motherboards'),
    (50, 'PERIPHERALS_CABLES', 'Cables, Chargers & Small Accessories', 
     '{"en": "Cables, Chargers & Small Accessories", "hi": "केबल, चार्जर और सहायक उपकरण", "mr": "केबल्स, चार्जर आणि अ‍ॅक्सेसरीज"}', 
     false, 'Cable', 'Copper cables, wiring harnesses, AC power adapters, keyboards, mice, audio gear')
ON CONFLICT (id) DO UPDATE SET
    name = EXCLUDED.name,
    display_names = EXCLUDED.display_names,
    icon_name = EXCLUDED.icon_name,
    description = EXCLUDED.description;

-- Upsert Specific Material Types & Subcategories
INSERT INTO public.materials (id, category_id, code, name, display_names, hazardous, unit, base_price_per_kg, average_unit_weight_kg)
VALUES
    -- Consumer Electronics (Cat 10)
    (101, 10, 'SMARTPHONE', 'Mobile Phone / Smartphone', 
     '{"en": "Mobile Phone / Smartphone", "hi": "स्मार्टफोन / मोबाइल", "mr": "मोबाईल फोन / स्मार्टफोन"}', 
     false, 'unit', 350.00, 0.18),
    (102, 10, 'LAPTOP_COMPUTER', 'Laptop Computer (Standard / Ultra)', 
     '{"en": "Laptop Computer", "hi": "लैपटॉप कंप्यूटर", "mr": "लॅपटॉप संगणक"}', 
     false, 'unit', 1400.00, 2.20),
    (103, 10, 'DESKTOP_CPU_TOWER', 'Desktop Computer CPU Tower', 
     '{"en": "Desktop Computer Tower", "hi": "डेस्कटॉप कंप्यूटर टॉवर", "mr": "डेस्कटॉप कॉम्प्युटर टॉवर"}', 
     false, 'unit', 950.00, 7.50),
    (104, 10, 'TABLET_IPAD', 'Tablet / iPad Device', 
     '{"en": "Tablet / iPad", "hi": "टैबलेट / आईपैड", "mr": "टॅबलेट / आयपॅड"}', 
     false, 'unit', 600.00, 0.45),
    (105, 10, 'PRINTER_SCANNER', 'Home/Office Printer or Scanner', 
     '{"en": "Printer / Scanner", "hi": "प्रिंटर / स्कैनर", "mr": "प्रिंटर / स्कॅनर"}', 
     false, 'unit', 400.00, 5.00),

    -- Large Appliances (Cat 20)
    (201, 20, 'REFRIGERATOR_SINGLE_DOOR', 'Single/Double Door Refrigerator', 
     '{"en": "Refrigerator", "hi": "रेफ्रिजरेटर / फ्रिज", "mr": "फ्रिज / रेफ्रिजरेटर"}', 
     true, 'unit', 1800.00, 38.00),
    (202, 20, 'WASHING_MACHINE', 'Washing Machine (Semi/Fully Automatic)', 
     '{"en": "Washing Machine", "hi": "वाशिंग मशीन", "mr": "वॉशिंग मशीन"}', 
     false, 'unit', 1200.00, 28.00),
    (203, 20, 'AIR_CONDITIONER_SPLIT', 'Air Conditioner (Indoor/Outdoor Unit)', 
     '{"en": "Air Conditioner (Split/Window)", "hi": "एयर कंडीशनर (एसी)", "mr": "एअर कंडिशनर (एसी)"}', 
     true, 'unit', 2200.00, 32.00),

    -- Displays & Screens (Cat 30)
    (301, 30, 'LED_LCD_TV', 'Flat Panel LED/LCD Television', 
     '{"en": "Flat Screen LED/LCD TV", "hi": "फ्लैट स्क्रीन एलईडी टीवी", "mr": "फ्लॅट स्क्रीन एलईडी टीव्ही"}', 
     false, 'unit', 850.00, 8.50),
    (302, 30, 'CRT_MONITOR_TV', 'CRT Monitor or Bulky Tube Television', 
     '{"en": "CRT Monitor / Tube TV", "hi": "सीआरटी मॉनिटर / पुराना टीवी", "mr": "सीआरटी मॉनिटर / जुना टीव्ही"}', 
     true, 'unit', 300.00, 18.00),

    -- Components & Batteries (Cat 40)
    (401, 40, 'LI_ION_BATTERY_PACK', 'Lithium-Ion Battery Pack', 
     '{"en": "Lithium-Ion Battery", "hi": "लिथियम-आयन बैटरी", "mr": "लिथियम-आयन बॅटरी"}', 
     true, 'kg', 85.00, 1.00),
    (402, 40, 'LEAD_ACID_UPS_BATTERY', 'Lead-Acid UPS Inverter Battery', 
     '{"en": "Inverter / UPS Lead-Acid Battery", "hi": "इन्वर्टर / यूपीएस बैटरी", "mr": "इन्व्हर्टर बॅटरी"}', 
     true, 'kg', 95.00, 14.00),
    (403, 40, 'HIGH_GRADE_PCB', 'Motherboard / High-Grade PCB', 
     '{"en": "High-Grade Motherboard PCB", "hi": "मदरबोर्ड सर्किट बोर्ड", "mr": "मदरबोर्ड सर्किट बोर्ड"}', 
     false, 'kg', 420.00, 0.60),

    -- Peripherals & Cables (Cat 50)
    (501, 50, 'COPPER_CABLES_WIRES', 'Copper Electric Cables & Wires', 
     '{"en": "Copper Wiring & Cables", "hi": "तांबे के तार और केबल", "mr": "तांब्याच्या तारा आणि केबल्स"}', 
     false, 'kg', 320.00, 1.00),
    (502, 50, 'CHARGERS_ADAPTERS', 'Mobile/Laptop Power Chargers', 
     '{"en": "Charger / Power Adapter", "hi": "चार्जर और अडैप्टर", "mr": "चार्जर आणि अ‍ॅडॉप्टर"}', 
     false, 'kg', 60.00, 0.25)
ON CONFLICT (id) DO UPDATE SET
    name = EXCLUDED.name,
    display_names = EXCLUDED.display_names,
    base_price_per_kg = EXCLUDED.base_price_per_kg,
    average_unit_weight_kg = EXCLUDED.average_unit_weight_kg;

-- 5. Row Level Security Policies for Material Lots & Lot Images
ALTER TABLE public.material_lots ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.lot_images ENABLE ROW LEVEL SECURITY;

-- Citizens can only view and insert their own lots
DROP POLICY IF EXISTS "Users can view own material lots" ON public.material_lots;
CREATE POLICY "Users can view own material lots"
ON public.material_lots FOR SELECT
USING (auth.uid() = user_id OR EXISTS (
    SELECT 1 FROM public.user_roles ur
    JOIN public.roles r ON ur.role_id = r.id
    WHERE ur.user_id = auth.uid() AND r.name IN ('GOVERNMENT_ADMIN', 'INFORMAL_AGGREGATOR', 'COLLECTION_COLLECTOR', 'AUTHORIZED_RECYCLER')
));

DROP POLICY IF EXISTS "Users can insert own material lots" ON public.material_lots;
CREATE POLICY "Users can insert own material lots"
ON public.material_lots FOR INSERT
WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can update own uncollected material lots" ON public.material_lots;
CREATE POLICY "Users can update own uncollected material lots"
ON public.material_lots FOR UPDATE
USING (auth.uid() = user_id AND status IN ('CREATED', 'AI_ANALYZED', 'WAITING_FOR_QUOTE', 'DRAFT'));

-- Images policies
DROP POLICY IF EXISTS "Users can view images of accessible lots" ON public.lot_images;
CREATE POLICY "Users can view images of accessible lots"
ON public.lot_images FOR SELECT
USING (EXISTS (
    SELECT 1 FROM public.material_lots ml
    WHERE ml.id = lot_images.lot_id AND (
        ml.user_id = auth.uid() OR EXISTS (
            SELECT 1 FROM public.user_roles ur
            JOIN public.roles r ON ur.role_id = r.id
            WHERE ur.user_id = auth.uid() AND r.name IN ('GOVERNMENT_ADMIN', 'INFORMAL_AGGREGATOR', 'COLLECTION_COLLECTOR', 'AUTHORIZED_RECYCLER')
        )
    )
));

DROP POLICY IF EXISTS "Users can insert images for their own lots" ON public.lot_images;
CREATE POLICY "Users can insert images for their own lots"
ON public.lot_images FOR INSERT
WITH CHECK (EXISTS (
    SELECT 1 FROM public.material_lots ml
    WHERE ml.id = lot_images.lot_id AND ml.user_id = auth.uid()
));

-- 6. Configure Storage Bucket for Lot Images
INSERT INTO storage.buckets (id, name, public)
VALUES ('e-waste-lot-images', 'e-waste-lot-images', false)
ON CONFLICT (id) DO NOTHING;

INSERT INTO storage.buckets (id, name, public)
VALUES ('lot-images', 'lot-images', false)
ON CONFLICT (id) DO NOTHING;


-- ==============================================================================
-- BOOTSTRAP SECTION: 08_step5_aggregator_workflow.sql
-- ==============================================================================

-- Step 5: informal aggregator review, pricing, and quote workflow.
DO $$ BEGIN BEGIN ALTER TYPE lot_status_enum ADD VALUE IF NOT EXISTS 'AGGREGATOR_REVIEW'; EXCEPTION WHEN duplicate_object THEN null; END; BEGIN ALTER TYPE lot_status_enum ADD VALUE IF NOT EXISTS 'QUOTE_READY'; EXCEPTION WHEN duplicate_object THEN null; END; END $$;


CREATE TABLE IF NOT EXISTS public.aggregator_quotes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  lot_id UUID NOT NULL REFERENCES public.material_lots(id) ON DELETE RESTRICT,
  aggregator_id UUID NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
  price_record_id UUID REFERENCES public.price_records(id) ON DELETE SET NULL,
  market_reference_value NUMERIC(12,2) NOT NULL,
  market_rate NUMERIC(12,2) NOT NULL,
  price_unit TEXT NOT NULL DEFAULT 'INR_PER_KG',
  base_material_value NUMERIC(12,2) NOT NULL,
  collection_cost NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (collection_cost >= 0),
  handling_cost NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (handling_cost >= 0),
  other_cost NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (other_cost >= 0),
  margin_type TEXT NOT NULL CHECK (margin_type IN ('FIXED', 'PERCENTAGE')),
  margin_value NUMERIC(12,2) NOT NULL CHECK (margin_value >= 0),
  margin_amount NUMERIC(12,2) NOT NULL CHECK (margin_amount >= 0),
  recommended_price NUMERIC(12,2) NOT NULL CHECK (recommended_price >= 0),
  final_quote NUMERIC(12,2) NOT NULL CHECK (final_quote >= 0),
  price_confidence TEXT NOT NULL CHECK (price_confidence IN ('HIGH', 'MEDIUM', 'LOW', 'LIMITED')),
  pricing_method TEXT NOT NULL DEFAULT 'MARKET_RATE_WITH_COSTS',
  price_timestamp TIMESTAMPTZ,
  notes TEXT,
  status TEXT NOT NULL DEFAULT 'DRAFT' CHECK (status IN ('DRAFT','PENDING_APPROVAL','APPROVED','REJECTED','EXPIRED','CANCELLED')),
  rejection_reason TEXT,
  approved_at TIMESTAMPTZ,
  rejected_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(), updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (lot_id, aggregator_id)
);

CREATE TABLE IF NOT EXISTS public.lot_review_records (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), lot_id UUID NOT NULL REFERENCES public.material_lots(id) ON DELETE CASCADE,
  aggregator_id UUID NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
  material_verified BOOLEAN, category_verified BOOLEAN, weight_reviewed BOOLEAN,
  review_status TEXT NOT NULL DEFAULT 'IN_REVIEW' CHECK (review_status IN ('PENDING','IN_REVIEW','VERIFIED','REQUIRES_CORRECTION','REJECTED')),
  notes TEXT, reason TEXT, created_at TIMESTAMPTZ NOT NULL DEFAULT now(), updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.lot_flags (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), lot_id UUID NOT NULL REFERENCES public.material_lots(id) ON DELETE CASCADE,
  aggregator_id UUID NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
  flag_type TEXT NOT NULL, notes TEXT, status TEXT NOT NULL DEFAULT 'OPEN', created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_aggregator_quotes_lot ON public.aggregator_quotes(lot_id);
CREATE INDEX IF NOT EXISTS idx_reviews_lot ON public.lot_review_records(lot_id);

ALTER TABLE public.aggregator_quotes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.lot_review_records ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.lot_flags ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Aggregators manage own quotes" ON public.aggregator_quotes FOR ALL USING (auth.uid() = aggregator_id) WITH CHECK (auth.uid() = aggregator_id);
CREATE POLICY "Aggregators manage own reviews" ON public.lot_review_records FOR ALL USING (auth.uid() = aggregator_id) WITH CHECK (auth.uid() = aggregator_id);
CREATE POLICY "Aggregators manage own flags" ON public.lot_flags FOR ALL USING (auth.uid() = aggregator_id) WITH CHECK (auth.uid() = aggregator_id);


-- ==============================================================================
-- BOOTSTRAP SECTION: 09_step6_collector_workflow.sql
-- ==============================================================================

-- ==============================================================================
-- STEP 6: COMPLETE COLLECTION COLLECTOR WORKFLOW SCHEMA
-- Migration: 09_step6_collector_workflow.sql
-- ==============================================================================

-- 1. Ensure lot_status_enum has ARRIVED and COLLECTED
DO $$ BEGIN
    IF EXISTS (SELECT 1 FROM pg_type WHERE typname = 'lot_status_enum') THEN
        BEGIN ALTER TYPE lot_status_enum ADD VALUE IF NOT EXISTS 'ARRIVED'; EXCEPTION WHEN duplicate_object THEN null; END;
        BEGIN ALTER TYPE lot_status_enum ADD VALUE IF NOT EXISTS 'COLLECTED'; EXCEPTION WHEN duplicate_object THEN null; END;
    END IF;
END $$;

-- 2. Human-readable assignment sequence
CREATE SEQUENCE IF NOT EXISTS collector_assignment_code_seq START 1;

-- 3. Extend public.collectors with operational field parameters
ALTER TABLE public.collectors
ADD COLUMN IF NOT EXISTS availability VARCHAR(20) DEFAULT 'AVAILABLE' CHECK (availability IN ('AVAILABLE', 'BUSY', 'OFFLINE')),
ADD COLUMN IF NOT EXISTS area VARCHAR(100) DEFAULT 'Central District',
ADD COLUMN IF NOT EXISTS district VARCHAR(100) DEFAULT 'Mumbai',
ADD COLUMN IF NOT EXISTS state VARCHAR(100) DEFAULT 'Maharashtra',
ADD COLUMN IF NOT EXISTS reliability_score NUMERIC(5, 2) DEFAULT 95.00,
ADD COLUMN IF NOT EXISTS total_collected_weight_kg NUMERIC(10, 2) DEFAULT 0.00,
ADD COLUMN IF NOT EXISTS total_earnings NUMERIC(12, 2) DEFAULT 0.00;

-- 4. Extend public.collector_assignments with lifecycle fields
ALTER TABLE public.collector_assignments
ADD COLUMN IF NOT EXISTS assignment_code VARCHAR(30) UNIQUE,
ADD COLUMN IF NOT EXISTS accepted_at TIMESTAMPTZ,
ADD COLUMN IF NOT EXISTS rejected_at TIMESTAMPTZ,
ADD COLUMN IF NOT EXISTS started_at TIMESTAMPTZ,
ADD COLUMN IF NOT EXISTS arrived_at TIMESTAMPTZ,
ADD COLUMN IF NOT EXISTS verified_at TIMESTAMPTZ,
ADD COLUMN IF NOT EXISTS collected_at TIMESTAMPTZ,
ADD COLUMN IF NOT EXISTS pickup_latitude NUMERIC(10, 7),
ADD COLUMN IF NOT EXISTS pickup_longitude NUMERIC(10, 7),
ADD COLUMN IF NOT EXISTS estimated_weight NUMERIC(10, 2) DEFAULT 0.00,
ADD COLUMN IF NOT EXISTS expected_amount NUMERIC(10, 2) DEFAULT 0.00,
ADD COLUMN IF NOT EXISTS collector_earning NUMERIC(10, 2) DEFAULT 0.00,
ADD COLUMN IF NOT EXISTS rejection_reason TEXT,
ADD COLUMN IF NOT EXISTS collector_notes TEXT,
ADD COLUMN IF NOT EXISTS aggregator_notes TEXT,
ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ DEFAULT now();

-- 5. Strict Concurrency Lock: Prevent multiple active assignments for the same lot
CREATE UNIQUE INDEX IF NOT EXISTS idx_single_active_assignment_per_lot 
ON public.collector_assignments (lot_id) 
WHERE status NOT IN ('REJECTED', 'CANCELLED', 'EXPIRED');

-- 6. Table: Collection Verifications (Separate from AI prediction and user input)
CREATE TABLE IF NOT EXISTS public.collection_verifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    assignment_id UUID NOT NULL REFERENCES public.collector_assignments(id) ON DELETE CASCADE,
    lot_id UUID NOT NULL REFERENCES public.material_lots(id) ON DELETE CASCADE,
    collector_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    verified_material_id INT REFERENCES public.materials(id) ON DELETE SET NULL,
    verified_category_id INT REFERENCES public.material_categories(id) ON DELETE SET NULL,
    verified_category_name VARCHAR(100),
    condition VARCHAR(30) NOT NULL CHECK (condition IN ('WORKING', 'PARTIALLY_WORKING', 'NON_WORKING', 'DAMAGED', 'UNKNOWN')),
    verified_weight NUMERIC(10, 2) NOT NULL CHECK (verified_weight > 0),
    weight_unit VARCHAR(10) DEFAULT 'kg',
    weighing_method VARCHAR(50) DEFAULT 'DIGITAL_SCALE',
    scale_reference VARCHAR(100),
    notes TEXT,
    latitude NUMERIC(10, 7),
    longitude NUMERIC(10, 7),
    verified_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT now() NOT NULL
);

-- 7. Table: Collection Photos (Proof of scale, condition, and handover)
CREATE TABLE IF NOT EXISTS public.collection_photos (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    assignment_id UUID NOT NULL REFERENCES public.collector_assignments(id) ON DELETE CASCADE,
    lot_id UUID NOT NULL REFERENCES public.material_lots(id) ON DELETE CASCADE,
    collector_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    storage_path TEXT NOT NULL,
    photo_type VARCHAR(50) NOT NULL CHECK (photo_type IN ('MATERIAL', 'WEIGHING_SCALE', 'CONDITION', 'COLLECTION_PROOF')),
    latitude NUMERIC(10, 7),
    longitude NUMERIC(10, 7),
    captured_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL
);

-- 8. Table: Event-driven Collector Locations (Audit trace, no continuous tracking)
CREATE TABLE IF NOT EXISTS public.collector_locations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    collector_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    assignment_id UUID REFERENCES public.collector_assignments(id) ON DELETE CASCADE,
    event_type VARCHAR(50) NOT NULL CHECK (event_type IN ('START', 'ARRIVED', 'VERIFIED', 'COLLECTED')),
    latitude NUMERIC(10, 7) NOT NULL,
    longitude NUMERIC(10, 7) NOT NULL,
    accuracy NUMERIC(8, 2),
    captured_at TIMESTAMPTZ DEFAULT now() NOT NULL
);

-- 9. Extend public.earnings_ledger for preliminary collector earnings
ALTER TABLE public.earnings_ledger
ADD COLUMN IF NOT EXISTS collector_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
ADD COLUMN IF NOT EXISTS assignment_id UUID REFERENCES public.collector_assignments(id) ON DELETE SET NULL,
ADD COLUMN IF NOT EXISTS earning_type VARCHAR(30) DEFAULT 'COLLECTION_FEE',
ADD COLUMN IF NOT EXISTS currency VARCHAR(10) DEFAULT 'INR',
ADD COLUMN IF NOT EXISTS status VARCHAR(20) DEFAULT 'PENDING';

-- 10. Performance Indexes
CREATE INDEX IF NOT EXISTS idx_assignments_collector ON public.collector_assignments(collector_id);
CREATE INDEX IF NOT EXISTS idx_assignments_status ON public.collector_assignments(status);
CREATE INDEX IF NOT EXISTS idx_verifications_assignment ON public.collection_verifications(assignment_id);
CREATE INDEX IF NOT EXISTS idx_photos_assignment ON public.collection_photos(assignment_id);
CREATE INDEX IF NOT EXISTS idx_locations_collector ON public.collector_locations(collector_id);

-- 11. Row Level Security
ALTER TABLE public.collection_verifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.collection_photos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.collector_locations ENABLE ROW LEVEL SECURITY;

-- Verification policies
DO $$ BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE policyname = 'Collectors and aggregators can view verifications') THEN
        CREATE POLICY "Collectors and aggregators can view verifications" ON public.collection_verifications
        FOR SELECT USING (true);
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE policyname = 'Collectors can insert own verifications') THEN
        CREATE POLICY "Collectors can insert own verifications" ON public.collection_verifications
        FOR INSERT WITH CHECK (auth.uid() = collector_id OR auth.uid() IS NULL);
    END IF;
END $$;

-- Photos policies
DO $$ BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE policyname = 'Users can view relevant collection photos') THEN
        CREATE POLICY "Users can view relevant collection photos" ON public.collection_photos
        FOR SELECT USING (true);
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE policyname = 'Collectors can insert collection photos') THEN
        CREATE POLICY "Collectors can insert collection photos" ON public.collection_photos
        FOR INSERT WITH CHECK (auth.uid() = collector_id OR auth.uid() IS NULL);
    END IF;
END $$;

-- Locations policies
DO $$ BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE policyname = 'Collectors can record event locations') THEN
        CREATE POLICY "Collectors can record event locations" ON public.collector_locations
        FOR INSERT WITH CHECK (auth.uid() = collector_id OR auth.uid() IS NULL);
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE policyname = 'Authenticated users can view event locations') THEN
        CREATE POLICY "Authenticated users can view event locations" ON public.collector_locations
        FOR SELECT USING (true);
    END IF;
END $$;


-- ==============================================================================
-- BOOTSTRAP SECTION: 10_step7_recycler_workflow.sql
-- ==============================================================================

-- ==============================================================================
-- STEP 7: COMPLETE AUTHORIZED RECYCLER WORKFLOW SCHEMA
-- Migration: 10_step7_recycler_workflow.sql
-- ==============================================================================

-- 1. Sequences for human-readable codes
CREATE SEQUENCE IF NOT EXISTS recycler_batch_code_seq START 1;
CREATE SEQUENCE IF NOT EXISTS recycler_quote_code_seq START 1;
CREATE SEQUENCE IF NOT EXISTS recycler_handover_code_seq START 1;

-- 2. Recycler Authorizations Table (Regulatory Compliance)
CREATE TABLE IF NOT EXISTS public.recycler_authorizations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    recycler_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    authorization_number VARCHAR(100) NOT NULL,
    issuing_authority VARCHAR(100) NOT NULL DEFAULT 'Central Pollution Control Board (CPCB)',
    issued_date DATE NOT NULL,
    expiry_date DATE NOT NULL,
    document_storage_path TEXT,
    verification_status VARCHAR(30) DEFAULT 'VERIFIED' CHECK (verification_status IN ('PENDING', 'UNDER_REVIEW', 'VERIFIED', 'REJECTED', 'EXPIRED', 'SUSPENDED')),
    verified_by UUID REFERENCES public.profiles(id),
    verified_at TIMESTAMPTZ DEFAULT now(),
    rejection_reason TEXT,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now()
);

-- 3. Recycler Material Capabilities Table
CREATE TABLE IF NOT EXISTS public.recycler_material_capabilities (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    recycler_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    material_category_id INT REFERENCES public.material_categories(id) ON DELETE CASCADE,
    material_id INT REFERENCES public.materials(id) ON DELETE CASCADE,
    accepted BOOLEAN DEFAULT true,
    minimum_weight NUMERIC(10, 2) DEFAULT 1.0,
    maximum_weight_per_load NUMERIC(10, 2) DEFAULT 5000.0,
    rate_per_kg NUMERIC(10, 2) NOT NULL DEFAULT 25.0,
    preferred_condition VARCHAR(30) DEFAULT 'ANY',
    processing_capacity NUMERIC(12, 2) DEFAULT 1000.0,
    notes TEXT,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now()
);

-- 4. Aggregator Inventory Table (Material received & stored at aggregator yard)
CREATE TABLE IF NOT EXISTS public.aggregator_inventory (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    aggregator_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
    lot_id UUID REFERENCES public.material_lots(id) ON DELETE RESTRICT,
    collector_assignment_id UUID REFERENCES public.collector_assignments(id) ON DELETE SET NULL,
    material_id INT REFERENCES public.materials(id) ON DELETE SET NULL,
    material_category_id INT REFERENCES public.material_categories(id) ON DELETE SET NULL,
    verified_weight NUMERIC(10, 2) NOT NULL,
    available_weight NUMERIC(10, 2) NOT NULL,
    condition VARCHAR(30) DEFAULT 'INTACT',
    inventory_status VARCHAR(30) DEFAULT 'AVAILABLE' CHECK (inventory_status IN ('PENDING_RECEIPT', 'AVAILABLE', 'RESERVED_FOR_RECYCLER', 'IN_TRANSIT', 'HANDED_OVER', 'CANCELLED')),
    received_at TIMESTAMPTZ DEFAULT now(),
    storage_location VARCHAR(150) DEFAULT 'Aggregator Central Yard - Bay 1',
    notes TEXT,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now()
);

-- 5. Recycler Batches (Lot consolidation for B2B wholesale recycling)
CREATE TABLE IF NOT EXISTS public.recycler_batches (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    batch_code VARCHAR(30) UNIQUE NOT NULL,
    aggregator_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
    material_category_id INT REFERENCES public.material_categories(id) ON DELETE SET NULL,
    total_weight NUMERIC(10, 2) NOT NULL DEFAULT 0.0,
    status VARCHAR(30) DEFAULT 'DRAFT' CHECK (status IN ('DRAFT', 'READY_FOR_MATCHING', 'QUOTE_REQUESTED', 'RECYCLER_SELECTED', 'HANDOVER_PENDING', 'IN_TRANSIT', 'RECEIVED', 'COMPLETED', 'CANCELLED')),
    notes TEXT,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now()
);

-- 6. Recycler Batch Items (Items linked into a batch)
CREATE TABLE IF NOT EXISTS public.recycler_batch_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    batch_id UUID NOT NULL REFERENCES public.recycler_batches(id) ON DELETE CASCADE,
    inventory_id UUID REFERENCES public.aggregator_inventory(id) ON DELETE SET NULL,
    lot_id UUID REFERENCES public.material_lots(id) ON DELETE SET NULL,
    weight NUMERIC(10, 2) NOT NULL,
    created_at TIMESTAMPTZ DEFAULT now()
);

-- 7. Recycler Quote Requests (Invitations from aggregator to recyclers)
CREATE TABLE IF NOT EXISTS public.recycler_quote_requests (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    batch_id UUID NOT NULL REFERENCES public.recycler_batches(id) ON DELETE CASCADE,
    aggregator_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
    recycler_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    status VARCHAR(30) DEFAULT 'REQUESTED' CHECK (status IN ('REQUESTED', 'VIEWED', 'RESPONDED', 'EXPIRED', 'CANCELLED')),
    requested_at TIMESTAMPTZ DEFAULT now(),
    expires_at TIMESTAMPTZ DEFAULT (now() + interval '3 days'),
    notes TEXT,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now()
);

-- 8. Extend / Update Recycler Quotes Table
ALTER TABLE public.recycler_quotes ALTER COLUMN lot_id DROP NOT NULL;

ALTER TABLE public.recycler_quotes
ADD COLUMN IF NOT EXISTS quote_code VARCHAR(30) UNIQUE,
ADD COLUMN IF NOT EXISTS batch_id UUID REFERENCES public.recycler_batches(id) ON DELETE CASCADE,
ADD COLUMN IF NOT EXISTS aggregator_id UUID REFERENCES public.profiles(id) ON DELETE RESTRICT,
ADD COLUMN IF NOT EXISTS rate_per_kg NUMERIC(10, 2) NOT NULL DEFAULT 0.0,
ADD COLUMN IF NOT EXISTS base_amount NUMERIC(12, 2) NOT NULL DEFAULT 0.0,
ADD COLUMN IF NOT EXISTS pickup_cost NUMERIC(10, 2) DEFAULT 0.0,
ADD COLUMN IF NOT EXISTS transport_cost NUMERIC(10, 2) DEFAULT 0.0,
ADD COLUMN IF NOT EXISTS handling_adjustment NUMERIC(10, 2) DEFAULT 0.0,
ADD COLUMN IF NOT EXISTS tax_amount NUMERIC(10, 2) DEFAULT 0.0,
ADD COLUMN IF NOT EXISTS other_adjustment NUMERIC(10, 2) DEFAULT 0.0,
ADD COLUMN IF NOT EXISTS total_quote_amount NUMERIC(12, 2) NOT NULL DEFAULT 0.0,
ADD COLUMN IF NOT EXISTS currency VARCHAR(10) DEFAULT 'INR',
ADD COLUMN IF NOT EXISTS pickup_supported BOOLEAN DEFAULT true,
ADD COLUMN IF NOT EXISTS proposed_pickup_date TIMESTAMPTZ,
ADD COLUMN IF NOT EXISTS notes TEXT,
ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ DEFAULT now();

-- Update constraint on status
ALTER TABLE public.recycler_quotes DROP CONSTRAINT IF EXISTS recycler_quotes_status_check;
ALTER TABLE public.recycler_quotes ADD CONSTRAINT recycler_quotes_status_check 
    CHECK (status IN ('DRAFT', 'SUBMITTED', 'PENDING', 'ACCEPTED', 'REJECTED', 'EXPIRED', 'WITHDRAWN'));

-- 9. STRICT CONCURRENCY LOCK: Only ONE quote can be accepted per batch
CREATE UNIQUE INDEX IF NOT EXISTS idx_single_accepted_quote_per_batch 
ON public.recycler_quotes (batch_id) 
WHERE status = 'ACCEPTED';

-- 10. Recycler Capacity Reservations
CREATE TABLE IF NOT EXISTS public.recycler_capacity_reservations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    recycler_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    batch_id UUID NOT NULL REFERENCES public.recycler_batches(id) ON DELETE CASCADE,
    reserved_weight NUMERIC(10, 2) NOT NULL,
    status VARCHAR(30) DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'USED', 'RELEASED', 'EXPIRED')),
    reserved_at TIMESTAMPTZ DEFAULT now(),
    expires_at TIMESTAMPTZ DEFAULT (now() + interval '7 days'),
    released_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT now()
);

-- 11. Recycler Handovers (Logistics, dispatch, arrival, physical verification)
CREATE TABLE IF NOT EXISTS public.recycler_handovers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    handover_code VARCHAR(30) UNIQUE NOT NULL,
    batch_id UUID NOT NULL REFERENCES public.recycler_batches(id) ON DELETE RESTRICT,
    aggregator_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
    recycler_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
    quote_id UUID REFERENCES public.recycler_quotes(id) ON DELETE RESTRICT,
    handover_type VARCHAR(40) DEFAULT 'RECYCLER_PICKUP' CHECK (handover_type IN ('RECYCLER_PICKUP', 'AGGREGATOR_DELIVERY', 'THIRD_PARTY_TRANSPORT')),
    scheduled_date TIMESTAMPTZ,
    actual_dispatch_time TIMESTAMPTZ,
    actual_arrival_time TIMESTAMPTZ,
    expected_weight NUMERIC(10, 2) NOT NULL,
    received_weight NUMERIC(10, 2),
    accepted_weight NUMERIC(10, 2),
    rejected_weight NUMERIC(10, 2) DEFAULT 0.0,
    status VARCHAR(30) DEFAULT 'SCHEDULED' CHECK (status IN ('SCHEDULED', 'READY_FOR_DISPATCH', 'IN_TRANSIT', 'ARRIVED', 'UNDER_VERIFICATION', 'RECEIVED', 'DISPUTED', 'CANCELLED')),
    transport_reference VARCHAR(100),
    vehicle_number VARCHAR(50),
    driver_name VARCHAR(100),
    driver_phone VARCHAR(20),
    handover_notes TEXT,
    recycler_notes TEXT,
    discrepancy_percentage NUMERIC(5, 2) DEFAULT 0.0,
    quality_decision VARCHAR(30) CHECK (quality_decision IN ('ACCEPTED', 'PARTIALLY_ACCEPTED', 'REJECTED')),
    rejection_reason TEXT,
    proof_documents JSONB DEFAULT '[]',
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now()
);

-- 12. Handover Disputes
CREATE TABLE IF NOT EXISTS public.handover_disputes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    handover_id UUID NOT NULL REFERENCES public.recycler_handovers(id) ON DELETE CASCADE,
    batch_id UUID NOT NULL REFERENCES public.recycler_batches(id) ON DELETE CASCADE,
    raised_by UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
    reason VARCHAR(50) NOT NULL CHECK (reason IN ('WEIGHT_DIFFERENCE', 'MATERIAL_MISMATCH', 'QUALITY_ISSUE', 'DAMAGED_DURING_TRANSPORT', 'DOCUMENTATION_ISSUE', 'PRICE_DISAGREEMENT', 'OTHER')),
    description TEXT NOT NULL,
    expected_weight NUMERIC(10, 2),
    actual_weight NUMERIC(10, 2),
    disputed_weight NUMERIC(10, 2),
    evidence_paths TEXT[],
    status VARCHAR(30) DEFAULT 'OPEN' CHECK (status IN ('OPEN', 'UNDER_REVIEW', 'RESOLVED', 'REJECTED', 'CANCELLED')),
    resolution_notes TEXT,
    resolved_by UUID REFERENCES public.profiles(id),
    created_at TIMESTAMPTZ DEFAULT now(),
    resolved_at TIMESTAMPTZ
);

-- 13. Anomaly Alerts Table (Weight discrepancy > 5%, pricing deviations, compliance violations)
CREATE TABLE IF NOT EXISTS public.anomaly_alerts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    entity_type VARCHAR(50) NOT NULL,
    entity_id UUID NOT NULL,
    alert_type VARCHAR(50) NOT NULL,
    severity VARCHAR(20) DEFAULT 'HIGH' CHECK (severity IN ('LOW', 'MEDIUM', 'HIGH', 'CRITICAL')),
    description TEXT NOT NULL,
    metadata JSONB,
    status VARCHAR(30) DEFAULT 'OPEN' CHECK (status IN ('OPEN', 'ACKNOWLEDGED', 'RESOLVED', 'DISMISSED')),
    created_at TIMESTAMPTZ DEFAULT now()
);

-- 14. Storage Buckets for Recycler Workflow
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES 
    ('recycler-authorization-documents', 'recycler-authorization-documents', false, 15728640, ARRAY['image/jpeg', 'image/png', 'application/pdf']),
    ('recycler-handover-proof', 'recycler-handover-proof', false, 15728640, ARRAY['image/jpeg', 'image/png', 'application/pdf']),
    ('aggregator-dispatch-proof', 'aggregator-dispatch-proof', false, 15728640, ARRAY['image/jpeg', 'image/png', 'application/pdf'])
ON CONFLICT (id) DO UPDATE SET
    public = EXCLUDED.public,
    file_size_limit = EXCLUDED.file_size_limit,
    allowed_mime_types = EXCLUDED.allowed_mime_types;

-- 15. Indexes for High Performance
CREATE INDEX IF NOT EXISTS idx_rec_auth_recycler_id ON public.recycler_authorizations(recycler_id);
CREATE INDEX IF NOT EXISTS idx_rec_cap_recycler_id ON public.recycler_material_capabilities(recycler_id);
CREATE INDEX IF NOT EXISTS idx_rec_cap_cat_id ON public.recycler_material_capabilities(material_category_id);
CREATE INDEX IF NOT EXISTS idx_agg_inv_aggregator_id ON public.aggregator_inventory(aggregator_id);
CREATE INDEX IF NOT EXISTS idx_agg_inv_status ON public.aggregator_inventory(inventory_status);
CREATE INDEX IF NOT EXISTS idx_rec_batches_aggregator_id ON public.recycler_batches(aggregator_id);
CREATE INDEX IF NOT EXISTS idx_rec_batches_status ON public.recycler_batches(status);
CREATE INDEX IF NOT EXISTS idx_rec_batch_items_batch_id ON public.recycler_batch_items(batch_id);
CREATE INDEX IF NOT EXISTS idx_rec_quotes_batch_id ON public.recycler_quotes(batch_id);
CREATE INDEX IF NOT EXISTS idx_rec_quotes_recycler_id ON public.recycler_quotes(recycler_id);
CREATE INDEX IF NOT EXISTS idx_rec_cap_res_recycler_id ON public.recycler_capacity_reservations(recycler_id);
CREATE INDEX IF NOT EXISTS idx_rec_handovers_batch_id ON public.recycler_handovers(batch_id);
CREATE INDEX IF NOT EXISTS idx_rec_handovers_recycler_id ON public.recycler_handovers(recycler_id);
CREATE INDEX IF NOT EXISTS idx_rec_handovers_status ON public.recycler_handovers(status);
CREATE INDEX IF NOT EXISTS idx_disputes_handover_id ON public.handover_disputes(handover_id);

-- 16. Enable Row Level Security
ALTER TABLE public.recycler_authorizations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.recycler_material_capabilities ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.aggregator_inventory ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.recycler_batches ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.recycler_batch_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.recycler_quote_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.recycler_capacity_reservations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.recycler_handovers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.handover_disputes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.anomaly_alerts ENABLE ROW LEVEL SECURITY;

-- 17. Policies: Allow authenticated users with role check to access respective data
DROP POLICY IF EXISTS "Recycler authorizations viewable by owner and admin" ON public.recycler_authorizations;
CREATE POLICY "Recycler authorizations viewable by owner and admin" ON public.recycler_authorizations
FOR SELECT TO authenticated USING (
    recycler_id = auth.uid() OR
    EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('GOVERNMENT_ADMIN', 'INFORMAL_AGGREGATOR'))
);

DROP POLICY IF EXISTS "Recyclers manage own capabilities" ON public.recycler_material_capabilities;
CREATE POLICY "Recyclers manage own capabilities" ON public.recycler_material_capabilities
FOR ALL TO authenticated USING (
    recycler_id = auth.uid() OR
    EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('GOVERNMENT_ADMIN', 'INFORMAL_AGGREGATOR'))
);

DROP POLICY IF EXISTS "Aggregators manage own inventory" ON public.aggregator_inventory;
CREATE POLICY "Aggregators manage own inventory" ON public.aggregator_inventory
FOR ALL TO authenticated USING (
    aggregator_id = auth.uid() OR
    EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('GOVERNMENT_ADMIN', 'AUTHORIZED_RECYCLER'))
);

DROP POLICY IF EXISTS "Aggregators and Recyclers view batches" ON public.recycler_batches;
CREATE POLICY "Aggregators and Recyclers view batches" ON public.recycler_batches
FOR ALL TO authenticated USING (
    aggregator_id = auth.uid() OR
    EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('GOVERNMENT_ADMIN', 'AUTHORIZED_RECYCLER'))
);

DROP POLICY IF EXISTS "Batch items access" ON public.recycler_batch_items;
CREATE POLICY "Batch items access" ON public.recycler_batch_items
FOR ALL TO authenticated USING (
    EXISTS (
        SELECT 1 FROM public.recycler_batches b 
        WHERE b.id = batch_id AND (b.aggregator_id = auth.uid() OR EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('GOVERNMENT_ADMIN', 'AUTHORIZED_RECYCLER')))
    )
);

DROP POLICY IF EXISTS "Quote requests access" ON public.recycler_quote_requests;
CREATE POLICY "Quote requests access" ON public.recycler_quote_requests
FOR ALL TO authenticated USING (
    aggregator_id = auth.uid() OR recycler_id = auth.uid() OR
    EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'GOVERNMENT_ADMIN')
);

DROP POLICY IF EXISTS "Capacity reservations access" ON public.recycler_capacity_reservations;
CREATE POLICY "Capacity reservations access" ON public.recycler_capacity_reservations
FOR ALL TO authenticated USING (
    recycler_id = auth.uid() OR
    EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('GOVERNMENT_ADMIN', 'INFORMAL_AGGREGATOR'))
);

DROP POLICY IF EXISTS "Handovers access" ON public.recycler_handovers;
CREATE POLICY "Handovers access" ON public.recycler_handovers
FOR ALL TO authenticated USING (
    recycler_id = auth.uid() OR aggregator_id = auth.uid() OR
    EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'GOVERNMENT_ADMIN')
);

DROP POLICY IF EXISTS "Handover disputes access" ON public.handover_disputes;
CREATE POLICY "Handover disputes access" ON public.handover_disputes
FOR ALL TO authenticated USING (
    raised_by = auth.uid() OR
    EXISTS (
        SELECT 1 FROM public.recycler_handovers h
        WHERE h.id = handover_id AND (h.recycler_id = auth.uid() OR h.aggregator_id = auth.uid())
    ) OR
    EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'GOVERNMENT_ADMIN')
);


-- ==============================================================================
-- BOOTSTRAP SECTION: 11_step8_payment_earnings_settlement.sql
-- ==============================================================================

-- Step 8: immutable payment, earnings, settlement and reconciliation workflow.

DO $$ BEGIN
  BEGIN ALTER TYPE lot_status_enum ADD VALUE IF NOT EXISTS 'PAYMENT_PENDING'; EXCEPTION WHEN duplicate_object THEN NULL; END;
  BEGIN ALTER TYPE lot_status_enum ADD VALUE IF NOT EXISTS 'PAYMENT_DISPUTED'; EXCEPTION WHEN duplicate_object THEN NULL; END;
END $$;

CREATE SEQUENCE IF NOT EXISTS public.payment_obligation_reference_seq START 1;
CREATE SEQUENCE IF NOT EXISTS public.payment_transaction_reference_seq START 1;
CREATE SEQUENCE IF NOT EXISTS public.settlement_reference_seq START 1;
CREATE SEQUENCE IF NOT EXISTS public.financial_adjustment_reference_seq START 1;

CREATE TABLE IF NOT EXISTS public.financial_calculations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  handover_id UUID NOT NULL UNIQUE REFERENCES public.recycler_handovers(id) ON DELETE RESTRICT,
  lot_id UUID REFERENCES public.material_lots(id) ON DELETE RESTRICT,
  batch_id UUID NOT NULL REFERENCES public.recycler_batches(id) ON DELETE RESTRICT,
  aggregator_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  recycler_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  accepted_weight_kg NUMERIC(12,3) NOT NULL CHECK (accepted_weight_kg > 0),
  ai_estimated_value NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (ai_estimated_value >= 0),
  market_reference_value NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (market_reference_value >= 0),
  aggregator_recommended_price NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (aggregator_recommended_price >= 0),
  aggregator_final_quote NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (aggregator_final_quote >= 0),
  collector_expected_earning NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (collector_expected_earning >= 0),
  collector_final_earning NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (collector_final_earning >= 0),
  recycler_quote NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (recycler_quote >= 0),
  expected_recycler_amount NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (expected_recycler_amount >= 0),
  final_verified_amount NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (final_verified_amount >= 0),
  final_accepted_amount NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (final_accepted_amount >= 0),
  collection_cost NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (collection_cost >= 0),
  handling_cost NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (handling_cost >= 0),
  transport_cost NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (transport_cost >= 0),
  aggregator_margin NUMERIC(14,2) NOT NULL DEFAULT 0,
  adjustment_amount NUMERIC(14,2) NOT NULL DEFAULT 0,
  tax_amount NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (tax_amount >= 0),
  total_payable NUMERIC(14,2) NOT NULL CHECK (total_payable >= 0),
  currency CHAR(3) NOT NULL DEFAULT 'INR' CHECK (currency ~ '^[A-Z]{3}$'),
  calculated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  created_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.payment_obligations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  obligation_reference VARCHAR(32) NOT NULL UNIQUE DEFAULT ('PO-' || to_char(current_date, 'YYYY') || '-' || lpad(nextval('public.payment_obligation_reference_seq')::text, 6, '0')),
  calculation_id UUID NOT NULL REFERENCES public.financial_calculations(id) ON DELETE RESTRICT,
  lot_id UUID REFERENCES public.material_lots(id) ON DELETE RESTRICT,
  batch_id UUID NOT NULL REFERENCES public.recycler_batches(id) ON DELETE RESTRICT,
  handover_id UUID NOT NULL REFERENCES public.recycler_handovers(id) ON DELETE RESTRICT,
  payer_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  payer_role VARCHAR(32) NOT NULL CHECK (payer_role IN ('USER','COLLECTION_COLLECTOR','INFORMAL_AGGREGATOR','AUTHORIZED_RECYCLER')),
  payee_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  payee_role VARCHAR(32) NOT NULL CHECK (payee_role IN ('USER','COLLECTION_COLLECTOR','INFORMAL_AGGREGATOR','AUTHORIZED_RECYCLER')),
  obligation_type VARCHAR(32) NOT NULL CHECK (obligation_type IN ('USER_PAYOUT','COLLECTOR_EARNING','RECYCLER_RECEIVABLE','AGGREGATOR_SETTLEMENT','REFUND')),
  original_amount NUMERIC(14,2) NOT NULL CHECK (original_amount > 0),
  currency CHAR(3) NOT NULL DEFAULT 'INR' CHECK (currency ~ '^[A-Z]{3}$'),
  status VARCHAR(24) NOT NULL DEFAULT 'PENDING' CHECK (status IN ('NOT_READY','READY','PENDING','PARTIALLY_SETTLED','SETTLED','DISPUTED','CANCELLED')),
  due_at TIMESTAMPTZ,
  idempotency_key VARCHAR(128) NOT NULL UNIQUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(), updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (handover_id, obligation_type, payee_id)
);

CREATE TABLE IF NOT EXISTS public.payment_transactions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  transaction_reference VARCHAR(32) NOT NULL UNIQUE DEFAULT ('TXN-' || to_char(current_date, 'YYYY') || '-' || lpad(nextval('public.payment_transaction_reference_seq')::text, 6, '0')),
  payment_obligation_id UUID NOT NULL REFERENCES public.payment_obligations(id) ON DELETE RESTRICT,
  payer_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  payee_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  transaction_type VARCHAR(24) NOT NULL DEFAULT 'PAYMENT' CHECK (transaction_type IN ('PAYMENT','REFUND')),
  amount NUMERIC(14,2) NOT NULL CHECK (amount > 0),
  currency CHAR(3) NOT NULL DEFAULT 'INR' CHECK (currency ~ '^[A-Z]{3}$'),
  payment_method VARCHAR(24) NOT NULL CHECK (payment_method IN ('CASH','UPI','BANK_TRANSFER','OTHER_DIGITAL')),
  provider_name VARCHAR(100), provider_transaction_reference VARCHAR(160),
  cash_reference VARCHAR(160), proof_storage_path TEXT,
  status VARCHAR(32) NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING','PENDING_CONFIRMATION','PROCESSING','SUCCESS','FAILED','CANCELLED','REFUNDED','DISPUTED')),
  idempotency_key VARCHAR(128) NOT NULL UNIQUE,
  failure_reason TEXT, confirmed_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  confirmed_at TIMESTAMPTZ, refunded_transaction_id UUID REFERENCES public.payment_transactions(id) ON DELETE RESTRICT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(), updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE NULLS NOT DISTINCT (provider_name, provider_transaction_reference)
);

CREATE TABLE IF NOT EXISTS public.settlements (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  settlement_reference VARCHAR(32) NOT NULL UNIQUE DEFAULT ('SET-' || to_char(current_date, 'YYYY') || '-' || lpad(nextval('public.settlement_reference_seq')::text, 6, '0')),
  payment_obligation_id UUID NOT NULL UNIQUE REFERENCES public.payment_obligations(id) ON DELETE RESTRICT,
  lot_id UUID REFERENCES public.material_lots(id) ON DELETE RESTRICT, batch_id UUID REFERENCES public.recycler_batches(id) ON DELETE RESTRICT,
  handover_id UUID NOT NULL REFERENCES public.recycler_handovers(id) ON DELETE RESTRICT,
  party_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  party_role VARCHAR(32) NOT NULL CHECK (party_role IN ('USER','COLLECTION_COLLECTOR','INFORMAL_AGGREGATOR','AUTHORIZED_RECYCLER')),
  settlement_type VARCHAR(32) NOT NULL CHECK (settlement_type IN ('USER_SETTLEMENT','COLLECTOR_SETTLEMENT','AGGREGATOR_SETTLEMENT','RECYCLER_SETTLEMENT')),
  gross_amount NUMERIC(14,2) NOT NULL CHECK (gross_amount >= 0), deductions NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (deductions >= 0),
  adjustments NUMERIC(14,2) NOT NULL DEFAULT 0, net_amount NUMERIC(14,2) NOT NULL CHECK (net_amount >= 0),
  currency CHAR(3) NOT NULL DEFAULT 'INR' CHECK (currency ~ '^[A-Z]{3}$'),
  status VARCHAR(24) NOT NULL DEFAULT 'READY' CHECK (status IN ('NOT_READY','READY','PENDING','PARTIALLY_SETTLED','SETTLED','DISPUTED')),
  due_at TIMESTAMPTZ, settled_at TIMESTAMPTZ, created_at TIMESTAMPTZ NOT NULL DEFAULT now(), updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.financial_ledger_entries (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), transaction_id UUID NOT NULL REFERENCES public.payment_transactions(id) ON DELETE RESTRICT,
  obligation_id UUID NOT NULL REFERENCES public.payment_obligations(id) ON DELETE RESTRICT,
  account_owner_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  account_role VARCHAR(32) NOT NULL CHECK (account_role IN ('USER','COLLECTION_COLLECTOR','INFORMAL_AGGREGATOR','AUTHORIZED_RECYCLER')),
  entry_side VARCHAR(6) NOT NULL CHECK (entry_side IN ('DEBIT','CREDIT')), amount NUMERIC(14,2) NOT NULL CHECK (amount > 0),
  currency CHAR(3) NOT NULL DEFAULT 'INR' CHECK (currency ~ '^[A-Z]{3}$'), description TEXT NOT NULL, created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (transaction_id, account_owner_id, entry_side)
);

CREATE TABLE IF NOT EXISTS public.financial_adjustments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), adjustment_reference VARCHAR(32) NOT NULL UNIQUE DEFAULT ('ADJ-' || to_char(current_date, 'YYYY') || '-' || lpad(nextval('public.financial_adjustment_reference_seq')::text, 6, '0')),
  calculation_id UUID NOT NULL REFERENCES public.financial_calculations(id) ON DELETE RESTRICT,
  requested_by UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT, requested_role VARCHAR(32) NOT NULL,
  amount NUMERIC(14,2) NOT NULL, reason TEXT NOT NULL, evidence_path TEXT, status VARCHAR(24) NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING','APPROVED','REJECTED')),
  approved_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL, approved_at TIMESTAMPTZ, rejection_reason TEXT, idempotency_key VARCHAR(128) NOT NULL UNIQUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(), updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.payment_disputes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), transaction_id UUID REFERENCES public.payment_transactions(id) ON DELETE RESTRICT,
  payment_obligation_id UUID NOT NULL REFERENCES public.payment_obligations(id) ON DELETE RESTRICT,
  raised_by UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT, reason VARCHAR(32) NOT NULL CHECK (reason IN ('WRONG_AMOUNT','PAYMENT_NOT_RECEIVED','DUPLICATE_PAYMENT','CASH_DISPUTE','DIGITAL_PAYMENT_ISSUE','OTHER')),
  description TEXT NOT NULL, disputed_amount NUMERIC(14,2) NOT NULL CHECK (disputed_amount > 0), evidence_path TEXT,
  status VARCHAR(24) NOT NULL DEFAULT 'OPEN' CHECK (status IN ('OPEN','UNDER_REVIEW','RESOLVED','REJECTED','CANCELLED')),
  resolution TEXT, resolved_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL, created_at TIMESTAMPTZ NOT NULL DEFAULT now(), resolved_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS public.financial_snapshots (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), handover_id UUID NOT NULL UNIQUE REFERENCES public.recycler_handovers(id) ON DELETE RESTRICT,
  calculation_id UUID NOT NULL REFERENCES public.financial_calculations(id) ON DELETE RESTRICT, snapshot JSONB NOT NULL, created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.financial_reconciliations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(), reconciliation_reference VARCHAR(32) NOT NULL UNIQUE DEFAULT ('REC-' || to_char(current_date, 'YYYY') || '-' || lpad(nextval('public.settlement_reference_seq')::text, 6, '0')),
  handover_id UUID NOT NULL UNIQUE REFERENCES public.recycler_handovers(id) ON DELETE RESTRICT, calculation_id UUID NOT NULL REFERENCES public.financial_calculations(id) ON DELETE RESTRICT,
  expected_weight_kg NUMERIC(12,3) NOT NULL CHECK (expected_weight_kg > 0), accepted_weight_kg NUMERIC(12,3) NOT NULL CHECK (accepted_weight_kg > 0),
  weight_difference_kg NUMERIC(12,3) NOT NULL, status VARCHAR(24) NOT NULL CHECK (status IN ('READY','PENDING','PARTIALLY_SETTLED','SETTLED','DISPUTED')),
  reconciled_by UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT, reconciled_at TIMESTAMPTZ NOT NULL DEFAULT now(), notes TEXT
);

CREATE INDEX IF NOT EXISTS idx_payment_obligations_payer_status ON public.payment_obligations(payer_id, status);
CREATE INDEX IF NOT EXISTS idx_payment_obligations_payee_status ON public.payment_obligations(payee_id, status);
CREATE INDEX IF NOT EXISTS idx_payment_transactions_obligation_status ON public.payment_transactions(payment_obligation_id, status);
CREATE INDEX IF NOT EXISTS idx_settlements_party_status ON public.settlements(party_id, status);
CREATE INDEX IF NOT EXISTS idx_financial_ledger_owner_created ON public.financial_ledger_entries(account_owner_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_payment_disputes_obligation_status ON public.payment_disputes(payment_obligation_id, status);

CREATE OR REPLACE FUNCTION public.prevent_financial_ledger_mutation() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN RAISE EXCEPTION 'Financial ledger entries are immutable'; END; $$;
DROP TRIGGER IF EXISTS financial_ledger_immutable ON public.financial_ledger_entries;
CREATE TRIGGER financial_ledger_immutable BEFORE UPDATE OR DELETE ON public.financial_ledger_entries FOR EACH ROW EXECUTE FUNCTION public.prevent_financial_ledger_mutation();
CREATE OR REPLACE FUNCTION public.prevent_financial_snapshot_mutation() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN RAISE EXCEPTION 'Financial snapshots are immutable'; END; $$;
DROP TRIGGER IF EXISTS financial_snapshot_immutable ON public.financial_snapshots;
CREATE TRIGGER financial_snapshot_immutable BEFORE UPDATE OR DELETE ON public.financial_snapshots FOR EACH ROW EXECUTE FUNCTION public.prevent_financial_snapshot_mutation();

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types) VALUES
  ('payment-proofs', 'payment-proofs', false, 10485760, ARRAY['image/jpeg','image/png','application/pdf'])
ON CONFLICT (id) DO UPDATE SET public = EXCLUDED.public, file_size_limit = EXCLUDED.file_size_limit, allowed_mime_types = EXCLUDED.allowed_mime_types;

ALTER TABLE public.financial_calculations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_obligations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.settlements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.financial_ledger_entries ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.financial_adjustments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_disputes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.financial_snapshots ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.financial_reconciliations ENABLE ROW LEVEL SECURITY;
GRANT SELECT ON public.financial_calculations, public.payment_obligations, public.payment_transactions, public.settlements, public.financial_ledger_entries, public.financial_adjustments, public.payment_disputes, public.financial_snapshots, public.financial_reconciliations TO authenticated;

CREATE SCHEMA IF NOT EXISTS private;
CREATE OR REPLACE FUNCTION private.finance_can_view(actor UUID, party UUID) RETURNS BOOLEAN LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT actor = party OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = actor AND p.role = 'GOVERNMENT_ADMIN');
$$;
REVOKE ALL ON FUNCTION private.finance_can_view(UUID, UUID) FROM PUBLIC;
GRANT USAGE ON SCHEMA private TO authenticated;
GRANT EXECUTE ON FUNCTION private.finance_can_view(UUID, UUID) TO authenticated;

CREATE POLICY "Finance parties read obligations" ON public.payment_obligations FOR SELECT TO authenticated USING (private.finance_can_view((select auth.uid()), payer_id) OR private.finance_can_view((select auth.uid()), payee_id));
CREATE POLICY "Finance parties read transactions" ON public.payment_transactions FOR SELECT TO authenticated USING (private.finance_can_view((select auth.uid()), payer_id) OR private.finance_can_view((select auth.uid()), payee_id));
CREATE POLICY "Finance parties read settlements" ON public.settlements FOR SELECT TO authenticated USING (private.finance_can_view((select auth.uid()), party_id));
CREATE POLICY "Finance parties read ledger" ON public.financial_ledger_entries FOR SELECT TO authenticated USING (private.finance_can_view((select auth.uid()), account_owner_id));
CREATE POLICY "Finance parties read disputes" ON public.payment_disputes FOR SELECT TO authenticated USING (raised_by = (select auth.uid()) OR EXISTS (SELECT 1 FROM public.payment_obligations po WHERE po.id = payment_obligation_id AND (po.payer_id = (select auth.uid()) OR po.payee_id = (select auth.uid()))) OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = (select auth.uid()) AND p.role = 'GOVERNMENT_ADMIN'));
CREATE POLICY "Finance admins read calculations" ON public.financial_calculations FOR SELECT TO authenticated USING (aggregator_id = (select auth.uid()) OR recycler_id = (select auth.uid()) OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = (select auth.uid()) AND p.role = 'GOVERNMENT_ADMIN'));
CREATE POLICY "Finance admins read adjustments" ON public.financial_adjustments FOR SELECT TO authenticated USING (requested_by = (select auth.uid()) OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = (select auth.uid()) AND p.role = 'GOVERNMENT_ADMIN'));
CREATE POLICY "Finance parties read snapshots" ON public.financial_snapshots FOR SELECT TO authenticated USING (EXISTS (SELECT 1 FROM public.financial_calculations fc WHERE fc.id = calculation_id AND (fc.aggregator_id = (select auth.uid()) OR fc.recycler_id = (select auth.uid()) OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = (select auth.uid()) AND p.role = 'GOVERNMENT_ADMIN'))));
CREATE POLICY "Finance parties read reconciliations" ON public.financial_reconciliations FOR SELECT TO authenticated USING (EXISTS (SELECT 1 FROM public.financial_calculations fc WHERE fc.id = calculation_id AND (fc.aggregator_id = (select auth.uid()) OR fc.recycler_id = (select auth.uid()) OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = (select auth.uid()) AND p.role = 'GOVERNMENT_ADMIN'))));

CREATE POLICY "Finance parties upload payment proof" ON storage.objects FOR INSERT TO authenticated WITH CHECK (bucket_id = 'payment-proofs' AND owner_id = (select auth.uid()));
CREATE POLICY "Finance parties read payment proof" ON storage.objects FOR SELECT TO authenticated USING (bucket_id = 'payment-proofs' AND owner_id = (select auth.uid()));


-- ==============================================================================
-- BOOTSTRAP SECTION: 12_collector_security_hardening.sql
-- ==============================================================================

-- Collector workflow hardening: the NestJS service role performs privileged writes;
-- direct Data API access is restricted to the authenticated collector's own records.

DROP POLICY IF EXISTS "Collectors and aggregators can view verifications" ON public.collection_verifications;
DROP POLICY IF EXISTS "Collectors can insert own verifications" ON public.collection_verifications;
DROP POLICY IF EXISTS "Users can view relevant collection photos" ON public.collection_photos;
DROP POLICY IF EXISTS "Collectors can insert collection photos" ON public.collection_photos;
DROP POLICY IF EXISTS "Collectors can record event locations" ON public.collector_locations;
DROP POLICY IF EXISTS "Authenticated users can view event locations" ON public.collector_locations;

CREATE POLICY "Collectors read own verifications"
ON public.collection_verifications FOR SELECT TO authenticated
USING ((select auth.uid()) = collector_id);

CREATE POLICY "Collectors insert own verifications"
ON public.collection_verifications FOR INSERT TO authenticated
WITH CHECK ((select auth.uid()) = collector_id);

CREATE POLICY "Collectors read own collection photos"
ON public.collection_photos FOR SELECT TO authenticated
USING ((select auth.uid()) = collector_id);

CREATE POLICY "Collectors insert own collection photos"
ON public.collection_photos FOR INSERT TO authenticated
WITH CHECK ((select auth.uid()) = collector_id);

CREATE POLICY "Collectors read own event locations"
ON public.collector_locations FOR SELECT TO authenticated
USING ((select auth.uid()) = collector_id);

CREATE POLICY "Collectors insert own event locations"
ON public.collector_locations FOR INSERT TO authenticated
WITH CHECK ((select auth.uid()) = collector_id);

-- High-selectivity ownership and lifecycle indexes for the collector dashboard.
CREATE INDEX IF NOT EXISTS idx_collector_assignments_owner_status_assigned
ON public.collector_assignments (collector_id, status, assigned_at DESC);
CREATE INDEX IF NOT EXISTS idx_earnings_ledger_collector_created
ON public.earnings_ledger (collector_id, created_at DESC);


-- ==============================================================================
-- BOOTSTRAP SECTION: 13_step9_admin_command_center.sql
-- ==============================================================================

-- ==============================================================================
-- STEP 9: GOVERNMENT ADMIN COMMAND CENTER MIGRATION
-- Adds SLA configurations, Admin alerts, and enhances Anomaly/Grievance tracking.
-- ==============================================================================

-- 1. SLA CONFIGURATIONS TABLE (Section 15: Configurable SLA Rules)
CREATE TABLE IF NOT EXISTS public.sla_configurations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    rule_name VARCHAR(100) NOT NULL UNIQUE,
    stage VARCHAR(60) NOT NULL,
    threshold_hours NUMERIC(6, 2) NOT NULL CHECK (threshold_hours > 0),
    description TEXT,
    severity VARCHAR(20) DEFAULT 'MEDIUM' CHECK (severity IN ('LOW', 'MEDIUM', 'HIGH', 'CRITICAL')),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Seed default SLA rules
INSERT INTO public.sla_configurations (rule_name, stage, threshold_hours, description, severity)
VALUES
    ('SLA_LOT_AGGREGATOR_REVIEW', 'WAITING_FOR_QUOTE', 24.0, 'Maximum time a citizen lot can wait for aggregator review/claim', 'MEDIUM'),
    ('SLA_COLLECTOR_ASSIGNMENT', 'COLLECTOR_DISPATCH', 12.0, 'Maximum time an assignment can wait for collector acceptance', 'HIGH'),
    ('SLA_COLLECTOR_START_PICKUP', 'COLLECTOR_START', 6.0, 'Maximum hours between collector accepting and starting transit', 'MEDIUM'),
    ('SLA_TRANSIT_DURATION', 'ON_THE_WAY', 4.0, 'Maximum time allowed for on-the-way transit to doorstep scale weighing', 'HIGH'),
    ('SLA_RECYCLER_QUOTE_RESPONSE', 'RECYCLER_MATCHING', 48.0, 'Maximum time allowed for CPCB recycler to respond to batch quote request', 'MEDIUM'),
    ('SLA_CONSIGNMENT_HANDOVER', 'IN_TRANSIT_TO_RECYCLER', 72.0, 'Maximum time for aggregator shipment to arrive at recycler weighbridge', 'HIGH'),
    ('SLA_FINANCIAL_SETTLEMENT', 'PAYMENT_PENDING', 48.0, 'Maximum time for bank/UPI settlement confirmation to be completed', 'CRITICAL')
ON CONFLICT (rule_name) DO UPDATE SET
    threshold_hours = EXCLUDED.threshold_hours,
    description = EXCLUDED.description,
    severity = EXCLUDED.severity,
    updated_at = now();

-- 2. ADMIN ALERTS TABLE (Section 24 & 31: Realtime Alerts & SLA Breaches)
CREATE TABLE IF NOT EXISTS public.admin_alerts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    alert_type VARCHAR(60) NOT NULL CHECK (alert_type IN (
        'SLA_BREACH', 
        'LARGE_DISCREPANCY', 
        'PAYMENT_DISPUTE', 
        'RECYCLER_AUTH_EXPIRY', 
        'COMPLAINT_ESCALATION', 
        'CRITICAL_ANOMALY', 
        'HAZARDOUS_MISROUTING',
        'PRICE_OUTLIER'
    )),
    severity VARCHAR(20) NOT NULL DEFAULT 'MEDIUM' CHECK (severity IN ('LOW', 'MEDIUM', 'HIGH', 'CRITICAL')),
    title VARCHAR(255) NOT NULL,
    description TEXT NOT NULL,
    entity_type VARCHAR(60),
    entity_id VARCHAR(100),
    status VARCHAR(30) DEFAULT 'OPEN' CHECK (status IN ('OPEN', 'INVESTIGATING', 'RESOLVED', 'DISMISSED')),
    resolved_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    resolution_notes TEXT,
    created_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL,
    resolved_at TIMESTAMPTZ
);

-- Seed realistic demo alerts for Admin Command Center if table is empty
INSERT INTO public.admin_alerts (alert_type, severity, title, description, entity_type, entity_id, status)
SELECT 
    'PRICE_OUTLIER',
    'HIGH',
    'Abnormal Scrap Valuation: ₹850/kg on PCB Lot',
    'Quoted price exceeds 30-day regional standard by +64.2%. Potential commodity fraud or Li-ion battery misdeclaration.',
    'material_lots',
    'lot-001',
    'OPEN'
WHERE NOT EXISTS (SELECT 1 FROM public.admin_alerts WHERE alert_type = 'PRICE_OUTLIER');

INSERT INTO public.admin_alerts (alert_type, severity, title, description, entity_type, entity_id, status)
SELECT 
    'LARGE_DISCREPANCY',
    'CRITICAL',
    'Weighbridge Discrepancy > 12% on Handover RH-2026-000012',
    'Received weight at EcoClean Facility (6.8 kg) differed from manifest dispatch weight (7.8 kg) by 12.8%. Form 6 anomaly generated.',
    'recycler_handovers',
    'RH-2026-000012',
    'INVESTIGATING'
WHERE NOT EXISTS (SELECT 1 FROM public.admin_alerts WHERE alert_type = 'LARGE_DISCREPANCY');

INSERT INTO public.admin_alerts (alert_type, severity, title, description, entity_type, entity_id, status)
SELECT 
    'RECYCLER_AUTH_EXPIRY',
    'MEDIUM',
    'CPCB License Renewal Due in 60 Days',
    'Facility CPCB/EW-REG/MH-2023/401 (EcoClean Recyclers) authorization license up for statutory renewal.',
    'recyclers',
    'ba342f1f-c157-4708-b572-46beecccd868',
    'OPEN'
WHERE NOT EXISTS (SELECT 1 FROM public.admin_alerts WHERE alert_type = 'RECYCLER_AUTH_EXPIRY');

-- 3. ENSURE COMPLAINTS TABLE HAS COMPREHENSIVE STATUS AND FIELDS
DO $$ BEGIN
    ALTER TABLE public.complaints ADD COLUMN IF NOT EXISTS priority VARCHAR(20) DEFAULT 'MEDIUM';
    ALTER TABLE public.complaints ADD COLUMN IF NOT EXISTS assigned_to UUID REFERENCES public.profiles(id);
EXCEPTION WHEN OTHERS THEN NULL;
END $$;

-- 4. ENSURE GOVERNMENT ADMIN PROFILE HAS ACTIVE STATUS
UPDATE public.profiles
SET account_status = 'ACTIVE', role = 'GOVERNMENT_ADMIN', full_name = 'Central CPCB Monitoring Officer'
WHERE email = 'admin@ewaste.gov.in';

-- 5. RLS POLICIES FOR GOVERNMENT ADMIN COMMAND CENTER
ALTER TABLE public.sla_configurations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.admin_alerts ENABLE ROW LEVEL SECURITY;

-- Allow all authenticated users with GOVERNMENT_ADMIN role to manage admin tables
DO $$ BEGIN
    DROP POLICY IF EXISTS "Admins can view and manage sla_configurations" ON public.sla_configurations;
    CREATE POLICY "Admins can view and manage sla_configurations"
        ON public.sla_configurations
        FOR ALL
        TO authenticated
        USING (
            EXISTS (
                SELECT 1 FROM public.profiles 
                WHERE profiles.id = auth.uid() AND profiles.role = 'GOVERNMENT_ADMIN'
            )
        );

    DROP POLICY IF EXISTS "Admins can view and manage admin_alerts" ON public.admin_alerts;
    CREATE POLICY "Admins can view and manage admin_alerts"
        ON public.admin_alerts
        FOR ALL
        TO authenticated
        USING (
            EXISTS (
                SELECT 1 FROM public.profiles 
                WHERE profiles.id = auth.uid() AND profiles.role = 'GOVERNMENT_ADMIN'
            )
        );
EXCEPTION WHEN OTHERS THEN NULL;
END $$;


-- ==============================================================================
-- BOOTSTRAP SECTION: 14_offline_sync_tables.sql
-- ==============================================================================

-- ==============================================================================
-- MIGRATION 14: OFFLINE SYNC TABLES (SUPABASE-BACKED DRAFTS AND QUEUES)
-- ==============================================================================
-- Local IndexedDB/localStorage remains a temporary cache only. These tables are
-- the source of truth so every draft and queued collector operation is stored
-- in Supabase and can be synchronized across devices.

CREATE TABLE IF NOT EXISTS public.lot_drafts (
    id TEXT PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    payload JSONB NOT NULL,
    sync_status TEXT NOT NULL DEFAULT 'PENDING_SYNC'
        CHECK (sync_status IN ('PENDING_SYNC', 'SYNCED', 'FAILED')),
    last_sync_error TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now()),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

CREATE INDEX IF NOT EXISTS idx_lot_drafts_user_updated
    ON public.lot_drafts (user_id, updated_at DESC);

CREATE TABLE IF NOT EXISTS public.collector_sync_queue (
    id TEXT PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    assignment_id TEXT NOT NULL,
    operation TEXT NOT NULL
        CHECK (operation IN (
            'START_COLLECTION',
            'ARRIVED',
            'VERIFY_MATERIAL',
            'ADD_PHOTO',
            'COLLECTION_COMPLETED'
        )),
    payload JSONB NOT NULL DEFAULT '{}'::jsonb,
    sync_status TEXT NOT NULL DEFAULT 'PENDING'
        CHECK (sync_status IN ('PENDING', 'SYNCING', 'SYNCED', 'CONFLICT')),
    conflict_reason TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now()),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

CREATE INDEX IF NOT EXISTS idx_collector_sync_queue_user_status
    ON public.collector_sync_queue (user_id, sync_status, created_at DESC);

ALTER TABLE public.lot_drafts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.collector_sync_queue ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can manage own lot drafts" ON public.lot_drafts;
CREATE POLICY "Users can manage own lot drafts"
    ON public.lot_drafts
    FOR ALL
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can manage own collector sync queue" ON public.collector_sync_queue;
CREATE POLICY "Users can manage own collector sync queue"
    ON public.collector_sync_queue
    FOR ALL
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

GRANT SELECT, INSERT, UPDATE, DELETE ON public.lot_drafts TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.collector_sync_queue TO authenticated;
