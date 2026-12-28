<?php

declare(strict_types=1);

namespace Tests\Feature\Specialist\Support;

use App\Modules\Auth\Models\User;
use App\Modules\Billing\Models\Purchase;
use App\Modules\Billing\Models\ResponseAccount;
use App\Modules\Billing\Services\ResponseLedger;
use App\Modules\Specialist\Models\SpecialistProfile;

/**
 * Хелпер тестов Specialist: мастер = activated user + профиль.
 */
final class CreatesMasters
{
    /**
     * @param  array<string, mixed>  $profileAttributes
     * @param  array<string, mixed>  $userAttributes
     */
    public static function make(array $profileAttributes = [], array $userAttributes = []): SpecialistProfile
    {
        $user = User::factory()->specialist()->create($userAttributes);

        return SpecialistProfile::factory()->create(array_merge(
            ['user_id' => $user->id],
            $profileAttributes,
        ));
    }

    /** Начислить отклики мастеру, как после оплаты пакета. */
    public static function giveResponses(User $master, int $responses): void
    {
        $purchase = Purchase::factory()->create(['user_id' => $master->id, 'responses' => $responses]);
        app(ResponseLedger::class)->addForPurchase($master->id, $responses, $purchase->id);
    }

    public static function responsesLeft(User|string $master): int
    {
        return ResponseAccount::query()->findOrFail($master instanceof User ? $master->id : $master)->responses_left;
    }
}
