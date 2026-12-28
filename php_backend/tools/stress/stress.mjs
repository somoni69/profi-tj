// Стресс-тест API: гонки денег и статусов через HTTP + нагрузка чтением.
//
// Работает ТОЛЬКО на раннере GitHub Actions (.github/workflows/stress.yml) и
// только по loopback-адресу: см. assertAllowed(). Зависимостей npm нет.
//
// Запуск: node stress.mjs <users.json> <report.json>
//   users.json  — токены от seed.php;
//   report.json — сюда пишется отчёт.
// Переменные: STRESS_BASE_URL (по умолчанию http://127.0.0.1:8000).
//
// Любое нарушение инварианта или ответ 5xx → код выхода 1. Сценарии после
// упавшего всё равно выполняются, в отчёт попадают все нарушения.

import { execFile } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { appendFile, readFile, writeFile } from 'node:fs/promises';
import http from 'node:http';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { promisify } from 'node:util';

const run = promisify(execFile);
const BACKEND_ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');

const REQUEST_TIMEOUT_MS = 60_000;
const LOAD_SECONDS = 20;
const LOAD_CONCURRENCY = 30;
const LOAD_MAX_ERROR_RATE = 0.01;

// ---------------------------------------------------------------------------
// Чистые функции (без сети)
// ---------------------------------------------------------------------------

/** Запрет на чужие адреса: только раннер GitHub и только loopback. */
export function assertAllowed(env, baseUrl) {
  if (env.GITHUB_ACTIONS !== 'true') {
    throw new Error('Стресс-тест запускается только в GitHub Actions (workflow Stress).');
  }
  const url = new URL(baseUrl);
  if (url.protocol !== 'http:' || !['127.0.0.1', 'localhost'].includes(url.hostname)) {
    throw new Error(`Стресс-тест разрешён только для локального адреса раннера, получен ${url.host}.`);
  }
  return url;
}

/** "5.00" → 500. Деньги считаем в целых дирамах, без float. */
export function toCents(value) {
  const match = /^(-?)(\d+)\.(\d{2})$/.exec(String(value));
  if (!match) throw new Error(`не денежная строка: ${JSON.stringify(value)}`);
  const cents = Number(match[2]) * 100 + Number(match[3]);
  return match[1] === '-' ? -cents : cents;
}

export function formatCents(cents) {
  const abs = Math.abs(cents);
  return `${cents < 0 ? '-' : ''}${Math.floor(abs / 100)}.${String(abs % 100).padStart(2, '0')}`;
}

/** Перцентиль методом ближайшего ранга; пустая выборка → null. */
export function percentile(values, p) {
  if (values.length === 0) return null;
  const sorted = [...values].sort((a, b) => a - b);
  return sorted[Math.max(0, Math.ceil((p / 100) * sorted.length) - 1)];
}

export function countBy(items, key) {
  const counts = {};
  for (const item of items) {
    const name = String(key(item));
    counts[name] = (counts[name] ?? 0) + 1;
  }
  return counts;
}

/** Совпадают ли счётчики статусов с ожидаемыми, например {201: 3, 402: 17}. */
export function sameCounts(actual, expected) {
  const keys = new Set([...Object.keys(actual), ...Object.keys(expected)]);
  return [...keys].every((key) => (actual[key] ?? 0) === (expected[key] ?? 0));
}

export function describeCounts(counts) {
  return Object.entries(counts).map(([key, count]) => `${key}×${count}`).join(', ') || 'нет ответов';
}

/** Строка ledger в виде «тип:сумма» — порядок строк для проверок не важен. */
export const ledgerKey = (row) => `${row.type}:${row.amount_tjs}`;

/** Сверка кошелька с его строками ledger: сумма по каждому balance_type и минусы. */
export function walletProblems(wallet) {
  const problems = [];
  const balances = { real: wallet.balance_tjs, bonus: wallet.bonus_balance_tjs };

  for (const [type, balance] of Object.entries(balances)) {
    const sum = wallet.rows
      .filter((row) => row.balance_type === type)
      .reduce((total, row) => total + toCents(row.amount_tjs), 0);

    if (sum !== toCents(balance)) problems.push(`${type}: баланс ${balance}, сумма ledger ${formatCents(sum)}`);
    if (toCents(balance) < 0) problems.push(`${type}: отрицательный баланс ${balance}`);
  }

  const negative = wallet.rows.filter((row) => toCents(row.balance_after_tjs) < 0).length;
  if (negative > 0) problems.push(`строк с отрицательным balance_after: ${negative}`);

  return problems;
}

