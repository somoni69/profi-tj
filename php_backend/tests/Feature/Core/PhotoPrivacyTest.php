<?php

declare(strict_types=1);

use App\Modules\Auth\Models\User;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Chat\Models\Chat;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| Координаты съёмки не попадают в хранилище ни одним из путей загрузки фото.
*/

function photoWithCoordinates(): UploadedFile
{
    // Переменная держит временный файл: без неё он удалится до чтения.
    $source = UploadedFile::fake()->image('a.jpg', 30, 30);
    $plain = (string) file_get_contents((string) $source->getRealPath());
    $body = "Exif\0\0GPS-SECRET";

    return UploadedFile::fake()->createWithContent(
        'дом.jpg',
        substr($plain, 0, 2)."\xFF\xE1".pack('n', strlen($body) + 2).$body.substr($plain, 2),
    );
}

beforeEach(function (): void {
    Storage::fake('public_media');

    $this->assertStoredClean = function (string $folder): void {
        $files = Storage::disk('public_media')->allFiles($folder);

        expect($files)->toHaveCount(1)
            ->and((string) Storage::disk('public_media')->get($files[0]))
            ->toStartWith("\xFF\xD8")
            ->not->toContain('GPS-SECRET');
    };
});

it('strips order photos', function (): void {
    $category = Category::factory()->create();
    $city = City::factory()->create();

    $this->actingAs(User::factory()->create(), 'sanctum')
        ->post('/api/v1/orders', [
            'category_id' => $category->id,
            'city_id' => $city->id,
            'title' => 'Течёт кран',
            'description' => 'Капает на кухне',
            'urgency' => 'today',
            'photos' => [photoWithCoordinates()],
        ], ['Accept' => 'application/json'])
        ->assertCreated();

    ($this->assertStoredClean)('orders');
});

it('strips chat photos', function (): void {
    $chat = Chat::factory()->create();

    $this->actingAs($chat->client, 'sanctum')
        ->post("/api/v1/chats/{$chat->id}/messages", ['attachment' => photoWithCoordinates()], ['Accept' => 'application/json'])
        ->assertCreated();

    ($this->assertStoredClean)('chat');
});

it('strips portfolio photos', function (): void {
    $this->actingAs(CreatesMasters::make()->user, 'sanctum')
        ->post('/api/v1/specialist/portfolio', ['photos' => [photoWithCoordinates()]], ['Accept' => 'application/json'])
        ->assertCreated();

    ($this->assertStoredClean)('portfolio');
});
