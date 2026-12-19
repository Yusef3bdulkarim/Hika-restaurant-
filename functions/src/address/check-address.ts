// Business rules of saveAddress (plan address/01 task 08), pure: the callable reads the docs and
// passes them in. The limit is for a new address only, and an open area for a new address or a
// changed area (G12, G13), so a closed area or a lowered limit never blocks an edit.

import type { DeliveryArea } from '../core/delivery-area.js';
import { BadDoc, readDoc, readInt, readNonEmptyString } from '../core/doc-fields.js';
import { ConfigError } from '../core/errors.js';
import { ADDRESS_LABELS, type AddressLabel, type SaveAddressRequest } from './request.js';

export interface StoredAddress {
  id: string;
  label: AddressLabel;
  // The typed name of `other`; null for `home` and `work`.
  name: string | null;
  areaId: string;
}

type RefusalReason = 'limit' | 'areaMissing' | 'areaClosed' | 'nameTaken';

interface AddressCheck {
  request: SaveAddressRequest;
  // The customer's addresses that could be read.
  stored: readonly StoredAddress[];
  // All the customer's address docs, the bad ones too.
  storedCount: number;
  // A doc with the request's id is stored, also when it is a bad one.
  exists: boolean;
  // The area of the request; null = missing.
  area: DeliveryArea | null;
  maxAddresses: number;
}

// The names the app shows for the two fixed labels.
const HOME_NAME = 'البيت';
const WORK_NAME = 'العمل';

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

// A missing or bad limit stops the save: no silent 5 (G13).
export function readMaxAddresses(appData: unknown): number {
  const maxAddresses = readDoc(appData, (doc) => readInt(doc, 'maxAddresses'));
  if (maxAddresses === null || maxAddresses < 1) throw new ConfigError('app', 'Bad maxAddresses');
  return maxAddresses;
}

// null = the address can be saved; otherwise the first rule it breaks, in the order of the checks.
export function checkAddress(check: AddressCheck): RefusalReason | null {
  const { request, stored, storedCount, exists, area, maxAddresses } = check;
  if (!exists && storedCount >= maxAddresses) return 'limit';
  if (area === null) return 'areaMissing';
  if (!area.open && !mayUseClosedArea(check)) return 'areaClosed';

  const name = shownName(request);
  const isTaken = stored.some((address) => address.id !== request.id && shownName(address) === name);
  return isTaken ? 'nameTaken' : null;
}

// «تراجع» brings an address back as it was (P1), and an edit may stay in its area (G12). The old
// area of a bad doc is unknown: the edit passes, so the customer can repair the address. The cart
// checks the area again anyway.
function mayUseClosedArea({ request, stored, exists }: AddressCheck): boolean {
  if (request.restoreCreatedAt !== null) return true;
  if (!exists) return false;
  const previous = stored.find((address) => address.id === request.id);
  return previous === undefined || previous.areaId === request.areaId;
}

// The name as the customer sees it (G11), so a typed «البيت» equals the label `home`. Latin
// letters are equal in any case; toLowerCase does not depend on the server's locale.
function shownName({ label, name }: Pick<StoredAddress, 'label' | 'name'>): string | undefined {
  switch (label) {
    case 'home':
      return HOME_NAME;
    case 'work':
      return WORK_NAME;
    case 'other':
      return name?.toLowerCase();
  }
}
