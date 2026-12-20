// A stored address doc (`users/{uid}/addresses/{id}`), read by the address and order callables.

import { BadDoc, readDoc, readNonEmptyString } from './doc-fields.js';

export type AddressLabel = 'home' | 'work' | 'other';

export const ADDRESS_LABELS: readonly AddressLabel[] = ['home', 'work', 'other'];

export interface StoredAddress {
  id: string;
  label: AddressLabel;
  // The typed name of `other`; null for `home` and `work`.
  name: string | null;
  areaId: string;
}

// null = a bad doc. It still counts in the limit, but has no name to compare.
export function readStoredAddress(id: string, data: unknown): StoredAddress | null {
  return readDoc(data, (doc) => {
    const label = ADDRESS_LABELS.find((known) => known === doc.label);
    if (label === undefined) throw new BadDoc('Unknown label');
    if (label !== 'other' && doc.name !== null) throw new BadDoc(`Name on ${label}`);
    const name = label === 'other' ? readNonEmptyString(doc, 'name') : null;
    return { id, label, name, areaId: readNonEmptyString(doc, 'areaId') };
  });
}