/**
 * Итог гонки choose/cancel. Отменять можно и заказ в работе (OrderService::cancel),
 * поэтому «выбор успел, затем отмена» — законный исход: контакт оплачен, возврата
 * выбранному нет. Два успешных выбора незаконны всегда.
 *
 * @returns {{problems: string[], expected: Record<string, string[]>}} expected —
 *   какие строки ledger должен получить каждый мастер после гонки.
 */
export function judgeDecision({ order, chosen, withCancel, cancelStatuses = [], prices }) {
  const problems = [];
  const expected = {};
  const winner = chosen[0] ?? null;

  if (chosen.length > 1) problems.push(`успешных выборов ${chosen.length}, допустим один`);
  if (!withCancel && chosen.length === 0) problems.push('ни один выбор не прошёл');
  if (withCancel && !(cancelStatuses.length === 1 && cancelStatuses[0] === 200)) {
    problems.push(`отмена: ${cancelStatuses.join(', ')}, ожидался один ответ 200`);
  }

  const status = withCancel ? 'cancelled' : 'in_progress';
  if (order.status !== status) problems.push(`статус заказа ${order.status}, ожидался ${status}`);
  if ((order.chosen_specialist_id ?? null) !== winner) {
    problems.push('chosen_specialist_id не совпадает с успешным выбором');
  }

  for (const bid of order.bids) {
    const id = bid.specialist.id;
    const isWinner = id === winner;
    const bidStatus = isWinner ? 'accepted' : withCancel ? 'refunded' : 'rejected';

    if (bid.status !== bidStatus) problems.push(`статус отклика ${bid.status}, ожидался ${bidStatus}`);

    if (isWinner) expected[id] = [`bid_charge:-${prices.contact}`];
    else expected[id] = withCancel ? [`bid_refund:${prices.lead}`] : [];
  }

  return { problems, expected };
}

export function summarizeLoad(samples, seconds) {
  const describe = (items) => {
    const times = items.map((item) => item.ms);
    const errors = items.filter((item) => item.status !== 200).length;
    return {
      requests: items.length,
      rps: seconds > 0 ? Number((items.length / seconds).toFixed(1)) : 0,
      p50_ms: percentile(times, 50),
      p95_ms: percentile(times, 95),
      p99_ms: percentile(times, 99),
      errors,
      error_rate: items.length > 0 ? errors / items.length : 0,
    };
  };

  const endpoints = {};
  for (const label of new Set(samples.map((item) => item.label))) {
    endpoints[label] = describe(samples.filter((item) => item.label === label));
  }

  return { ...describe(samples), endpoints };
}

/** Экранирование текста для workflow-команд GitHub (::error::). */
export function escapeAnnotation(text) {
  return text.replaceAll('%', '%25').replaceAll('\r', '%0D').replaceAll('\n', '%0A');
}

const cell = (value) => String(value ?? '—').replaceAll('|', '\\|').replaceAll(/\s*\n\s*/g, ' ');

export function renderMarkdown(report) {
  const lines = [
    `## Стресс-тест API: ${report.ok ? 'пройден' : 'есть нарушения'}`,
    '',
    '| Сценарий | Итог | Запросов | Ответы | p95, мс | Нарушения |',
    '|---|---|---|---|---|---|',
  ];

  for (const item of report.scenarios) {
    lines.push(
      `| ${cell(item.title)} | ${item.failures.length === 0 ? 'OK' : 'ОШИБКА'} | ${item.requests} `
      + `| ${cell(describeCounts(item.statuses))} | ${cell(item.p95_ms)} | ${cell(item.failures.join('; ') || '—')} |`,
    );
  }

  if (report.load) {
    lines.push(
      '',
      `### Чтение: ${LOAD_CONCURRENCY} параллельных клиентов, ${LOAD_SECONDS} с`,
      '',
      '| Запрос | Запросов | RPS | p50, мс | p95, мс | p99, мс | Ошибки |',
      '|---|---|---|---|---|---|---|',
    );
    for (const [label, row] of [['Всего', report.load], ...Object.entries(report.load.endpoints)]) {
      lines.push(
        `| ${cell(label)} | ${row.requests} | ${row.rps} | ${cell(row.p50_ms)} | ${cell(row.p95_ms)} `
        + `| ${cell(row.p99_ms)} | ${(row.error_rate * 100).toFixed(2)} % |`,
      );
    }
  }

  if (report.info) {
    lines.push(
      '',
      `Взаимных блокировок в PostgreSQL (в том числе успешно повторённых): ${cell(report.info.deadlocks)}. `
      + `Упавших фоновых задач: ${cell(report.info.failed_jobs)}.`,
    );
  }

  return `${lines.join('\n')}\n`;
}

