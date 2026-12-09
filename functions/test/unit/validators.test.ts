import { describe, expect, test } from 'vitest';

import { parseProfile, parseTokenName } from '../../src/auth/validators.js';

const validProfile = { phone: '01012345678' };

describe('parseProfile', () => {
  test('should return the phone when it is valid', () => {
    const result = parseProfile(validProfile);

    expect(result).toEqual({ ok: true, value: validProfile });
  });

  test('should return only the phone when the payload has extra fields', () => {
    const result = parseProfile({ ...validProfile, name: 'احمد', email: 'other@example.com' });

    expect(result).toEqual({ ok: true, value: validProfile });
  });

  test('should ignore firstName and lastName when the payload still sends them', () => {
    const result = parseProfile({ firstName: 'احمد', lastName: 'علي' });

    expect(result).toEqual({ ok: false, fields: ['phone'] });
  });

  test('should report phone when it is missing', () => {
    const result = parseProfile({});

    expect(result).toEqual({ ok: false, fields: ['phone'] });
  });

  test('should report phone when it is a number not a string', () => {
    const result = parseProfile({ phone: 1012345678 });

    expect(result).toEqual({ ok: false, fields: ['phone'] });
  });

  test.each([
    ['does not start with 01', '02012345678'],
    ['has 10 digits', '0101234567'],
    ['has 12 digits', '010123456789'],
    ['uses Arabic-Indic digits', '٠١٠١٢٣٤٥٦٧٨'],
    ['has spaces', ' 01012345678'],
  ])('should report phone when it %s', (_, phone) => {
    const result = parseProfile({ phone });

    expect(result).toEqual({ ok: false, fields: ['phone'] });
  });

  test.each([null, undefined, 'text', 42, ['01012345678']])(
    'should report phone when the payload is %j',
    (payload) => {
      const result = parseProfile(payload);

      expect(result).toEqual({ ok: false, fields: ['phone'] });
    },
  );
});

describe('parseTokenName', () => {
  test('should return the name trimmed when it has outer spaces', () => {
    expect(parseTokenName('  احمد علي  ')).toBe('احمد علي');
  });

  test('should return the NFC-composed name when letters are decomposed', () => {
    // Alef + combining hamza above → precomposed «أ» (U+0623).
    expect(parseTokenName('ا\u0654حمد')).toBe('\u0623حمد');
  });

  test('should accept the name when it is exactly 2 or 100 characters', () => {
    expect(parseTokenName('اب')).toBe('اب');
    expect(parseTokenName('ا'.repeat(100))).toBe('ا'.repeat(100));
  });

  test('should return null when the name is shorter than 2 characters after trim', () => {
    expect(parseTokenName('  ا  ')).toBeNull();
  });

  test('should return null when the name is longer than 100 characters', () => {
    expect(parseTokenName('ا'.repeat(101))).toBeNull();
  });

  test.each([
    ['U+202E right-to-left override', 'احمد\u202Eعلي'],
    ['U+0000 null', 'احمد\u0000علي'],
    ['U+200B zero-width space', 'احمد\u200Bعلي'],
    ['U+2028 line separator', 'احمد\u2028علي'],
    ['U+2029 paragraph separator', 'احمد\u2029علي'],
  ])('should return null when the name has %s', (_, name) => {
    expect(parseTokenName(name)).toBeNull();
  });

  test.each([undefined, null, 42, ['احمد']])(
    'should return null when the claim is %j',
    (value) => {
      expect(parseTokenName(value)).toBeNull();
    },
  );
});
