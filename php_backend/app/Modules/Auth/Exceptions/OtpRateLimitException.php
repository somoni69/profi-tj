<?php

declare(strict_types=1);

namespace App\Modules\Auth\Exceptions;

use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use RuntimeException;

/**
 * Превышен rate limit OTP (1/60с или 5/сутки на номер+IP, либо лимит попыток ввода).
 * Рендерится как 429 с retry_after (секунды).
 */
class OtpRateLimitException extends RuntimeException
{
    public function __construct(public readonly int $retryAfter)
    {
        parent::__construct('Слишком много запросов. Повторите позже.');
    }

    public function render(Request $request): JsonResponse
    {
        return response()
            ->json([
                'message' => $this->getMessage(),
                'retry_after' => $this->retryAfter,
            ], 429)
            ->header('Retry-After', (string) $this->retryAfter);
    }
}
