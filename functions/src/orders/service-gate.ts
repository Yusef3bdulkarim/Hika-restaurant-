// Maintenance and version (plan checkout_payment/02 task 08, W8, menu 08 K2): no order during
// maintenance or from an app older than `minSupportedVersion`. Maintenance wins over an old
// version. Both fields are required, as in the app: a missing or bad one is a ConfigError.

import { readConfigDoc } from '../core/config-doc.js';
import { BadDoc, type DocMap, readBool } from '../core/doc-fields.js';
import { compareVersions, isVersion } from '../core/version.js';

export type ServiceGate = 'maintenance' | 'update';

// [appVersion] passed `isVersion` with the request.
export function serviceGateOf(appData: unknown, appVersion: string): ServiceGate | null {
  return readConfigDoc('app', appData, (doc) => {
    const isUnderMaintenance = readBool(doc, 'isUnderMaintenance');
    const minSupportedVersion = readVersion(doc, 'minSupportedVersion');
    if (isUnderMaintenance) return 'maintenance';
    return compareVersions(appVersion, minSupportedVersion) < 0 ? 'update' : null;
  });
}

function readVersion(doc: DocMap, key: string): string {
  const value = doc[key];
  if (!isVersion(value)) throw new BadDoc(`Not a version: ${key}`);
  return value;
}
