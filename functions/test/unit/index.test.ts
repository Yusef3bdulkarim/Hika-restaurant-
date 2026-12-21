import { describe, expect, test } from 'vitest';

import * as functions from '../../src/index.js';

describe('exported functions', () => {
  test('should export every callable, scheduled and trigger function when deployed', () => {
    expect(Object.keys(functions)).toEqual([
      'completeProfile',
      'previewCart',
      'saveAddress',
      'deleteAddress',
      'checkoutOptions',
      'placeOrder',
      'startReceiptUpload',
      'submitReceipt',
      'changePayment',
      'cancelWaitingOrder',
      'resetSoldOut',
      'endHolds',
      'staffMessages',
    ]);
  });
});

describe('completeProfile', () => {
  test('should cap completeProfile at 10 instances when deployed', () => {
    expect(functions.completeProfile.__endpoint.maxInstances).toBe(10);
  });

  test('should deploy completeProfile to europe-west1 when deployed', () => {
    expect(functions.completeProfile.__endpoint.region).toEqual(['europe-west1']);
  });
});

describe('previewCart', () => {
  test('should cap previewCart at 10 instances when deployed', () => {
    expect(functions.previewCart.__endpoint.maxInstances).toBe(10);
  });

  test('should deploy previewCart to europe-west1 when deployed', () => {
    expect(functions.previewCart.__endpoint.region).toEqual(['europe-west1']);
  });
});

describe('saveAddress', () => {
  test('should cap saveAddress at 10 instances when deployed', () => {
    expect(functions.saveAddress.__endpoint.maxInstances).toBe(10);
  });

  test('should deploy saveAddress to europe-west1 when deployed', () => {
    expect(functions.saveAddress.__endpoint.region).toEqual(['europe-west1']);
  });
});

describe('deleteAddress', () => {
  test('should cap deleteAddress at 10 instances when deployed', () => {
    expect(functions.deleteAddress.__endpoint.maxInstances).toBe(10);
  });

  test('should deploy deleteAddress to europe-west1 when deployed', () => {
    expect(functions.deleteAddress.__endpoint.region).toEqual(['europe-west1']);
  });
});

describe('checkoutOptions', () => {
  test('should cap checkoutOptions at 10 instances when deployed', () => {
    expect(functions.checkoutOptions.__endpoint.maxInstances).toBe(10);
  });

  test('should deploy checkoutOptions to europe-west1 when deployed', () => {
    expect(functions.checkoutOptions.__endpoint.region).toEqual(['europe-west1']);
  });
});

describe('placeOrder', () => {
  test('should cap placeOrder at 10 instances when deployed', () => {
    expect(functions.placeOrder.__endpoint.maxInstances).toBe(10);
  });

  test('should deploy placeOrder to europe-west1 when deployed', () => {
    expect(functions.placeOrder.__endpoint.region).toEqual(['europe-west1']);
  });
});

describe('startReceiptUpload', () => {
  test('should cap startReceiptUpload at 10 instances when deployed', () => {
    expect(functions.startReceiptUpload.__endpoint.maxInstances).toBe(10);
  });

  test('should deploy startReceiptUpload to europe-west1 when deployed', () => {
    expect(functions.startReceiptUpload.__endpoint.region).toEqual(['europe-west1']);
  });
});

describe('submitReceipt', () => {
  test('should cap submitReceipt at 10 instances when deployed', () => {
    expect(functions.submitReceipt.__endpoint.maxInstances).toBe(10);
  });

  test('should deploy submitReceipt to europe-west1 when deployed', () => {
    expect(functions.submitReceipt.__endpoint.region).toEqual(['europe-west1']);
  });
});

describe('changePayment', () => {
  test('should cap changePayment at 10 instances when deployed', () => {
    expect(functions.changePayment.__endpoint.maxInstances).toBe(10);
  });

  test('should deploy changePayment to europe-west1 when deployed', () => {
    expect(functions.changePayment.__endpoint.region).toEqual(['europe-west1']);
  });
});

describe('cancelWaitingOrder', () => {
  test('should cap cancelWaitingOrder at 10 instances when deployed', () => {
    expect(functions.cancelWaitingOrder.__endpoint.maxInstances).toBe(10);
  });

  test('should deploy cancelWaitingOrder to europe-west1 when deployed', () => {
    expect(functions.cancelWaitingOrder.__endpoint.region).toEqual(['europe-west1']);
  });
});

describe('resetSoldOut', () => {
  test('should run at 03:00 every day when deployed', () => {
    expect(functions.resetSoldOut.__endpoint.scheduleTrigger?.schedule).toBe('0 3 * * *');
  });

  test('should use the Cairo time zone when deployed', () => {
    expect(functions.resetSoldOut.__endpoint.scheduleTrigger?.timeZone).toBe('Africa/Cairo');
  });

  test('should deploy resetSoldOut to europe-west1 when deployed', () => {
    expect(functions.resetSoldOut.__endpoint.region).toEqual(['europe-west1']);
  });
});

describe('endHolds', () => {
  test('should run every minute when deployed', () => {
    expect(functions.endHolds.__endpoint.scheduleTrigger?.schedule).toBe('* * * * *');
  });

  test('should cap endHolds at 10 instances when deployed', () => {
    expect(functions.endHolds.__endpoint.maxInstances).toBe(10);
  });

  test('should deploy endHolds to europe-west1 when deployed', () => {
    expect(functions.endHolds.__endpoint.region).toEqual(['europe-west1']);
  });
});

describe('staffMessages', () => {
  const endpoint = functions.staffMessages.__endpoint;
  const telegramSecrets = ['TELEGRAM_BOT_TOKEN', 'TELEGRAM_GROUP_ID'];

  test('should run on every write of orders/{id} when deployed', () => {
    expect(endpoint.eventTrigger?.eventType).toBe('google.cloud.firestore.document.v1.written');
    expect(endpoint.eventTrigger?.eventFilterPathPatterns).toEqual({ document: 'orders/{id}' });
  });

  test('should deploy staffMessages to europe-west1 when deployed', () => {
    expect(endpoint.region).toEqual(['europe-west1']);
  });

  test('should retry a failed run when deployed', () => {
    expect(endpoint.eventTrigger?.retry).toBe(true);
  });

  test('should handle one order at a time when deployed', () => {
    expect(endpoint.maxInstances).toBe(1);
    expect(endpoint.concurrency).toBe(1);
  });

  test('should stop a run after 120 seconds when deployed', () => {
    expect(endpoint.timeoutSeconds).toBe(120);
  });

  test('should bind both Telegram secrets when deployed', () => {
    const bound = endpoint.secretEnvironmentVariables?.map((secret) => secret.key);

    expect(bound).toEqual(telegramSecrets);
  });

  test('should bind no Telegram secret to another function when deployed', () => {
    const others = Object.entries(functions).filter(([name]) => name !== 'staffMessages');

    const bound = others.flatMap(([, fn]) =>
      (fn.__endpoint.secretEnvironmentVariables ?? []).map((secret) => secret.key),
    );

    expect(bound.filter((key) => telegramSecrets.includes(key))).toEqual([]);
  });
});
