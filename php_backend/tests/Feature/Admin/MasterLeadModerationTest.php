<?php

declare(strict_types=1);

use App\Filament\Resources\MasterLeadResource\Pages\ListMasterLeads;
use App\Modules\Auth\Models\User;
use App\Modules\Specialist\Models\MasterLead;
use Livewire\Livewire;

/*
| Предрегистрации с лендинга: action «Связались» (new → contacted).
*/

beforeEach(function () {
    $this->actingAs(User::factory()->admin()->create());
});

it('marks a new lead as contacted', function () {
    $lead = MasterLead::factory()->create(['status' => 'new']);

    Livewire::test(ListMasterLeads::class)
        ->callTableAction('contacted', $lead)
        ->assertNotified();

    expect($lead->fresh()->status)->toBe('contacted');
});

it('hides the contacted action for processed leads', function () {
    $contacted = MasterLead::factory()->create(['status' => 'contacted']);
    $registered = MasterLead::factory()->create(['status' => 'registered']);

    Livewire::test(ListMasterLeads::class)
        ->assertTableActionHidden('contacted', $contacted)
        ->assertTableActionHidden('contacted', $registered);
});

it('filters leads by status', function () {
    $new = MasterLead::factory()->create(['status' => 'new']);
    $registered = MasterLead::factory()->create(['status' => 'registered']);

    Livewire::test(ListMasterLeads::class)
        ->filterTable('status', 'new')
        ->assertCanSeeTableRecords([$new])
        ->assertCanNotSeeTableRecords([$registered]);
});
