import { logger } from 'firebase-functions';
import { HttpsError } from 'firebase-functions/https';

// The `code` of an Admin SDK / Firestore error, if it has one. Logs hold this, never the message (B8).
export function errorCode(error: unknown): string | undefined {
  if (typeof error === 'object' && error !== null && 'code' in error) {
    return String(error.code);
  }
  return undefined;
}

// HttpsError passes through; anything else becomes `internal` with no raw text.
export function toHttpsError(error: unknown, context: { fn: string; uid?: string }): HttpsError {
  if (error instanceof HttpsError) {
    return error;
  }
  logger.error(`${context.fn} failed`, { uid: context.uid, code: errorCode(error) });
  return new HttpsError('internal', 'Internal error.');
}
