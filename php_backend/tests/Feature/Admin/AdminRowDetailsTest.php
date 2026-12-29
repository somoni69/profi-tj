<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Orders\Models\Order;
use App\Modules\Reviews\Models\Report;
use App\Modules\Reviews\Models\Review;
use App\Modules\Specialist\Models\SpecialistPortfolioItem;
use App\Modules\Specialist\Models\SpecialistService;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| Что админ видит в строках мастеров и жалоб перед решением.
*/

function countQueries(Closure $run): int
{
    DB::flushQueryLog();
    DB::enableQueryLog();
    $run();
    DB::disableQueryLog();

    return count(DB::getQueryLog());
}

it('shows the photo, portfolio and prices of a master', function (string $role): void {
    Storage::fake('public_media');
    $master = CreatesMasters::make(['approved_at' => null], ['avatar_url' => 'https://cdn.example/a.jpg']);
    SpecialistService::factory()->create([
        'user_id' => $master->user_id,
        'category_id' => Category::factory()->create(['name_ru' => 'Сантехник'])->id,
        'price_from_tjs' => 50,
        'price_unit' => 'hour',
    ]);
    $second = SpecialistPortfolioItem::factory()->create(['user_id' => $master->user_id, 'sort_order' => 1]);
    $first = SpecialistPortfolioItem::factory()->create(['user_id' => $master->user_id, 'sort_order' => 0]);

    Sanctum::actingAs(User::factory()->create(['role' => $role]), ['panel']);

    $row = $this->getJson('/api/v1/admin/masters')->assertOk()->json('data.0');

    expect($row['avatarUrl'])->toBe('https://cdn.example/a.jpg')
        ->and($row['prices'])->toBe([['service' => 'Сантехник', 'from' => '50.00', 'unit' => 'hour']])
        ->and($row['portfolio'])->toBe([
            ['id' => $first->id, 'url' => Storage::disk('public_media')->url($first->s3_key)],
            ['id' => $second->id, 'url' => Storage::disk('public_media')->url($second->s3_key)],
        ])
        ->and($row['phone'])->toBe($role === 'admin' ? $master->user->phone : '')
        ->and($this->getJson('/api/v1/admin/desk')->json('data.masters.0'))->toBe($row);
})->with(['admin', 'moderator']);

it('returns empty details for a bare profile and at most ten photos', function (): void {
    Storage::fake('public_media');
    $bare = CreatesMasters::make(['approved_at' => null], ['avatar_url' => null]);
    $full = CreatesMasters::make();
    SpecialistPortfolioItem::factory()->count(12)->create(['user_id' => $full->user_id]);

    Sanctum::actingAs(User::factory()->admin()->create(), ['panel']);
    $rows = collect($this->getJson('/api/v1/admin/masters')->assertOk()->json('data'))->keyBy('id');

    expect($rows[$bare->user_id])->toMatchArray(['avatarUrl' => null, 'portfolio' => [], 'prices' => []])
        ->and($rows[$full->user_id]['portfolio'])->toHaveCount(10);
});

it('names the target of a report by id only', function (): void {
    $reported = User::factory()->create();
    $order = Order::factory()->create();
    $review = Review::factory()->create();
    $gone = User::factory()->create();
    $make = fn (string $type, string $id): string => Report::factory()->create([
        'reportable_type' => $type,
        'reportable_id' => $id,
    ])->id;
    $expected = [
        $make('user', $reported->id) => ['targetType' => 'user', 'targetId' => $reported->id, 'targetUserId' => $reported->id],
        $make('order', $order->id) => ['targetType' => 'order', 'targetId' => $order->id, 'targetUserId' => $order->client_id],
        $make('review', $review->id) => ['targetType' => 'review', 'targetId' => $review->id, 'targetUserId' => $review->client_id],
        $make('user', $gone->id) => ['targetType' => 'user', 'targetId' => $gone->id, 'targetUserId' => null],
    ];
    $gone->delete();

    Sanctum::actingAs(User::factory()->create(['role' => 'moderator']), ['panel']);
    $list = $this->getJson('/api/v1/admin/reports')->assertOk()->json('data');
    $rows = collect($list)->keyBy('id');

    foreach ($expected as $id => $fields) {
        expect($rows[$id])->toMatchArray($fields);
    }
    expect($this->getJson('/api/v1/admin/desk')->json('data.reports'))->toBe($list);
});

it('does not query more for more rows', function (string $url): void {
    Storage::fake('public_media');
    $seed = function (): void {
        $master = CreatesMasters::make([], ['city_id' => City::factory()]);
        SpecialistService::factory()->count(2)->create(['user_id' => $master->user_id]);
        SpecialistPortfolioItem::factory()->count(2)->create(['user_id' => $master->user_id]);
        Report::factory()->create();
        Report::factory()->create(['reportable_type' => 'order', 'reportable_id' => Order::factory()]);
        Report::factory()->create(['reportable_type' => 'review', 'reportable_id' => Review::factory()]);
    };

    Sanctum::actingAs(User::factory()->admin()->create(), ['panel']);
    $seed();
    $one = countQueries(fn () => $this->getJson($url)->assertOk());

    foreach (range(1, 4) as $ignored) {
        $seed();
    }

    expect(countQueries(fn () => $this->getJson($url)->assertOk()))->toBe($one);
})->with(['/api/v1/admin/masters', '/api/v1/admin/reports', '/api/v1/admin/desk']);
