import { afterEach, describe, expect, test, vi } from 'vitest';

import { addDays, cairoClock, cairoInstant } from '../../../src/core/cairo-time.js';

// Egypt's clock changes, as Node's own time zone data has them:
// 2026-04-24 00:00 (+2) jumps to 01:00 (+3), so 00:00-00:59 never shows.
// 2026-10-29 24:00 (+3) goes back to 23:00 (+2), so 23:00-23:59 shows twice.

describe('cairoClock', () => {
  test('should add two hours when it is winter', () => {
    expect(cairoClock(new Date('2026-01-15T10:00:00Z'))).toEqual({ date: '2026-01-15', minute: 720 });
  });

  test('should add three hours when it is summer', () => {
    expect(cairoClock(new Date('2026-07-15T10:00:00Z'))).toEqual({ date: '2026-07-15', minute: 780 });
  });

  test('should return minute 1439 when it is 23:59', () => {
    expect(cairoClock(new Date('2026-01-15T21:59:00Z'))).toEqual({ date: '2026-01-15', minute: 1439 });
  });

  test('should return minute 0 of the next date when it is 00:00', () => {
    expect(cairoClock(new Date('2026-01-15T22:00:00Z'))).toEqual({ date: '2026-01-16', minute: 0 });
  });

  test('should ignore the seconds when the minute is nearly over', () => {
    expect(cairoClock(new Date('2026-01-15T21:59:59.999Z'))).toEqual({ date: '2026-01-15', minute: 1439 });
  });

  test('should return the first of the next month when the month ends', () => {
    expect(cairoClock(new Date('2026-01-31T22:30:00Z'))).toEqual({ date: '2026-02-01', minute: 30 });
  });

  test('should return the first of the next year when the year ends', () => {
    expect(cairoClock(new Date('2026-12-31T22:00:00Z'))).toEqual({ date: '2027-01-01', minute: 0 });
  });

  test('should jump from 23:59 to 01:00 when the clock springs forward', () => {
    const lastWinterMinute = cairoClock(new Date('2026-04-23T21:59:00Z'));
    const firstSummerMinute = cairoClock(new Date('2026-04-23T22:00:00Z'));

    expect([lastWinterMinute, firstSummerMinute]).toEqual([
      { date: '2026-04-23', minute: 1439 },
      { date: '2026-04-24', minute: 60 },
    ]);
  });

  test('should show 23:30 twice when the clock falls back', () => {
    const first = cairoClock(new Date('2026-10-29T20:30:00Z'));
    const second = cairoClock(new Date('2026-10-29T21:30:00Z'));

    expect([first, second]).toEqual([
      { date: '2026-10-29', minute: 1410 },
      { date: '2026-10-29', minute: 1410 },
    ]);
  });

  test('should throw RangeError when the instant is not a valid date', () => {
    expect(() => cairoClock(new Date(Number.NaN))).toThrow(RangeError);
  });
});

