import { afterEach, describe, expect, test, vi } from 'vitest';

import { telegram, type Picture } from '../../../src/staff/telegram.js';

// A fake fetch only: these tests never reach Telegram.
const TOKEN = '123456:AAH-secret_token';
const CHAT = '-1001234';
const TEXT = 'طلب 1024 · أحمد';
const ADDRESS = `https://api.telegram.org/bot${TOKEN}`;

const PICTURE: Picture = {
  bytes: new Uint8Array([1, 2, 3, 4]),
  fileName: 'receipt.jpg',
  contentType: 'image/jpeg',
  caption: 'إيصال طلب 1024',
  silent: false,
};

function answer(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), { status });
}

function okAnswer(messageId: number): Response {
  return answer(200, { ok: true, result: { message_id: messageId } });
}

// Telegram's words can say anything; here they carry the token and the text to prove they are dropped.
function refusal(status: number, description = `Bad Request ${TEXT} bot${TOKEN}`, parameters?: unknown): Response {
  return answer(status, { ok: false, error_code: status, description, parameters });
}

function setup(...responses: Response[]) {
  const fetch = vi.fn<typeof globalThis.fetch>();
  for (const response of responses) fetch.mockResolvedValueOnce(response);
  const onMigrated = vi.fn<(chatId: string) => void>();
  const client = telegram({ token: TOKEN, chatId: CHAT, fetch, onMigrated });
  return { client, fetch, onMigrated };
}

function sentTo(fetch: ReturnType<typeof setup>['fetch'], index: number): { url: string; init: RequestInit } {
  const [url, init] = fetch.mock.calls[index];
  if (typeof url !== 'string' || init === undefined) throw new Error('unexpected fetch call');
  return { url, init };
}

function jsonBody(fetch: ReturnType<typeof setup>['fetch'], index: number): unknown {
  return JSON.parse(sentTo(fetch, index).init.body as string);
}

function formBody(fetch: ReturnType<typeof setup>['fetch'], index: number): FormData {
  return sentTo(fetch, index).init.body as FormData;
}

afterEach(() => {
  vi.restoreAllMocks();
});

describe('sendText', () => {
  test('should post sendMessage to the bot address with HTML, no link preview and sound when not silent', async () => {
    const { client, fetch } = setup(okAnswer(10));

    await client.sendText({ text: TEXT, silent: false });

    const { url, init } = sentTo(fetch, 0);
    expect([url, init.method, init.headers]).toEqual([
      `${ADDRESS}/sendMessage`,
      'POST',
      { 'content-type': 'application/json' },
    ]);
    expect(jsonBody(fetch, 0)).toEqual({
      chat_id: CHAT,
      text: TEXT,
      parse_mode: 'HTML',
      link_preview_options: { is_disabled: true },
      disable_notification: false,
    });
  });

  test('should send without sound when silent', async () => {
    const { client, fetch } = setup(okAnswer(10));

    await client.sendText({ text: TEXT, silent: true });

    expect(jsonBody(fetch, 0)).toMatchObject({ disable_notification: true });
  });

  test('should reply also when the first message is gone when replyTo is given', async () => {
    const { client, fetch } = setup(okAnswer(10));

    await client.sendText({ text: TEXT, silent: false, replyTo: 7 });

    expect(jsonBody(fetch, 0)).toMatchObject({
      reply_parameters: { message_id: 7, allow_sending_without_reply: true },
    });
  });

  test('should return the new message id when Telegram says ok', async () => {
    const { client } = setup(okAnswer(10));

    expect(await client.sendText({ text: TEXT, silent: false })).toEqual({ kind: 'sent', messageId: 10 });
  });

  test('should give every call a 20 second timeout', async () => {
    const timeout = vi.spyOn(AbortSignal, 'timeout');
    const { client, fetch } = setup(okAnswer(10));

    await client.sendText({ text: TEXT, silent: false });

    expect(timeout).toHaveBeenCalledWith(20_000);
    expect(sentTo(fetch, 0).init.signal).toBe(timeout.mock.results[0].value);
  });
});

