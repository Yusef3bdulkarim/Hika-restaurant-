import { describe, expect, test } from 'vitest';

import { ConfigError } from '../../../src/core/errors.js';
import {
  nextOpening,
  type OpeningHours,
  readOpeningHours,
  type WorkingDay,
  workingDays,
} from '../../../src/core/opening-hours.js';

// January is winter in Cairo (+02:00). Hours of the restaurant: 11:00 → 3:00, last order 2:30.
const NIGHT_HOURS: OpeningHours = { opens: 660, closes: 180, lastOrder: 150, closedByHand: false };
// Hours that do not cross midnight: 11:00 → 23:00, last order 22:30.
const DAY_HOURS: OpeningHours = { opens: 660, closes: 1380, lastOrder: 1350, closedByHand: false };

function appDoc(openingHours: unknown, extra: Record<string, unknown> = {}): Record<string, unknown> {
  return { minSupportedVersion: '1.0.0', latestVersion: '1.0.0', isUnderMaintenance: false, openingHours, ...extra };
}

function nightOf(date: string, day: WorkingDay['day'], nextDate: string): WorkingDay {
  return {
    day,
    date,
    opensAt: new Date(`${date}T11:00:00+02:00`),
    closesAt: new Date(`${nextDate}T03:00:00+02:00`),
    lastOrderAt: new Date(`${nextDate}T02:30:00+02:00`),
  };
}

const THURSDAY_NIGHT = (day: WorkingDay['day']): WorkingDay => nightOf('2026-01-15', day, '2026-01-16');
const FRIDAY_NIGHT = (day: WorkingDay['day']): WorkingDay => nightOf('2026-01-16', day, '2026-01-17');
const SATURDAY_NIGHT = (day: WorkingDay['day']): WorkingDay => nightOf('2026-01-17', day, '2026-01-18');

function cairo(dateTime: string): Date {
  return new Date(`${dateTime}+02:00`);
}

describe('readOpeningHours', () => {
  test('should read the minutes of the day when the hours cross midnight', () => {
    const doc = appDoc({ opens: '11:00', closes: '03:00', lastOrder: '02:30' });

    expect(readOpeningHours(doc)).toEqual(NIGHT_HOURS);
  });

  test('should read the minutes of the day when the hours do not cross midnight', () => {
    const doc = appDoc({ opens: '11:00', closes: '23:00', lastOrder: '22:30' });

    expect(readOpeningHours(doc)).toEqual(DAY_HOURS);
  });

  test.each([
    ['absent', {}],
    ['null', { lastOrder: null }],
  ])('should return a null lastOrder when it is %s', (_, lastOrder) => {
    const doc = appDoc({ opens: '11:00', closes: '03:00', ...lastOrder });

    expect(readOpeningHours(doc).lastOrder).toBeNull();
  });

  test.each([
    ['one minute after the opening', '11:01', 661],
    ['one minute before the closing', '02:59', 179],
  ])('should accept a lastOrder %s', (_, lastOrder, minute) => {
    const doc = appDoc({ opens: '11:00', closes: '03:00', lastOrder });

    expect(readOpeningHours(doc).lastOrder).toBe(minute);
  });

  test.each([
    ['00:00', 0],
    ['23:59', 1439],
  ])('should read %s as minute %i', (opens, minute) => {
    const doc = appDoc({ opens, closes: '12:00' });

    expect(readOpeningHours(doc).opens).toBe(minute);
  });

  test.each([
    ['absent', {}, false],
    ['null', { closedNow: null }, false],
    ['false', { closedNow: false }, false],
    ['true', { closedNow: true }, true],
  ])('should read closedByHand when closedNow is %s', (_, extra, closedByHand) => {
    const doc = appDoc({ opens: '11:00', closes: '03:00' }, extra);

    expect(readOpeningHours(doc).closedByHand).toBe(closedByHand);
  });

  test.each([
    ['the doc is missing', undefined],
    ['openingHours is absent', { latestVersion: '1.0.0' }],
    ['openingHours is null', appDoc(null)],
    ['openingHours is not a map', appDoc('11:00-03:00')],
    ['opens is absent', appDoc({ closes: '03:00' })],
    ['opens is a number', appDoc({ opens: 660, closes: '03:00' })],
    ['opens has one hour digit', appDoc({ opens: '9:00', closes: '03:00' })],
    ['opens has seconds', appDoc({ opens: '11:00:00', closes: '03:00' })],
    ['opens has a space', appDoc({ opens: '11:00 ', closes: '03:00' })],
    ['opens is 24:00', appDoc({ opens: '24:00', closes: '03:00' })],
    ['opens has minute 60', appDoc({ opens: '11:60', closes: '03:00' })],
    ['closes is absent', appDoc({ opens: '11:00' })],
    ['closes is bad', appDoc({ opens: '11:00', closes: '3 am' })],
    ['opens equals closes', appDoc({ opens: '11:00', closes: '11:00' })],
    ['lastOrder is bad', appDoc({ opens: '11:00', closes: '03:00', lastOrder: '2:30' })],
    ['lastOrder is a number', appDoc({ opens: '11:00', closes: '03:00', lastOrder: 150 })],
    ['lastOrder is the opening', appDoc({ opens: '11:00', closes: '03:00', lastOrder: '11:00' })],
    ['lastOrder is the closing', appDoc({ opens: '11:00', closes: '03:00', lastOrder: '03:00' })],
    ['lastOrder is after the closing', appDoc({ opens: '11:00', closes: '03:00', lastOrder: '05:00' })],
    ['lastOrder is before the opening', appDoc({ opens: '11:00', closes: '23:00', lastOrder: '10:30' })],
    ['closedNow is a text', appDoc({ opens: '11:00', closes: '03:00' }, { closedNow: 'true' })],
  ])('should throw a ConfigError of the app doc when %s', (_, appData) => {
    const read = (): OpeningHours => readOpeningHours(appData);

    expect(read).toThrow(ConfigError);
    expect(read).toThrow(expect.objectContaining({ doc: 'app' }));
  });
});