describe('cairoInstant', () => {
  test('should take two hours off when it is winter', () => {
    expect(cairoInstant('2026-01-15', 720)).toEqual(new Date('2026-01-15T10:00:00Z'));
  });

  test('should take three hours off when it is summer', () => {
    expect(cairoInstant('2026-07-15', 780)).toEqual(new Date('2026-07-15T10:00:00Z'));
  });

  test('should return the last minute of the day when the minute is 1439', () => {
    expect(cairoInstant('2026-01-15', 1439)).toEqual(new Date('2026-01-15T21:59:00Z'));
  });

  test('should return the start of the day when the minute is 0', () => {
    expect(cairoInstant('2026-01-16', 0)).toEqual(new Date('2026-01-15T22:00:00Z'));
  });

  test('should fall on 00:00 of the next date when the minute is 1440', () => {
    expect(cairoInstant('2026-01-15', 1440)).toEqual(cairoInstant('2026-01-16', 0));
  });

  test('should fall on 3:00 of the next date when the minute is 1620', () => {
    expect(cairoInstant('2026-01-15', 1620)).toEqual(new Date('2026-01-16T01:00:00Z'));
  });

  test('should fall on the next month when the minute passes the end of the month', () => {
    expect(cairoInstant('2026-01-31', 1470)).toEqual(new Date('2026-01-31T22:30:00Z'));
  });

  test('should fall on the next year when the minute passes the end of the year', () => {
    expect(cairoInstant('2026-12-31', 1440)).toEqual(new Date('2026-12-31T22:00:00Z'));
  });

  test('should move 00:30 forward to 01:30 when the clock skips it', () => {
    const instant = cairoInstant('2026-04-24', 30);

    expect(instant).toEqual(new Date('2026-04-23T22:30:00Z'));
    expect(cairoClock(instant)).toEqual({ date: '2026-04-24', minute: 90 });
  });

  test('should move a skipped time forward when it is reached from the day before', () => {
    expect(cairoInstant('2026-04-23', 1470)).toEqual(cairoInstant('2026-04-24', 30));
  });

  test('should return 01:00 when it is the first minute after the skip', () => {
    expect(cairoInstant('2026-04-24', 60)).toEqual(new Date('2026-04-23T22:00:00Z'));
  });

  test('should return the first showing when the clock shows the time twice', () => {
    expect(cairoInstant('2026-10-29', 1410)).toEqual(new Date('2026-10-29T20:30:00Z'));
  });

  test('should return winter time when it is the midnight after the clock falls back', () => {
    expect(cairoInstant('2026-10-30', 0)).toEqual(new Date('2026-10-29T22:00:00Z'));
  });

  test('should give back every minute when the clock does not skip it', () => {
    const springNights = ['2026-04-24', '2027-04-30'];
    const autumnNights = ['2026-10-29', '2027-10-28'];
    const minutes = Array.from({ length: 1440 }, (_, minute) => minute);
    const isSkipped = (date: string, minute: number): boolean => springNights.includes(date) && minute < 60;
    const shown = [...springNights, ...autumnNights].flatMap((date) =>
      minutes.filter((minute) => !isSkipped(date, minute)).map((minute) => ({ date, minute })),
    );

    const roundTrip = shown.map(({ date, minute }) => cairoClock(cairoInstant(date, minute)));

    expect(roundTrip).toEqual(shown);
  });

  test.each(['2026-02-30', '2026-1-15', '15-01-2026', ''])('should throw RangeError when the date is %j', (date) => {
    expect(() => cairoInstant(date, 0)).toThrow(RangeError);
  });

  test.each([-1, 1.5, Number.NaN])('should throw RangeError when the minute is %s', (minute) => {
    expect(() => cairoInstant('2026-01-15', minute)).toThrow(RangeError);
  });
});

describe('addDays', () => {
  test('should return the next date when one day is added', () => {
    expect(addDays('2026-01-15', 1)).toBe('2026-01-16');
  });

  test('should return the same date when no day is added', () => {
    expect(addDays('2026-01-15', 0)).toBe('2026-01-15');
  });

  test('should return the first of the next month when the month ends', () => {
    expect(addDays('2026-01-31', 1)).toBe('2026-02-01');
  });

  test('should return the first of the next year when the year ends', () => {
    expect(addDays('2026-12-31', 1)).toBe('2027-01-01');
  });

  test('should return the day before when the days are negative', () => {
    expect(addDays('2026-03-01', -1)).toBe('2026-02-28');
  });

  test('should return 29 February when it is a leap year', () => {
    expect(addDays('2028-02-28', 1)).toBe('2028-02-29');
  });

  test('should return the next date when the clock springs forward that night', () => {
    expect(addDays('2026-04-23', 1)).toBe('2026-04-24');
  });

  test('should throw RangeError when the date is not on the calendar', () => {
    expect(() => addDays('2026-02-30', 1)).toThrow(RangeError);
  });

  test('should throw RangeError when the days are not whole', () => {
    expect(() => addDays('2026-01-15', 0.5)).toThrow(RangeError);
  });
});

describe('the machine time zone', () => {
  afterEach(() => {
    vi.unstubAllEnvs();
  });

  test('should change local time when TZ is changed', () => {
    const newYear = (): number => new Date(2026, 0, 1).getTime();
    vi.stubEnv('TZ', 'UTC');
    const inUtc = newYear();

    vi.stubEnv('TZ', 'Pacific/Kiritimati');

    expect(newYear()).not.toBe(inUtc);
  });

  test.each(['UTC', 'Pacific/Kiritimati', 'America/Los_Angeles', 'Asia/Tokyo'])(
    'should give the same results when TZ is %s',
    (zone) => {
      vi.stubEnv('TZ', zone);

      const results = [
        cairoClock(new Date('2026-01-15T22:00:00Z')),
        cairoClock(new Date('2026-07-15T10:00:00Z')),
        cairoInstant('2026-04-24', 30).toISOString(),
        cairoInstant('2026-10-29', 1410).toISOString(),
        addDays('2026-12-31', 1),
      ];

      expect(results).toEqual([
        { date: '2026-01-16', minute: 0 },
        { date: '2026-07-15', minute: 780 },
        '2026-04-23T22:30:00.000Z',
        '2026-10-29T20:30:00.000Z',
        '2027-01-01',
      ]);
    },
  );
});