// ---------------------------------------------------------------------------
// HTTP
// ---------------------------------------------------------------------------

let base;
let current = null;

/** Один запрос = одно соединение: встроенный сервер PHP keep-alive не держит. */
function send(method, url, { token, body, key } = {}) {
  const payload = body === undefined ? null : Buffer.from(JSON.stringify(body));
  const headers = { Accept: 'application/json', 'Accept-Language': 'ru' };
  if (token) headers.Authorization = `Bearer ${token}`;
  if (key) headers['Idempotency-Key'] = key;
  if (payload) {
    headers['Content-Type'] = 'application/json';
    headers['Content-Length'] = payload.length;
  }

  const started = performance.now();

  return new Promise((resolve) => {
    const finish = (status, text, responseHeaders = {}, error = null) => {
      let parsed = null;
      try {
        parsed = text ? JSON.parse(text) : null;
      } catch {
        // Не JSON (например, вывод PHP): наружу уйдёт только статус.
      }
      resolve({
        status,
        body: parsed,
        headers: responseHeaders,
        error,
        ms: Math.round(performance.now() - started),
      });
    };

    const request = http.request(
      {
        host: base.hostname,
        port: base.port || 80,
        method,
        path: `/api/v1${url}`,
        headers,
        agent: false,
        timeout: REQUEST_TIMEOUT_MS,
      },
      (response) => {
        const chunks = [];
        response.on('data', (chunk) => chunks.push(chunk));
        response.on('end', () => finish(response.statusCode, Buffer.concat(chunks).toString('utf8'), response.headers));
        response.on('error', (error) => finish(0, '', {}, error.message));
      },
    );
    request.on('timeout', () => request.destroy(new Error(`нет ответа за ${REQUEST_TIMEOUT_MS / 1000} с`)));
    request.on('error', (error) => finish(0, '', {}, error.message));
    request.end(payload ?? undefined);
  });
}

/** Запрос с записью в отчёт текущего сценария. status 0 — обрыв или таймаут. */
async function api(method, url, options = {}) {
  const scenario = current;
  const label = `${method} ${url.split('?')[0].replaceAll(/[0-9a-f]{8}-[0-9a-f-]{27}/g, '{id}')}`;
  const response = await send(method, url, options);

  scenario.samples.push({ label, status: response.status, ms: response.ms });

  if (response.status === 0 || response.status >= 500) {
    const reason = response.error ?? response.body?.message ?? 'без текста';
    const requestId = response.body?.request_id ? `, request_id ${response.body.request_id}` : '';
    scenario.serverErrors.push(`${label} → ${response.status || 'обрыв'} (${reason}${requestId})`);
  }

  return response;
}

/** Подготовительный шаг: без него сценарий дальше не имеет смысла. */
function must(response, status, what) {
  if (response.status !== status) {
    throw new Error(`${what}: ответ ${response.status}, ожидался ${status} (${response.error ?? response.body?.message ?? ''})`);
  }
  return response.body;
}

async function mapLimit(items, limit, fn) {
  const results = new Array(items.length);
  let next = 0;
  await Promise.all(Array.from({ length: Math.min(limit, items.length) }, async () => {
    while (next < items.length) {
      const index = next++;
      results[index] = await fn(items[index], index);
    }
  }));
  return results;
}

// ---------------------------------------------------------------------------
// Шаги, общие для сценариев
// ---------------------------------------------------------------------------

let seed;
let masterCursor = 0;

/** Следующие n мастеров по кругу: расходы распределяются на всех. */
const takeMasters = (n) => Array.from({ length: n }, () => seed.masters[masterCursor++ % seed.masters.length]);
const client = (index) => seed.clients[index % seed.clients.length];

const orderBody = (title) => ({
  category_id: seed.category_id,
  city_id: seed.city_id,
  title,
  description: 'Синтетический заказ стресс-теста.',
  budget_tjs: '100.00',
  urgency: 'flexible',
});

