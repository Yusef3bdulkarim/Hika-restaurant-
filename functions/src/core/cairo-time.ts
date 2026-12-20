// Cairo time (plan checkout_payment/01 task 01): from an instant to the Cairo clock and back,
// summer time included, from Node's own `Intl` (V3). Seconds are ignored (V4). Nothing here
// reads the machine's own time zone.

// A Cairo calendar date (`YYYY-MM-DD`) and a minute of that day (0-1439).
export interface CairoClock {
  date: string;
  minute: number;
}

const MINUTES_PER_DAY = 1440;
const MS_PER_MINUTE = 60_000;
const MS_PER_DAY = MINUTES_PER_DAY * MS_PER_MINUTE;
const DATE_PATTERN = /^(\d{4})-(\d{2})-(\d{2})$/;

const CAIRO_FORMAT = new Intl.DateTimeFormat('en-US', {
  timeZone: 'Africa/Cairo',
  year: 'numeric',
  month: '2-digit',
  day: '2-digit',
  hour: '2-digit',
  minute: '2-digit',
  hourCycle: 'h23',
});

export function cairoClock(instant: Date): CairoClock {
  const wall = cairoWallMs(instant.getTime());
  return { date: formatDate(wall), minute: Math.floor((wall % MS_PER_DAY) / MS_PER_MINUTE) };
}

// The instant the Cairo clock shows [minute] on [date]; a minute of 1440 or more falls on the
// next date. A time the clock skips (the spring night) moves forward by the skipped hour, and a
// time it shows twice (the autumn night) is its first showing.
export function cairoInstant(date: string, minute: number): Date {
  if (!Number.isInteger(minute) || minute < 0) throw new RangeError(`Bad minute: ${String(minute)}`);
  const wall = parseDate(date) + minute * MS_PER_MINUTE;
  const before = offsetAt(wall - MS_PER_DAY);
  const after = offsetAt(wall + MS_PER_DAY);
  const shown = [wall - before, wall - after].filter((instant) => cairoWallMs(instant) === wall);
  // No instant shows this time: the clock skipped it, so keep the offset from before the skip.
  return new Date(shown.length === 0 ? wall - before : Math.min(...shown));
}

export function addDays(date: string, days: number): string {
  if (!Number.isInteger(days)) throw new RangeError(`Bad days: ${String(days)}`);
  return formatDate(parseDate(date) + days * MS_PER_DAY);
}

// The Cairo clock at [instant], to the minute, written as if it were a UTC time.
function cairoWallMs(instant: number): number {
  const parts = CAIRO_FORMAT.formatToParts(instant);
  const part = (type: Intl.DateTimeFormatPartTypes): number =>
    Number(parts.find((p) => p.type === type)?.value);
  return Date.UTC(part('year'), part('month') - 1, part('day'), part('hour'), part('minute'));
}

// How far the Cairo clock is ahead of UTC at [instant].
function offsetAt(instant: number): number {
  const minuteStart = Math.floor(instant / MS_PER_MINUTE) * MS_PER_MINUTE;
  return cairoWallMs(minuteStart) - minuteStart;
}

// `YYYY-MM-DD` as the UTC midnight of that date; a date that is not on the calendar throws.
function parseDate(date: string): number {
  const match = DATE_PATTERN.exec(date);
  if (match === null) throw new RangeError(`Bad date: ${date}`);
  const ms = Date.UTC(Number(match[1]), Number(match[2]) - 1, Number(match[3]));
  if (formatDate(ms) !== date) throw new RangeError(`Bad date: ${date}`);
  return ms;
}

function formatDate(ms: number): string {
  return new Date(ms).toISOString().slice(0, 10);
}
