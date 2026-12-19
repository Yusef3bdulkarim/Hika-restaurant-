import { logger } from 'firebase-functions';
import { HttpsError } from 'firebase-functions/https';

export type ConfigDocName = 'loyalty' | 'app' | 'user';

// A missing or bad doc the server cannot go on without, named by [doc].
export class ConfigError extends Error {
  readonly doc: ConfigDocName;

  constructor(doc: ConfigDocName, reason: string) {
    super(`Bad ${doc} doc: ${reason}`);
    this.name = 'ConfigError';
    this.doc = doc;
  }
}

// The `code` of an Admin SDK / Firestore error, if it has one. Logs hold this, never the message (B8).
export function errorCode(error: unknown): string | undefined {
  if (typeof error === 'object' && error !== null && 'code' in error) {
    return String(error.code);
  }
  return undefined;
}

// HttpsError passes through; anything else becomes `internal` with no raw text. A ConfigError is
// logged as `config-<doc>`, without its reason.
export function toHttpsError(error: unknown, context: { fn: string; uid?: string }): HttpsError {
  if (error instanceof HttpsError) {
    return error;
  }
  const code = error instanceof ConfigError ? `config-${error.doc}` : errorCode(error);
  logger.error(`${context.fn} failed`, { uid: context.uid, code });
  return new HttpsError('internal', 'Internal error.');
}
