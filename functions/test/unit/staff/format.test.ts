import { describe, expect, test } from 'vitest';

import { ConfigError } from '../../../src/core/errors.js';
import { clockText, dayText, escapeHtml, money, phoneText, sizeText } from '../../../src/staff/format.js';

// Cairo is UTC+3 in summer (from 2026-04-24) and UTC+2 in winter (from 2026-10-30).
const NBSP = '\u00A0';

describe('clockText', () => {
  test('should write 9:40 م when it is 21:40 in Cairo in winter', () => {
    expect(clockText(new Date('2026-01-15T19:40:00Z'))).toBe(`9:40${NBSP}م`);
  });

  test('should write 9:40 م when it is 21:40 in Cairo in summer', () => {
    expect(clockText(new Date('2026-07-15T18:40:00Z'))).toBe(`9:40${NBSP}م`);
  });

  test('should write 12:00 م when it is noon', () => {
    expect(clockText(new Date('2026-01-15T10:00:00Z'))).toBe(`12:00${NBSP}م`);
  });

  test('should write 12:30 ص when it is half past midnight', () => {
    expect(clockText(new Date('2026-01-15T22:30:00Z'))).toBe(`12:30${NBSP}ص`);
  });

  test('should write 12 ص with no minutes when it is midnight', () => {
    expect(clockText(new Date('2026-01-15T22:00:00Z'))).toBe(`12${NBSP}ص`);
  });

  test('should write 9:05 ص when it is 09:05', () => {
    expect(clockText(new Date('2026-01-15T07:05:00Z'))).toBe(`9:05${NBSP}ص`);
  });

  test('should throw RangeError when the instant is not a valid date', () => {
    expect(() => clockText(new Date(Number.NaN))).toThrow(RangeError);
  });
});

describe('dayText', () => {
  test('should write the weekday, day and month when it is 22 October', () => {
    expect(dayText(new Date('2026-10-22T15:00:00Z'))).toBe(`الخميس 22${NBSP}أكتوبر`);
  });

  test('should write the Cairo date when the slot is after midnight in Cairo but not in UTC', () => {
    const slot = new Date('2026-10-22T22:30:00Z');

    expect([dayText(slot), clockText(slot)]).toEqual([`الجمعة 23${NBSP}أكتوبر`, `1:30${NBSP}ص`]);
  });

  test('should write the Cairo date when it is a winter night after midnight', () => {
    expect(dayText(new Date('2026-12-31T22:15:00Z'))).toBe(`الجمعة 1${NBSP}يناير`);
  });

  test('should throw RangeError when the instant is not a valid date', () => {
    expect(() => dayText(new Date(Number.NaN))).toThrow(RangeError);
  });
});

describe('money', () => {
  test('should add a comma for thousands when the amount is 25000', () => {
    expect(money(25000)).toBe(`25,000${NBSP}ج.م`);
  });

  test('should show no decimals when the amount is whole', () => {
    expect(money(403)).toBe(`403${NBSP}ج.م`);
  });

  test('should show two decimals when the amount has a fraction', () => {
    expect(money(13.5)).toBe(`13.50${NBSP}ج.م`);
  });

  test('should drop the decimals when the amount rounds to a whole number', () => {
    expect(money(220.004)).toBe(`220${NBSP}ج.م`);
  });

  test('should write 0 with no minus when a tiny negative amount rounds to zero', () => {
    expect(money(-0.001)).toBe(`0${NBSP}ج.م`);
  });

  test('should throw RangeError when the amount is not finite', () => {
    expect(() => money(Number.NaN)).toThrow(RangeError);
  });
});

describe('phoneText', () => {
  test('should write +20 before the number when it is an Egyptian mobile', () => {
    expect(phoneText('01123456789')).toBe('+201123456789');
  });

  test('should throw ConfigError when the number is not 11 digits starting with 01', () => {
    expect(() => phoneText('+201123456789')).toThrow(ConfigError);
  });
});

describe('escapeHtml', () => {
  test('should escape the tag when a name has <b>', () => {
    expect(escapeHtml('<b>أحمد</b>')).toBe('&lt;b&gt;أحمد&lt;/b&gt;');
  });

  test('should escape the ampersand when a note has &', () => {
    expect(escapeHtml('بيتزا & بطاطس &amp;')).toBe('بيتزا &amp; بطاطس &amp;amp;');
  });

  test('should escape the link tag when a note has one', () => {
    expect(escapeHtml('<a href="https://x.com">اضغط</a>')).toBe('&lt;a href="https://x.com"&gt;اضغط&lt;/a&gt;');
  });

  test('should keep the text as it is when it has no special characters', () => {
    expect(escapeHtml('بجوار مسجد النور')).toBe('بجوار مسجد النور');
  });
});

describe('sizeText', () => {
  test('should give the app words when the size is small, medium or large', () => {
    expect([sizeText('small'), sizeText('medium'), sizeText('large')]).toEqual(['صغير', 'متوسط', 'كبير']);
  });
});