describe('workingDays', () => {
  describe('hours that cross midnight', () => {
    test.each([
      ['10:59', '2026-01-15T10:59:00'],
      ['11:00', '2026-01-15T11:00:00'],
      ['23:59', '2026-01-15T23:59:00'],
    ])('should return Thursday as today and Friday as tomorrow when it is %s on Thursday', (_, now) => {
      expect(workingDays(NIGHT_HOURS, cairo(now))).toEqual([THURSDAY_NIGHT('today'), FRIDAY_NIGHT('tomorrow')]);
    });

    test.each([
      ['0:30', '2026-01-16T00:30:00'],
      ['2:59', '2026-01-16T02:59:00'],
    ])('should return Thursday as tonight and Friday as today when it is %s on Friday', (_, now) => {
      expect(workingDays(NIGHT_HOURS, cairo(now))).toEqual([THURSDAY_NIGHT('tonight'), FRIDAY_NIGHT('today')]);
    });

    test('should keep Thursday night when the seconds run past 2:59', () => {
      const days = workingDays(NIGHT_HOURS, cairo('2026-01-16T02:59:59.999'));

      expect(days[0]).toEqual(THURSDAY_NIGHT('tonight'));
    });

    test('should move to Friday and Saturday when it is 3:00 on Friday', () => {
      expect(workingDays(NIGHT_HOURS, cairo('2026-01-16T03:00:00'))).toEqual([
        FRIDAY_NIGHT('today'),
        SATURDAY_NIGHT('tomorrow'),
      ]);
    });

    test('should return the same days when closed by hand', () => {
      const days = workingDays({ ...NIGHT_HOURS, closedByHand: true }, cairo('2026-01-16T00:30:00'));

      expect(days).toEqual([THURSDAY_NIGHT('tonight'), FRIDAY_NIGHT('today')]);
    });

    test('should return a null lastOrderAt when there is no last order', () => {
      const days = workingDays({ ...NIGHT_HOURS, lastOrder: null }, cairo('2026-01-15T14:00:00'));

      expect(days.map((day) => day.lastOrderAt)).toEqual([null, null]);
    });

    test('should close at 3:00 summer time when the clock springs forward during the night', () => {
      // 2026-04-24 00:00 (+2) jumps to 01:00 (+3).
      const [night] = workingDays(NIGHT_HOURS, new Date('2026-04-23T12:00:00+02:00'));

      expect([night.opensAt, night.closesAt]).toEqual([
        new Date('2026-04-23T11:00:00+02:00'),
        new Date('2026-04-24T03:00:00+03:00'),
      ]);
    });
  });

  describe('names of the two days', () => {
    test.each([
      ['0:30', '2026-01-16T00:30:00', ['tonight', 'today']],
      ['5:00', '2026-01-16T05:00:00', ['today', 'tomorrow']],
      ['14:00', '2026-01-16T14:00:00', ['today', 'tomorrow']],
    ])('should name the days when it is %s', (_, now, names) => {
      expect(workingDays(NIGHT_HOURS, cairo(now)).map((day) => day.day)).toEqual(names);
    });

    test('should date both days by their opening when it is 5:00', () => {
      const days = workingDays(NIGHT_HOURS, cairo('2026-01-16T05:00:00'));

      expect(days.map((day) => day.date)).toEqual(['2026-01-16', '2026-01-17']);
    });
  });

  describe('hours that do not cross midnight', () => {
    const thursday: WorkingDay = {
      day: 'today',
      date: '2026-01-15',
      opensAt: cairo('2026-01-15T11:00:00'),
      closesAt: cairo('2026-01-15T23:00:00'),
      lastOrderAt: cairo('2026-01-15T22:30:00'),
    };
    const friday: WorkingDay = {
      day: 'tomorrow',
      date: '2026-01-16',
      opensAt: cairo('2026-01-16T11:00:00'),
      closesAt: cairo('2026-01-16T23:00:00'),
      lastOrderAt: cairo('2026-01-16T22:30:00'),
    };

    test.each([
      ['0:30', '2026-01-15T00:30:00'],
      ['10:59', '2026-01-15T10:59:00'],
      ['22:59', '2026-01-15T22:59:00'],
    ])('should return today and tomorrow when it is %s', (_, now) => {
      expect(workingDays(DAY_HOURS, cairo(now))).toEqual([thursday, friday]);
    });

    test('should keep today, already closed, when it is after the closing', () => {
      expect(workingDays(DAY_HOURS, cairo('2026-01-15T23:30:00'))).toEqual([thursday, friday]);
    });
  });
});