async function createOrder(owner, title) {
  const body = must(await api('POST', '/orders', { token: owner.token, body: orderBody(title) }), 201, 'создание заказа');
  return body.data.id;
}

const bid = (master, orderId, key) => api('POST', `/orders/${orderId}/bids`, {
  token: master.token,
  key,
  body: { message: 'Готов выполнить.', proposed_price_tjs: '100.00' },
});

async function placeBids(masters, orderId) {
  const responses = await Promise.all(masters.map((master) => bid(master, orderId)));
  return responses.map((response) => must(response, 201, 'отклик').data.id);
}

const showOrder = async (owner, orderId) => must(await api('GET', `/orders/${orderId}`, { token: owner.token }), 200, 'просмотр заказа').data;
const choose = (owner, orderId, bidId) => api('POST', `/orders/${orderId}/choose`, { token: owner.token, body: { bid_id: bidId } });
const cancel = (owner, orderId) => api('POST', `/orders/${orderId}/cancel`, { token: owner.token });

async function walletPage(user, page) {
  const { data } = must(await api('GET', `/wallet?page=${page}`, { token: user.token }), 200, 'кошелёк');
  return data;
}

/** Кошелёк целиком или только `count` самых свежих строк ledger. */
async function readWallet(user, count = Infinity) {
  const first = await walletPage(user, 1);
  const rows = [...first.transactions.data];
  const { last_page: lastPage, total } = first.transactions.meta;

  for (let page = 2; page <= lastPage && rows.length < count; page++) {
    rows.push(...(await walletPage(user, page)).transactions.data);
  }

  return { balance_tjs: first.balance_tjs, bonus_balance_tjs: first.bonus_balance_tjs, total, rows };
}

const snapshot = (users) => mapLimit(users, 16, (user) => readWallet(user, 1));

/** Сверяет строки ledger, появившиеся после снимка, с ожидаемыми («тип:сумма»). */
async function checkLedger(scenario, users, before, expectedFor) {
  await mapLimit(users, 16, async (user, index) => {
    const head = await readWallet(user, 1);
    const added = head.total - before[index].total;
    const wallet = added > head.rows.length ? await readWallet(user, added) : head;
    const actual = countBy(wallet.rows.slice(0, added), ledgerKey);
    const expectedRows = expectedFor(user);
    const expected = countBy(expectedRows, (key) => key);

    scenario.check(
      sameCounts(actual, expected),
      `кошелёк мастера: новые строки ledger [${describeCounts(actual)}], ожидались [${describeCounts(expected)}]`,
    );

    const change = toCents(wallet.balance_tjs) - toCents(before[index].balance_tjs);
    const expectedChange = expectedRows.reduce((sum, key) => sum + toCents(key.split(':')[1]), 0);
    scenario.check(
      change === expectedChange,
      `кошелёк мастера: баланс изменился на ${formatCents(change)}, ожидалось ${formatCents(expectedChange)}`,
    );
  });
}

function checkStatuses(scenario, what, responses, expected) {
  const actual = countBy(responses, (response) => response.status);
  scenario.check(sameCounts(actual, expected), `${what}: ответы ${describeCounts(actual)}, ожидались ${describeCounts(expected)}`);
}

/** Все успешные ответы — про одну запись, и только один из них не повтор. */
function checkReplay(scenario, what, responses) {
  const ids = new Set(responses.map((response) => response.body?.data?.id));
  scenario.check(ids.size === 1, `${what}: в ответах ${ids.size} разных id, ожидался один`);
  const originals = responses.filter((response) => response.headers['idempotent-replay'] === 'false').length;
  scenario.check(originals === 1, `${what}: исходных ответов (Idempotent-Replay: false) ${originals}, ожидался один`);
}

// ---------------------------------------------------------------------------
// Сценарии
// ---------------------------------------------------------------------------

const lead = () => seed.lead_price_tjs;
const contact = () => seed.contact_price_tjs;
const leadCharge = () => `bid_charge:-${lead()}`;
const contactCharge = () => `bid_charge:-${contact()}`;

/** Заказ с большим числом откликов: его читает нагрузочный сценарий. */
let popularOrder = null;

