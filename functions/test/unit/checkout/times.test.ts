import { describe, expect, test } from 'vitest';

import { asapOf, canTransfer, type TimesInput } from '../../../src/checkout/times.js';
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

describe('asapOf', () => {
  test('should allow a transfer when exactly 15 minutes are left to send it', () => {
    expect(asapOf(input(cairo(FRIDAY, '2:00'), AREA_MINUTES))).toEqual({
      state: 'ok',
      minutes: AREA_MINUTES,
      transfer: true,
    });
  });

  test('should refuse a transfer when 14 minutes are left to send it', () => {
    expect(asapOf(input(cairo(FRIDAY, '2:01'), AREA_MINUTES))).toEqual({
      state: 'ok',
      minutes: AREA_MINUTES,
      transfer: false,
    });
  });

  test('should allow a transfer when the seconds of now would leave less than 15 minutes', () => {
    expect(asapOf(input(cairo(FRIDAY, '2:00', 59), AREA_MINUTES))).toEqual({
      state: 'ok',
      minutes: AREA_MINUTES,
      transfer: true,
    });
  });

  test('should be ok when now plus the minutes reaches the closing exactly', () => {
    expect(asapOf(input(cairo(FRIDAY, '2:15'), AREA_MINUTES))).toEqual({
      state: 'ok',
      minutes: AREA_MINUTES,
      transfer: false,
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

  test('should allow a pickup transfer when 15 minutes are left before the closing minus the pickup minutes', () => {
    expect(asapOf(input(cairo(FRIDAY, '2:25'), PICKUP_MINUTES))).toEqual({
      state: 'ok',
      minutes: PICKUP_MINUTES,
      transfer: true,
    });
  });

  test('should refuse a pickup transfer when 11 minutes are left to send it', () => {
    expect(asapOf(input(cairo(FRIDAY, '2:29'), PICKUP_MINUTES))).toEqual({
      state: 'ok',
      minutes: PICKUP_MINUTES,
      transfer: false,
    });
  });

  test('should be ok with no minutes and a transfer when it is one minute before the last order', () => {
    expect(asapOf(input(cairo(FRIDAY, '2:29'), null))).toEqual({ state: 'ok', minutes: null, transfer: true });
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
      transfer: true,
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

    expect(asapOf(input(cairo(FRIDAY, '2:59'), null, hours))).toEqual({ state: 'ok', minutes: null, transfer: true });
  });

  test('should be closed with the opening when hours that do not cross midnight have closed', () => {
    const hours: OpeningHours = { opens: 660, closes: 1380, lastOrder: 1350, closedByHand: false };

    expect(asapOf(input(cairo(THURSDAY, '23:30'), AREA_MINUTES, hours))).toEqual({ state: 'closed', opensAt: 660 });
  });
});

describe('canTransfer', () => {
  const until = cairo(FRIDAY, '2:15');

  test('should be true when exactly 15 minutes are left', () => {
    expect(canTransfer(until, cairo(FRIDAY, '2:00'))).toBe(true);
  });

  test('should be false when 14 minutes are left', () => {
    expect(canTransfer(until, cairo(FRIDAY, '2:01'))).toBe(false);
  });

  test('should be true when the seconds of now would leave less than 15 minutes', () => {
    expect(canTransfer(until, cairo(FRIDAY, '2:00', 30))).toBe(true);
  });

  test('should be false when the last moment has passed', () => {
    expect(canTransfer(until, cairo(FRIDAY, '2:20'))).toBe(false);
  });
});
