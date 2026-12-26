// Compare with what the customer saw (plan checkout_payment/02 task 07, W4-W6, W9-W11): the live
// bill, time and transfer against the request, every change in one answer (W6), never only the
// first. Pure: the caller reads the docs and builds the bill with `readCart`.
// The time and the transfer follow checkoutOptions (plan 01): the place gives the minutes, a slot
// must be one `slotDays` gives now, and a transfer needs the time `canTransfer` asks for (V12).

import type { Bill } from '../cart/bill.js';
import type { Payments, TransferMethod } from '../checkout/payments.js';
import { asapOf, slotDays } from '../checkout/times.js';
import type { DeliveryArea } from '../core/delivery-area.js';
import { ConfigError } from '../core/errors.js';
import { type OpeningHours, workingDays } from '../core/opening-hours.js';
import type { OrderTime, PlaceOrderRequest } from './request.js';

export type TimeChange = 'ended' | 'closed' | 'slotGone';

export type TransferOff = 'time' | 'byPhone' | 'methodOff';

// The `changed` answer without its `result`. [bill] is the live bill, as previewCart answers it.
export interface Changes {
  bill: Bill;
  time: TimeChange | null;
  transferOff: TransferOff | null;
}

export interface CompareInput {
  request: PlaceOrderRequest;
  // Built with the request's lines, code and balance switch, and the area of the address.
  bill: Bill;
  // The area of the address; null for pickup, or when its doc is missing or bad.
  area: DeliveryArea | null;
  payments: Pick<Payments, TransferMethod>;
  hours: OpeningHours;
  // Read for pickup only, null for delivery, so a bad `pickupMinutes` never stops a delivery (as
  // checkoutOptions). A pickup with none is the bad `config/app` checkoutOptions refuses.
  pickupMinutes: number | null;
  now: Date;
}

// What the place gives, as in checkoutOptions: minutes only for pickup and an ok area.
interface PlaceTimes {
  minutes: number | null;
  byPhone: boolean;
}

// The chosen time now: its change, or whether it still takes a transfer.
type TimeCheck = { change: TimeChange } | { change: null; transfer: boolean };

// null when nothing the customer saw changed. Points alone never stop the order (W5).
export function changesOf({ request, bill, area, payments, hours, pickupMinutes, now }: CompareInput): Changes | null {
  const place: PlaceTimes = request.type === 'pickup' ? pickupTimes(pickupMinutes) : deliveryTimes(area);
  const timeCheck = checkTime(request.time, hours, place, now);
  const time = timeCheck.change;
  const transferOff = transferOffOf(request, payments, place.byPhone, timeCheck);

  if (!billChanged(request, bill) && time === null && transferOff === null) return null;
  return { bill, time, transferOff };
}

// W4: every sent line is billed at the price it sent, so any status but ok is a change (out, part
// of a meal out, removed, a price up or down: P2). W5: the discount, the fee (null when none is
// added) and the balance used must be the ones shown. W9: a closed or missing area is a change.
function billChanged({ seen }: PlaceOrderRequest, bill: Bill): boolean {
  const discount = bill.code?.state === 'applied' ? bill.code.discount : 0;
  const areaGone = bill.delivery?.state === 'closed' || bill.delivery?.state === 'missing';
  return (
    bill.lines.some((line) => line.status !== 'ok') ||
    discount !== seen.discount ||
    bill.deliveryFee !== seen.deliveryFee ||
    (bill.balance?.applied ?? 0) !== seen.balance ||
    areaGone
  );
}

function pickupTimes(pickupMinutes: number | null): PlaceTimes {
  if (pickupMinutes === null) throw new ConfigError('app', 'No pickupMinutes for a pickup');
  return { minutes: pickupMinutes, byPhone: false };
}

// As checkoutOptions: a by phone, closed or missing area gives no minutes, so no slots, and only
// a by phone area turns the transfer off. A fixed fee area always has minutes (G2); none would be
// a bad doc, so it gives none.
function deliveryTimes(area: DeliveryArea | null): PlaceTimes {
  if (area === null || !area.open) return { minutes: null, byPhone: false };
  if (area.fee === null) return { minutes: null, byPhone: true };
  return { minutes: area.minutes, byPhone: false };
}

// W10: as soon as possible must still be ok; a slot must be one of the slots given now. With no
// minutes there are no slots, so a by phone area has no set time (W11). As soon as possible for a
// by phone area is always taken, open or closed: the restaurant calls when it opens (plan 10 P1, P3).
function checkTime(time: OrderTime, hours: OpeningHours, { minutes, byPhone }: PlaceTimes, now: Date): TimeCheck {
  if (byPhone && time.kind === 'asap') return { change: null, transfer: false };
  const days = workingDays(hours, now);
  if (time.kind === 'asap') {
    const asap = asapOf({ hours, days, minutes, now });
    return asap.state === 'ok' ? { change: null, transfer: asap.transfer } : { change: asap.state };
  }
  if (minutes === null) return { change: 'slotGone' };
  const slot = slotDays({ hours, days, minutes, now })
    .flatMap((day) => day.slots)
    .find((given) => given.start === time.start);
  return slot === undefined ? { change: 'slotGone' } : { change: null, transfer: slot.transfer };
}

// Cash never has one. First match: a by phone area takes no transfer (W11) · too little time left
// for the chosen time (V12); a time that is gone is its own change, the next one is checked again ·
// the method is off in `config/payments`.
function transferOffOf(
  { payment }: PlaceOrderRequest,
  payments: Pick<Payments, TransferMethod>,
  byPhone: boolean,
  timeCheck: TimeCheck,
): TransferOff | null {
  if (payment === 'cash') return null;
  if (byPhone) return 'byPhone';
  if (timeCheck.change === null && !timeCheck.transfer) return 'time';
  if (payments[payment] === null) return 'methodOff';
  return null;
}
