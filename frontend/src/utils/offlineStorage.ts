import { isSupabaseConfigured, supabase } from '../lib/supabase';

export interface LotDraft {
  id: string;
  created_at: string;
  updated_at: string;
  sync_status: 'PENDING_SYNC' | 'SYNCED' | 'FAILED';
  last_sync_error?: string;
  category_id?: number;
  category_name?: string;
  material_id?: number;
  material_name?: string;
  description?: string;
  condition: string;
  quantity: number;
  estimated_weight_kg: number;
  weight_unit: string;
  pickup_address: string;
  city: string;
  district: string;
  state: string;
  pickup_pincode: string;
  latitude: number;
  longitude: number;
  ai_category?: string;
  ai_subcategory?: string;
  ai_confidence?: number;
  user_confirmed_category?: string;
  estimated_min_value?: number;
  estimated_max_value?: number;
  estimated_value?: number;
  valuation_currency?: string;
  images: Array<{
    image_url: string;
    original_filename?: string;
    file_size?: number;
    mime_type?: string;
    is_primary?: boolean;
  }>;
}

const BASE_STORAGE_KEY = 'ewaste_platform_lot_drafts';

let currentScope: string | null = null;

const canUseSupabase = () => isSupabaseConfigured() && Boolean(currentScope);

const draftToRow = (draft: LotDraft) => ({
  id: draft.id,
  user_id: currentScope,
  payload: draft,
  sync_status: draft.sync_status,
  last_sync_error: draft.last_sync_error || null,
  created_at: draft.created_at,
  updated_at: draft.updated_at,
});

const rowToDraft = (row: any): LotDraft => ({
  ...(row.payload || {}),
  id: row.id,
  sync_status: row.sync_status || 'PENDING_SYNC',
  last_sync_error: row.last_sync_error || undefined,
  created_at: row.created_at || new Date().toISOString(),
  updated_at: row.updated_at || new Date().toISOString(),
});

const persistDraft = async (draft: LotDraft): Promise<void> => {
  if (!canUseSupabase()) return;
  const { error } = await supabase
    .from('lot_drafts')
    .upsert(draftToRow(draft), { onConflict: 'id' });
  if (error) {
    console.warn('Failed to mirror lot draft to Supabase:', error.message);
  }
};

