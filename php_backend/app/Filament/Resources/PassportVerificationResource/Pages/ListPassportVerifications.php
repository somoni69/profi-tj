<?php

declare(strict_types=1);

namespace App\Filament\Resources\PassportVerificationResource\Pages;

use App\Filament\Resources\PassportVerificationResource;
use Filament\Resources\Pages\ListRecords;

class ListPassportVerifications extends ListRecords
{
    protected static string $resource = PassportVerificationResource::class;
}
