import { readFileSync } from 'node:fs';

import { describe, expect, test } from 'vitest';

import { type Asap, asapOf, type Slot, type SlotDay, slotDays, type TimesInput } from '../../../src/checkout/times.js';
import { cairoInstant } from '../../../src/core/cairo-time.js';
import { type OpeningHours, workingDays } from '../../../src/core/opening-hours.js';

// January is winter in Cairo. Hours of the restaurant: 11:00 → 3:00, last order 2:30. The night
// of Thursday 2026-01-15 runs to 3:00 on Friday 2026-01-16.
const HOURS: OpeningHours = { opens: 660, closes: 180, lastOrder: 150, closedByHand: false };
const THURSDAY = '2026-01-15';
const FRIDAY = '2026-01-16';
const AREA_MINUTES = 45;
const PICKUP_MINUTES = 20;

function cairo(date: string, clock: string, seconds = 0): Date {
  const [hour, minute] = clock.split(':').map(Number);
  return new Date(cairoInstant(date, hour * 60 + minute).getTime() + seconds * 1000);
}

function input(now: Date, minutes: number | null, hours: OpeningHours = HOURS): TimesInput {
  return { hours, days: workingDays(hours, now), minutes, now };
}

function slotsAt(now: Date, minutes: number, hours: OpeningHours = HOURS) {
  return slotDays({ hours, days: workingDays(hours, now), minutes, now });
}

// The minute of the day of a `H:mm` clock.
function minuteOf(clock: string): number {
  const [hour, minute] = clock.split(':').map(Number);
  return hour * 60 + minute;
}

// The real time between each slot and the one before it.
function gapsOf(slots: Slot[]): number[] {
  return slots.slice(1).map((slot, i) => Date.parse(slot.start) - Date.parse(slots[i].start));
}

function endOf(slot: Slot): number {
  return Date.parse(slot.start) + 30 * 60_000;
}

// One case of the file the app runs too (test/features/checkout/domain/utils/checkout_times_test.dart).
interface TimesCase {
  name: string;
  // No [minutes] is a place that gives none, so it has no days.
  input: { now: string; hours: OpeningHours; minutes: number | null };
  asap: Asap;
  days: SlotDay[];
}

const timesCases = JSON.parse(
  readFileSync(new URL('../../fixtures/times-cases.json', import.meta.url), 'utf8'),
) as TimesCase[];

describe('the cases shared with the app', () => {
  test.each(timesCases)('should give the times of the file when the case is: $name', ({ input: caseInput, asap, days }) => {
    const { hours, minutes } = caseInput;
    const now = new Date(caseInput.now);

    expect({
      asap: asapOf(input(now, minutes, hours)),
      days: minutes === null ? [] : slotsAt(now, minutes, hours),
    }).toStrictEqual({ asap, days });
  });
});

describe('asapOf', () => {
  test('should be ok when now plus the minutes reaches the closing exactly', () => {
    expect(asapOf(input(cairo(FRIDAY, '2:15'), AREA_MINUTES))).toEqual({
      state: 'ok',
      minutes: AREA_MINUTES,
    });
  });

  test('should be ok when the seconds of now would pass the closing', () => {
    expect(asapOf(input(cairo(FRIDAY, '2:15', 59), AREA_MINUTES)).state).toBe('ok');
  });

  test('should be ended when now plus the minutes passes the closing by one minute', () => {
    expect(asapOf(input(cairo(FRIDAY, '2:16'), AREA_MINUTES))).toEqual({ state: 'ended' });
  });

  test('should be ended when it is one minute before the last order', () => {
    expect(asapOf(input(cairo(FRIDAY, '2:29'), AREA_MINUTES))).toEqual({ state: 'ended' });
  });

  test('should be closed with the opening when it is the last order', () => {
    expect(asapOf(input(cairo(FRIDAY, '2:30'), AREA_MINUTES))).toEqual({ state: 'closed', opensAt: 660 });
  });

  test('should be ok when a pickup comes one minute before the last order', () => {
    expect(asapOf(input(cairo(FRIDAY, '2:29'), PICKUP_MINUTES))).toEqual({
      state: 'ok',
      minutes: PICKUP_MINUTES,
    });
  });

  test('should be ok with no minutes when it is one minute before the last order', () => {
    expect(asapOf(input(cairo(FRIDAY, '2:29'), null))).toEqual({ state: 'ok', minutes: null });
  });

  test('should be closed with the opening when there are no minutes and it is the last order', () => {
    expect(asapOf(input(cairo(FRIDAY, '2:30'), null))).toEqual({ state: 'closed', opensAt: 660 });
  });

  test('should be closed with no opening time when closed by hand inside the hours', () => {
    const hours = { ...HOURS, closedByHand: true };

    expect(asapOf(input(cairo(THURSDAY, '21:00'), AREA_MINUTES, hours))).toEqual({ state: 'closed', opensAt: null });
  });

  test('should be closed with the opening when it is after the closing', () => {
    expect(asapOf(input(cairo(FRIDAY, '5:00'), AREA_MINUTES))).toEqual({ state: 'closed', opensAt: 660 });
  });

  test('should be closed with the opening when it is one minute before the opening', () => {
    expect(asapOf(input(cairo(THURSDAY, '10:59'), AREA_MINUTES))).toEqual({ state: 'closed', opensAt: 660 });
  });

  test('should be ok when it is the opening', () => {
    expect(asapOf(input(cairo(THURSDAY, '11:00'), AREA_MINUTES))).toEqual({
      state: 'ok',
      minutes: AREA_MINUTES,
    });
  });

  test('should be ended up to the closing when there is no last order', () => {
    const hours = { ...HOURS, lastOrder: null };

    expect(asapOf(input(cairo(FRIDAY, '2:59'), AREA_MINUTES, hours))).toEqual({ state: 'ended' });
  });

  test('should be closed from the closing when there is no last order', () => {
    const hours = { ...HOURS, lastOrder: null };

    expect(asapOf(input(cairo(FRIDAY, '3:00'), AREA_MINUTES, hours))).toEqual({ state: 'closed', opensAt: 660 });
  });

  test('should be ok with no minutes up to the closing when there is no last order', () => {
    const hours = { ...HOURS, lastOrder: null };

    expect(asapOf(input(cairo(FRIDAY, '2:59'), null, hours))).toEqual({ state: 'ok', minutes: null });
  });

  test('should be closed with the opening when hours that do not cross midnight have closed', () => {
    const hours: OpeningHours = { opens: 660, closes: 1380, lastOrder: 1350, closedByHand: false };

    expect(asapOf(input(cairo(THURSDAY, '23:30'), AREA_MINUTES, hours))).toEqual({ state: 'closed', opensAt: 660 });
  });
});

