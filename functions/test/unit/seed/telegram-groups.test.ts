import { describe, expect, test } from 'vitest';

import { groupsFrom, groupsOfAnswer, report, type Group } from '../../../seed/telegram-groups.js';

const testGroup = { id: -4123456789, type: 'group', title: 'هيكا تجربة' };
const superGroup = { id: -1002233445566, type: 'supergroup', title: 'هيكا المطبخ' };
const privateChat = { id: 5566778899, type: 'private', first_name: 'Ahmed' };

const added = (updateId: number, chat: object, status = 'member') => ({
  update_id: updateId,
  my_chat_member: { chat, date: 1766300000, new_chat_member: { status, user: { id: 1, is_bot: true } } },
});

const message = (updateId: number, chat: object, extra: object = {}) => ({
  update_id: updateId,
  message: { message_id: updateId, date: 1766300000, chat, text: 'hi', ...extra },
});

describe('groupsFrom', () => {
  test('should return the group when the bot was added to it', () => {
    expect(groupsFrom([added(1, testGroup)])).toEqual([{ id: -4123456789, title: 'هيكا تجربة', movedFrom: null }]);
  });

  test.each([testGroup, superGroup])('should return the $type when a message was sent in it', (chat) => {
    expect(groupsFrom([message(1, chat)])).toEqual([{ id: chat.id, title: chat.title, movedFrom: null }]);
  });

  test('should return a group once when it is in two updates', () => {
    expect(groupsFrom([added(1, testGroup), message(2, testGroup), message(3, testGroup)])).toEqual([
      { id: -4123456789, title: 'هيكا تجربة', movedFrom: null },
    ]);
  });

  test('should return each group when the bot is in two', () => {
    expect(groupsFrom([added(1, testGroup), added(2, superGroup)])).toEqual([
      { id: -4123456789, title: 'هيكا تجربة', movedFrom: null },
      { id: -1002233445566, title: 'هيكا المطبخ', movedFrom: null },
    ]);
  });

  test('should return nothing when there are no updates', () => {
    expect(groupsFrom([])).toEqual([]);
  });

  test('should ignore a private chat when someone writes to the bot', () => {
    expect(groupsFrom([message(1, privateChat), added(2, privateChat)])).toEqual([]);
  });

  test('should ignore an update of another kind', () => {
    expect(groupsFrom([{ update_id: 1, edited_message: { chat: testGroup } }])).toEqual([]);
  });

  test.each(['left', 'kicked'])('should drop the group when the bot was %s after it was added', (status) => {
    expect(groupsFrom([added(1, testGroup), added(2, testGroup, status)])).toEqual([]);
  });

  test('should return the new id when the old group says it moved', () => {
    const updates = [added(1, testGroup), message(2, testGroup, { migrate_to_chat_id: superGroup.id })];

    expect(groupsFrom(updates)).toEqual([{ id: -1002233445566, title: 'هيكا تجربة', movedFrom: -4123456789 }]);
  });

  test('should return the new id once when both groups say it moved', () => {
    const updates = [
      added(1, testGroup),
      message(2, testGroup, { migrate_to_chat_id: superGroup.id }),
      message(3, superGroup, { migrate_from_chat_id: testGroup.id }),
      message(4, superGroup),
    ];

    expect(groupsFrom(updates)).toEqual([{ id: -1002233445566, title: 'هيكا المطبخ', movedFrom: -4123456789 }]);
  });

  test.each([
    { name: 'the updates are not a list', updates: { update_id: 1 } },
    { name: 'an update is not an object', updates: [null] },
    { name: 'a message has no chat', updates: [{ update_id: 1, message: { message_id: 1 } }] },
    { name: 'a group has no id', updates: [message(1, { type: 'group', title: 'هيكا' })] },
    { name: 'a group has no title', updates: [message(1, { id: -1, type: 'group' })] },
    {
      name: 'a member update has no status',
      updates: [{ update_id: 1, my_chat_member: { chat: testGroup, new_chat_member: {} } }],
    },
  ])('should fail when $name', ({ updates }) => {
    expect(() => groupsFrom(updates)).toThrow();
  });
});

describe('groupsOfAnswer', () => {
  test('should return the groups when Telegram answers ok', () => {
    const text = JSON.stringify({ ok: true, result: [added(1, testGroup)] });

    expect(groupsOfAnswer(200, text)).toEqual([{ id: -4123456789, title: 'هيكا تجربة', movedFrom: null }]);
  });

  test('should say to delete the webhook when Telegram answers 409', () => {
    const text = JSON.stringify({ ok: false, error_code: 409, description: 'Conflict' });

    expect(() => groupsOfAnswer(409, text)).toThrow('the bot has a webhook');
  });

  test('should say to set the token again when Telegram answers 401', () => {
    expect(() => groupsOfAnswer(401, '{"ok":false,"error_code":401}')).toThrow('set TELEGRAM_BOT_TOKEN again');
  });

  test('should fail with the status when Telegram refuses', () => {
    expect(() => groupsOfAnswer(400, '{"ok":false,"error_code":400}')).toThrow('Telegram refused getUpdates (400)');
  });

  test('should fail when the answer is not JSON', () => {
    expect(() => groupsOfAnswer(502, '<html>Bad Gateway</html>')).toThrow('Telegram gave no JSON (502)');
  });
});

describe('report', () => {
  test('should say what to do when no group is found', () => {
    expect(report([])).toBe(
      'No group found.\n' +
        'Add the bot to the group, or remove it from the group and add it again, then run this again.\n' +
        'Telegram keeps updates for 24 hours only.',
    );
  });

  test('should print the title and the id of each group', () => {
    const groups: Group[] = [
      { id: -4123456789, title: 'هيكا تجربة', movedFrom: null },
      { id: -1002233445566, title: 'هيكا المطبخ', movedFrom: -4000000001 },
    ];

    expect(report(groups)).toBe(
      'Groups the bot is in:\n' +
        '  "هيكا تجربة": -4123456789\n' +
        '  "هيكا المطبخ": -1002233445566 (moved from -4000000001, use this new id)\n' +
        '\n' +
        'Set the id of the staff group as a secret:\n' +
        '  firebase functions:secrets:set TELEGRAM_GROUP_ID --project hika-dev-3fb2e',
    );
  });
});
