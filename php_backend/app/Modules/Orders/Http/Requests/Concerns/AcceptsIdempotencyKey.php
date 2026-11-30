<?php

declare(strict_types=1);

namespace App\Modules\Orders\Http\Requests\Concerns;

trait AcceptsIdempotencyKey
{
    protected function prepareForValidation(): void
    {
        $header = $this->header('Idempotency-Key');

        if (is_string($header) && $header !== '') {
            $this->merge(['idempotency_key' => $header]);
        }
    }

    /**
     * @return array<string, array<int, string>>
     */
    protected function idempotencyKeyRules(): array
    {
        return [
            'idempotency_key' => ['sometimes', 'string', 'regex:/^[A-Za-z0-9._:-]{8,80}$/'],
        ];
    }

    /**
     * @return array<string, string>
     */
    protected function idempotencyKeyMessages(): array
    {
        return [
            'idempotency_key.regex' => 'Idempotency-Key: 8–80 символов латиницы, цифр и . _ : -',
        ];
    }
}
