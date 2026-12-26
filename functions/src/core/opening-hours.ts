// Opening hours (plan checkout_payment/01 task 03): `config/app.openingHours` read with the same
// strict rules as the app (`AppConfig._openingHours`), and the two working days around now
// (V1, V2). A working day runs from its opening to its closing, so 2:00 on Friday still belongs
// to Thursday. Checkout cannot make slots without hours, so missing hours are a bad doc (V5).

import { addDays, cairoClock, cairoInstant } from './cairo-time.js';
import { readConfigDoc } from './config-doc.js';
import { asDocMap, BadDoc, type DocMap, isPresent, readBool } from './doc-fields.js';

// Minutes of the Cairo day (0-1439). [closes] before [opens] means the hours cross midnight.
export interface OpeningHours {
  opens: number;
  closes: number;
  // No orders from this minute on; null when not set.
  lastOrder: number | null;
  // `closedNow` in the config: the owner closed for now (V6).
  closedByHand: boolean;
}

// [date] is the Cairo date of its opening.
export interface WorkingDay {
  day: 'tonight' | 'today' | 'tomorrow';
  date: string;
  opensAt: Date;
  closesAt: Date;
  lastOrderAt: Date | null;
}

const MINUTES_PER_DAY = 1440;
const CLOCK_PATTERN = /^(\d{2}):(\d{2})$/;

export function readOpeningHours(appData: unknown): OpeningHours {
  return readConfigDoc('app', appData, (doc) => {
    if (!isPresent(doc.openingHours)) throw new BadDoc('No openingHours');
    const hours = asDocMap(doc.openingHours);
    const opens = readClock(hours, 'opens');
    const closes = readClock(hours, 'closes');
    if (opens === closes) throw new BadDoc('openingHours opens equals closes');

    const lastOrder = isPresent(hours.lastOrder) ? readClock(hours, 'lastOrder') : null;
    if (lastOrder !== null) {
      const lastOrderAfter = minutesAfter(opens, lastOrder);
      if (lastOrderAfter === 0 || lastOrderAfter >= minutesAfter(opens, closes)) {
        throw new BadDoc('openingHours lastOrder is outside the hours');
      }
    }

    const closedByHand = isPresent(doc.closedNow) ? readBool(doc, 'closedNow') : false;
    return { opens, closes, lastOrder, closedByHand };
  });
}

// The working day that is open at [now] or opens next, and the one after it. After midnight,
// while last night's day is still open, they are `tonight` and `today` (V2); at any other time
// the day that opened (or opens) on today's date and the next one, `today` and `tomorrow`.
// Closed by hand does not change the days: the callers look at it.
export function workingDays(hours: OpeningHours, now: Date): [WorkingDay, WorkingDay] {
  const today = cairoClock(now).date;
  const lastNight = workingDay(hours, addDays(today, -1), 'tonight');
  if (now.getTime() < lastNight.closesAt.getTime()) {
    return [lastNight, workingDay(hours, today, 'today')];
  }
  return [workingDay(hours, today, 'today'), workingDay(hours, addDays(today, 1), 'tomorrow')];
}

// The first opening after [now] (plan checkout_payment/10 C2), null when closed by hand: nobody
// knows when that ends. After the last order it is the opening of the coming working day. While
// open it is that same opening, not the one that already passed; callers ask when closed.
export function nextOpening(hours: OpeningHours, now: Date): Date | null {
  if (hours.closedByHand) return null;
  const [current, next] = workingDays(hours, now);
  return now.getTime() < current.opensAt.getTime() ? current.opensAt : next.opensAt;
}

function workingDay(hours: OpeningHours, date: string, day: WorkingDay['day']): WorkingDay {
  // Every moment is counted from the opening, so a time after midnight falls on the next date.
  const at = (minute: number): Date => cairoInstant(date, hours.opens + minutesAfter(hours.opens, minute));
  return {
    day,
    date,
    opensAt: at(hours.opens),
    closesAt: at(hours.closes),
    lastOrderAt: hours.lastOrder === null ? null : at(hours.lastOrder),
  };
}

// Strict `HH:mm`: two digits each, hour 0-23, minute 0-59.
function readClock(hours: DocMap, key: string): number {
  const value = hours[key];
  const match = typeof value === 'string' ? CLOCK_PATTERN.exec(value) : null;
  if (match !== null) {
    const hour = Number(match[1]);
    const minute = Number(match[2]);
    if (hour <= 23 && minute <= 59) return hour * 60 + minute;
  }
  throw new BadDoc(`Invalid openingHours.${key}`);
}

// How many minutes [to] comes after [from] on the clock, going forward (0-1439).
function minutesAfter(from: number, to: number): number {
  return (((to - from) % MINUTES_PER_DAY) + MINUTES_PER_DAY) % MINUTES_PER_DAY;
}
