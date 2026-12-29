<?php

declare(strict_types=1);

namespace App\Modules\Auth\Http\Controllers;

use App\Enums\UserRole;
use App\Modules\Auth\Http\Requests\UpdateFcmTokenRequest;
use App\Modules\Auth\Http\Requests\UpdateLocaleRequest;
use App\Modules\Auth\Http\Requests\UpdateProfileRequest;
use App\Modules\Auth\Http\Requests\UpdateRoleRequest;
use App\Modules\Auth\Http\Resources\UserResource;
use App\Modules\Auth\Services\AccountService;
use Illuminate\Http\Request;
use Illuminate\Http\Response;

/**
 * Эндпоинты аккаунта под auth:sanctum: me, role, fcm-token, logout, account.
 */
class AccountController
{
    public function __construct(private readonly AccountService $accounts) {}

    public function me(Request $request): UserResource
    {
        return new UserResource($request->user());
    }

    public function updateRole(UpdateRoleRequest $request): UserResource
    {
        $user = $this->accounts->switchRole(
            $request->user(),
            UserRole::from($request->validated('active_role')),
        );

        return new UserResource($user);
    }

    /**
     * Имя аккаунта: при входе по OTP оно всегда «Пользователь».
     */
    public function updateProfile(UpdateProfileRequest $request): UserResource
    {
        $user = $request->user();
        $this->accounts->updatePublicProfile($user, ['name' => $request->validated('name')]);

        return new UserResource($user);
    }

    public function updateFcmToken(UpdateFcmTokenRequest $request): Response
    {
        $this->accounts->updateFcmToken($request->user(), $request->validated('fcm_token'));

        return response()->noContent();
    }

    /**
     * Смена локали интерфейса/пушей (аудит M25): до этого локаль задавалась
     * только один раз при регистрации.
     */
    public function updateLocale(UpdateLocaleRequest $request): UserResource
    {
        $user = $request->user();
        $user->update(['locale' => $request->validated('locale')]);

        return new UserResource($user);
    }

    public function logout(Request $request): Response
    {
        $request->user()->currentAccessToken()->delete();

        return response()->noContent();
    }

    public function destroy(Request $request): Response
    {
        $this->accounts->deleteAccount($request->user());

        return response()->noContent();
    }
}
