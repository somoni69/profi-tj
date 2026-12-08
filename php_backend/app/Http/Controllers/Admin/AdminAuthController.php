<?php

declare(strict_types=1);

namespace App\Http\Controllers\Admin;

use App\Enums\UserStatus;
use App\Modules\Auth\Exceptions\OtpRateLimitException;
use App\Modules\Auth\Models\User;
use App\Modules\Auth\Services\OtpService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;

class AdminAuthController
{
    public function __construct(private readonly OtpService $otp) {}

    public function send(Request $request): JsonResponse
    {
        $data = $request->validate([
            'phone' => ['required', 'string', 'regex:/^\+992\d{9}$/'],
        ]);

        try {
            $result = $this->otp->send($data['phone'], (string) $request->ip());
        } catch (OtpRateLimitException $exception) {
            return response()->json([
                'message' => 'Слишком много запросов кода.',
            ], 429)->header('Retry-After', (string) $exception->retryAfter);
        }

        return response()->json([
            'data' => [
                'expires_in' => $result->expires_in,
                'retry_after' => $result->retry_after,
            ],
        ], 202);
    }

    public function verify(Request $request): JsonResponse
    {
        $data = $request->validate([
            'phone' => ['required', 'string', 'regex:/^\+992\d{9}$/'],
            'code' => ['required', 'string', 'regex:/^\d{4}$/'],
        ]);

        $this->otp->verify($data['phone'], $data['code']);

        $user = User::query()->where('phone', $data['phone'])->first();

        if ($user === null || $user->role?->canAccessPanel() !== true || $user->status !== UserStatus::Active) {
            abort(403, 'Нет доступа в админку.');
        }

        $token = $user->createToken('admin-panel', ['panel'])->plainTextToken;

        return response()->json([
            'data' => [
                'token' => $token,
                'name' => $user->name,
                'phone' => $user->phone,
                'role' => $user->isAdmin() ? 'admin' : 'moderator',
            ],
        ]);
    }

    public function me(Request $request): JsonResponse
    {
        $user = $request->user();

        return response()->json([
            'data' => [
                'name' => $user->name,
                'phone' => $user->phone,
                'role' => $user->isAdmin() ? 'admin' : 'moderator',
            ],
        ]);
    }

    public function logout(Request $request): Response
    {
        $request->user()?->currentAccessToken()?->delete();

        return response()->noContent();
    }
}
