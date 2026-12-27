<?php

declare(strict_types=1);

namespace App\Modules\Auth\Exceptions;

use Exception;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Код входа отправить нечем: каналы не настроены или отказали. 503, а не
 * «код отправлен»: иначе человек ждёт SMS, которого не будет.
 */
class OtpUnavailableException extends Exception
{
    public function __construct()
    {
        parent::__construct('Вход временно недоступен: не можем отправить код. Попробуйте позже.');
    }

    public function render(Request $request): JsonResponse
    {
        return response()->json([
            'message' => $this->getMessage(),
            'errors' => ['code' => 'otp_unavailable'],
        ], 503);
    }

    /** Причину уже записал OtpService: true отключает второй отчёт. */
    public function report(): bool
    {
        return true;
    }
}
