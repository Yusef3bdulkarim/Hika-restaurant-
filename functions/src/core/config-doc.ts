// Config doc reader (plan checkout_payment/01 task 02): a doc the server cannot go on without,
// read strictly for the cart and checkout alike.

import { asDocMap, BadDoc, type DocMap } from './doc-fields.js';
import { type ConfigDocName, ConfigError } from './errors.js';

// Like `readDoc`, but a bad value is a ConfigError naming the doc, not null.
export function readConfigDoc<T>(name: ConfigDocName, data: unknown, read: (doc: DocMap) => T): T {
  try {
    return read(asDocMap(data));
  } catch (error) {
    if (error instanceof BadDoc) throw new ConfigError(name, error.message);
    throw error;
  }
}
