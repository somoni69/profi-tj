<?php

declare(strict_types=1);

namespace App\Modules\Billing\Models;

use Illuminate\Database\Eloquent\Model;

/**
 * Остаток откликов мастера и срок тарифа компании. Меняет только ResponseLedger.
 */
class ResponseAccount extends Model
{
    protected $primaryKey = 'user_id';

    public $incrementing = false;

    protected $keyType = 'string';

    protected $fillable = ['user_id'];

    protected $attributes = ['responses_left' => 0];

    protected function casts(): array
    {
        return [
            'responses_left' => 'integer',
            'company_until' => 'datetime',
        ];
    }

    public function companyActive(): bool
    {
        return $this->company_until !== null && $this->company_until->isFuture();
    }
}
