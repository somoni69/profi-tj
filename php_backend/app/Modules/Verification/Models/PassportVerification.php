<?php

declare(strict_types=1);

namespace App\Modules\Verification\Models;

use App\Enums\VerificationStatus;
use App\Modules\Auth\Models\User;
use App\Support\Concerns\HasVersion7Uuids;
use Database\Factories\PassportVerificationFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * Проверка паспорта — архив: новых заявок нет, старые фото лежат в диске
 * private_kyc (S3) и удаляются вместе с аккаунтом.
 */
class PassportVerification extends Model
{
    /** @use HasFactory<PassportVerificationFactory> */
    use HasFactory;

    use HasVersion7Uuids;

    protected $fillable = [
        'user_id',
        'passport_front_s3_key',
        'passport_selfie_s3_key',
        'status',
        'rejection_reason',
        'reviewed_by',
        'reviewed_at',
    ];

    protected function casts(): array
    {
        return [
            'status' => VerificationStatus::class,
            'reviewed_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class, 'user_id');
    }

    public function reviewer(): BelongsTo
    {
        return $this->belongsTo(User::class, 'reviewed_by');
    }

    protected static function newFactory(): PassportVerificationFactory
    {
        return PassportVerificationFactory::new();
    }
}
