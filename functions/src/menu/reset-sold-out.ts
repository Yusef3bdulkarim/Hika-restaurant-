import type { DocumentData, Firestore } from 'firebase-admin/firestore';

// Items carry `soldOut` and `sizes[].soldOut`, meals carry `soldOut` (plan menu/01, schema).
const COLLECTIONS = ['menu_items', 'combos'] as const;

type Fields = Record<string, unknown>;

function isFields(value: unknown): value is Fields {
  return typeof value === 'object' && value !== null;
}

function isSoldOut(value: unknown): boolean {
  return isFields(value) && value.soldOut === true;
}

// The fields to write so nothing on the doc is sold out, or null when nothing is.
// Only `soldOut` keys change: a size keeps its other fields, a malformed size is kept as is.
function clearedFields(data: DocumentData): Fields | null {
  const fields: Fields = {};
  if (data.soldOut === true) {
    fields.soldOut = false;
  }
  const sizes: unknown = data.sizes;
  if (Array.isArray(sizes) && sizes.some(isSoldOut)) {
    fields.sizes = sizes.map((size: unknown) =>
      isFields(size) && isSoldOut(size) ? { ...size, soldOut: false } : size,
    );
  }
  return Object.keys(fields).length === 0 ? null : fields;
}

// Clears every sold-out flag on the menu, so «يعود غدا» comes true without the owner (plan menu/01-12).
// One batch: a single-branch menu stays far below the 500 writes a batch allows.
// Docs with nothing sold out are not written. Returns how many docs were cleared.
export async function resetSoldOut(db: Firestore): Promise<number> {
  const snapshots = await Promise.all(COLLECTIONS.map((name) => db.collection(name).get()));
  const batch = db.batch();
  let writes = 0;
  for (const snapshot of snapshots) {
    for (const doc of snapshot.docs) {
      const fields = clearedFields(doc.data());
      if (fields !== null) {
        batch.update(doc.ref, fields);
        writes++;
      }
    }
  }
  if (writes > 0) {
    await batch.commit();
  }
  return writes;
}