async function manyBids(s) {
  const owner = client(0);
  const orderId = await createOrder(owner, 'Стресс 1: 50 откликов');
  const before = await snapshot(seed.masters);

  const responses = await Promise.all(seed.masters.map((master) => bid(master, orderId)));
  popularOrder = { owner, orderId };

  checkStatuses(s, 'отклики', responses, { 201: seed.masters.length });
  s.check(new Set(responses.map((r) => r.body?.data?.id)).size === seed.masters.length, 'id откликов повторяются');

  const order = await showOrder(owner, orderId);
  s.check(order.bids_count === seed.masters.length, `bids_count = ${order.bids_count}, ожидалось ${seed.masters.length}`);
  s.check(order.bids.length === seed.masters.length, `откликов в заказе ${order.bids.length}, ожидалось ${seed.masters.length}`);
  await checkLedger(s, seed.masters, before, () => [leadCharge()]);
}

async function repeatedBid(s) {
  const owner = client(1);
  const [master] = takeMasters(1);

  const sameKeyOrder = await createOrder(owner, 'Стресс 2: один ключ');
  let before = await snapshot([master]);
  const key = `stress-bid-${randomUUID()}`;
  const same = await Promise.all(Array.from({ length: 10 }, () => bid(master, sameKeyOrder, key)));
  checkStatuses(s, 'один ключ', same, { 201: 10 });
  checkReplay(s, 'один ключ', same);
  let order = await showOrder(owner, sameKeyOrder);
  s.check(order.bids_count === 1 && order.bids.length === 1, `один ключ: откликов ${order.bids.length}, bids_count ${order.bids_count}`);
  await checkLedger(s, [master], before, () => [leadCharge()]);

  const otherKeysOrder = await createOrder(owner, 'Стресс 2: разные ключи');
  before = await snapshot([master]);
  const different = await Promise.all(Array.from({ length: 10 }, () => bid(master, otherKeysOrder, `stress-bid-${randomUUID()}`)));
  checkStatuses(s, 'разные ключи', different, { 201: 1, 422: 9 });
  order = await showOrder(owner, otherKeysOrder);
  s.check(order.bids_count === 1 && order.bids.length === 1, `разные ключи: откликов ${order.bids.length}, bids_count ${order.bids_count}`);
  await checkLedger(s, [master], before, () => [leadCharge()]);
}

async function poorMaster(s) {
  const master = seed.poor_master;
  const orders = await mapLimit(Array.from({ length: 20 }), 10, async (_, index) => {
    const owner = client(index);
    return { owner, id: await createOrder(owner, `Стресс 3: заказ ${index + 1}`) };
  });
  const before = await snapshot([master]);

  const responses = await Promise.all(orders.map((order) => bid(master, order.id)));
  checkStatuses(s, 'денег на 3 отклика из 20', responses, { 201: 3, 402: 17 });

  const details = await mapLimit(orders, 10, (order) => showOrder(order.owner, order.id));
  const total = details.reduce((sum, order) => sum + order.bids_count, 0);
  s.check(total === 3, `сумма bids_count по заказам ${total}, ожидалось 3`);

  await checkLedger(s, [master], before, () => [leadCharge(), leadCharge(), leadCharge()]);
  const wallet = await readWallet(master);
  s.check(wallet.balance_tjs === '0.00', `остаток ${wallet.balance_tjs}, ожидался 0.00`);
  walletProblems(wallet).forEach((problem) => s.check(false, problem));
}

/** Общая часть гонок «выбор / отмена»: запрос, итоговое состояние, деньги. */
async function decisionRound(s, { owner, orderId, masters, race, withCancel }) {
  const before = await snapshot(masters);
  const { chooses, cancels } = await race();

  const failedChooses = chooses.filter(({ response }) => ![200, 422].includes(response.status) && response.status < 500 && response.status !== 0);
  s.check(failedChooses.length === 0, `выбор: неожиданные ответы ${describeCounts(countBy(failedChooses, (c) => c.response.status))}`);

  const chosen = chooses.filter(({ response }) => response.status === 200).map(({ master }) => master.id);
  const order = await showOrder(owner, orderId);
  const { problems, expected } = judgeDecision({
    order,
    chosen,
    withCancel,
    cancelStatuses: cancels.map((response) => response.status),
    prices: { lead: lead(), contact: contact() },
  });
  problems.forEach((problem) => s.check(false, problem));
  await checkLedger(s, masters, before, (master) => expected[master.id] ?? []);

  return chosen.length;
}

