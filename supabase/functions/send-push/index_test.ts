import { assertEquals } from '@std/assert';

import {
  buildFcmPayload,
  renderCopy,
  resolveLocale,
  type NotificationRow,
} from './index.ts';

function row(overrides: Partial<NotificationRow> = {}): NotificationRow {
  return {
    id: 'notif-1',
    user_id: 'user-1',
    gamiya_id: 'gamiya-1',
    type: 'payment_claimed',
    status: 'pending',
    attempts: 0,
    data: { round_id: 'round-1', contribution_id: 'contrib-1' },
    ...overrides,
  };
}

Deno.test('resolveLocale defaults unknown locales to Arabic', () => {
  assertEquals(resolveLocale('en'), 'en');
  assertEquals(resolveLocale('ar'), 'ar');
  assertEquals(resolveLocale(null), 'ar');
  assertEquals(resolveLocale('fr'), 'ar');
});

Deno.test('buildFcmPayload renders Arabic copy with gamiya name and data', () => {
  const payload = buildFcmPayload(row(), 'ar', 'جمعية الادخار', 'token-1');
  assertEquals(payload.title, 'تم الإعلان عن دفع');
  assertEquals(payload.body, 'أعلن عضو عن دفع مساهمته في «جمعية الادخار».');
  assertEquals(payload.data, {
    notification_id: 'notif-1',
    type: 'payment_claimed',
    gamiya_id: 'gamiya-1',
    round_id: 'round-1',
    contribution_id: 'contrib-1',
  });
});

Deno.test('buildFcmPayload renders English copy', () => {
  const payload = buildFcmPayload(row(), 'en', 'Savings Circle', 'token-1');
  assertEquals(payload.title, 'Payment claimed');
  assertEquals(payload.body, 'A member marked their contribution as paid in “Savings Circle”.');
});

Deno.test('due reminder stages render localized due wording', () => {
  const d2 = renderCopy(
    row({ type: 'due_reminder', data: { stage: 'd2' } }),
    'en',
    'Savings Circle',
  );
  assertEquals(d2.body, 'Your contribution in “Savings Circle” is due in 2 days.');
  const d0 = renderCopy(
    row({ type: 'due_reminder', data: { stage: 'd0' } }),
    'ar',
    'جمعية الادخار',
  );
  assertEquals(d0.body, 'مساهمتك في «جمعية الادخار» تستحق اليوم.');
});

Deno.test('unknown notification types fall back to generic copy', () => {
  const copy = renderCopy(row({ type: 'something_else' }), 'en', 'X');
  assertEquals(copy.title, 'Gamiya');
});

Deno.test('missing gamiya name renders empty quotes instead of placeholder', () => {
  const payload = buildFcmPayload(row(), 'en', null, 'token-1');
  assertEquals(payload.body.includes('{gamiya}'), false);
});
