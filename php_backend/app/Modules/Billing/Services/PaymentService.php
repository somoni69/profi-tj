<?php

declare(strict_types=1);

namespace App\Modules\Billing\Services;

use App\Enums\InvoiceStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\Jobs\ProcessPaymentWebhookJob;
use App\Modules\Billing\Models\PaymentInvoice;
use App\Modules\Billing\Models\PaymentWebhookEvent;
use App\Modules\Billing\Models\WebhookQuarantine;
use App\Modules\Billing\Services\Payments\PaymentProviderRegistry;
use App\Modules\Billing\Support\Money;
use App\Support\Contracts\NotificationFeed;
use App\Support\Database\Savepoint;
use App\Support\Push\DeliverPushJob;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\ValidationException;
use RuntimeException;
use Symfony\Component\HttpKernel\Exception\HttpException;
use Throwable;

/**
 * Пополнение кошелька через эквайринг: создание инвойса + обработка вебхуков.
 *
 * Вебхук: HMAC-SHA256 подпись X-Signature от raw body с секретом провайдера
 * (constant-time hash_equals), идемпотентность по provider_invoice_id и
 * по строке ledger creditTopup(referenceId=invoice->id).
 */
class PaymentService
{
    private const SUCCESS_STATUSES = ['paid', 'success', 'succeeded', 'completed'];

    private const FAILED_STATUSES = ['failed', 'error', 'declined'];

    private const CANCELLED_STATUSES = ['cancelled', 'canceled'];

    /**
     * Операция пополнения кошелька — область действия Idempotency-Key.
     * Ключ уникален на операцию (endpoint+method), поэтому в отпечаток
     * входит имя операции (B-L5c).
     */
    private const TOPUP_OPERATION = 'wallet.topup';

    public function __construct(
        private readonly PaymentProviderRegistry $providers,
        private readonly WalletServiceInterface $wallets,
        private readonly WebhookQuarantinePruner $quarantinePruner,
        private readonly NotificationFeed $feed,
    ) {}

    /**
     * Создать pending-инвойс и checkout_url провайдера.
     * Минимальная сумма и допустимые провайдеры валидируются в TopupRequest.
     * Idempotency-Key: тот же ключ и тот же payload возвращают тот же инвойс;
     * тот же ключ с другой суммой или провайдером — 422.
     */
    public function createTopupInvoice(User $user, string $amountTjs, string $provider, ?string $idempotencyKey = null): PaymentInvoice
    {
        $this->assertProviderCanTakeMoney($provider);

        $amount = Money::format(Money::toCents($amountTjs));
        $key = $idempotencyKey !== null && $idempotencyKey !== '' ? $idempotencyKey : null;
        $fingerprint = $this->topupFingerprint($provider, $amount);

        try {
            return DB::transaction(function () use ($user, $amount, $provider, $key, $fingerprint): PaymentInvoice {
                if ($key !== null) {
                    $existing = PaymentInvoice::query()
                        ->where('user_id', $user->id)
                        ->where('idempotency_key', $key)
                        ->lockForUpdate()
                        ->first();

                    if ($existing !== null) {
                        $this->assertSameTopupFingerprint($existing, $provider, $amount);

                        return $existing;
                    }
                }

                $invoice = PaymentInvoice::query()->create([
                    'user_id' => $user->id,
                    'provider' => $provider,
                    'amount_tjs' => $amount,
                    'status' => InvoiceStatus::Pending,
                    'idempotency_key' => $key,
                    'idempotency_fingerprint' => $key !== null ? $fingerprint : null,
                ]);

                $invoice->update([
                    'checkout_url' => $this->providers->make($provider)->checkoutUrl($invoice),
                ]);

                return $invoice;
            }, 3);
        } catch (UniqueConstraintViolationException) {
            if ($key === null) {
                throw new RuntimeException('Не удалось создать инвойс пополнения.');
            }

            $existing = PaymentInvoice::query()
                ->where('user_id', $user->id)
                ->where('idempotency_key', $key)
                ->firstOrFail();

            $this->assertSameTopupFingerprint($existing, $provider, $amount);

            return $existing;
        }
    }