describe('editText', () => {
  test('should post editMessageText with the message id, HTML and no link preview', async () => {
    const { client, fetch } = setup(okAnswer(10));

    await client.editText({ messageId: 10, text: TEXT });

    expect(sentTo(fetch, 0).url).toBe(`${ADDRESS}/editMessageText`);
    expect(jsonBody(fetch, 0)).toEqual({
      chat_id: CHAT,
      message_id: 10,
      text: TEXT,
      parse_mode: 'HTML',
      link_preview_options: { is_disabled: true },
    });
  });

  test('should return sent when Telegram edited the message', async () => {
    const { client } = setup(okAnswer(10));

    expect(await client.editText({ messageId: 10, text: TEXT })).toEqual({ kind: 'sent', messageId: 10 });
  });

  test('should return unchanged when Telegram says the message is not modified', async () => {
    const { client } = setup(
      refusal(400, 'Bad Request: message is not modified: specified new message content and reply markup are exactly the same'),
    );

    expect(await client.editText({ messageId: 10, text: TEXT })).toEqual({ kind: 'unchanged' });
  });

  test('should return gone when Telegram refuses the edit with any other 400', async () => {
    const { client } = setup(refusal(400, 'Bad Request: message to edit not found'));

    expect(await client.editText({ messageId: 10, text: TEXT })).toEqual({ kind: 'gone' });
  });

  test('should return error when the edit is refused with 403', async () => {
    const { client } = setup(refusal(403, 'Forbidden: bot was kicked from the supergroup chat'));

    expect(await client.editText({ messageId: 10, text: TEXT })).toEqual({ kind: 'error', status: 403, code: 403 });
  });

  test('should return retry when the edit gets a 429', async () => {
    const { client } = setup(refusal(429, 'Too Many Requests', { retry_after: 5 }));

    expect(await client.editText({ messageId: 10, text: TEXT })).toEqual({
      kind: 'retry',
      reason: 'rateLimited',
      status: 429,
      retryAfter: 5,
    });
  });
});

describe('sendPicture', () => {
  test('should upload the picture to sendPhoto as multipart with its caption in HTML', async () => {
    const { client, fetch } = setup(okAnswer(11));

    await client.sendPicture({ ...PICTURE, replyTo: 10 });

    const { url, init } = sentTo(fetch, 0);
    const form = formBody(fetch, 0);
    const photo = form.get('photo');
    expect([url, init.method, init.headers]).toEqual([`${ADDRESS}/sendPhoto`, 'POST', undefined]);
    expect({
      chat_id: form.get('chat_id'),
      caption: form.get('caption'),
      parse_mode: form.get('parse_mode'),
      disable_notification: form.get('disable_notification'),
      reply_parameters: form.get('reply_parameters'),
    }).toEqual({
      chat_id: CHAT,
      caption: PICTURE.caption,
      parse_mode: 'HTML',
      disable_notification: 'false',
      reply_parameters: JSON.stringify({ message_id: 10, allow_sending_without_reply: true }),
    });
    expect(photo).toBeInstanceOf(File);
    const file = photo as File;
    expect([file.name, file.type, [...new Uint8Array(await file.arrayBuffer())]]).toEqual([
      'receipt.jpg',
      'image/jpeg',
      [1, 2, 3, 4],
    ]);
  });

  test('should send without sound and with no reply parameters when silent and replyTo is missing', async () => {
    const { client, fetch } = setup(okAnswer(11));

    await client.sendPicture({ ...PICTURE, silent: true });

    const form = formBody(fetch, 0);
    expect([form.get('disable_notification'), form.has('reply_parameters')]).toEqual(['true', false]);
  });

  test('should return the new message id when the photo is sent', async () => {
    const { client } = setup(okAnswer(11));

    expect(await client.sendPicture(PICTURE)).toEqual({ kind: 'sent', messageId: 11 });
  });

  test('should send the same bytes with sendDocument when sendPhoto is refused with 400', async () => {
    const { client, fetch } = setup(refusal(400, 'Bad Request: PHOTO_INVALID_DIMENSIONS'), okAnswer(12));

    const result = await client.sendPicture({ ...PICTURE, replyTo: 10 });

    const form = formBody(fetch, 1);
    const document = form.get('document') as File;
    expect(result).toEqual({ kind: 'sent', messageId: 12 });
    expect([sentTo(fetch, 1).url, form.get('caption'), form.get('reply_parameters'), form.has('photo')]).toEqual([
      `${ADDRESS}/sendDocument`,
      PICTURE.caption,
      JSON.stringify({ message_id: 10, allow_sending_without_reply: true }),
      false,
    ]);
    expect([document.name, document.type, [...new Uint8Array(await document.arrayBuffer())]]).toEqual([
      'receipt.jpg',
      'image/jpeg',
      [1, 2, 3, 4],
    ]);
  });

  test('should return the refusal of sendDocument when the document is refused too', async () => {
    const { client, fetch } = setup(refusal(400), refusal(400));

    expect(await client.sendPicture(PICTURE)).toEqual({ kind: 'error', status: 400, code: 400 });
    expect(fetch).toHaveBeenCalledTimes(2);
  });

  test('should not try sendDocument when sendPhoto gets a 5xx', async () => {
    const { client, fetch } = setup(answer(502, { ok: false, error_code: 502 }));

    expect(await client.sendPicture(PICTURE)).toEqual({ kind: 'retry', reason: 'serverError', status: 502 });
    expect(fetch).toHaveBeenCalledTimes(1);
  });

  test('should not try sendDocument when sendPhoto is refused with 403', async () => {
    const { client, fetch } = setup(refusal(403));

    expect(await client.sendPicture(PICTURE)).toEqual({ kind: 'error', status: 403, code: 403 });
    expect(fetch).toHaveBeenCalledTimes(1);
  });
});

