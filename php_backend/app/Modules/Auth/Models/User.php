<?php

declare(strict_types=1);

namespace App\Modules\Auth\Models;

use App\Enums\UserRole;
use App\Enums\UserStatus;
use App\Modules\Catalog\Models\City;
use App\Modules\Orders\Models\Order;
use App\Modules\Orders\Models\OrderBid;
use App\Modules\Specialist\Models\SpecialistProfile;
use Database\Factories\UserFactory;
use App\Support\Concerns\HasVersion7Uuids;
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
 * Пользователь единого приложения (client ↔ specialist). Вход только по OTP.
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
    ];

    protected function casts(): array
    {
        return [
            'active_role' => UserRole::class,
            'status' => UserStatus::class,
            'is_specialist_activated' => 'boolean',
            'is_admin' => 'boolean',
        ];
    }

    public function canAccessPanel(Panel $panel): bool
    {
        return $this->is_admin && $this->status === UserStatus::Active;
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