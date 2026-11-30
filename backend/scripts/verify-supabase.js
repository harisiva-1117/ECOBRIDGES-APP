const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '..', '.env') });

const { createClient } = require('@supabase/supabase-js');

const url = process.env.SUPABASE_URL;
const key = process.env.SUPABASE_SERVICE_ROLE_KEY || process.env.SUPABASE_SECRET_KEY;

if (!url || !key) {
  console.error('SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY are required.');
  process.exit(1);
}

const requiredTables = [
  'profiles',
  'roles',
  'user_roles',
  'aggregators',
  'collectors',
  'recyclers',
  'material_categories',
  'materials',
  'material_lots',
  'lot_images',
  'price_records',
  'collector_assignments',
  'recycler_quotes',
  'transactions',
  'payments',
  'earnings_ledger',
  'traceability_events',
  'notifications',
  'audit_logs',
  'lot_drafts',
  'collector_sync_queue',
];

(async () => {
  const supabase = createClient(url, key, { auth: { persistSession: false } });

  const checks = await Promise.all(
    requiredTables.map(async (table) => {
      const { error, data } = await supabase
        .from(table)
        .select('*')
        .limit(1);
      return { table, ok: !error, count: data ? data.length : null, error: error?.message };
    }),
  );

  const failed = checks.filter((check) => !check.ok);
  for (const check of checks) {
    const status = check.ok ? 'OK' : 'MISSING';
    console.log(`${status.padEnd(8)} ${check.table}${check.ok ? '' : ` — ${check.error}`}`);
  }

  if (failed.length > 0) {
    console.error(`\nSUPABASE_VERIFY_FAILED: ${failed.length} required table(s) missing.`);
    process.exit(1);
  }

  console.log('\nSUPABASE_VERIFY_OK: all required tables are reachable.');
})();
