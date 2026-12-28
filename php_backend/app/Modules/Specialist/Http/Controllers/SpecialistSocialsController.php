<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Http\Controllers;

use App\Modules\Specialist\Http\Requests\UpdateSpecialistSocialsRequest;
use App\Modules\Specialist\Models\SpecialistProfile;
use App\Modules\Specialist\Services\SpecialistSocialsService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Instagram и Telegram мастера. Эти имена видят только он сам и админ:
 * в анкету, отклики и чат уходит один признак «Проверено».
 */
class SpecialistSocialsController
{
    public function __construct(private readonly SpecialistSocialsService $socials) {}

    public function show(Request $request): JsonResponse
    {
        $user = $request->user();
        abort_unless($user->is_specialist_activated, 403, 'Доступно только активированному мастеру.');

        return $this->respond(SpecialistProfile::query()->find($user->id));
    }

    public function update(UpdateSpecialistSocialsRequest $request): JsonResponse
    {
        return $this->respond($this->socials->update(
            $request->user()->id,
            $request->instagram(),
            $request->telegram(),
        ));
    }

    private function respond(?SpecialistProfile $profile): JsonResponse
    {
        return response()->json([
            'data' => [
                'instagram' => $profile?->instagram_username,
                'telegram' => $profile?->telegram_username,
                'verified' => (bool) $profile?->is_verified_passport,
                'revoked_reason' => $profile?->badge_revoked_reason,
            ],
        ]);
    }
}
