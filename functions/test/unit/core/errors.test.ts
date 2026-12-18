import { logger } from 'firebase-functions';
import { HttpsError } from 'firebase-functions/https';
import { afterEach, describe, expect, test, vi } from 'vitest';

import { errorCode, toHttpsError } from '../../../src/core/errors.js';

afterEach(() => {
  vi.restoreAllMocks();
});

describe('errorCode', () => {
  test('should return the code as a string when the error has a code', () => {
    expect(errorCode({ code: 5 })).toBe('5');
  });

  test('should return undefined when the error object has no code', () => {
    expect(errorCode(new Error('boom'))).toBeUndefined();
  });

  test('should return undefined when the error is not an object', () => {
    expect(errorCode('boom')).toBeUndefined();
    expect(errorCode(null)).toBeUndefined();
  });
});

describe('toHttpsError', () => {
  test('should return the same error when it is already an HttpsError', () => {
    const logSpy = vi.spyOn(logger, 'error').mockImplementation(() => undefined);
    const original = new HttpsError('already-exists', 'Phone already in use.', { fields: ['phone'] });

    const result = toHttpsError(original, { fn: 'completeProfile' });

    expect(result).toBe(original);
    expect(logSpy).not.toHaveBeenCalled();
  });

  test('should return internal with no raw text when the error is not an HttpsError', () => {
    vi.spyOn(logger, 'error').mockImplementation(() => undefined);

    const result = toHttpsError(new Error('secret detail'), { fn: 'completeProfile' });

    expect(result.code).toBe('internal');
    expect(result.message).toBe('Internal error.');
  });

  test('should log the fn, uid and code only when the error is not an HttpsError', () => {
    const logSpy = vi.spyOn(logger, 'error').mockImplementation(() => undefined);
    const error = Object.assign(new Error('secret detail'), { code: 'aborted' });

    toHttpsError(error, { fn: 'completeProfile', uid: 'u1' });

    expect(logSpy).toHaveBeenCalledWith('completeProfile failed', { uid: 'u1', code: 'aborted' });
  });
});