async function chooseRace(s) {
  let chooseBeforeCancel = 0;
  const rounds = 10;

  for (let round = 0; round < rounds; round++) {
    for (const withCancel of [false, true]) {
      const owner = client(round);
      const masters = takeMasters(2);
      const orderId = await createOrder(owner, `Стресс 4: раунд ${round + 1}`);
      const bidIds = await placeBids(masters, orderId);

      const won = await decisionRound(s, {
        owner,
        orderId,
        masters,
        withCancel,
        race: async () => {
          const [first, second, ...cancels] = await Promise.all([
            choose(owner, orderId, bidIds[0]),
            choose(owner, orderId, bidIds[1]),
            ...(withCancel ? [cancel(owner, orderId)] : []),
          ]);
          return { chooses: [{ master: masters[0], response: first }, { master: masters[1], response: second }], cancels };
        },
      });
      if (withCancel) chooseBeforeCancel += won;
    }
  }

  s.notes.push(`выбор успел до отмены в ${chooseBeforeCancel} из ${rounds} раундов`);
}

async function openContactRace(s) {
  for (const key of [undefined, `stress-contact-${randomUUID()}`]) {
    const what = key ? 'один ключ' : 'без ключа';
    const owner = client(2);
    const masters = takeMasters(1);
    const orderId = await createOrder(owner, `Стресс 5: контакт, ${what}`);
    const [bidId] = await placeBids(masters, orderId);
    const before = await snapshot(masters);

    const responses = await Promise.all(Array.from({ length: 10 }, () => api('POST', `/orders/${orderId}/open-contact`, {
      token: owner.token,
      key,
      body: { bid_id: bidId },
    })));
    checkStatuses(s, what, responses, { 200: 10 });
    if (key) checkReplay(s, what, responses);

    const order = await showOrder(owner, orderId);
    s.check(order.bids[0]?.status === 'contacts_exchanged', `${what}: статус отклика ${order.bids[0]?.status}`);
    await checkLedger(s, masters, before, () => [contactCharge()]);
  }
}

async function viewedRace(s) {
  for (let round = 0; round < 15; round++) {
    const owner = client(round);
    const masters = takeMasters(12);
    const orderId = await createOrder(owner, `Стресс 6: раунд ${round + 1}`);
    const bidIds = await placeBids(masters, orderId);
    const viewed = () => api('POST', `/orders/${orderId}/bids/viewed`, { token: owner.token });

    await decisionRound(s, {
      owner,
      orderId,
      masters,
      withCancel: true,
      race: async () => {
        const [v1, chooseResponse, v2, cancelResponse, v3] = await Promise.all([
          viewed(),
          choose(owner, orderId, bidIds[round % bidIds.length]),
          viewed(),
          cancel(owner, orderId),
          viewed(),
        ]);
        checkStatuses(s, 'bids/viewed', [v1, v2, v3], { 200: 3 });
        return {
          chooses: [{ master: masters[round % masters.length], response: chooseResponse }],
          cancels: [cancelResponse],
        };
      },
    });
  }
}

async function doubleCancel(s) {
  const masters = takeMasters(20);

  for (let round = 0; round < 5; round++) {
    const owners = [client(round), client(round + 1)];
    const orderIds = await Promise.all(owners.map((owner, index) => createOrder(owner, `Стресс 7: раунд ${round + 1}, заказ ${index + 1}`)));

    // Отклики во встречном порядке: отмены берут кошельки навстречу друг другу,
    // это худший случай для взаимной блокировки.
    await Promise.all([masters, [...masters].reverse()].map(async (queue, index) => {
      for (const master of queue) must(await bid(master, orderIds[index]), 201, 'отклик');
    }));
    const before = await snapshot(masters);

    checkStatuses(s, 'отмены', await Promise.all(orderIds.map((id, index) => cancel(owners[index], id))), { 200: 2 });

    for (const [index, id] of orderIds.entries()) {
      const order = await showOrder(owners[index], id);
      const statuses = countBy(order.bids, (item) => item.status);
      s.check(order.status === 'cancelled', `статус заказа ${order.status}, ожидался cancelled`);
      s.check(sameCounts(statuses, { refunded: masters.length }), `статусы откликов ${describeCounts(statuses)}, ожидались refunded×${masters.length}`);
    }
    await checkLedger(s, masters, before, () => [`bid_refund:${lead()}`, `bid_refund:${lead()}`]);
  }
}

