// The calls to the Telegram Bot API for the staff group (plan checkout_payment/04 task 05, Y14
// Y17 Y18). Every answer becomes a typed result: the client never throws for a refusal or a
// network error and never logs. The token is part of every address, so no result holds the
// address, the token, the text or Telegram's own words (Y17).

import { asRecord } from '../core/payload.js';

const API = 'https://api.telegram.org';
const TIMEOUT_MS = 20_000;
const NOT_MODIFIED = 'message is not modified';

export interface TelegramOptions {
  token: string;
  chatId: string;
  fetch: typeof fetch;
  // Called once when Telegram says the group moved to [chatId] (Y14). The client goes on with the
  // new id; the caller logs that the group id secret has to be changed.
  onMigrated: (chatId: string) => void;
}

export type RetryReason = 'rateLimited' | 'serverError' | 'network' | 'badAnswer';

// `retry`: Telegram is busy, down or gave no usable answer; the caller fails so the trigger tries
// again. `error`: Telegram refused (a 400, 401, 403, 404); logged by the caller and tried again later.
export type SendResult =
  | { kind: 'sent'; messageId: number }
  | { kind: 'retry'; reason: RetryReason; status?: number; retryAfter?: number }
  | { kind: 'error'; status: number; code?: number };

// `unchanged`: the message already shows this text. `gone`: the message cannot be edited (deleted,
// too old), so the caller sends a new one (Y13).
export type EditResult = SendResult | { kind: 'unchanged' } | { kind: 'gone' };

export interface TextMessage {
  text: string;
  silent: boolean;
  replyTo?: number;
}

export interface TextEdit {
  messageId: number;
  text: string;
}

export interface Picture {
  bytes: Uint8Array;
  fileName: string;
  contentType: string;
  caption: string;
  silent: boolean;
  replyTo?: number;
}

export interface Telegram {
  sendText(message: TextMessage): Promise<SendResult>;
  editText(edit: TextEdit): Promise<EditResult>;
  sendPicture(picture: Picture): Promise<SendResult>;
}

// What one call ended in, before the method decides what a refusal means.
type Outcome =
  | { kind: 'sent'; messageId: number }
  | { kind: 'retry'; reason: RetryReason; status?: number; retryAfter?: number }
  | { kind: 'refused'; status: number; code?: number; notModified: boolean };

type BuildBody = (chatId: string) => { body: string | FormData; json: boolean };

export function telegram(options: TelegramOptions): Telegram {
  let chatId = options.chatId;

  async function call(method: string, build: BuildBody, migrated = false): Promise<Outcome> {
    const { body, json } = build(chatId);
    let status: number;
    let text: string;
    try {
      const response = await options.fetch(`${API}/bot${options.token}/${method}`, {
        method: 'POST',
        headers: json ? { 'content-type': 'application/json' } : undefined,
        body,
        signal: AbortSignal.timeout(TIMEOUT_MS),
      });
      status = response.status;
      text = await response.text();
    } catch {
      // The error of a failed fetch can hold the address, so it is dropped (Y17).
      return { kind: 'retry', reason: 'network' };
    }

    const answer = parseAnswer(text);
    if (status === 429) {
      const retryAfter = answer === null ? undefined : intOf(answer.parameters, 'retry_after');
      return retryAfter === undefined
        ? { kind: 'retry', reason: 'rateLimited', status }
        : { kind: 'retry', reason: 'rateLimited', status, retryAfter };
    }
    if (status >= 500) return { kind: 'retry', reason: 'serverError', status };
    if (answer === null) return { kind: 'retry', reason: 'badAnswer', status };

    if (answer.ok === true) {
      const messageId = intOf(answer.result, 'message_id');
      return messageId === undefined
        ? { kind: 'retry', reason: 'badAnswer', status }
        : { kind: 'sent', messageId };
    }

    const movedTo = intOf(answer.parameters, 'migrate_to_chat_id');
    if (movedTo !== undefined && !migrated) {
      chatId = String(movedTo);
      options.onMigrated(chatId);
      return call(method, build, true);
    }

    const code = intOf(answer, 'error_code');
    const notModified = typeof answer.description === 'string' && answer.description.includes(NOT_MODIFIED);
    return code === undefined
      ? { kind: 'refused', status, notModified }
      : { kind: 'refused', status, code, notModified };
  }

  function sendPictureAs(method: 'sendPhoto' | 'sendDocument', picture: Picture): Promise<Outcome> {
    const field = method === 'sendPhoto' ? 'photo' : 'document';
    return call(method, (to) => {
      const form = new FormData();
      form.append('chat_id', to);
      form.append(field, new Blob([picture.bytes], { type: picture.contentType }), picture.fileName);
      form.append('caption', picture.caption);
      form.append('parse_mode', 'HTML');
      form.append('disable_notification', String(picture.silent));
      if (picture.replyTo !== undefined) {
        form.append('reply_parameters', JSON.stringify(replyParameters(picture.replyTo)));
      }
      return { body: form, json: false };
    });
  }

  return {
    async sendText({ text, silent, replyTo }) {
      const outcome = await call('sendMessage', (to) => ({
        body: JSON.stringify({
          chat_id: to,
          text,
          parse_mode: 'HTML',
          link_preview_options: { is_disabled: true },
          disable_notification: silent,
          ...(replyTo === undefined ? {} : { reply_parameters: replyParameters(replyTo) }),
        }),
        json: true,
      }));
      return toSendResult(outcome);
    },

    async editText({ messageId, text }) {
      const outcome = await call('editMessageText', (to) => ({
        body: JSON.stringify({
          chat_id: to,
          message_id: messageId,
          text,
          parse_mode: 'HTML',
          link_preview_options: { is_disabled: true },
        }),
        json: true,
      }));
      if (outcome.kind === 'refused' && outcome.status === 400) {
        return outcome.notModified ? { kind: 'unchanged' } : { kind: 'gone' };
      }
      return toSendResult(outcome);
    },

    async sendPicture(picture) {
      const outcome = await sendPictureAs('sendPhoto', picture);
      // A picture Telegram will not take as a photo (a very long screenshot) goes as a file.
      if (outcome.kind === 'refused' && outcome.status === 400) {
        return toSendResult(await sendPictureAs('sendDocument', picture));
      }
      return toSendResult(outcome);
    },
  };
}

// Reply also when the first message is gone: the reply then comes as a message of its own.
function replyParameters(messageId: number): { message_id: number; allow_sending_without_reply: true } {
  return { message_id: messageId, allow_sending_without_reply: true };
}

function toSendResult(outcome: Outcome): SendResult {
  if (outcome.kind !== 'refused') return outcome;
  return outcome.code === undefined
    ? { kind: 'error', status: outcome.status }
    : { kind: 'error', status: outcome.status, code: outcome.code };
}

// A Bot API answer is a JSON object with a boolean `ok`; anything else is not an answer.
function parseAnswer(text: string): Record<string, unknown> | null {
  let value: unknown;
  try {
    value = JSON.parse(text);
  } catch {
    return null;
  }
  const answer = asRecord(value);
  return answer !== null && typeof answer.ok === 'boolean' ? answer : null;
}

function intOf(value: unknown, key: string): number | undefined {
  const field = asRecord(value)?.[key];
  return Number.isSafeInteger(field) ? (field as number) : undefined;
}
