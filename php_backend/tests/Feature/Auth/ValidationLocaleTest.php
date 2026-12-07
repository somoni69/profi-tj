<?php

declare(strict_types=1);

it('возвращает русскую ошибку валидации и не переключается на tg', function (): void {
    $this->postJson('/api/v1/auth/send-otp', [], [
        'Accept-Language' => 'tg',
    ])->assertStatus(422)
        ->assertJsonPath('errors.phone.0', 'Поле телефон обязательно для заполнения.');
});
