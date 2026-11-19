<?php

declare(strict_types=1);

namespace App\Filament\Resources\MasterLeadResource\Pages;

use App\Filament\Resources\MasterLeadResource;
use Filament\Resources\Pages\ListRecords;

class ListMasterLeads extends ListRecords
{
    protected static string $resource = MasterLeadResource::class;
}
