<?php

declare(strict_types=1);

namespace App\Filament\Auth;

use App\Modules\Auth\Exceptions\OtpRateLimitException;
use App\Modules\Auth\Exceptions\OtpUnavailableException;
use App\Modules\Auth\Models\User;
use App\Modules\Auth\Services\OtpService;
use DanHarrin\LivewireRateLimiting\Exceptions\TooManyRequestsException;
use Filament\Actions\Action;
use Filament\Facades\Filament;
use Filament\Forms\Components\Checkbox;
use Filament\Forms\Components\Component;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Form;
use Filament\Http\Responses\Auth\Contracts\LoginResponse;
use Filament\Notifications\Notification;
use Filament\Pages\Auth\Login as BaseLogin;
use Illuminate\Contracts\Support\Htmlable;
use Illuminate\Support\Facades\Validator;
use Illuminate\Validation\ValidationException;

/**
 * Вход в админ-панель по телефону + OTP (email/password у пользователей нет).
 *
 * Презентационный слой поверх Auth-модуля: генерация/проверка кода и
 * rate limiting целиком в OtpService (send/verify), здесь только форма,
 * проверка is_admin && active (User::canAccessPanel) и логин в guard панели.
 */
class Login extends BaseLogin
{
    protected const PHONE_REGEX = '/^\+992\d{9}$/';

    public function mount(): void
    {
        if (Filament::auth()->check()) {
            redirect()->intended(Filament::getUrl());
        }

        $this->form->fill();
    }

    /**
     * Livewire-action «Выслать код»: валидирует только телефон и
     * делегирует отправку OtpService::send (rate limit — warning-notify).
     */
    public function sendCode(): void
    {
        $phone = (string) ($this->data['phone'] ?? '');

        $validator = Validator::make(
            ['phone' => $phone],
            ['phone' => ['required', 'regex:'.self::PHONE_REGEX]],
            [
                'phone.required' => 'Укажите номер телефона.',
                'phone.regex' => 'Формат номера: +992XXXXXXXXX.',
            ],
        );

        if ($validator->fails()) {
            throw ValidationException::withMessages([
                'data.phone' => $validator->errors()->first('phone'),
            ]);
        }

        try {
            $result = app(OtpService::class)->send($phone, request()->ip());
        } catch (OtpRateLimitException $exception) {
            Notification::make()
                ->title('Слишком много запросов кода')
                ->body("Повторите отправку через {$exception->retryAfter} сек.")
                ->warning()
                ->send();

            return;
        } catch (OtpUnavailableException $exception) {
            Notification::make()
                ->title('Код не отправлен')
                ->body($exception->getMessage())
                ->danger()
                ->send();

            return;
        }

        Notification::make()
            ->title('Код отправлен')
            ->body("Код действителен {$result->expires_in} сек. Повторная отправка — через {$result->retry_after} сек.")
            ->success()
            ->send();
    }

    public function authenticate(): ?LoginResponse
    {
        try {
            $this->rateLimit(5);
        } catch (TooManyRequestsException $exception) {
            $this->getRateLimitedNotification($exception)?->send();

            return null;
        }

        $data = $this->form->getState();

        try {
            // Бросает ValidationException при неверном/истёкшем коде,
            // OtpRateLimitException — при исчерпании попыток ввода.
            app(OtpService::class)->verify($data['phone'], $data['code']);
        } catch (ValidationException $exception) {
            throw ValidationException::withMessages([
                'data.code' => $exception->errors()['code'][0] ?? 'Неверный код подтверждения.',
            ]);
        } catch (OtpRateLimitException $exception) {
            Notification::make()
                ->title('Слишком много попыток ввода кода')
                ->body("Запросите новый код через {$exception->retryAfter} сек.")
                ->danger()
                ->send();

            return null;
        }

        $user = User::query()->where('phone', $data['phone'])->first();

        if (! $user || ! $user->canAccessPanel(Filament::getCurrentPanel())) {
            throw ValidationException::withMessages([
                'data.phone' => 'Доступ в админ-панель запрещён.',
            ]);
        }

        Filament::auth()->login($user, (bool) ($data['remember'] ?? false));

        session()->regenerate();

        return app(LoginResponse::class);
    }

    /**
     * @return array<int | string, string | Form>
     */
    protected function getForms(): array
    {
        return [
            'form' => $this->form(
                $this->makeForm()
                    ->schema([
                        $this->getPhoneFormComponent(),
                        $this->getCodeFormComponent(),
                        $this->getRememberFormComponent(),
                    ])
                    ->statePath('data'),
            ),
        ];
    }

    protected function getPhoneFormComponent(): Component
    {
        return TextInput::make('phone')
            ->label('Телефон')
            ->tel()
            ->placeholder('+992XXXXXXXXX')
            ->regex(self::PHONE_REGEX)
            ->required()
            ->autocomplete('tel')
            ->autofocus()
            ->extraInputAttributes(['tabindex' => 1]);
    }

    protected function getCodeFormComponent(): Component
    {
        return TextInput::make('code')
            ->label('Код подтверждения')
            ->placeholder('4 цифры')
            ->regex('/^\d{4}$/')
            ->maxLength(4)
            ->required()
            ->autocomplete('one-time-code')
            ->extraInputAttributes(['inputmode' => 'numeric', 'tabindex' => 2]);
    }

    protected function getRememberFormComponent(): Component
    {
        return Checkbox::make('remember')
            ->label('Запомнить меня');
    }

    /**
     * @return array<Action>
     */
    protected function getFormActions(): array
    {
        return [
            Action::make('sendCode')
                ->label('Выслать код')
                ->color('gray')
                ->action('sendCode'),
            Action::make('authenticate')
                ->label('Войти')
                ->submit('authenticate'),
        ];
    }

    public function getTitle(): string|Htmlable
    {
        return 'Вход — Profi TJ Admin';
    }

    public function getHeading(): string|Htmlable
    {
        return 'Вход в админ-панель';
    }
}
