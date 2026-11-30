<?php

declare(strict_types=1);

namespace App\Modules\Billing\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class TopupRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    protected function prepareForValidation(): void
    {
        $key = $this->header('Idempotency-Key');

        if (is_string($key) && $key !== '') {
            $this->merge(['idempotency_key' => $key]);
        }
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        $min = (float) config('profi.billing.min_topup_tjs', '10.00');

        return [
            // max — предел decimal(10,2) (аудит M4): иначе переполнение на
            // PostgreSQL → 500 на зачислении, провайдер ретраит → вечный 500.
            'amount_tjs' => ['required', 'numeric', 'decimal:0,2', 'min:'.$min, 'max:99999999.99'],
            'provider' => ['required', 'string', Rule::in(array_keys(config('profi.payments.providers', [])))],
            'idempotency_key' => ['sometimes', 'string', 'regex:/^[A-Za-z0-9._:-]{8,80}$/'],
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'amount_tjs.min' => 'Минимальная сумма пополнения — '.config('profi.billing.min_topup_tjs', '10.00').' TJS.',
            'amount_tjs.max' => 'Сумма пополнения слишком велика.',
            'idempotency_key.regex' => 'Idempotency-Key: 8–80 символов латиницы, цифр и . _ : -',
        ];
    }
}
