<?php

declare(strict_types=1);

use App\Enums\ReportStatus;
use App\Filament\Resources\ReportResource\Pages\ListReports;
use App\Filament\Resources\ReportResource\Pages\ViewReport;
use App\Modules\Auth\Models\User;
use App\Modules\Orders\Models\Order;
use App\Modules\Reviews\Models\Report;
use Livewire\Livewire;

/*
| UGC-модерация: resolve/dismiss с resolved_by, повторное решение запрещено.
*/

beforeEach(function () {
    $this->admin = User::factory()->admin()->create();
    $this->actingAs($this->admin);
});

it('resolves a pending report and records the moderator', function () {
    $report = Report::factory()->create();

    Livewire::test(ListReports::class)
        ->callTableAction('resolve', $report)
        ->assertNotified();

    $fresh = $report->fresh();

    expect($fresh->status)->toBe(ReportStatus::Resolved)
        ->and($fresh->resolved_by)->toBe($this->admin->id);
});

it('dismisses a pending report and records the moderator', function () {
    $report = Report::factory()->create();

    Livewire::test(ListReports::class)
        ->callTableAction('dismiss', $report)
        ->assertNotified();

    $fresh = $report->fresh();

    expect($fresh->status)->toBe(ReportStatus::Dismissed)
        ->and($fresh->resolved_by)->toBe($this->admin->id);
});

it('forbids a second decision on a processed report', function () {
    $other = User::factory()->admin()->create();
    $report = Report::factory()->create([
        'status' => ReportStatus::Resolved,
        'resolved_by' => $other->id,
    ]);

    Livewire::test(ListReports::class)
        ->callTableAction('dismiss', $report)
        ->assertNotified();

    $fresh = $report->fresh();

    expect($fresh->status)->toBe(ReportStatus::Resolved)
        ->and($fresh->resolved_by)->toBe($other->id);
});

it('shows the reportable order title in the report view', function () {
    $order = Order::factory()->create(['title' => 'Починить стиральную машину']);
    $report = Report::factory()->create([
        'reportable_type' => 'order',
        'reportable_id' => $order->id,
    ]);

    Livewire::test(ViewReport::class, ['record' => $report->id])
        ->assertOk()
        ->assertSee('Починить стиральную машину');
});

it('filters reports by status', function () {
    $pending = Report::factory()->create();
    $resolved = Report::factory()->create(['status' => ReportStatus::Resolved]);

    Livewire::test(ListReports::class)
        ->filterTable('status', ReportStatus::Pending->value)
        ->assertCanSeeTableRecords([$pending])
        ->assertCanNotSeeTableRecords([$resolved]);
});
