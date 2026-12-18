// Config and user readers (plan cart/01 task 06): `config/loyalty`, `config/app.freeDelivery`
// and `users/{uid}.balance` read strictly. A missing or bad doc is not left out like a menu
// doc: pricing cannot go on without it, so the reader throws a `ConfigError` naming the doc
// (B10: the handler turns it into `internal` + a log).

export type ConfigDocName = 'loyalty' | 'app' | 'user';

export class ConfigError extends Error {
  readonly doc: ConfigDocName;

  constructor(doc: ConfigDocName, reason: string) {
    super(`Bad ${doc} doc: ${reason}`);
    this.name = 'ConfigError';
    this.doc = doc;
  }
}

export interface Loyalty {
  pointsPaused: boolean;
  pointsPerPound: number;
  minBalanceUse: number;
  bronzeRate: number;
}

export interface FreeDelivery {
  minOrder: number;
}

type DocMap = Record<string, unknown>;

type TierKey = 'bronze' | 'silver' | 'gold';

const TIER_KEYS: readonly TierKey[] = ['bronze', 'silver', 'gold'];
const TIER_RATE_MIN = 1;
const TIER_RATE_MAX = 100;

// Every tier entry is checked (key known, unique, rate 1-100), though only bronze is used
// until E9: a bad tier means a bad doc.
export function readLoyalty(data: unknown): Loyalty {
  const fail = (reason: string): never => {
    throw new ConfigError('loyalty', reason);
  };
  const doc = asDocMap(data) ?? fail('Missing doc');

  const pointsPaused = readBool(doc, 'pointsPaused') ?? fail('pointsPaused');
  const pointsPerPound = readInt(doc, 'pointsPerPound') ?? fail('pointsPerPound');
  if (pointsPerPound < 1) fail('pointsPerPound below 1');
  const minBalanceUse = readInt(doc, 'minBalanceUse') ?? fail('minBalanceUse');
  if (minBalanceUse < 0) fail('Negative minBalanceUse');

  const tierList: unknown[] = Array.isArray(doc.tiers) ? doc.tiers : fail('tiers not a list');
  const tiers = tierList.map((value) => {
    const tier = asDocMap(value) ?? fail('Tier not a map');
    const key = TIER_KEYS.find((tierKey) => tierKey === tier.key) ?? fail('Unknown tier key');
    const rate = readInt(tier, 'rate') ?? fail('Tier rate');
    if (rate < TIER_RATE_MIN || rate > TIER_RATE_MAX) fail('Tier rate out of 1-100');
    return { key, rate };
  });
  if (new Set(tiers.map((tier) => tier.key)).size !== tiers.length) fail('Duplicate tier key');
  const bronze = tiers.find((tier) => tier.key === 'bronze') ?? fail('No bronze tier');

  return { pointsPaused, pointsPerPound, minBalanceUse, bronzeRate: bronze.rate };
}

// Same rule as the app (`AppConfig._freeDeliveryMinOrder`): a missing map or `enabled: false`
// is off and `minOrder` is not read then; when on, `minOrder` is a whole number ≥ 1.
export function readFreeDelivery(appData: unknown): FreeDelivery | null {
  const fail = (reason: string): never => {
    throw new ConfigError('app', reason);
  };
  const doc = asDocMap(appData) ?? fail('Missing doc');
  if (!isPresent(doc.freeDelivery)) return null;

  const freeDelivery = asDocMap(doc.freeDelivery) ?? fail('freeDelivery not a map');
  const enabled = readBool(freeDelivery, 'enabled') ?? fail('freeDelivery.enabled');
  if (!enabled) return null;
  const minOrder = readInt(freeDelivery, 'minOrder') ?? fail('freeDelivery.minOrder');
  if (minOrder < 1) fail('freeDelivery.minOrder below 1');
  return { minOrder };
}

// `users/{uid}.balance`: absent (or null) = 0, for users made before E5.
export function readBalance(userData: unknown): number {
  const fail = (reason: string): never => {
    throw new ConfigError('user', reason);
  };
  const doc = asDocMap(userData) ?? fail('Missing doc');
  if (!isPresent(doc.balance)) return 0;

  const balance = readInt(doc, 'balance') ?? fail('balance');
  if (balance < 0) fail('Negative balance');
  return balance;
}

// A whole number, or null; `130.0` is the same number as `130` in JS.
function readInt(doc: DocMap, key: string): number | null {
  const value = doc[key];
  return typeof value === 'number' && Number.isInteger(value) ? value : null;
}

function readBool(doc: DocMap, key: string): boolean | null {
  const value = doc[key];
  return typeof value === 'boolean' ? value : null;
}

function asDocMap(value: unknown): DocMap | null {
  if (typeof value !== 'object' || value === null || Array.isArray(value)) return null;
  return value as DocMap;
}

// Present = neither absent nor null, as the app's `!= null`.
function isPresent(value: unknown): boolean {
  return value !== undefined && value !== null;
}
