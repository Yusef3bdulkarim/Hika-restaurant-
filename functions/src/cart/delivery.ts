// Delivery of the chosen area (plan address/01 task 04, G4-G7): the area and the cart give the
// `delivery` part of the bill. Closed, missing and by phone areas have no fee to add.

import type { DeliveryArea } from '../core/delivery-area.js';

export interface DeliveryInput {
  areaId: string;
  // Null when the area doc is missing or bad.
  area: DeliveryArea | null;
  // Before the code: the minimum order is checked on it (G7).
  subtotal: number;
  // The offer is on and the items after the code reach its minimum (G5).
  freeReached: boolean;
}

// `fee` is the area fee, also when the delivery is free.
export type BillDelivery =
  | { areaId: string; state: 'ok'; fee: number; free: boolean; minOrder: number; left: number }
  | { areaId: string; state: 'byPhone'; minOrder: number; left: number }
  | { areaId: string; state: 'closed' }
  | { areaId: string; state: 'missing' };

// First match wins: missing · closed · byPhone · ok.
export function deliveryOf({ areaId, area, subtotal, freeReached }: DeliveryInput): BillDelivery {
  if (area === null) return { areaId, state: 'missing' };
  if (!area.open) return { areaId, state: 'closed' };

  const { fee, minOrder } = area;
  const left = Math.max(0, minOrder - subtotal);
  if (fee === null) return { areaId, state: 'byPhone', minOrder, left };
  return { areaId, state: 'ok', fee, free: freeReached, minOrder, left };
}
