<?php

declare(strict_types=1);

namespace App\Filament\Resources\PassportVerificationResource\Pages;

use App\Filament\Resources\PassportVerificationResource;
use Filament\Resources\Pages\ViewRecord;

class ViewPassportVerification extends ViewRecord
{
    protected static string $resource = PassportVerificationResource::class;

    protected function getHeaderActions(): array
    {
        return [
            PassportVerificationResource::approvePageAction(),
            PassportVerificationResource::rejectPageAction(),
            PassportVerificationResource::revokePageAction(),
        ];
    }
}
