// Text the customer typed, cleaned before it is stored (address/01 G10).

// Control and format characters (zero-width, bidi marks, joiners, BOM), except the control
// characters that break a line or space the text: tab to carriage return, and U+0085.
// Without its joiners a family emoji splits into its parts; normal Arabic has none.
const HIDDEN_CHARS_PATTERN = /(?![\t-\r\u0085])[\p{Cc}\p{Cf}]/gu;
// \s has every other line break and space, but not U+0085.
const WHITESPACE_PATTERN = /[\s\u0085]+/gu;

// The hidden characters go first, so a space on each side of one becomes a single space and a
// letter split from its mark by one is still composed.
export function cleanText(raw: string): string {
  return raw
    .replace(HIDDEN_CHARS_PATTERN, '')
    .normalize('NFC')
    .replace(WHITESPACE_PATTERN, ' ')
    .trim();
}
