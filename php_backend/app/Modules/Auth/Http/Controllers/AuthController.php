<?php

declare(strict_types=1);

namespace App\Modules\Auth\Http\Controllers;

use App\Enums\UserRole;
use App\Enums\UserStatus;
use App\Modules\Auth\Exceptions\AccountBlockedException;
use App\Modules\Auth\Http\Requests\SendOtpRequest;
use App\Modules\Auth\Http\Requests\VerifyOtpRequest;
use App\Modules\Auth\Http\Resources\UserResource;
use App\Modules\Auth\Models\User;
use App\Modules\Auth\Services\OtpService;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use Illuminate\Http\JsonResponse;

/**
 * Публичные эндпоинты входа: send-otp / verify-otp (Guest Mode).
 */
class AuthController
{
    public function __construct(private readonly OtpService $otp) {}

    public function sendOtp(SendOtpRequest $request): JsonResponse
    {
        $result = $this->otp->send(
            phone: $request->validated('phone'),
            ip: (string) $request->ip(),
        );

        return response()->json(['data' => $result->toArray()], 202);
    }

    public function verifyOtp(VerifyOtpRequest $request, WalletServiceInterface $wallets): JsonResponse
    {
        $phone = $request->validated('phone');

        $this->otp->verify($phone, $request->validated('code'));

        $user = User::firstOrCreate(
            ['phone' => $phone],
            [
                'name' => 'Пользователь',
                'active_role' => UserRole::Client,
                'status' => UserStatus::Active,
                'is_specialist_activated' => false,
                // Accept-Language может быть составным (tg-TJ,ru;q=0.9) —
                // берём первый тег (аудит M25).
                'locale' => str_starts_with((string) $request->header('Accept-Language', 'ru'), 'tg') ? 'tg' : 'ru',
            ],
        );

        if ($user->status !== UserStatus::Active) {
            throw new AccountBlockedException;
        }

        // Идемпотентно: кошелёк создаётся один раз (реализация агента C).
        $wallets->createWallet($user);

        // Без «*»: иначе токен приложения проходит и в JSON-админку.
        $token = $user->createToken('api', ['api'])->plainTextToken;

        return response()->json([
            'data' => [
                'token' => $token,
                'user' => (new UserResource($user))->resolve(),
                'is_new_user' => $user->wasRecentlyCreated,
            ],
        ]);
    }
}