describe('nextOpening', () => {
  test.each([
    ['4:00', '2026-01-16T04:00:00'],
    ['10:59', '2026-01-16T10:59:00'],
  ])('should return 11:00 of the same date when it is %s, before the opening', (_, now) => {
    expect(nextOpening(NIGHT_HOURS, cairo(now))).toEqual(cairo('2026-01-16T11:00:00'));
  });

  test('should return 11:00 of the coming working day when it is 2:32, after the last order', () => {
    expect(nextOpening(NIGHT_HOURS, cairo('2026-01-16T02:32:00'))).toEqual(cairo('2026-01-16T11:00:00'));
  });

  test.each([
    ['11:00', '2026-01-15T11:00:00'],
    ['23:30', '2026-01-15T23:30:00'],
  ])('should return 11:00 of the next working day when it is %s, open', (_, now) => {
    expect(nextOpening(NIGHT_HOURS, cairo(now))).toEqual(cairo('2026-01-16T11:00:00'));
  });

  test('should return 11:00 of tomorrow when the hours do not cross midnight and it is after the closing', () => {
    expect(nextOpening(DAY_HOURS, cairo('2026-01-15T23:30:00'))).toEqual(cairo('2026-01-16T11:00:00'));
  });

  test.each([
    ['inside the hours', '2026-01-15T14:00:00'],
    ['outside the hours', '2026-01-16T04:00:00'],
  ])('should return null when closed by hand %s', (_, now) => {
    expect(nextOpening({ ...NIGHT_HOURS, closedByHand: true }, cairo(now))).toBeNull();
  });

  // 2026-04-24 00:00 (+2) jumps to 01:00 (+3).
  test.each([
    ['before the change', DAY_HOURS, '2026-04-23T23:30:00+02:00'],
    ['after the change', NIGHT_HOURS, '2026-04-24T02:32:00+03:00'],
  ])('should return 11:00 summer time when it is closed %s on the spring night', (_, hours, now) => {
    expect(nextOpening(hours, new Date(now))).toEqual(new Date('2026-04-24T11:00:00+03:00'));
  });

  // 2026-10-29 24:00 (+3) goes back to 23:00 (+2).
  test.each([
    ['before the change', DAY_HOURS, '2026-10-29T23:30:00+03:00'],
    ['after the change', NIGHT_HOURS, '2026-10-30T02:32:00+02:00'],
  ])('should return 11:00 winter time when it is closed %s on the autumn night', (_, hours, now) => {
    expect(nextOpening(hours, new Date(now))).toEqual(new Date('2026-10-30T11:00:00+02:00'));
  });
});
