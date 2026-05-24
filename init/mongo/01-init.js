// Initial collection scaffolding for the local PLG database.
// Runs once on first Mongo container start (via docker-entrypoint-initdb.d).
//
// The names below mirror the env vars consumed by ndf-plx-system-etl/src/config.py
// and ndf-plx-system-be. Adjust as you import real seed data.

const db = db.getSiblingDB('plg');

const collections = [
  'processed_boms',
  'spec_product',
  'spec_custom_order',
  'spec_other_product',
  'spec_competitor_exact',
  'spec_competitor_prefix',
  'spec_competitor_wildcard',
  // backend-api implicit collections (created lazily by code; pre-creating
  // them avoids surprises when listing)
  'uploaded_files',
  'tracking',
];

for (const name of collections) {
  if (!db.getCollectionNames().includes(name)) {
    db.createCollection(name);
    print(`[mongo-init] created collection: ${name}`);
  }
}

// Helpful indexes for the hot paths
db.uploaded_files.createIndex({ tracking_id: 1 }, { unique: false });
db.processed_boms.createIndex({ trackingId: 1 });

print('[mongo-init] plg database ready');
