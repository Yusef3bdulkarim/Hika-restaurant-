import { describe, expect, test } from 'vitest';

import { parseProfile, parseSignup } from '../../src/auth/validators.js';

const validSignup = {
  firstName: 'احمد',
  lastName: 'علي',
  email: 'ahmed@example.com',
  phone: '01012345678',
  password: 'secret123',
};

const validProfile = {
  firstName: 'احمد',
  lastName: 'علي',
  phone: '01012345678',
};

describe('parseSignup', () => {
  test('should return the values when every field is valid', () => {
    const result = parseSignup(validSignup);

    expect(result).toEqual({ ok: true, value: validSignup });
  });

  // Both name parts follow the same rule, each reported under its own key.
  describe.each(['firstName', 'lastName'] as const)('%s', (key) => {
    test(`should report ${key} when it is missing`, () => {
      const result = parseSignup({ ...validSignup, [key]: undefined });

      expect(result).toEqual({ ok: false, fields: [key] });
    });

    test(`should report ${key} when it is not a string`, () => {
      const result = parseSignup({ ...validSignup, [key]: 42 });

      expect(result).toEqual({ ok: false, fields: [key] });
    });

    test(`should report ${key} when it is shorter than 2 characters after trim`, () => {
      const result = parseSignup({ ...validSignup, [key]: '  ا  ' });

      expect(result).toEqual({ ok: false, fields: [key] });
    });

    test(`should report ${key} when it is longer than 50 characters`, () => {
      const result = parseSignup({ ...validSignup, [key]: 'ا'.repeat(51) });

      expect(result).toEqual({ ok: false, fields: [key] });
    });

    test(`should accept ${key} when it is exactly 2 or 50 characters`, () => {
      const short = parseSignup({ ...validSignup, [key]: 'اب' });
      const long = parseSignup({ ...validSignup, [key]: 'ا'.repeat(50) });

      expect(short.ok).toBe(true);
      expect(long.ok).toBe(true);
    });

    test(`should return the trimmed ${key} when it has outer spaces`, () => {
      const result = parseSignup({ ...validSignup, [key]: '  عبد الله  ' });

      expect(result).toEqual({ ok: true, value: { ...validSignup, [key]: 'عبد الله' } });
    });

    test.each([
      ['U+202E right-to-left override', 'احمد\u202Eعلي'],
      ['U+0000 null', 'احمد\u0000علي'],
      ['U+200B zero-width space', 'احمد\u200Bعلي'],
    ])(`should report ${key} when it has %s`, (_, name) => {
      const result = parseSignup({ ...validSignup, [key]: name });

      expect(result).toEqual({ ok: false, fields: [key] });
    });

    test(`should return the NFC-composed ${key} when letters are decomposed`, () => {
      // Alef + combining hamza above → precomposed «أ» (U+0623).
      const result = parseSignup({ ...validSignup, [key]: 'ا\u0654حمد' });

      expect(result).toEqual({ ok: true, value: { ...validSignup, [key]: '\u0623حمد' } });
    });
  });

  test('should ignore name when the payload sends it instead of the two parts', () => {
    const { email, phone, password } = validSignup;

    const result = parseSignup({ name: 'احمد علي', email, phone, password });

    expect(result).toEqual({ ok: false, fields: ['firstName', 'lastName'] });
  });

  describe('email', () => {
    test('should report email when it is missing', () => {
      const result = parseSignup({ ...validSignup, email: undefined });

      expect(result).toEqual({ ok: false, fields: ['email'] });
    });

    test('should report email when it is not a string', () => {
      const result = parseSignup({ ...validSignup, email: true });

      expect(result).toEqual({ ok: false, fields: ['email'] });
    });

    test('should report email when it has no @', () => {
      const result = parseSignup({ ...validSignup, email: 'ahmed.example.com' });

      expect(result).toEqual({ ok: false, fields: ['email'] });
    });

    test('should report email when its domain has no dot', () => {
      const result = parseSignup({ ...validSignup, email: 'ahmed@example' });

      expect(result).toEqual({ ok: false, fields: ['email'] });
    });

    test('should report email when it is longer than 254 characters', () => {
      const email = `${'a'.repeat(243)}@example.com`;

      const result = parseSignup({ ...validSignup, email });

      expect(email).toHaveLength(255);
      expect(result).toEqual({ ok: false, fields: ['email'] });
    });

    test('should return the email trimmed and lower-cased', () => {
      const result = parseSignup({ ...validSignup, email: '  Ahmed@Example.COM ' });

      expect(result).toEqual({
        ok: true,
        value: { ...validSignup, email: 'ahmed@example.com' },
      });
    });
  });

  describe('phone', () => {
    test('should report phone when it is missing', () => {
      const result = parseSignup({ ...validSignup, phone: undefined });

      expect(result).toEqual({ ok: false, fields: ['phone'] });
    });

    test('should report phone when it is a number not a string', () => {
      const result = parseSignup({ ...validSignup, phone: 1012345678 });

      expect(result).toEqual({ ok: false, fields: ['phone'] });
    });

    test('should report phone when it does not start with 01', () => {
      const result = parseSignup({ ...validSignup, phone: '02012345678' });

      expect(result).toEqual({ ok: false, fields: ['phone'] });
    });

    test('should report phone when it has 10 digits', () => {
      const result = parseSignup({ ...validSignup, phone: '0101234567' });

      expect(result).toEqual({ ok: false, fields: ['phone'] });
    });

    test('should report phone when it has 12 digits', () => {
      const result = parseSignup({ ...validSignup, phone: '010123456789' });

      expect(result).toEqual({ ok: false, fields: ['phone'] });
    });

    test('should report phone when it uses Arabic-Indic digits', () => {
      const result = parseSignup({ ...validSignup, phone: '٠١٠١٢٣٤٥٦٧٨' });

      expect(result).toEqual({ ok: false, fields: ['phone'] });
    });

    test('should report phone when it has spaces', () => {
      const result = parseSignup({ ...validSignup, phone: ' 01012345678' });

      expect(result).toEqual({ ok: false, fields: ['phone'] });
    });
  });

  describe('password', () => {
    test('should report password when it is missing', () => {
      const result = parseSignup({ ...validSignup, password: undefined });

      expect(result).toEqual({ ok: false, fields: ['password'] });
    });

    test('should report password when it is not a string', () => {
      const result = parseSignup({ ...validSignup, password: 12345678 });

      expect(result).toEqual({ ok: false, fields: ['password'] });
    });

    test('should report password when it is shorter than 8 characters', () => {
      const result = parseSignup({ ...validSignup, password: '1234567' });

      expect(result).toEqual({ ok: false, fields: ['password'] });
    });

    test('should report password when it is longer than 128 characters', () => {
      const result = parseSignup({ ...validSignup, password: 'a'.repeat(129) });

      expect(result).toEqual({ ok: false, fields: ['password'] });
    });

    test('should accept password when it is exactly 8 or 128 characters', () => {
      const short = parseSignup({ ...validSignup, password: 'a'.repeat(8) });
      const long = parseSignup({ ...validSignup, password: 'a'.repeat(128) });

      expect(short.ok).toBe(true);
      expect(long.ok).toBe(true);
    });

    test('should keep outer spaces when the password has them', () => {
      const result = parseSignup({ ...validSignup, password: '  secret123  ' });

      expect(result).toEqual({
        ok: true,
        value: { ...validSignup, password: '  secret123  ' },
      });
    });
  });

  test('should report every bad field in order when several fields are bad', () => {
    const result = parseSignup({
      firstName: 'ا',
      lastName: 'ا',
      email: 'bad',
      phone: '123',
      password: 'short',
    });

    expect(result).toEqual({
      ok: false,
      fields: ['firstName', 'lastName', 'email', 'phone', 'password'],
    });
  });

  test('should report only the bad fields when some fields are valid', () => {
    const result = parseSignup({ ...validSignup, email: 'bad', password: 'short' });

    expect(result).toEqual({ ok: false, fields: ['email', 'password'] });
  });

  test.each([null, undefined, 'text', 42, ['احمد']])(
    'should report every field when the payload is %j',
    (payload) => {
      const result = parseSignup(payload);

      expect(result).toEqual({
        ok: false,
        fields: ['firstName', 'lastName', 'email', 'phone', 'password'],
      });
    },
  );
});

