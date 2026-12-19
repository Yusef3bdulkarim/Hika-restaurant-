// Delivery of the chosen area (plan address/01 task 04, G4-G6): the area and the cart give the
// `delivery` part of the bill. Closed, missing and by phone areas have no fee to add.

import type { DeliveryArea } from '../core/delivery-area.js';

export interface DeliveryInput {
  areaId: string;
  // Null when the area doc is missing or bad.
  area: DeliveryArea | null;
  // The offer is on and the items after the code reach its minimum (G5).
  freeReached: boolean;
}

// `fee` is the area fee, also when the delivery is free.
export type BillDelivery =
  | { areaId: string; state: 'ok'; fee: number; free: boolean }
  | { areaId: string; state: 'byPhone' }
  | { areaId: string; state: 'closed' }
  | { areaId: string; state: 'missing' };

// First match wins: missing · closed · byPhone · ok.
export function deliveryOf({ areaId, area, freeReached }: DeliveryInput): BillDelivery {
  if (area === null) return { areaId, state: 'missing' };
  if (!area.open) return { areaId, state: 'closed' };
  if (area.fee === null) return { areaId, state: 'byPhone' };
  return { areaId, state: 'ok', fee: area.fee, free: freeReached };
}
