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
