// Config and user readers (plan cart/01 task 06): `config/loyalty`, `config/app.freeDelivery`
// and `users/{uid}.balance` read strictly. A missing or bad doc is not left out like a menu
// doc: pricing cannot go on without it, so the reader throws a `ConfigError` naming the doc
// (B10: the handler turns it into `internal` + a log).

import { asDocMap, BadDoc, type DocMap, isPresent, readBool, readInt } from '../core/doc-fields.js';
import { type ConfigDocName, ConfigError } from '../core/errors.js';

export interface Loyalty {
  pointsPaused: boolean;
  pointsPerPound: number;
  minBalanceUse: number;
  bronzeRate: number;
}

export interface FreeDelivery {
  minOrder: number;
}

type TierKey = 'bronze' | 'silver' | 'gold';

const TIER_KEYS: readonly TierKey[] = ['bronze', 'silver', 'gold'];
const TIER_RATE_MIN = 1;
const TIER_RATE_MAX = 100;

// Every tier entry is checked (key known, unique, rate 1-100), though only bronze is used
// until E9: a bad tier means a bad doc.
export function readLoyalty(data: unknown): Loyalty {
  return readConfigDoc('loyalty', data, (doc) => {
    const pointsPaused = readBool(doc, 'pointsPaused');
    const pointsPerPound = readInt(doc, 'pointsPerPound');
    if (pointsPerPound < 1) throw new BadDoc('pointsPerPound below 1');
    const minBalanceUse = readInt(doc, 'minBalanceUse');
    if (minBalanceUse < 0) throw new BadDoc('Negative minBalanceUse');

    if (!Array.isArray(doc.tiers)) throw new BadDoc('tiers not a list');
    const tiers = doc.tiers.map(readTier);
    if (new Set(tiers.map((tier) => tier.key)).size !== tiers.length) throw new BadDoc('Duplicate tier key');
    const bronze = tiers.find((tier) => tier.key === 'bronze');
    if (bronze === undefined) throw new BadDoc('No bronze tier');

    return { pointsPaused, pointsPerPound, minBalanceUse, bronzeRate: bronze.rate };
  });
}

// Same rule as the app (`AppConfig._freeDeliveryMinOrder`): a missing map or `enabled: false`
// is off and `minOrder` is not read then; when on, `minOrder` is a whole number ≥ 1.
export function readFreeDelivery(appData: unknown): FreeDelivery | null {
  return readConfigDoc('app', appData, (doc) => {
    if (!isPresent(doc.freeDelivery)) return null;

    const freeDelivery = asDocMap(doc.freeDelivery);
    if (!readBool(freeDelivery, 'enabled')) return null;
    const minOrder = readInt(freeDelivery, 'minOrder');
    if (minOrder < 1) throw new BadDoc('freeDelivery.minOrder below 1');
    return { minOrder };
  });
}

// `users/{uid}.balance`: absent (or null) = 0, for users made before E5.
export function readBalance(userData: unknown): number {
  return readConfigDoc('user', userData, (doc) => {
    if (!isPresent(doc.balance)) return 0;

    const balance = readInt(doc, 'balance');
    if (balance < 0) throw new BadDoc('Negative balance');
    return balance;
  });
}

// Like `readDoc`, but a bad value is a ConfigError naming the doc, not null.
function readConfigDoc<T>(name: ConfigDocName, data: unknown, read: (doc: DocMap) => T): T {
  try {
    return read(asDocMap(data));
  } catch (error) {
    if (error instanceof BadDoc) throw new ConfigError(name, error.message);
    throw error;
  }
}

function readTier(value: unknown): { key: TierKey; rate: number } {
  const tier = asDocMap(value);
  const key = TIER_KEYS.find((tierKey) => tierKey === tier.key);
  if (key === undefined) throw new BadDoc('Unknown tier key');
  const rate = readInt(tier, 'rate');
  if (rate < TIER_RATE_MIN || rate > TIER_RATE_MAX) throw new BadDoc('Tier rate out of 1-100');
  return { key, rate };
}
