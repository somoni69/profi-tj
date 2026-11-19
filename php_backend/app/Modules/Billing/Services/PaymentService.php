<?php

declare(strict_types=1);

namespace App\Modules\Billing\Services;

use App\Enums\InvoiceStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\Models\PaymentInvoice;
use App\Modules\Billing\Services\Payments\PaymentProviderRegistry;
use App\Modules\Billing\Support\Money;
use Illuminate\Support\Facades\DB;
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
            throw ValidationException::withMessages([
                'amount_tjs' => ['Сумма вебхука не совпадает с суммой инвойса.'],
            ]);
        }

        $status = strtolower(trim((string) ($payload['status'] ?? '')));
        $providerInvoiceId = (string) ($payload['provider_invoice_id'] ?? '');

        if ($providerInvoiceId === '') {
            throw ValidationException::withMessages([
                'provider_invoice_id' => ['provider_invoice_id обязателен.'],
            ]);
        }

        return DB::transaction(function () use ($invoice, $status, $providerInvoiceId, $provider): PaymentInvoice {
            // Блокировка строки инвойса: параллельные вебхуки не зачислят дважды.
            $invoice = PaymentInvoice::query()->whereKey($invoice->id)->lockForUpdate()->firstOrFail();

            // Идемпотентность: инвойс уже оплачен → 200 без второго зачисления.
            if ($invoice->status === InvoiceStatus::Paid) {
                return $invoice;
            }

            // Идемпотентность по provider_invoice_id (unique): тот же платёж
            // провайдера уже проведён по другому инвойсу → не зачисляем повторно.
            $duplicate = PaymentInvoice::query()
                ->where('provider_invoice_id', $providerInvoiceId)
                ->whereKeyNot($invoice->id)
                ->first();

            if ($duplicate !== null) {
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

            throw ValidationException::withMessages([
                'status' => ["Неизвестный статус платежа: {$status}."],
            ]);
        });
    }
}