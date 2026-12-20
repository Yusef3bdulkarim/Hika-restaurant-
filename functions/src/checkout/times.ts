// Checkout times (plan checkout_payment/01 tasks 06-07), all in Cairo time. As soon as possible
// (V6-V8) and the slots of the two working days (V9-V11), each with the last moment of its
// transfer (V12, V13). Seconds are ignored (V4): [now] counts from the start of its minute, the
// same way the app reads the hours.

import { cairoClock } from '../core/cairo-time.js';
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

// Slots need minutes: only a place that gives them has slots, any other sends no days.
export type SlotsInput = TimesInput & { minutes: number };

// [start] is the real start (ISO 8601 UTC). [from] and [to] are the minutes of the Cairo day the
// clock shows at the real start and the real end, so the one that ends at midnight has `to` 0.
export interface Slot {
  start: string;
  from: number;
  to: number;
  transfer: boolean;
}

export interface SlotDay {
  day: WorkingDay['day'];
  date: string;
  slots: Slot[];
}

const MS_PER_MINUTE = 60_000;
// The least time a customer gets to send a transfer (T1). Fixed here; the hold comes from the config.
const MIN_TRANSFER_MINUTES = 15;
const SLOT_MINUTES = 30;
const MS_PER_SLOT = SLOT_MINUTES * MS_PER_MINUTE;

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

// The two working days, each with its slots (V9-V11). Closed by hand: the first day has none, the
// second all of them. A day with no slots left is still sent, empty.
export function slotDays({ hours, days: [first, second], minutes, now }: SlotsInput): [SlotDay, SlotDay] {
  return [
    slotDay(first, hours.closedByHand ? [] : slotsOf(first, minutes, now)),
    slotDay(second, slotsOf(second, minutes, now)),
  ];
}

// A transfer can be chosen when its last moment [until] is at least 15 minutes after [now] (V12).
export function canTransfer(until: Date, now: Date): boolean {
  return until.getTime() - startOfMinute(now) >= MIN_TRANSFER_MINUTES * MS_PER_MINUTE;
}

// Cairo is a whole number of hours from UTC, so the minute starts at the same instant on both clocks.
function startOfMinute(instant: Date): number {
  return Math.floor(instant.getTime() / MS_PER_MINUTE) * MS_PER_MINUTE;
}

function slotDay({ day, date }: WorkingDay, slots: Slot[]): SlotDay {
  return { day, date, slots };
}

// Half hour slots from the opening, or [now] when it is later, + [minutes], up to the closing. Each
// lasts 30 real minutes, so on the nights the clock changes the one that crosses the change shows
// 11:30 م – 1:00 ص (spring) or 11:30 م – 11:00 م (autumn), and in autumn 11:00 – 11:30 م shows twice (V3).
function slotsOf(day: WorkingDay, minutes: number, now: Date): Slot[] {
  const earliest = Math.max(day.opensAt.getTime(), startOfMinute(now)) + minutes * MS_PER_MINUTE;
  const slots: Slot[] = [];
  for (let start = upToHalfHour(earliest); start + MS_PER_SLOT <= day.closesAt.getTime(); start += MS_PER_SLOT) {
    slots.push({
      start: new Date(start).toISOString(),
      from: cairoClock(new Date(start)).minute,
      to: cairoClock(new Date(start + MS_PER_SLOT)).minute,
      transfer: canTransfer(new Date(start - minutes * MS_PER_MINUTE), now),
    });
  }
  return slots;
}

// Up to the next half hour of the Cairo clock; an exact half hour stays. The clock changes only on
// the hour, so the minutes it misses never cross a change and the result is that half hour.
function upToHalfHour(instant: number): number {
  const missing = (SLOT_MINUTES - (cairoClock(new Date(instant)).minute % SLOT_MINUTES)) % SLOT_MINUTES;
  return instant + missing * MS_PER_MINUTE;
}
