// Schema-only seed for ETL reference collections.
//
// The ETL aggregation pipelines (see ndf-plx-system-etl/src/constants.py
// DB_CONFIG) match against non-empty key fields, e.g.
//     {$match: {'prefix': {$exists: true, $ne: ''}}}
// so an empty-string stub gets dropped and the DataFrame ends up empty,
// which crashes pandas with KeyError when the merger code accesses columns.
//
// We insert documents whose key fields contain a sentinel string that:
//   - is non-empty (so it survives $match)
//   - is highly unlikely to match any real part number (so it produces 0
//     matches when used as a regex/lookup against real BOMs)
// Result: ETL DataFrames have the right columns; merging produces 0 matches;
// pipeline runs end-to-end.
//
// Replace these with a mongodump from staging for realistic enrichment.

const db = db.getSiblingDB('plg');
const SENTINEL = '__LOCAL_STUB__';

const stubs = {
  spec_product: {
    revPartNumber: SENTINEL,
    correctRevPartNumber: '',
    msmSeriesName: '',
    brandName: '',
    no: 0,
    _stub: true,
  },
  spec_custom_order: {
    prefix: SENTINEL,
    productName: '',
    brandName: '',
    _stub: true,
  },
  spec_other_product: {
    revPartNumber: SENTINEL,
    msmSeriesName: '',
    brandName: '',
    categoryName: '',
    _stub: true,
  },
  spec_competitor_exact: {
    revPartNumber: SENTINEL,
    msmSeriesName: '',
    brandName: '',
    categoryName: '',
    _stub: true,
  },
  spec_competitor_prefix: {
    revPartNumber: SENTINEL,
    msmSeriesName: '',
    brandName: '',
    categoryName: '',
    _stub: true,
  },
  spec_competitor_wildcard: {
    revPartNumber: SENTINEL,
    msmSeriesName: '',
    brandName: '',
    _stub: true,
  },
};

for (const [name, doc] of Object.entries(stubs)) {
  // Replace any prior _stub document; leave real seeded data alone.
  db[name].deleteMany({ _stub: true });
  const realCount = db[name].countDocuments({ _stub: { $ne: true } });
  if (realCount === 0) {
    db[name].insertOne(doc);
    print(`[mongo-init] sentinel stub seeded into ${name}`);
  } else {
    print(`[mongo-init] ${name} has ${realCount} real doc(s) — no stub needed`);
  }
}

print('[mongo-init] spec_* collections ready');