    /**
     * Обработать вебхук провайдера. Подпись проверяется ДО разбора тела.
     *
     * Очистка карантина (TTL + лимит строк) выполняется в finally — вне
     * транзакций: ошибка очистки не должна ронять обработку платежа.
     *
     * @throws HttpException 403 — невалидная подпись; 404 — неизвестный инвойс/провайдер; 503 — режим template или провайдер не настроен
     * @throws ValidationException 422 — сумма не совпадает / неизвестный статус
     */
    public function handleWebhook(string $provider, string $rawBody, ?string $signature): PaymentInvoice
    {
        try {
            return $this->handleWebhookPayload($provider, $rawBody, $signature);
        } finally {
            $this->pruneQuarantine();
        }
    }

    private function handleWebhookPayload(string $provider, string $rawBody, ?string $signature): PaymentInvoice
    {
        if (! $this->providers->has($provider)) {
            abort(404, 'Неизвестный платёжный провайдер.');
        }

        $this->assertProviderCanTakeMoney($provider);

        $adapter = $this->providers->make($provider);

        if (! $adapter->verifyWebhookSignature($rawBody, $signature)) {
            abort(403, 'Невалидная подпись вебхука.');
        }

        $decoded = json_decode($rawBody, true);

        if (! is_array($decoded)) {
            throw ValidationException::withMessages([
                'body' => ['Тело вебхука должно быть JSON-объектом.'],
            ]);
        }

        /** @var array<string, mixed> $payload */
        $payload = $decoded;

        foreach (['invoice_id', 'provider_invoice_id', 'amount_tjs', 'status'] as $field) {
            if (! isset($payload[$field]) || ! is_scalar($payload[$field])) {
                throw ValidationException::withMessages([
                    $field => ["Поле {$field} обязательно."],
                ]);
            }
        }

        // Replay-защита (аудит M3): если провайдер шлёт timestamp, он должен
        // попадать в окно tolerance. Без timestamp защита — идемпотентность
        // по provider_invoice_id и статусу инвойса ниже.
        $tolerance = (int) config('profi.payments.webhook_tolerance_seconds', 300);
        $timestamp = $payload['timestamp'] ?? null;

        if ($timestamp !== null && $tolerance > 0) {
            $ts = is_numeric($timestamp) ? (int) $timestamp : strtotime((string) $timestamp);

            if ($ts === false || abs(time() - $ts) > $tolerance) {
                $this->quarantine($provider, null, null, 'Webhook вне окна tolerance (replay?)', $rawBody);

                throw ValidationException::withMessages([
                    'timestamp' => ['Webhook устарел (защита от replay).'],
                ]);
            }
        }

        $invoiceId = (string) ($payload['invoice_id'] ?? '');

        /** @var PaymentInvoice|null $invoice */
        $invoice = PaymentInvoice::query()
            ->whereKey($invoiceId)
            ->where('provider', $provider)
            ->first();

        if ($invoice === null) {
            abort(404, 'Инвойс не найден.');
        }

        if (! Money::equals((string) ($payload['amount_tjs'] ?? ''), $invoice->amount_tjs)) {
            // Карантин (аудит M2): провайдеры не ретраят 4xx — платёж нельзя
            // потерять молча, сохраняем для ручной сверки.
            $this->quarantine($provider, $invoice->id, null, 'Сумма вебхука не совпадает с инвойсом', $rawBody);

            throw ValidationException::withMessages([
                'amount_tjs' => ['Сумма вебхука не совпадает с суммой инвойса.'],
            ]);
        }

        $status = strtolower(trim((string) ($payload['status'] ?? '')));
        $providerInvoiceId = (string) ($payload['provider_invoice_id'] ?? '');

        if ($providerInvoiceId === '') {
            $this->quarantine($provider, $invoice->id, null, 'Пустой provider_invoice_id', $rawBody);

            throw ValidationException::withMessages([
                'provider_invoice_id' => ['provider_invoice_id обязателен.'],
            ]);
        }

        if (! in_array($status, [...self::SUCCESS_STATUSES, ...self::FAILED_STATUSES, ...self::CANCELLED_STATUSES], true)) {
            $this->quarantine($provider, $invoice->id, $providerInvoiceId, "Неизвестный статус платежа: {$status}", $rawBody);

            throw ValidationException::withMessages([
                'status' => ["Неизвестный статус платежа: {$status}."],
            ]);
        }

        $event = $this->rememberWebhook($provider, $rawBody, $invoice->id);

        if ($event->processed_at === null) {
            ProcessPaymentWebhookJob::dispatch($event->id);
        }

        return $invoice->fresh();
    }