export const offlineStorage = {
  setScope(userId?: string | null): void {
    currentScope = userId || null;
  },

  get storageKey(): string {
    return currentScope ? `${BASE_STORAGE_KEY}_${currentScope}` : `${BASE_STORAGE_KEY}_anonymous`;
  },

  getDrafts(): LotDraft[] {
    try {
      const raw = localStorage.getItem(this.storageKey);
      if (!raw) return [];
      return JSON.parse(raw);
    } catch (err) {
      console.error('Failed to read draft cache', err);
      return [];
    }
  },

  getDraft(id: string): LotDraft | null {
    const drafts = this.getDrafts();
    return drafts.find((d) => d.id === id) || null;
  },

  async hydrateFromSupabase(): Promise<LotDraft[]> {
    const localDrafts = this.getDrafts();
    if (!canUseSupabase()) return localDrafts;

    const { data, error } = await supabase
      .from('lot_drafts')
      .select('*')
      .eq('user_id', currentScope)
      .order('updated_at', { ascending: false });

    if (error) {
      console.warn('Failed to load lot drafts from Supabase:', error.message);
      return localDrafts;
    }

    const merged = new Map<string, LotDraft>();
    (data || []).forEach((row: any) => {
      const draft = rowToDraft(row);
      merged.set(draft.id, draft);
    });
    localDrafts.forEach((draft) => {
      if (!merged.has(draft.id)) merged.set(draft.id, draft);
    });

    const drafts = Array.from(merged.values()).sort((a, b) =>
      b.updated_at.localeCompare(a.updated_at),
    );
    try {
      localStorage.setItem(this.storageKey, JSON.stringify(drafts));
    } catch (err) {
      console.error('Failed to update draft cache', err);
    }

    // Any local-only draft becomes a Supabase row immediately.
    await Promise.all(localDrafts.map((draft) => persistDraft(draft)));
    return drafts;
  },

  saveDraft(draft: Partial<LotDraft> & { id?: string }): LotDraft {
    const drafts = this.getDrafts();
    const nowIso = new Date().toISOString();
    const id = draft.id || `draft-${Date.now()}`;

    const existingIndex = drafts.findIndex((d) => d.id === id);
    const fullDraft: LotDraft = {
      id,
      created_at: existingIndex >= 0 ? drafts[existingIndex].created_at : nowIso,
      updated_at: nowIso,
      sync_status: draft.sync_status || 'PENDING_SYNC',
      category_id: draft.category_id,
      category_name: draft.category_name,
      material_id: draft.material_id,
      material_name: draft.material_name,
      description: draft.description || '',
      condition: draft.condition || 'WORKING',
      quantity: draft.quantity || 1,
      estimated_weight_kg: draft.estimated_weight_kg || 1.0,
      weight_unit: draft.weight_unit || 'kg',
      pickup_address: draft.pickup_address || '',
      city: draft.city || 'Mumbai',
      district: draft.district || 'Mumbai Suburban',
      state: draft.state || 'Maharashtra',
      pickup_pincode: draft.pickup_pincode || '',
      latitude: draft.latitude || 19.0760,
      longitude: draft.longitude || 72.8777,
      ai_category: draft.ai_category,
      ai_subcategory: draft.ai_subcategory,
      ai_confidence: draft.ai_confidence,
      user_confirmed_category: draft.user_confirmed_category,
      estimated_min_value: draft.estimated_min_value,
      estimated_max_value: draft.estimated_max_value,
      estimated_value: draft.estimated_value,
      valuation_currency: draft.valuation_currency || 'INR',
      images: draft.images || [],
    };

    if (existingIndex >= 0) {
      drafts[existingIndex] = fullDraft;
    } else {
      drafts.unshift(fullDraft);
    }

    try {
      localStorage.setItem(this.storageKey, JSON.stringify(drafts));
    } catch (err) {
      console.error('Failed to cache draft locally', err);
    }

    void persistDraft(fullDraft);
    return fullDraft;
  },

  deleteDraft(id: string): void {
    const drafts = this.getDrafts().filter((d) => d.id !== id);
    try {
      localStorage.setItem(this.storageKey, JSON.stringify(drafts));
    } catch (err) {
      console.error('Failed to update local draft cache', err);
    }

    if (canUseSupabase()) {
      void supabase
        .from('lot_drafts')
        .delete()
        .eq('id', id)
        .eq('user_id', currentScope)
        .then(({ error }: { error: any }) => {
          if (error) console.warn('Failed to delete Supabase draft:', error.message);
        });
    }
  },

  markDraftSynced(id: string): void {
    const drafts = this.getDrafts();
    const draft = drafts.find((d) => d.id === id);
    if (draft) {
      draft.sync_status = 'SYNCED';
      draft.updated_at = new Date().toISOString();
      try {
        localStorage.setItem(this.storageKey, JSON.stringify(drafts));
      } catch (err) {
        console.error('Failed to update local draft cache', err);
      }
      void persistDraft(draft);
    }
  },

  markDraftFailed(id: string, errorMessage: string): void {
    const drafts = this.getDrafts();
    const draft = drafts.find((d) => d.id === id);
    if (draft) {
      draft.sync_status = 'FAILED';
      draft.last_sync_error = errorMessage;
      draft.updated_at = new Date().toISOString();
      try {
        localStorage.setItem(this.storageKey, JSON.stringify(drafts));
      } catch (err) {
        console.error('Failed to update local draft cache', err);
      }
      void persistDraft(draft);
    }
  },

  async syncAllPending(
    submitFn: (draft: LotDraft) => Promise<any>,
  ): Promise<{ synced: number; failed: number }> {
    await this.hydrateFromSupabase();
    const drafts = this.getDrafts();
    const pending = drafts.filter(
      (d) => d.sync_status === 'PENDING_SYNC' || d.sync_status === 'FAILED',
    );

    let synced = 0;
    let failed = 0;

    for (const draft of pending) {
      try {
        await submitFn(draft);
        this.markDraftSynced(draft.id);
        synced++;
      } catch (err: any) {
        this.markDraftFailed(draft.id, err.message || 'Sync failed');
        failed++;
      }
    }

    return { synced, failed };
  },
};
