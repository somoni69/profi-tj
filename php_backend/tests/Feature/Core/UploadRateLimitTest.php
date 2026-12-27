<?php

declare(strict_types=1);

use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Specialist\Support\CreatesMasters;

/*
| Потолок на загрузку файлов: портфолио и фото паспорта.
|
| Загрузка — дорогой запрос: файлы уходят в хранилище (public_media / private_kyc),
| строки пишутся в БД. Общий лимит API (60/мин на пользователя) допускал бы
| десятки мегабайт в минуту на аккаунт, поэтому у маршрутов свои лимитеры:
| 'portfolio-upload' (10/мин) и 'verification-upload' (5/мин).
|
| Лимит читается из config('profi.rate_limits.*') в момент запроса — тест
| переопределяет конфиг и не зависит от боевых дефолтов.
*/

it('throttles portfolio uploads per user', function (): void {
    config(['profi.rate_limits.portfolio_upload_per_minute' => 2]);
    Storage::fake('public_media');

    $profile = CreatesMasters::make();

    for ($i = 0; $i < 2; $i++) {
        $this->actingAs($profile->user, 'sanctum')
            ->post('/api/v1/specialist/portfolio', [
                'photos' => [UploadedFile::fake()->image("work{$i}.jpg")],
            ], ['Accept' => 'application/json'])
            ->assertCreated();
    }

    // Третья загрузка в том же минуте — 429, файлы не сохраняются.
    $this->actingAs($profile->user, 'sanctum')
        ->post('/api/v1/specialist/portfolio', [
            'photos' => [UploadedFile::fake()->image('work2.jpg')],
        ], ['Accept' => 'application/json'])
        ->assertStatus(429);
});

it('keeps portfolio upload buckets separate per user', function (): void {
    config(['profi.rate_limits.portfolio_upload_per_minute' => 1]);
    Storage::fake('public_media');

    $first = CreatesMasters::make();
    $second = CreatesMasters::make();

    $this->actingAs($first->user, 'sanctum')
        ->post('/api/v1/specialist/portfolio', [
            'photos' => [UploadedFile::fake()->image('work.jpg')],
        ], ['Accept' => 'application/json'])
        ->assertCreated();

    $this->actingAs($first->user, 'sanctum')
        ->post('/api/v1/specialist/portfolio', [
            'photos' => [UploadedFile::fake()->image('work2.jpg')],
        ], ['Accept' => 'application/json'])
        ->assertStatus(429);

    // Другой мастер — свой бакет: его первая загрузка проходит.
    $this->actingAs($second->user, 'sanctum')
        ->post('/api/v1/specialist/portfolio', [
            'photos' => [UploadedFile::fake()->image('work.jpg')],
        ], ['Accept' => 'application/json'])
        ->assertCreated();
});

it('throttles passport uploads per user', function (): void {
    config(['profi.rate_limits.verification_upload_per_minute' => 1]);
    Storage::fake('private_kyc');

    $profile = CreatesMasters::make();

    $this->actingAs($profile->user, 'sanctum')
        ->post('/api/v1/verification/passport', [
            'passport_front' => UploadedFile::fake()->image('front.jpg'),
            'passport_selfie' => UploadedFile::fake()->image('selfie.jpg'),
        ], ['Accept' => 'application/json'])
        ->assertOk()
        ->assertJsonPath('data.status', 'pending');

    // Повтор в том же минуте — 429 (лимит важнее ответа «заявка уже есть»).
    $this->actingAs($profile->user, 'sanctum')
        ->post('/api/v1/verification/passport', [
            'passport_front' => UploadedFile::fake()->image('front2.jpg'),
            'passport_selfie' => UploadedFile::fake()->image('selfie2.jpg'),
        ], ['Accept' => 'application/json'])
        ->assertStatus(429);
});
