<?php

declare(strict_types=1);

namespace App\Filament\Resources\MasterLeadResource\Pages;

use App\Filament\Resources\MasterLeadResource;
use Filament\Resources\Pages\ViewRecord;

class ViewMasterLead extends ViewRecord
{
    protected static string $resource = MasterLeadResource::class;

    protected function getHeaderActions(): array
    {
        return [
            MasterLeadResource::contactedPageAction(),
        ];
    }
}
