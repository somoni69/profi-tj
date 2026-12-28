<?php

declare(strict_types=1);

namespace App\Modules\Billing\Exceptions;

use Exception;
use Illuminate\Http\JsonResponse;

class NoResponsesLeftException extends Exception
{
    public function __construct()
    {
        parent::__construct('Отклики закончились. Купите пакет, чтобы откликнуться.');
    }

    public function render(): JsonResponse
    {
        return response()->json([
            'message' => $this->getMessage(),
            'errors' => ['responses' => [$this->getMessage()]],
        ], 402);
    }

    public function report(): bool
    {
        // true: исключение обработано, в лог его писать не нужно.
        return true;
    }
}
