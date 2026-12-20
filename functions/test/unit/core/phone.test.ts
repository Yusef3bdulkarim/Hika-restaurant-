import { describe, expect, test } from 'vitest';

import { isPhone } from '../../../src/core/phone.js';

describe('isPhone', () => {
  test.each(['01012345678', '01112345678', '01212345678', '01512345678'])(
    'should accept the phone when it is %j',
    (value) => {
      expect(isPhone(value)).toBe(true);
    },
  );

  test.each([
    ['does not start with 01', '02012345678'],
    ['has 10 digits', '0101234567'],
    ['has 12 digits', '010123456789'],
    ['uses Arabic-Indic digits', '٠١٠١٢٣٤٥٦٧٨'],
    ['has a leading space', ' 01012345678'],
    ['has a trailing line break', '01012345678\n'],
    ['has a country code', '+201012345678'],
    ['is empty', ''],
  ])('should refuse the phone when it %s', (_, value) => {
    expect(isPhone(value)).toBe(false);
  });

  test.each([undefined, null, 1012345678, ['01012345678']])(
    'should refuse the phone when it is %j',
    (value) => {
      expect(isPhone(value)).toBe(false);
    },
  );
});
