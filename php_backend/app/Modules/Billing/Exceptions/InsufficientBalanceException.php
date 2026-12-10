<?php

declare(strict_types=1);

namespace App\Modules\Billing\Exceptions;

use Exception;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Недостаточно средств на кошельке (real + bonus) для списания.
 * HTTP 402 по API-контракту. Renderable: Laravel сам вызывает render(),
 * контроллерам (в т.ч. модуля Orders) достаточно не перехватывать исключение
 * либо catching и делать `throw $e` / `abort(402, $e->getMessage())`.
 */
class InsufficientBalanceException extends Exception
{
    public function __construct(
        public readonly string $requiredTjs,
        public readonly string $availableTjs,
    ) {
        parent::__construct('Недостаточно средств на балансе.');
    }

    public function render(Request $request): JsonResponse
    {
        return response()->json([
            'message' => $this->getMessage(),
            'errors' => [
                'balance_tjs' => [
                    "Требуется {$this->requiredTjs} TJS, доступно {$this->availableTjs} TJS (с учётом бонусного баланса). Пополните кошелёк.",
                ],
            ],
        ], 402);
    }

    public function report(): bool
    {
        return false;
    }
}
