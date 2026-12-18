<?php

declare(strict_types=1);

use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Specialist\Models\MasterLead;

/*
| POST /leads (public): предрегистрация мастера с лендинга, rate limit 5/сутки IP.
*/

function leadPayload(array $overrides = []): array
{
    return array_merge([
        'name' => 'Усто Джамшед',
        'phone' => '+992901234567',
        'city_slug' => 'dushanbe',
        'category_slug' => 'santekhniki',
        'experience_years' => 8,
        'comment' => 'Хочу зарегистрироваться на Profi TJ',
    ], $overrides);
}

beforeEach(function () {
    City::factory()->create(['slug' => 'dushanbe']);
    Category::factory()->create(['slug' => 'santekhniki']);
});

it('creates a master lead with status new', function () {
    $response = $this->postJson('/api/v1/leads', leadPayload());

    $response->assertCreated()
        ->assertJsonPath('data.status', 'new');

    $id = $response->json('data.id');
    expect($id)->toBeUuidV7();

    $this->assertDatabaseHas('master_leads', [
        'id' => $id,
        'name' => 'Усто Джамшед',
        'phone' => '+992901234567',
        'city_slug' => 'dushanbe',
        'category_slug' => 'santekhniki',
        'status' => 'new',
    ]);
});

it('does not create a duplicate when the same lead is submitted twice', function () {
    $first = $this->postJson('/api/v1/leads', leadPayload());
    $first->assertCreated();

    $second = $this->postJson('/api/v1/leads', leadPayload());
    $second->assertCreated();

    // Тот же заказ возвращает ту же заявку: в очереди модератора не будет дубля.
    expect($second->json('data.id'))->toBe($first->json('data.id'))
        ->and($second->json('data.status'))->toBe('new');

    expect(MasterLead::query()->count())->toBe(1);
});

it('creates a new lead when the data differs', function () {
    $this->postJson('/api/v1/leads', leadPayload())->assertCreated();

    // Другое имя — другая заявка (мастер перезаявился с исправленным именем).
    $this->postJson('/api/v1/leads', leadPayload(['name' => 'Усто Азиз']))->assertCreated();

    expect(MasterLead::query()->count())->toBe(2);
});

it('validates phone format and known slugs', function () {
    $this->postJson('/api/v1/leads', leadPayload(['phone' => '901234567']))
        ->assertStatus(422)
        ->assertJsonValidationErrors(['phone']);

    $this->postJson('/api/v1/leads', leadPayload(['phone' => '+991901234567']))
        ->assertStatus(422)
        ->assertJsonValidationErrors(['phone']);

    $this->postJson('/api/v1/leads', leadPayload(['city_slug' => 'moscow']))
        ->assertStatus(422)
        ->assertJsonValidationErrors(['city_slug']);

    $this->postJson('/api/v1/leads', leadPayload(['category_slug' => 'unknown']))
        ->assertStatus(422)
        ->assertJsonValidationErrors(['category_slug']);

    $this->postJson('/api/v1/leads', [])
        ->assertStatus(422)
        ->assertJsonValidationErrors(['name', 'phone', 'city_slug', 'category_slug']);
});

it('rate limits leads to 5 per day per ip', function () {
    for ($i = 0; $i < 5; $i++) {
        $this->postJson('/api/v1/leads', leadPayload(['phone' => '+99290123456'.$i]))
            ->assertCreated();
    }

    $this->postJson('/api/v1/leads', leadPayload(['phone' => '+992901234569']))
        ->assertStatus(429);

    expect(MasterLead::query()->count())->toBe(5);
});

it('rate limits per client IP behind proxy (X-Forwarded-For), not per web server', function () {
    for ($i = 0; $i < 5; $i++) {
        $this->postJson('/api/v1/leads', leadPayload(['phone' => '+99290123457'.$i]), ['X-Forwarded-For' => '203.0.113.10'])
            ->assertCreated();
    }

    $this->postJson('/api/v1/leads', leadPayload(['phone' => '+992901234579']), ['X-Forwarded-For' => '203.0.113.10'])
        ->assertStatus(429)
        ->assertHeader('Retry-After');

    // Другой клиент за тем же прокси — своя квота.
    $this->postJson('/api/v1/leads', leadPayload(['phone' => '+992901234580']), ['X-Forwarded-For' => '203.0.113.11'])
        ->assertCreated();
});

it('rate limits leads to 3 per day per phone, so a spoofed ip cannot bypass the quota', function () {
    for ($i = 0; $i < 3; $i++) {
        $this->postJson('/api/v1/leads', leadPayload(['phone' => '+992901234590']), ['X-Forwarded-For' => '203.0.113.2'.$i])
            ->assertCreated();
    }

    // Тот же номер с другого (подделанного) IP — 429.
    $this->postJson('/api/v1/leads', leadPayload(['phone' => '+992901234590']), ['X-Forwarded-For' => '203.0.113.99'])
        ->assertStatus(429)
        ->assertHeader('Retry-After');

    // Квота считает каждую попытку, но одинаковые анкеты не плодят дубли:
    // в очереди модератора остаётся одна строка.
    expect(MasterLead::query()->count())->toBe(1);
});

it('keeps the per-ip quota for a different phone number', function () {
    $this->postJson('/api/v1/leads', leadPayload(['phone' => '+992901234591']), ['X-Forwarded-For' => '203.0.113.30'])
        ->assertCreated();

    // Другой номер — другая квота по телефону.
    $this->postJson('/api/v1/leads', leadPayload(['phone' => '+992901234592']), ['X-Forwarded-For' => '203.0.113.30'])
        ->assertCreated();
});
