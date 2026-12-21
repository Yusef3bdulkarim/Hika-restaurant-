import { logger } from 'firebase-functions';
import { HttpsError } from 'firebase-functions/https';

export type ConfigDocName = 'loyalty' | 'app' | 'user' | 'counter' | 'order';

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
// logged as `config-<doc>`, without its reason. [orderId] is logged only when given (placeOrder, W21).
export function toHttpsError(
  error: unknown,
  context: { fn: string; uid?: string; orderId?: string },
): HttpsError {
  if (error instanceof HttpsError) {
    return error;
  }
  const code = error instanceof ConfigError ? `config-${error.doc}` : errorCode(error);
  const { uid, orderId } = context;
  logger.error(`${context.fn} failed`, orderId === undefined ? { uid, code } : { uid, orderId, code });
  return new HttpsError('internal', 'Internal error.');
}
