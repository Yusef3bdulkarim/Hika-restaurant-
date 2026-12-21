// How a time, a day, an amount, a phone and the customer's own text look in the staff group
// (plan checkout_payment/04 task 02, Y8 Y9). Written as the app writes them: Western digits, a
// comma for thousands, a 12-hour clock with «ص» or «م», and a non-breaking space between a
// number and its unit so a line never splits them.

import type { SizeKey } from '../cart/request.js';
import { cairoClock } from '../core/cairo-time.js';
import { ConfigError } from '../core/errors.js';
import { isPhone } from '../core/phone.js';

const NBSP = '\u00A0';
const CURRENCY = 'ج.م';

// Sunday first, as `getUTCDay` counts.
const WEEKDAYS = ['الأحد', 'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت'];
const MONTHS = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

const SIZE_WORDS: Record<SizeKey, string> = { small: 'صغير', medium: 'متوسط', large: 'كبير' };

// `en-US` on purpose: Western digits and a comma for thousands. A minus is shown only below zero.
const WHOLE = new Intl.NumberFormat('en-US', { maximumFractionDigits: 0, signDisplay: 'negative' });
const FRACTION = new Intl.NumberFormat('en-US', {
  minimumFractionDigits: 2,
  maximumFractionDigits: 2,
  signDisplay: 'negative',
});

const HTML_ENTITIES: Record<string, string> = { '&': '&amp;', '<': '&lt;', '>': '&gt;' };

// The Cairo clock at [instant]: `9:40 م`, `12:00 م` at noon. Midnight is `12 ص` with no
// minutes, as the app writes it.
export function clockText(instant: Date): string {
  const { minute: ofDay } = cairoClock(instant);
  const hour = Math.floor(ofDay / 60);
  const minute = ofDay % 60;
  const half = hour < 12 ? 'ص' : 'م';
  if (ofDay === 0) return `12${NBSP}${half}`;
  const hour12 = hour % 12 === 0 ? 12 : hour % 12;
  return `${String(hour12)}:${String(minute).padStart(2, '0')}${NBSP}${half}`;
}

// The Cairo date at [instant] with its weekday, no year: `الخميس 22 أكتوبر`.
export function dayText(instant: Date): string {
  const { date } = cairoClock(instant);
  const [year, month, day] = date.split('-').map(Number);
  const weekday = new Date(Date.UTC(year, month - 1, day)).getUTCDay();
  return `${WEEKDAYS[weekday]} ${String(day)}${NBSP}${MONTHS[month - 1]}`;
}

// [amount] in pounds: `25,000 ج.م`, `13.50 ج.م`. Rounded to 2 decimals first, then shown with no
// decimals when whole. NaN or infinity throws: a bad amount must not reach the group.
export function money(amount: number): string {
  if (!Number.isFinite(amount)) throw new RangeError(`Bad amount: ${String(amount)}`);
  const rounded = Math.round(amount * 100) / 100;
  const number = (Number.isInteger(rounded) ? WHOLE : FRACTION).format(rounded);
  return `${number}${NBSP}${CURRENCY}`;
}

// `01123456789` → `+201123456789`: Telegram offers a call on a number in this form (Y9).
export function phoneText(phone: string): string {
  if (!isPhone(phone)) throw new ConfigError('order', 'phone');
  return `+2${phone}`;
}

// Text the customer typed, safe inside a Telegram HTML message: a tag in it shows as words.
export function escapeHtml(text: string): string {
  return text.replace(/[&<>]/g, (char) => HTML_ENTITIES[char]);
}

// The size word the app shows: `متوسط`.
export function sizeText(size: SizeKey): string {
  return SIZE_WORDS[size];
}