describe('slotDays', () => {
  test('should start at 10:00 م and end with 2:30 to 3:00 ص in 10 slots when it is 8:55 م and the area takes 45 minutes', () => {
    const [{ slots }] = slotsAt(cairo(THURSDAY, '20:55'), AREA_MINUTES);

    expect(slots).toHaveLength(10);
    expect(slots[0].from).toBe(minuteOf('22:00'));
    expect(slots.at(-1)).toMatchObject({ from: minuteOf('2:30'), to: minuteOf('3:00') });
  });

  test('should keep the start when now plus the minutes is exactly on a half hour', () => {
    const [{ slots }] = slotsAt(cairo(THURSDAY, '21:15'), AREA_MINUTES);

    expect(slots[0].from).toBe(minuteOf('22:00'));
  });

  test('should keep the start when the seconds of now would pass the half hour', () => {
    const [{ slots }] = slotsAt(cairo(THURSDAY, '21:15', 59), AREA_MINUTES);

    expect(slots[0].from).toBe(minuteOf('22:00'));
  });

  test('should give the start as an ISO 8601 UTC time when the slot is in winter', () => {
    const [{ slots }] = slotsAt(cairo(THURSDAY, '20:55'), AREA_MINUTES);

    expect(slots[0]).toEqual({ start: '2026-01-15T20:00:00.000Z', from: 1320, to: 1350 });
  });

  test('should give tomorrow 30 slots from 12:00 when the area takes 45 minutes', () => {
    const [, tomorrow] = slotsAt(cairo(THURSDAY, '20:55'), AREA_MINUTES);

    expect(tomorrow.day).toBe('tomorrow');
    expect(tomorrow.date).toBe(FRIDAY);
    expect(tomorrow.slots).toHaveLength(30);
    expect(tomorrow.slots[0].from).toBe(minuteOf('12:00'));
  });

  test('should give tomorrow 31 slots from 11:30 when pickup takes 20 minutes', () => {
    const [, tomorrow] = slotsAt(cairo(THURSDAY, '20:55'), PICKUP_MINUTES);

    expect(tomorrow.slots).toHaveLength(31);
    expect(tomorrow.slots[0].from).toBe(minuteOf('11:30'));
  });

  test('should give tonight 3 slots from 1:30 when it is 0:40', () => {
    const [tonight] = slotsAt(cairo(FRIDAY, '0:40'), AREA_MINUTES);

    expect(tonight.day).toBe('tonight');
    expect(tonight.date).toBe(THURSDAY);
    expect(tonight.slots.map((slot) => slot.from)).toEqual([minuteOf('1:30'), minuteOf('2:00'), minuteOf('2:30')]);
  });

  test('should give today slots from 12:00 when it is 0:40', () => {
    const [, today] = slotsAt(cairo(FRIDAY, '0:40'), AREA_MINUTES);

    expect(today.day).toBe('today');
    expect(today.date).toBe(FRIDAY);
    expect(today.slots[0].from).toBe(minuteOf('12:00'));
  });

  test('should send tonight with no slots when it is 1:46', () => {
    const [tonight] = slotsAt(cairo(FRIDAY, '1:46'), AREA_MINUTES);

    expect(tonight).toEqual({ day: 'tonight', date: THURSDAY, slots: [] });
  });

  test('should give today slots from 12:00 when it is 5:00 before the opening', () => {
    const [today] = slotsAt(cairo(FRIDAY, '5:00'), AREA_MINUTES);

    expect(today.day).toBe('today');
    expect(today.date).toBe(FRIDAY);
    expect(today.slots[0].from).toBe(minuteOf('12:00'));
  });

  test('should end with 2:00 to 2:30 when the closing is 2:45', () => {
    const hours = { ...HOURS, closes: minuteOf('2:45') };

    const [{ slots }] = slotsAt(cairo(THURSDAY, '20:55'), AREA_MINUTES, hours);

    expect(slots.at(-1)).toMatchObject({ from: minuteOf('2:00'), to: minuteOf('2:30') });
  });

  test('should give the first day no slots and the second all of them when closed by hand', () => {
    const hours = { ...HOURS, closedByHand: true };

    const [today, tomorrow] = slotsAt(cairo(THURSDAY, '21:00'), AREA_MINUTES, hours);

    expect(today).toEqual({ day: 'today', date: THURSDAY, slots: [] });
    expect(tomorrow.slots).toHaveLength(30);
    expect(tomorrow.slots[0].from).toBe(minuteOf('12:00'));
  });

  test('should end the 11:30 م slot at 0', () => {
    const [{ slots }] = slotsAt(cairo(THURSDAY, '20:55'), AREA_MINUTES);

    expect(slots.find((slot) => slot.from === minuteOf('23:30'))?.to).toBe(0);
  });

  describe('when the clock springs forward', () => {
    // Thursday 2026-04-23 11:00 (+2) to Friday 3:00 (+3): 00:00-00:59 never shows, the night is an hour shorter.
    const SPRING_THURSDAY = '2026-04-23';

    test('should keep the slots back to back up to the closing', () => {
      const [{ slots }] = slotsAt(cairo(SPRING_THURSDAY, '10:00'), AREA_MINUTES);

      expect(slots).toHaveLength(28);
      expect(new Set(gapsOf(slots))).toEqual(new Set([30 * 60_000]));
      expect(endOf(slots[27])).toBe(Date.parse('2026-04-24T03:00:00+03:00'));
    });

    test('should show the slot that crosses the skipped hour from 11:30 م to 1:00 ص', () => {
      const [{ slots }] = slotsAt(cairo(SPRING_THURSDAY, '10:00'), AREA_MINUTES);

      expect(slots.find((slot) => slot.from === minuteOf('23:30'))).toEqual({
        start: '2026-04-23T21:30:00.000Z',
        from: minuteOf('23:30'),
        to: minuteOf('1:00'),
      });
    });

    test('should round up across the skipped hour to 1:00 ص', () => {
      const [{ slots }] = slotsAt(cairo(SPRING_THURSDAY, '22:55'), AREA_MINUTES);

      expect(slots).toHaveLength(4);
      expect(slots[0]).toMatchObject({ start: '2026-04-23T22:00:00.000Z', from: minuteOf('1:00') });
    });
  });

  describe('when the clock goes back', () => {
    // Thursday 2026-10-29 11:00 (+3) to Friday 3:00 (+2): 23:00-23:59 shows twice, the night is an hour longer.
    const AUTUMN_THURSDAY = '2026-10-29';

    test('should keep the slots back to back up to the closing', () => {
      const [{ slots }] = slotsAt(cairo(AUTUMN_THURSDAY, '10:00'), AREA_MINUTES);

      expect(slots).toHaveLength(32);
      expect(new Set(gapsOf(slots))).toEqual(new Set([30 * 60_000]));
      expect(endOf(slots[31])).toBe(Date.parse('2026-10-30T03:00:00+02:00'));
    });

    test('should show 11:00 to 11:30 م twice with the slot that crosses the change in between', () => {
      const [{ slots }] = slotsAt(cairo(AUTUMN_THURSDAY, '10:00'), AREA_MINUTES);
      const night = slots.slice(slots.findIndex((slot) => slot.from === minuteOf('23:00')));

      expect(night.slice(0, 4).map(({ start, from, to }) => ({ start, from, to }))).toEqual([
        { start: '2026-10-29T20:00:00.000Z', from: minuteOf('23:00'), to: minuteOf('23:30') },
        { start: '2026-10-29T20:30:00.000Z', from: minuteOf('23:30'), to: minuteOf('23:00') },
        { start: '2026-10-29T21:00:00.000Z', from: minuteOf('23:00'), to: minuteOf('23:30') },
        { start: '2026-10-29T21:30:00.000Z', from: minuteOf('23:30'), to: 0 },
      ]);
    });

    test('should round up to the second 11:00 م when the clock goes back', () => {
      const [{ slots }] = slotsAt(cairo(AUTUMN_THURSDAY, '22:55'), AREA_MINUTES);

      expect(slots).toHaveLength(8);
      expect(slots[0]).toMatchObject({ start: '2026-10-29T21:00:00.000Z', from: minuteOf('23:00') });
    });
  });
});
