import { spawnSync } from 'node:child_process';
import console from 'node:console';
import process from 'node:process';

// Prints the name and the id of each group the bot of hika-dev is in, so the id of the staff group is never looked
// for by hand (plan checkout_payment/04 task 09).
// Usage: npm run telegram:groups
// The token is read from the TELEGRAM_BOT_TOKEN secret of hika-dev through the Firebase CLI. It is part of the
// Telegram address, so the token, the address and the raw errors of the call are never printed (Y17).
// The project id is fixed to dev: there is no Emulator for Telegram.

const projectId = 'hika-dev-3fb2e';
const timeoutMs = 20_000;

export interface Group {
  id: number;
  title: string;
  // The old id when Telegram moved the group to this one (Y14).
  movedFrom: number | null;
}

type Json = Record<string, unknown>;

const recordOf = (value: unknown): Json | null =>
  typeof value === 'object' && value !== null && !Array.isArray(value) ? (value as Json) : null;

const intOf = (value: unknown): number | null =>
  typeof value === 'number' && Number.isSafeInteger(value) ? value : null;

// A group or a supergroup with its id and title. Any other chat (private, channel) is null.
const groupChat = (value: unknown): { id: number; title: string } | null => {
  const chat = recordOf(value);
  if (chat === null) throw new Error('An update has no chat');
  if (chat.type !== 'group' && chat.type !== 'supergroup') return null;
  const id = intOf(chat.id);
  if (id === null || typeof chat.title !== 'string') throw new Error('A group in the updates has no id or title');
  return { id, title: chat.title };
};

// The `result` of getUpdates, oldest first. A group comes from the bot being added (`my_chat_member`) or from a
// message in it. The last word on a group wins: the bot removed takes it off, a move gives the new id. Each group once.
export const groupsFrom = (updates: unknown): Group[] => {
  if (!Array.isArray(updates)) throw new Error('Telegram gave no list of updates');
  const groups = new Map<number, Group>();
  for (const value of updates) {
    const update = recordOf(value);
    if (update === null) throw new Error('An update is not an object');

    if (update.my_chat_member !== undefined) {
      const member = recordOf(update.my_chat_member);
      const chat = groupChat(member?.chat);
      if (chat !== null) {
        const status = recordOf(member?.new_chat_member)?.status;
        if (typeof status !== 'string') throw new Error('A member update has no status');
        if (status === 'left' || status === 'kicked') {
          groups.delete(chat.id);
        } else {
          groups.set(chat.id, { ...chat, movedFrom: groups.get(chat.id)?.movedFrom ?? null });
        }
      }
    }

    if (update.message !== undefined) {
      const message = recordOf(update.message);
      const chat = groupChat(message?.chat);
      if (chat !== null) {
        const movedTo = intOf(message?.migrate_to_chat_id);
        const movedFrom = intOf(message?.migrate_from_chat_id);
        if (movedTo !== null) {
          groups.delete(chat.id);
          groups.set(movedTo, { id: movedTo, title: chat.title, movedFrom: chat.id });
        } else if (movedFrom !== null) {
          groups.delete(movedFrom);
          groups.set(chat.id, { ...chat, movedFrom });
        } else {
          groups.set(chat.id, { ...chat, movedFrom: groups.get(chat.id)?.movedFrom ?? null });
        }
      }
    }
  }
  return [...groups.values()];
};

// The HTTP status and the body of the getUpdates answer. The errors carry only the status and what to do.
export const groupsOfAnswer = (status: number, text: string): Group[] => {
  if (status === 409) {
    throw new Error('Telegram refused getUpdates (409): the bot has a webhook. Delete the webhook, then run this again');
  }
  if (status === 401) throw new Error('Telegram refused the token (401): set TELEGRAM_BOT_TOKEN again');
  let body: unknown;
  try {
    body = JSON.parse(text);
  } catch {
    throw new Error(`Telegram gave no JSON (${String(status)})`);
  }
  const answer = recordOf(body);
  if (status !== 200 || answer?.ok !== true) throw new Error(`Telegram refused getUpdates (${String(status)})`);
  return groupsFrom(answer.result);
};

export const report = (groups: Group[]): string => {
  if (groups.length === 0) {
    return [
      'No group found.',
      'Add the bot to the group, or remove it from the group and add it again, then run this again.',
      'Telegram keeps updates for 24 hours only.',
    ].join('\n');
  }
  const lines = groups.map(({ id, title, movedFrom }) =>
    movedFrom === null
      ? `  ${JSON.stringify(title)}: ${String(id)}`
      : `  ${JSON.stringify(title)}: ${String(id)} (moved from ${String(movedFrom)}, use this new id)`,
  );
  return [
    'Groups the bot is in:',
    ...lines,
    '',
    'Set the id of the staff group as a secret:',
    `  firebase functions:secrets:set TELEGRAM_GROUP_ID --project ${projectId}`,
  ].join('\n');
};

function fail(message: string): never {
  console.error(message);
  process.exit(1);
}

// A fixed command, no input in it: the shell is needed on Windows, where the CLI is a .cmd file.
const readToken = (): string => {
  const { status, stdout, error } = spawnSync(
    `firebase functions:secrets:access TELEGRAM_BOT_TOKEN --project ${projectId}`,
    { shell: true, encoding: 'utf8', stdio: ['ignore', 'pipe', 'inherit'] },
  );
  if (error !== undefined || status !== 0) {
    return fail(`Could not read TELEGRAM_BOT_TOKEN of ${projectId}: run firebase login, and set the secret first`);
  }
  const token = stdout.trim();
  if (!/^\d+:[\w-]+$/.test(token)) return fail(`TELEGRAM_BOT_TOKEN of ${projectId} is not a bot token: set it again`);
  return token;
};

// Only when run as a script: the test imports this file.
if (import.meta.main) {
  const token = readToken();
  let status: number;
  let text: string;
  try {
    const response = await fetch(`https://api.telegram.org/bot${token}/getUpdates`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ allowed_updates: ['message', 'my_chat_member'] }),
      signal: AbortSignal.timeout(timeoutMs),
    });
    status = response.status;
    text = await response.text();
  } catch {
    // The error of a failed fetch can hold the address, so it is dropped.
    fail('Telegram did not answer: check the network, then run this again');
  }
  try {
    console.log(report(groupsOfAnswer(status, text)));
  } catch (error) {
    fail(error instanceof Error ? error.message : String(error));
  }
  process.exit(0);
}