async function repeatedOrder(s) {
  const owner = seed.order_client;
  const myOrders = async () => must(await api('GET', '/orders/my', { token: owner.token }), 200, 'мои заказы').meta.total;
  const before = await myOrders();
  const key = `stress-order-${randomUUID()}`;

  const responses = await Promise.all(Array.from({ length: 10 }, () => api('POST', '/orders', {
    token: owner.token,
    key,
    body: orderBody('Стресс 8: один ключ'),
  })));
  checkStatuses(s, 'создание заказа', responses, { 201: 10 });
  checkReplay(s, 'создание заказа', responses);

  const created = (await myOrders()) - before;
  s.check(created === 1, `создано заказов ${created}, ожидался 1`);
}

async function chatMessages(s) {
  const owner = client(3);
  const [master] = takeMasters(1);
  const orderId = await createOrder(owner, 'Стресс 9: чат');
  await placeBids([master], orderId);

  const chats = must(await api('GET', `/chats?order_id=${orderId}`, { token: owner.token }), 200, 'список чатов');
  s.check(chats.meta.total === 1, `чатов по заказу ${chats.meta.total}, ожидался 1`);
  const chatId = chats.data[0].id;

  const bodies = Array.from({ length: 20 }, (_, index) => `Сообщение ${index + 1}`);
  const responses = await Promise.all(bodies.map((body, index) => api('POST', `/chats/${chatId}/messages`, {
    token: (index % 2 === 0 ? owner : master).token,
    body: { body },
  })));
  checkStatuses(s, 'отправка', responses, { 201: bodies.length });

  const stored = [];
  for (let page = 1, last = 1; page <= last; page++) {
    const body = must(await api('GET', `/chats/${chatId}/messages?page=${page}`, { token: owner.token }), 200, 'сообщения');
    last = body.meta.last_page;
    stored.push(...body.data.map((message) => message.body));
  }
  s.check(
    sameCounts(countBy(stored, (body) => body), countBy(bodies, (body) => body)),
    `сохранено сообщений ${stored.length} (разных ${new Set(stored).size}), ожидалось ${bodies.length} без повторов`,
  );
}

async function readLoad(s, report) {
  const master = (index) => seed.masters[index % seed.masters.length];
  const mix = [
    (i) => ['/orders/feed', master(i)],
    (i) => ['/orders/my', client(i)],
    (i) => ['/chats', master(i)],
    () => ['/catalog/categories', null],
    (i) => ['/orders/feed', master(i)],
    (i) => ['/bids/my', master(i)],
    () => [`/specialists?category_id=${seed.category_id}`, null],
    (i) => ['/chats', client(i)],
  ];
  if (popularOrder) mix.push(() => [`/orders/${popularOrder.orderId}/bids`, popularOrder.owner]);

  let counter = 0;
  const from = s.samples.length;
  const started = performance.now();
  const deadline = started + LOAD_SECONDS * 1000;

  await Promise.all(Array.from({ length: LOAD_CONCURRENCY }, async () => {
    while (performance.now() < deadline) {
      const index = counter++;
      const [url, user] = mix[index % mix.length](index);
      const response = await api('GET', url, { token: user?.token });
      // Сервер недоступен: пауза, иначе цикл выдаст миллионы пустых попыток.
      if (response.status === 0) await new Promise((resolve) => setTimeout(resolve, 200));
    }
  }));

  report.load = summarizeLoad(s.samples.slice(from), (performance.now() - started) / 1000);
  const { requests, rps, p50_ms: p50, p95_ms: p95, p99_ms: p99, error_rate: rate } = report.load;
  s.notes.push(`${rps} RPS, p50 ${p50} мс, p95 ${p95} мс, p99 ${p99} мс, ошибок ${(rate * 100).toFixed(2)} %`);
  s.check(requests > 0, 'не выполнено ни одного запроса');
  s.check(rate <= LOAD_MAX_ERROR_RATE, `доля ошибок ${(rate * 100).toFixed(2)} %, допустимо не больше 1 %`);
}

async function finalAudit(s, report) {
  const users = [...seed.masters, seed.poor_master, ...seed.clients, seed.order_client];
  await mapLimit(users, 16, async (user) => {
    const wallet = await readWallet(user);
    s.check(wallet.rows.length === wallet.total, `ledger: прочитано ${wallet.rows.length} строк из ${wallet.total}`);
    walletProblems(wallet).forEach((problem) => s.check(false, `кошелёк ${user.id}: ${problem}`));
  });

  try {
    const { stdout } = await run('php', ['artisan', 'billing:audit-wallets'], { cwd: BACKEND_ROOT });
    s.notes.push(stdout.trim());
  } catch (error) {
    s.check(false, `billing:audit-wallets: ${(error.stdout || error.message).trim()}`);
  }

  // То, чего не видно через API: сверка таблиц между собой (только SELECT).
  const { stdout } = await run('php', ['tools/stress/seed.php', 'verify'], { cwd: BACKEND_ROOT });
  const verified = JSON.parse(stdout);
  report.info = verified.info;
  for (const check of verified.checks) {
    s.check(check.violations === 0, `БД: ${check.title} — нарушений ${check.violations} (например, ${check.sample.join(', ')})`);
  }
}