describe('answers', () => {
  test('should return retry rateLimited with retryAfter when Telegram answers 429', async () => {
    const { client } = setup(refusal(429, 'Too Many Requests: retry after 7', { retry_after: 7 }));

    expect(await client.sendText({ text: TEXT, silent: false })).toEqual({
      kind: 'retry',
      reason: 'rateLimited',
      status: 429,
      retryAfter: 7,
    });
  });

  test('should return retry rateLimited without retryAfter when a 429 is not JSON', async () => {
    const { client } = setup(new Response('Too Many Requests', { status: 429 }));

    expect(await client.sendText({ text: TEXT, silent: false })).toEqual({
      kind: 'retry',
      reason: 'rateLimited',
      status: 429,
    });
  });

  test.each([500, 502, 503])('should return retry serverError when Telegram answers %i', async (status) => {
    const { client } = setup(answer(status, { ok: false, error_code: status, description: 'Internal Server Error' }));

    expect(await client.sendText({ text: TEXT, silent: false })).toEqual({ kind: 'retry', reason: 'serverError', status });
  });

  test('should return retry serverError when a 5xx answer is an HTML page', async () => {
    const { client } = setup(new Response('<html>Bad Gateway</html>', { status: 502 }));

    expect(await client.sendText({ text: TEXT, silent: false })).toEqual({
      kind: 'retry',
      reason: 'serverError',
      status: 502,
    });
  });

  test('should return retry network when fetch fails', async () => {
    const { client, fetch } = setup();
    fetch.mockRejectedValueOnce(new TypeError(`fetch failed ${ADDRESS}/sendMessage`));

    expect(await client.sendText({ text: TEXT, silent: false })).toEqual({ kind: 'retry', reason: 'network' });
  });

  test('should return retry network when there is no answer in time', async () => {
    const { client, fetch } = setup();
    fetch.mockRejectedValueOnce(new DOMException('The operation was aborted due to timeout', 'TimeoutError'));

    expect(await client.sendText({ text: TEXT, silent: false })).toEqual({ kind: 'retry', reason: 'network' });
  });

  test('should return retry badAnswer when the answer is not JSON', async () => {
    const { client } = setup(new Response('<html>ok</html>', { status: 200 }));

    expect(await client.sendText({ text: TEXT, silent: false })).toEqual({
      kind: 'retry',
      reason: 'badAnswer',
      status: 200,
    });
  });

  test('should return retry badAnswer when the JSON has no ok', async () => {
    const { client } = setup(answer(200, { result: { message_id: 10 } }));

    expect(await client.sendText({ text: TEXT, silent: false })).toEqual({
      kind: 'retry',
      reason: 'badAnswer',
      status: 200,
    });
  });

  test('should return retry badAnswer when ok has no message id', async () => {
    const { client } = setup(answer(200, { ok: true, result: true }));

    expect(await client.sendText({ text: TEXT, silent: false })).toEqual({
      kind: 'retry',
      reason: 'badAnswer',
      status: 200,
    });
  });

  test.each([400, 401, 403, 404])('should return error with the status and code when Telegram answers %i', async (status) => {
    const { client } = setup(refusal(status));

    expect(await client.sendText({ text: TEXT, silent: false })).toEqual({ kind: 'error', status, code: status });
  });

  test('should return error without a code when the refusal has no error_code', async () => {
    const { client } = setup(answer(401, { ok: false }));

    expect(await client.sendText({ text: TEXT, silent: false })).toEqual({ kind: 'error', status: 401 });
  });
});

