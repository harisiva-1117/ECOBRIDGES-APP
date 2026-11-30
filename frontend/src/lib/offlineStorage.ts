// Offline Storage and Sync Queue using IndexedDB for Field Collectors.
// IndexedDB is a temporary cache; Supabase is the source of truth.

import { isSupabaseConfigured, supabase } from '../lib/supabase';

export interface OfflineOperation {
  id: string;
  operation: 'START_COLLECTION' | 'ARRIVED' | 'VERIFY_MATERIAL' | 'ADD_PHOTO' | 'COLLECTION_COMPLETED';
  assignment_id: string;
  payload: any;
  created_at: string;
  sync_status: 'PENDING' | 'SYNCING' | 'SYNCED' | 'CONFLICT';
  conflict_reason?: string;
}

const DB_NAME = 'ewaste_collector_offline_db';
const DB_VERSION = 1;
const STORE_OPERATIONS = 'sync_queue';
const STORE_CACHE = 'assignments_cache';

let currentScope: string | null = null;

const canUseSupabase = () => isSupabaseConfigured() && Boolean(currentScope);

const operationToRow = (operation: OfflineOperation) => ({
  id: operation.id,
  user_id: currentScope,
  assignment_id: operation.assignment_id,
  operation: operation.operation,
  payload: operation.payload || {},
  sync_status: operation.sync_status,
  conflict_reason: operation.conflict_reason || null,
  created_at: operation.created_at,
  updated_at: new Date().toISOString(),
});

const rowToOperation = (row: any): OfflineOperation => ({
  id: row.id,
  operation: row.operation,
  assignment_id: row.assignment_id,
  payload: row.payload || {},
  created_at: row.created_at || new Date().toISOString(),
  sync_status: row.sync_status || 'PENDING',
  conflict_reason: row.conflict_reason || undefined,
});

const persistOperation = async (operation: OfflineOperation): Promise<void> => {
  if (!canUseSupabase()) return;
  const { error } = await supabase
    .from('collector_sync_queue')
    .upsert(operationToRow(operation), { onConflict: 'id' });
  if (error) {
    console.warn('Failed to mirror collector operation to Supabase:', error.message);
  }
};

const openDB = (): Promise<IDBDatabase> => {
  return new Promise((resolve, reject) => {
    const request = indexedDB.open(DB_NAME, DB_VERSION);
    request.onupgradeneeded = () => {
      const db = request.result;
      if (!db.objectStoreNames.contains(STORE_OPERATIONS)) {
        db.createObjectStore(STORE_OPERATIONS, { keyPath: 'id' });
      }
      if (!db.objectStoreNames.contains(STORE_CACHE)) {
        db.createObjectStore(STORE_CACHE, { keyPath: 'id' });
      }
    };
    request.onsuccess = () => resolve(request.result);
    request.onerror = () => reject(request.error);
  });
};

const upsertOperationLocal = async (operation: OfflineOperation): Promise<void> => {
  const db = await openDB();
  return new Promise((resolve, reject) => {
    const tx = db.transaction(STORE_OPERATIONS, 'readwrite');
    tx.objectStore(STORE_OPERATIONS).put(operation);
    tx.oncomplete = () => resolve();
    tx.onerror = () => reject(tx.error);
  });
};

export const offlineStorage = {
  setScope(userId?: string | null): void {
    currentScope = userId || null;
  },

  async hydrateFromSupabase(): Promise<OfflineOperation[]> {
    const local = await this.getPendingOperations();
    if (!canUseSupabase()) return local;

    const { data, error } = await supabase
      .from('collector_sync_queue')
      .select('*')
      .eq('user_id', currentScope)
      .order('created_at', { ascending: false });

    if (error) {
      console.warn('Failed to load collector queue from Supabase:', error.message);
      return local;
    }

    const merged = new Map<string, OfflineOperation>();
    (data || []).forEach((row: any) => {
      const operation = rowToOperation(row);
      merged.set(operation.id, operation);
    });
    local.forEach((operation) => {
      if (!merged.has(operation.id)) merged.set(operation.id, operation);
    });

    const operations = Array.from(merged.values());
    await Promise.all(operations.map((operation) => upsertOperationLocal(operation)));
    await Promise.all(operations.map((operation) => persistOperation(operation)));
    return operations.filter((o) => o.sync_status === 'PENDING' || o.sync_status === 'CONFLICT');
  },

  async queueOperation(operation: Omit<OfflineOperation, 'id' | 'created_at' | 'sync_status'>): Promise<OfflineOperation> {
    const db = await openDB();
    const entry: OfflineOperation = {
      ...operation,
      id: `op-${Date.now()}-${Math.random().toString(36).substr(2, 9)}`,
      created_at: new Date().toISOString(),
      sync_status: 'PENDING',
    };

    await new Promise<void>((resolve, reject) => {
      const tx = db.transaction(STORE_OPERATIONS, 'readwrite');
      const req = tx.objectStore(STORE_OPERATIONS).add(entry);
      req.onsuccess = () => resolve();
      req.onerror = () => reject(req.error);
    });

    void persistOperation(entry);
    return entry;
  },

  async getPendingOperations(): Promise<OfflineOperation[]> {
    const db = await openDB();
    return new Promise((resolve, reject) => {
      const tx = db.transaction(STORE_OPERATIONS, 'readonly');
      const req = tx.objectStore(STORE_OPERATIONS).getAll();
      req.onsuccess = () => {
        const ops: OfflineOperation[] = req.result || [];
        resolve(ops.filter((o) => o.sync_status === 'PENDING' || o.sync_status === 'CONFLICT'));
      };
      req.onerror = () => reject(req.error);
    });
  },

  async updateOperationStatus(id: string, status: OfflineOperation['sync_status'], conflictReason?: string): Promise<void> {
    const db = await openDB();
    const updated = await new Promise<OfflineOperation | null>((resolve, reject) => {
      const tx = db.transaction(STORE_OPERATIONS, 'readwrite');
      const store = tx.objectStore(STORE_OPERATIONS);
      const getReq = store.get(id);
      getReq.onsuccess = () => {
        const item: OfflineOperation | undefined = getReq.result;
        if (item) {
          item.sync_status = status;
          if (conflictReason) item.conflict_reason = conflictReason;
          store.put(item);
          resolve(item);
        } else {
          resolve(null);
        }
      };
      getReq.onerror = () => reject(getReq.error);
    });

    if (updated) void persistOperation(updated);
  },

  async cacheAssignment(assignment: any): Promise<void> {
    const db = await openDB();
    return new Promise((resolve, reject) => {
      const tx = db.transaction(STORE_CACHE, 'readwrite');
      tx.objectStore(STORE_CACHE).put(assignment);
      tx.oncomplete = () => resolve();
      tx.onerror = () => reject(tx.error);
    });
  },

  async getCachedAssignment(id: string): Promise<any | null> {
    const db = await openDB();
    return new Promise((resolve, reject) => {
      const tx = db.transaction(STORE_CACHE, 'readonly');
      const req = tx.objectStore(STORE_CACHE).get(id);
      req.onsuccess = () => resolve(req.result || null);
      req.onerror = () => reject(req.error);
    });
  },

  async getCachedAssignments(): Promise<any[]> {
    const db = await openDB();
    return new Promise((resolve, reject) => {
      const tx = db.transaction(STORE_CACHE, 'readonly');
      const req = tx.objectStore(STORE_CACHE).getAll();
      req.onsuccess = () => resolve(req.result || []);
      req.onerror = () => reject(req.error);
    });
  },
};