// ---------------------------------------------------------------------------
// Запуск
// ---------------------------------------------------------------------------

async function runScenario(report, title, fn) {
  const scenario = {
    failures: [],
    notes: [],
    samples: [],
    serverErrors: [],
    check(ok, message) {
      if (!ok && !this.failures.includes(message)) this.failures.push(message);
    },
  };
  current = scenario;
  const started = performance.now();

  try {
    await fn(scenario, report);
  } catch (error) {
    scenario.failures.push(`сценарий прерван: ${error.message}`);
  }

  if (scenario.serverErrors.length > 0) {
    const examples = [...new Set(scenario.serverErrors)].slice(0, 5).join('; ');
    scenario.failures.push(`ответов 5xx и обрывов: ${scenario.serverErrors.length}. ${examples}`);
  }

  const result = {
    title,
    ok: scenario.failures.length === 0,
    seconds: Number(((performance.now() - started) / 1000).toFixed(1)),
    requests: scenario.samples.length,
    statuses: countBy(scenario.samples, (sample) => sample.status || 'обрыв'),
    p95_ms: percentile(scenario.samples.map((sample) => sample.ms), 95),
    failures: scenario.failures,
    notes: scenario.notes,
  };
  report.scenarios.push(result);

  console.log(`${result.ok ? 'OK    ' : 'ОШИБКА'} ${title} (${result.requests} запросов, ${result.seconds} с)`);
  result.notes.forEach((note) => console.log(`       ${note}`));
  if (!result.ok) {
    result.failures.forEach((failure) => console.log(`       - ${failure}`));
    // Логи джоба без прав админа не читаются, аннотации — читаются (как в ci.yml).
    const text = result.failures.join('\n').slice(0, 3000);
    console.log(`::error title=Стресс-тест::${escapeAnnotation(`${title}\n${text}`)}`);
  }
}

async function main() {
  const [usersFile, reportFile] = process.argv.slice(2);
  if (!usersFile || !reportFile) throw new Error('Использование: node stress.mjs <users.json> <report.json>');

  base = assertAllowed(process.env, process.env.STRESS_BASE_URL ?? 'http://127.0.0.1:8000');
  seed = JSON.parse(await readFile(usersFile, 'utf8'));

  const report = {
    started_at: new Date().toISOString(),
    commit: process.env.GITHUB_SHA ?? null,
    ok: false,
    scenarios: [],
    load: null,
    info: null,
  };

  const scenarios = [
    ['1. 50 мастеров откликаются на один заказ', manyBids],
    ['2. Один отклик 10 раз: один ключ и разные ключи', repeatedBid],
    ['3. Денег на 3 отклика, запросов 20', poorMaster],
    ['4. Выбор A, выбор B и отмена одновременно', chooseRace],
    ['5. open-contact 10 раз по одному отклику', openContactRace],
    ['6. bids/viewed вместе с выбором и отменой', viewedRace],
    ['7. Отмена двух заказов с одними мастерами', doubleCancel],
    ['8. POST /orders 10 раз с одним ключом', repeatedOrder],
    ['9. 20 сообщений в один чат', chatMessages],
    ['10. Нагрузка чтением', readLoad],
    ['Итоговая сверка кошельков и таблиц', finalAudit],
  ];
  for (const [title, fn] of scenarios) await runScenario(report, title, fn);

  report.ok = report.scenarios.every((item) => item.ok);
  await writeFile(reportFile, `${JSON.stringify(report, null, 2)}\n`);
  if (process.env.GITHUB_STEP_SUMMARY) await appendFile(process.env.GITHUB_STEP_SUMMARY, renderMarkdown(report));

  process.exitCode = report.ok ? 0 : 1;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  main().catch((error) => {
    console.log(`::error title=Стресс-тест::${escapeAnnotation(error.message)}`);
    process.exitCode = 1;
  });
}