    /**
     * Зачисление по сохранённому событию. Безопасно вызывать повторно.
     */
    public function applyStoredWebhook(string $eventId): void
    {
        DB::transaction(function () use ($eventId): void {
            $event = PaymentWebhookEvent::query()->whereKey($eventId)->lockForUpdate()->first();

            if ($event === null || $event->processed_at !== null) {
                return;
            }

            $payload = json_decode($event->raw_body, true);

            if (! is_array($payload)) {
                $event->forceFill(['processed_at' => now()])->save();
                Log::warning('payment.webhook_event_unreadable', ['event_id' => $event->id]);

                return;
            }

            $this->settleInvoice($event->provider, $event->raw_body, $payload);
            $event->forceFill(['processed_at' => now()])->save();
        }, 3);

        // Очистка карантина — после коммита транзакции (иначе ошибка очистки
        // откатила бы зачисление платежа).
        $this->pruneQuarantine();
    }

    /**
     * @param  array<string, mixed>  $payload
     */
    private function settleInvoice(string $provider, string $rawBody, array $payload): void
    {
        $status = strtolower(trim((string) ($payload['status'] ?? '')));
        $providerInvoiceId = (string) ($payload['provider_invoice_id'] ?? '');
        $invoiceId = (string) ($payload['invoice_id'] ?? '');

        DB::transaction(function () use ($invoiceId, $status, $providerInvoiceId, $provider, $rawBody): void {
            $invoice = PaymentInvoice::query()
                ->whereKey($invoiceId)
                ->where('provider', $provider)
                ->lockForUpdate()
                ->first();

            if ($invoice === null) {
                return;
            }

            // Блокировка строки инвойса: параллельные вебхуки не зачислят дважды.
            $invoice = PaymentInvoice::query()->whereKey($invoice->id)->lockForUpdate()->firstOrFail();

            // Идемпотентность: инвойс уже оплачен → 200 без второго зачисления.
            if ($invoice->status === InvoiceStatus::Paid) {
                // Аномалия (аудит M1): новый provider_invoice_id по оплаченному
                // инвойсу — второй платёж, требует ручной сверки, не теряем.
                if ($invoice->provider_invoice_id !== null && $invoice->provider_invoice_id !== $providerInvoiceId) {
                    $this->quarantine(
                        $provider,
                        $invoice->id,
                        $providerInvoiceId,
                        'Повторный платёж по уже оплаченному инвойсу (другой provider_invoice_id)',
                        $rawBody,
                    );
                }

                return;
            }

            // Идемпотентность по provider_invoice_id (unique): тот же платёж
            // провайдера уже проведён по другому инвойсу → не зачисляем повторно.
            $duplicate = PaymentInvoice::query()
                ->where('provider_invoice_id', $providerInvoiceId)
                ->whereKeyNot($invoice->id)
                ->first();

            if ($duplicate !== null) {
                Log::warning('payment.webhook_duplicate_provider_invoice_id', [
                    'provider' => $provider,
                    'invoice_id' => $invoice->id,
                    'duplicate_invoice_id' => $duplicate->id,
                    'provider_invoice_id' => $providerInvoiceId,
                ]);

                // Одного лога мало: провайдер получил 2xx и повторять не будет,
                // платёж нужно сверить вручную. Успешные — в карантин.
                if (in_array($status, self::SUCCESS_STATUSES, true)) {
                    $this->quarantine(
                        $provider,
                        $invoice->id,
                        $providerInvoiceId,
                        'provider_invoice_id уже проведён по другому инвойсу',
                        $rawBody,
                    );
                }

                return;
            }

            // pending → paid|failed|cancelled. failed/cancelled → paid
            // (повторная успешная оплата того же инвойса). Из paid не выходим.
            // Повторный failed/cancelled по уже закрытому инвойсу — no-op.
            if (in_array($status, self::SUCCESS_STATUSES, true)) {
                // Аккаунт удалён: зачислять некому, а creditTopup(null) уронил бы
                // job. Инвойс не помечаем paid — платёж в карантин для сверки.
                if ($invoice->user === null) {
                    $this->quarantine(
                        $provider,
                        $invoice->id,
                        $providerInvoiceId,
                        'Оплата по инвойсу удалённого аккаунта',
                        $rawBody,
                    );

                    return;
                }

                $updated = PaymentInvoice::query()
                    ->whereKey($invoice->id)
                    ->whereIn('status', [
                        InvoiceStatus::Pending->value,
                        InvoiceStatus::Failed->value,
                        InvoiceStatus::Cancelled->value,
                    ])
                    ->update([
                        'provider_invoice_id' => $providerInvoiceId,
                        'status' => InvoiceStatus::Paid->value,
                        'paid_at' => now(),
                    ]);

                if ($updated === 0) {
                    return;
                }

                $invoice->refresh();

                $this->wallets->creditTopup(
                    $invoice->user,
                    $invoice->amount_tjs,
                    $invoice->id,
                    $provider,
                );

                $this->pushTopupCredited($invoice);

                return;
            }

            if ($invoice->status !== InvoiceStatus::Pending) {
                return;
            }

            if (in_array($status, self::FAILED_STATUSES, true)) {
                PaymentInvoice::query()
                    ->whereKey($invoice->id)
                    ->where('status', InvoiceStatus::Pending->value)
                    ->update([
                        'provider_invoice_id' => $providerInvoiceId,
                        'status' => InvoiceStatus::Failed->value,
                    ]);

                return;
            }

            if (in_array($status, self::CANCELLED_STATUSES, true)) {
                PaymentInvoice::query()
                    ->whereKey($invoice->id)
                    ->where('status', InvoiceStatus::Pending->value)
                    ->update([
                        'provider_invoice_id' => $providerInvoiceId,
                        'status' => InvoiceStatus::Cancelled->value,
                    ]);
            }
        });
    }