describe('migrate_to_chat_id', () => {
  const moved = (): Response =>
    refusal(400, 'Bad Request: group chat was upgraded to a supergroup chat', { migrate_to_chat_id: -1009876 });

  test('should send again at once to the new id and tell the caller when the group moved', async () => {
    const { client, fetch, onMigrated } = setup(moved(), okAnswer(10));

    const result = await client.sendText({ text: TEXT, silent: false });

    expect(result).toEqual({ kind: 'sent', messageId: 10 });
    expect([jsonBody(fetch, 0), jsonBody(fetch, 1)]).toMatchObject([{ chat_id: CHAT }, { chat_id: '-1009876' }]);
    expect(onMigrated.mock.calls).toEqual([['-1009876']]);
  });

  test('should use the new id for later calls when the group moved', async () => {
    const { client, fetch, onMigrated } = setup(moved(), okAnswer(10), okAnswer(11));

    await client.sendText({ text: TEXT, silent: false });
    await client.editText({ messageId: 10, text: TEXT });

    expect(jsonBody(fetch, 2)).toMatchObject({ chat_id: '-1009876' });
    expect(onMigrated).toHaveBeenCalledTimes(1);
  });

  test('should send the photo again to the new id when the group moved on sendPhoto', async () => {
    const { client, fetch } = setup(moved(), okAnswer(11));

    expect(await client.sendPicture(PICTURE)).toEqual({ kind: 'sent', messageId: 11 });
    expect([sentTo(fetch, 1).url, formBody(fetch, 1).get('chat_id')]).toEqual([`${ADDRESS}/sendPhoto`, '-1009876']);
  });

  test('should return the answer of the repeated call when it fails', async () => {
    const { client } = setup(moved(), answer(503, { ok: false }));

    expect(await client.sendText({ text: TEXT, silent: false })).toEqual({
      kind: 'retry',
      reason: 'serverError',
      status: 503,
    });
  });

  test('should return error and not move again when the repeated call says the group moved too', async () => {
    const { client, fetch, onMigrated } = setup(moved(), moved());

    expect(await client.sendText({ text: TEXT, silent: false })).toEqual({ kind: 'error', status: 400, code: 400 });
    expect([fetch.mock.calls.length, onMigrated.mock.calls.length]).toEqual([2, 1]);
  });
});

describe('secrets in results', () => {
  const failures: [string, () => Response | Error][] = [
    ['429', () => refusal(429, `Too Many Requests ${TEXT} bot${TOKEN}`, { retry_after: 3 })],
    ['500', () => refusal(500)],
    ['400', () => refusal(400)],
    ['401', () => refusal(401)],
    ['403', () => refusal(403)],
    ['404', () => refusal(404, `Not Found ${ADDRESS}/sendMessage`)],
    ['not JSON', () => new Response(`<html>${ADDRESS} ${TEXT}</html>`, { status: 200 })],
    ['network error', () => new TypeError(`fetch failed ${ADDRESS}/sendMessage ${TEXT}`)],
  ];

  function failingFetch(failure: Response | Error) {
    const { client, fetch } = setup();
    if (failure instanceof Error) {
      fetch.mockRejectedValue(failure);
    } else {
      fetch.mockImplementation(() => Promise.resolve(failure.clone()));
    }
    return client;
  }

  test.each(failures)('should hold no token, address or text when a send ends in %s', async (_, make) => {
    const client = failingFetch(make());

    const text = JSON.stringify(await client.sendText({ text: TEXT, silent: false }));

    expect([text.includes(TOKEN), text.includes(ADDRESS), text.includes(TEXT)]).toEqual([false, false, false]);
  });

  test.each(failures)('should hold no token, address or text when an edit ends in %s', async (_, make) => {
    const client = failingFetch(make());

    const text = JSON.stringify(await client.editText({ messageId: 10, text: TEXT }));

    expect([text.includes(TOKEN), text.includes(ADDRESS), text.includes(TEXT)]).toEqual([false, false, false]);
  });

  test.each(failures)('should hold no token, address or caption when a picture ends in %s', async (_, make) => {
    const client = failingFetch(make());

    const text = JSON.stringify(await client.sendPicture({ ...PICTURE, caption: TEXT }));

    expect([text.includes(TOKEN), text.includes(ADDRESS), text.includes(TEXT)]).toEqual([false, false, false]);
  });

  test.each(failures)('should not log anything when a call ends in %s', async (_, make) => {
    const logs = (['log', 'info', 'warn', 'error', 'debug'] as const).map((level) =>
      vi.spyOn(console, level).mockImplementation(() => undefined),
    );
    const client = failingFetch(make());

    await client.sendText({ text: TEXT, silent: false });
    await client.editText({ messageId: 10, text: TEXT });
    await client.sendPicture(PICTURE);

    expect(logs.map((log) => log.mock.calls.length)).toEqual([0, 0, 0, 0, 0]);
  });
});
