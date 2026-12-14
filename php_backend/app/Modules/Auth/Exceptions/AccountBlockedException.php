<?php

declare(strict_types=1);

namespace App\Modules\Auth\Exceptions;

use Exception;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Аккаунт заблокирован или удалён. 403 с машинным кодом, чтобы клиент
 * разлогинил сессию и не путал это с обычным «нет прав».
 */
class AccountBlockedException extends Exception
{
    public function __construct()
    {
        parent::__construct('Аккаунт заблокирован.');
    }

    public function render(Request $request): JsonResponse
    {
        return response()->json([
            'message' => $this->getMessage(),
            'errors' => ['code' => 'account_blocked'],
        ], 403);
    }

    public function report(): bool
    {
        return false;
    }
}
