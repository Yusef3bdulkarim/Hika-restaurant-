// App versions (plan checkout_payment/02 task 08): the same rules as the app
// (`AppConfig._version` and `version_compare.dart`).

// Numeric parts only (`1`, `1.2`, `1.2.3`), up to 9 digits each, so every part is a safe number.
const VERSION_PATTERN = /^\d{1,9}(\.\d{1,9})*$/;

export function isVersion(value: unknown): value is string {
  return typeof value === 'string' && VERSION_PATTERN.test(value);
}

// Below 0 when [a] is older than [b], 0 when the same, above 0 when newer. A missing part is 0, so
// `1.2` is `1.2.0`. Both must pass `isVersion`.
export function compareVersions(a: string, b: string): number {
  const aParts = a.split('.').map(Number);
  const bParts = b.split('.').map(Number);
  const length = Math.max(aParts.length, bParts.length);
  for (let i = 0; i < length; i++) {
    const diff = (aParts[i] ?? 0) - (bParts[i] ?? 0);
    if (diff !== 0) return diff;
  }
  return 0;
}
