<?php

declare(strict_types=1);

namespace App\Modules\Auth\Models;

use App\Enums\AdminRole;
use App\Enums\UserRole;
use App\Enums\UserStatus;
use App\Modules\Catalog\Models\City;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use App\Modules\Specialist\Models\SpecialistProfile;
use App\Support\Concerns\HasVersion7Uuids;
use Database\Factories\UserFactory;
use Filament\Models\Contracts\FilamentUser;
use Filament\Panel;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Database\Eloquent\SoftDeletes;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

/**
 * Пользователь единого приложения (client ↔ specialist). Вход в приложении по OTP;
 * login/password есть только у операторов админки.
 *
 * @property string $id UUID v7
 * @property string $phone +992XXXXXXXXX
 */
class User extends Authenticatable implements FilamentUser
{
    /** @use HasFactory<UserFactory> */
    use HasApiTokens;

    use HasFactory;
    use HasVersion7Uuids;
    use Notifiable;
    use SoftDeletes;

    // is_admin НЕ fillable (аудит L11): будущий User::create($request->all())
    // не должен давать эскалацию до админа. Выдача — forceFill/команда.
    // role (роль в админке, долг M15) — тоже НЕ fillable: роль назначает
    // только админка/команда, клиент через API её не выдаёт.
    protected $fillable = [
        'phone',
        'name',
        'avatar_url',
        'city_id',
        'active_role',
        'is_specialist_activated',
        'locale',
        'fcm_token',
        'status',
    ];

    protected $hidden = [
        'fcm_token',
        'password',
        'remember_token',
    ];

    /**
     * Роль по умолчанию — client: обычный пользователь без доступа в админку.
     * Дублирует default колонки, чтобы и свежесозданная (ещё не
     * перечитанная из БД) модель имела корректную роль в памяти.
     */
    protected $attributes = [
        'role' => 'client',
    ];

    protected function casts(): array
    {
        return [
            'active_role' => UserRole::class,
            'status' => UserStatus::class,
            'is_specialist_activated' => 'boolean',
            'is_admin' => 'boolean',
            'role' => AdminRole::class,
            'password' => 'hashed',
        ];
    }

    /**
     * Долг M15: is_admin — совместимый флаг, вычисляемый из роли.
     *
     * Источник истины — users.role (AdminRole). Старый флаг is_admin
     * остаётся в БД и синхронизируется с ролью (см. booted()), а чтение
     * идёт через роль, поэтому «is_admin = true» и «role = admin»
     * не могут разойтись. Запись is_admin = true (фабрика, make:admin)
     * автоматически повышает роль до admin.
     */
    public function getIsAdminAttribute(): bool
    {
        return $this->role === AdminRole::Admin;
    }

    public function setIsAdminAttribute(mixed $value): self
    {
        $value = (bool) $value;

        if ($value) {
            $this->role = AdminRole::Admin;
        } elseif ($this->role === AdminRole::Admin) {
            $this->role = AdminRole::Client;
        }

        $this->attributes['is_admin'] = $value;

        return $this;
    }

    /**
     * Legacy-колонка is_admin живёт в БД, но её значение выводится из роли.
     */
    protected static function booted(): void
    {
        static::saving(function (self $user): void {
            $user->attributes['is_admin'] = $user->role === AdminRole::Admin;
        });
    }

    public function isAdmin(): bool
    {
        return $this->role === AdminRole::Admin;
    }

    public function isModerator(): bool
    {
        return $this->role === AdminRole::Moderator;
    }

    public function canAccessPanel(Panel $panel): bool
    {
        return $this->role?->canAccessPanel() === true && $this->status === UserStatus::Active;
    }

    public function city(): BelongsTo
    {
        return $this->belongsTo(City::class);
    }

    public function specialistProfile(): HasOne
    {
        return $this->hasOne(SpecialistProfile::class, 'user_id');
    }

    public function orders(): HasMany
    {
        return $this->hasMany(Order::class, 'client_id');
    }

    public function bids(): HasMany
    {
        return $this->hasMany(OrderBid::class, 'specialist_id');
    }

    protected static function newFactory(): UserFactory
    {
        return UserFactory::new();
    }
}
