import { describe, expect, test } from 'vitest';

import { cleanText } from '../../../src/core/text.js';

describe('cleanText', () => {
  test.each([
    ['plain Arabic', 'شارع البحر أمام مدرسة الإيمان'],
    ['Arabic with hamza, madda and taa marbuta', 'آخر شارع المؤسسة بعد البناية'],
    ['Arabic-Indic digits and punctuation', 'عمارة ٥، الدور ٢ - شقة ٧'],
    ['tashkeel', 'مُحَمَد'],
    ['an emoji with a variation selector', 'البيت ❤\uFE0F 🏠'],
  ])('should return the text unchanged when it is %s', (_, text) => {
    expect(cleanText(text)).toBe(text);
  });

  test('should compose the letters when they come decomposed', () => {
    expect(cleanText('ا\u0654حمد')).toBe('\u0623حمد');
  });

  test('should compose the letters when a hidden character splits them', () => {
    expect(cleanText('ا\u200B\u0654حمد')).toBe('\u0623حمد');
  });

  test.each([
    ['U+200B zero-width space', '\u200B'],
    ['U+200C zero-width non-joiner', '\u200C'],
    ['U+200D zero-width joiner', '\u200D'],
    ['U+200E left-to-right mark', '\u200E'],
    ['U+200F right-to-left mark', '\u200F'],
    ['U+061C Arabic letter mark', '\u061C'],
    ['U+202E right-to-left override', '\u202E'],
    ['U+2067 right-to-left isolate', '\u2067'],
    ['U+FEFF byte order mark', '\uFEFF'],
    ['U+00AD soft hyphen', '\u00AD'],
    ['U+0000 null', '\u0000'],
    ['U+007F delete', '\u007F'],
  ])('should remove the character without a space when the text has %s', (_, char) => {
    expect(cleanText(`${char}شار${char}ع${char}`)).toBe('شارع');
  });

  test.each([
    ['line feed', '\n'],
    ['Windows line break', '\r\n'],
    ['tab', '\t'],
    ['U+0085 next line', '\u0085'],
    ['U+2028 line separator', '\u2028'],
    ['U+2029 paragraph separator', '\u2029'],
    ['U+00A0 no-break space', '\u00A0'],
    ['two spaces', '  '],
    ['mixed spaces and line breaks', ' \n\n \t '],
    ['spaces around a hidden character', ' \u200B '],
  ])('should put one space when the words are split by %s', (_, gap) => {
    expect(cleanText(`شارع${gap}البحر`)).toBe('شارع البحر');
  });

  test('should trim the ends when a hidden character sits outside the spaces', () => {
    expect(cleanText('\u200F \n شارع البحر \n \u200F')).toBe('شارع البحر');
  });

  test('should return an empty string when nothing visible is left', () => {
    expect(cleanText(' \u200B\n\u200F ')).toBe('');
  });
});