    /**
     * Уведомление о зачислении: лента и push. Best-effort: деньги уже в ledger,
     * сбой не должен ронять обработку вебхука (как PassportDecision).
     */
    private function pushTopupCredited(PaymentInvoice $invoice): void
    {
        if ($invoice->user === null) {
            return;
        }

        $user = $invoice->user;
        $tg = ($user->locale ?? 'ru') === 'tg';
        $amount = (string) $invoice->amount_tjs;

        $invoiceId = $invoice->id;
        $title = $tg ? 'Тавозун пур шуд' : 'Баланс пополнен';
        $body = $tg
            ? "Маблағи {$amount} сомонӣ ба тавозун илова шуд."
            : "Пополнение на {$amount} TJS зачислено.";

        // В той же транзакции, что и зачисление: откатится оно — исчезнет и запись.
        $this->feed->record(
            $user,
            'topup_credited',
            $title,
            $body,
            ['invoice_id' => $invoiceId],
            dedupeKey: "invoice:{$invoiceId}:credited",
        );

        // После коммита: блокировка инвойса не держится на время похода в FCM,
        // а откатившееся зачисление не присылает уведомление.
        DB::afterCommit(function () use ($user, $title, $body, $invoiceId): void {
            rescue(function () use ($user, $title, $body, $invoiceId): void {
                DeliverPushJob::dispatch(
                    $user,
                    $title,
                    $body,
                    ['type' => 'topup_credited', 'invoice_id' => $invoiceId],
                );
            }, report: true);
        });
    }