describe('parseProfile', () => {
  test('should return the values when every field is valid', () => {
    const result = parseProfile(validProfile);

    expect(result).toEqual({ ok: true, value: validProfile });
  });

  test('should return only the name parts and phone when the payload has extra fields', () => {
    const result = parseProfile({ ...validProfile, email: 'other@example.com' });

    expect(result).toEqual({ ok: true, value: validProfile });
  });

  test('should return the trimmed name parts when they have outer spaces', () => {
    const result = parseProfile({ ...validProfile, firstName: ' احمد ', lastName: ' علي ' });

    expect(result).toEqual({ ok: true, value: validProfile });
  });

  test.each(['firstName', 'lastName'] as const)(
    'should report %s when it is too short',
    (key) => {
      const result = parseProfile({ ...validProfile, [key]: 'ا' });

      expect(result).toEqual({ ok: false, fields: [key] });
    },
  );

  test('should report phone when it is not a valid Egyptian mobile', () => {
    const result = parseProfile({ ...validProfile, phone: '0101234567' });

    expect(result).toEqual({ ok: false, fields: ['phone'] });
  });

  test.each([null, undefined, 'text', 42, ['احمد']])(
    'should report the name parts and phone when the payload is %j',
    (payload) => {
      const result = parseProfile(payload);

      expect(result).toEqual({ ok: false, fields: ['firstName', 'lastName', 'phone'] });
    },
  );
});
