<?php

declare(strict_types=1);

namespace App\Modules\Billing\Services;

use App\Enums\InvoiceStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\Models\PaymentInvoice;
use App\Modules\Billing\Models\WebhookQuarantine;
use App\Modules\Billing\Services\Payments\PaymentProviderRegistry;
use App\Modules\Billing\Support\Money;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpKernel\Exception\HttpException;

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

    public function __construct(
        private readonly PaymentProviderRegistry $providers,
        private readonly WalletServiceInterface $wallets,
    ) {}

    /**
     * Создать pending-инвойс и checkout_url провайдера.
     * Минимальная сумма и допустимые провайдеры валидируются в TopupRequest.
     */
    public function createTopupInvoice(User $user, string $amountTjs, string $provider): PaymentInvoice
    {
        $amount = Money::format(Money::toCents($amountTjs));

        $invoice = PaymentInvoice::create([
            'user_id' => $user->id,
            'provider' => $provider,
            'amount_tjs' => $amount,
            'status' => InvoiceStatus::Pending,
        ]);

        $invoice->update([
            'checkout_url' => $this->providers->make($provider)->checkoutUrl($invoice),
        ]);

        return $invoice;
    }

    /**
     * Обработать вебхук провайдера. Подпись проверяется ДО разбора тела.
     *
     * @param  array<string, mixed>  $payload  {invoice_id, provider_invoice_id, amount_tjs, status}
     *
     * @throws HttpException 403 — невалидная подпись; 404 — неизвестный инвойс/провайдер
     * @throws ValidationException 422 — сумма не совпадает / неизвестный статус
     */
    public function handleWebhook(string $provider, string $rawBody, ?string $signature, array $payload): PaymentInvoice
    {
        if (! $this->providers->has($provider)) {
            abort(404, 'Неизвестный платёжный провайдер.');
        }

        $adapter = $this->providers->make($provider);

        if (! $adapter->verifyWebhookSignature($rawBody, $signature)) {
            abort(403, 'Невалидная подпись вебхука.');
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

        return DB::transaction(function () use ($invoice, $status, $providerInvoiceId, $provider, $rawBody): PaymentInvoice {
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

                return $invoice;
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

                return $duplicate->status === InvoiceStatus::Paid ? $duplicate : $invoice;
            }

            if (in_array($status, self::SUCCESS_STATUSES, true)) {
                $invoice->update([
                    'provider_invoice_id' => $providerInvoiceId,
                    'status' => InvoiceStatus::Paid,
                    'paid_at' => now(),
                ]);

                $this->wallets->creditTopup(
                    $invoice->user,
                    $invoice->amount_tjs,
                    $invoice->id,
                    $provider,
                );

                return $invoice;
            }

            if (in_array($status, self::FAILED_STATUSES, true)) {
                $invoice->update([
                    'provider_invoice_id' => $providerInvoiceId,
                    'status' => InvoiceStatus::Failed,
                ]);

                return $invoice;
            }

            if (in_array($status, self::CANCELLED_STATUSES, true)) {
                $invoice->update([
                    'provider_invoice_id' => $providerInvoiceId,
                    'status' => InvoiceStatus::Cancelled,
                ]);

                return $invoice;
            }

            return $invoice;
        });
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
}