    private function rememberWebhook(string $provider, string $rawBody, string $invoiceId): PaymentWebhookEvent
    {
        $hash = hash('sha256', $rawBody);

        try {
            // Savepoint: конфликт уникальности не должен прерывать внешнюю
            // транзакцию (на PostgreSQL ошибка abort'ит её — catch ниже получил бы
            // 25P02 вместо исходной ошибки).
            return Savepoint::run(fn (): PaymentWebhookEvent => PaymentWebhookEvent::query()->create([
                'provider' => $provider,
                'body_hash' => $hash,
                'invoice_id' => $invoiceId,
                'raw_body' => $rawBody,
                'created_at' => now(),
            ]));
        } catch (UniqueConstraintViolationException) {
            return PaymentWebhookEvent::query()
                ->where('provider', $provider)
                ->where('body_hash', $hash)
                ->firstOrFail();
        }
    }

    /**
     * Отпечаток операции пополнения: ключ идемпотентности уникален на операцию,
     * поэтому в отпечаток входит имя операции (B-L5c). Тот же ключ с другим
     * payload → отпечаток не совпадает → 422.
     */
    private function topupFingerprint(string $provider, string $amount): string
    {
        return hash('sha256', self::TOPUP_OPERATION.'|'.$provider.'|'.$amount);
    }

    /**
     * Совпадение отпечатка с сохранённым. Принимается и legacy-схема
     * (провайдер+сумма) — чтобы повторный POST по инвойсу, созданному
     * до введения операции в отпечаток, оставался идемпотентным.
     */
    private function assertSameTopupFingerprint(PaymentInvoice $invoice, string $provider, string $amount): void
    {
        $stored = (string) ($invoice->idempotency_fingerprint ?? '');

        $acceptable = [
            $this->topupFingerprint($provider, $amount),
            hash('sha256', $provider.'|'.$amount),
        ];

        foreach ($acceptable as $candidate) {
            if ($stored !== '' && strlen($stored) === strlen($candidate) && hash_equals($stored, $candidate)) {
                return;
            }
        }

        throw ValidationException::withMessages([
            'Idempotency-Key' => ['Ключ уже использован с другими параметрами.'],
        ]);
    }

    /**
     * Карантин подозрительных вебхуков (аудит M2): сырое тело сохраняется
     * для ручной сверки — 4xx провайдеры обычно не ретраят.
     */
    private function quarantine(string $provider, ?string $invoiceId, ?string $providerInvoiceId, string $reason, string $rawBody): void
    {
        WebhookQuarantine::create([
            'provider' => $provider,
            'invoice_id' => $invoiceId,
            'provider_invoice_id' => $providerInvoiceId,
            'reason' => $reason,
            'raw_body' => mb_substr($rawBody, 0, 10000),
        ]);

        Log::warning('payment.webhook_quarantined', [
            'provider' => $provider,
            'invoice_id' => $invoiceId,
            'reason' => $reason,
        ]);
    }

    /**
     * Очистка карантина (TTL + лимит строк). Вызывается ВНЕ транзакций:
     * ошибка очистки не должна ронять обработку платежа, а внутри
     * транзакции (PostgreSQL) ошибка откатила бы всю транзакцию.
     */
    private function pruneQuarantine(): void
    {
        try {
            $this->quarantinePruner->prune();
        } catch (Throwable $e) {
            Log::warning('payment.webhook_quarantine_prune_failed', [
                'message' => $e->getMessage(),
            ]);
        }
    }

    /**
     * Шаблонный адаптер не принимает деньги. В live провайдер работает
     * только с непустыми merchant_id, secret и base_url.
     */
    private function assertProviderCanTakeMoney(string $provider): void
    {
        if ((string) config('profi.payments.mode', 'template') !== 'live') {
            abort(503, 'Пополнение временно недоступно.');
        }

        $config = config('profi.payments.providers.'.$provider);
        $merchantId = is_array($config) ? trim((string) ($config['merchant_id'] ?? '')) : '';
        $secret = is_array($config) ? trim((string) ($config['secret'] ?? '')) : '';
        $baseUrl = is_array($config) ? trim((string) ($config['base_url'] ?? '')) : '';

        if ($merchantId === '' || $secret === '' || $baseUrl === '') {
            abort(503, 'Платёжный провайдер не настроен.');
        }
    }
}
