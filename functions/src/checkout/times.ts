// Checkout times (plan checkout_payment/01 tasks 06-07), all in Cairo time. As soon as possible
// (V6-V8) with the last moment of its transfer (V12). Seconds are ignored (V4): [now] counts from
// the start of its minute, the same way the app reads the hours.

import type { OpeningHours, WorkingDay } from '../core/opening-hours.js';

// [minutes] is null when the place gives none: a by phone area, or no usable area yet.
// [opensAt] is the minute of the Cairo day of the next opening, null when closed by hand.
export type Asap =
  | { state: 'ok'; minutes: number | null; transfer: boolean }
  | { state: 'ended' }
  | { state: 'closed'; opensAt: number | null };

export interface TimesInput {
  hours: OpeningHours;
  // From `workingDays(hours, now)`: the first one is open at [now] or opens next.
  days: [WorkingDay, WorkingDay];
  // The area's minutes, or the pickup minutes; null when there are none.
  minutes: number | null;
  now: Date;
}

const MS_PER_MINUTE = 60_000;
// The least time a customer gets to send a transfer (T1). Fixed here; the hold comes from the config.
const MIN_TRANSFER_MINUTES = 15;

// Closed at the same moments as Home: closed by hand, before the opening, or from the last order
// (the closing when there is none) on. Still open but [now] + [minutes] passes the closing: ended.
// With no [minutes] nothing can pass the closing, and no minutes set a transfer limit, so
// `transfer` is true; a by phone area takes no transfer at all, which is the caller's rule.
export function asapOf({ hours, days: [day], minutes, now }: TimesInput): Asap {
  if (hours.closedByHand) return { state: 'closed', opensAt: null };

  const at = startOfMinute(now);
  const ordersStop = day.lastOrderAt ?? day.closesAt;
  if (at < day.opensAt.getTime() || at >= ordersStop.getTime()) {
    return { state: 'closed', opensAt: hours.opens };
  }

  if (minutes === null) return { state: 'ok', minutes: null, transfer: true };

  const until = day.closesAt.getTime() - minutes * MS_PER_MINUTE;
  if (at > until) return { state: 'ended' };
  return { state: 'ok', minutes, transfer: canTransfer(new Date(until), now) };
}

// A transfer can be chosen when its last moment [until] is at least 15 minutes after [now] (V12).
export function canTransfer(until: Date, now: Date): boolean {
  return until.getTime() - startOfMinute(now) >= MIN_TRANSFER_MINUTES * MS_PER_MINUTE;
}

// Cairo is a whole number of hours from UTC, so the minute starts at the same instant on both clocks.
function startOfMinute(instant: Date): number {
  return Math.floor(instant.getTime() / MS_PER_MINUTE) * MS_PER_MINUTE;
}
