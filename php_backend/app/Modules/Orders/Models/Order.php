<?php

declare(strict_types=1);

namespace App\Modules\Orders\Models;

use App\Enums\OrderStatus;
use App\Enums\OrderUrgency;
use App\Modules\Auth\Models\User;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Catalog\Models\District;
use App\Modules\Reviews\Models\Review;
use App\Support\Concerns\HasVersion7Uuids;
use Database\Factories\OrderFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;

/**
 * Заявка клиента. Гео: location_latitude/location_longitude decimal;
 * на pgsql дополнительно location GEOGRAPHY(POINT,4326).
 */
class Order extends Model
{
    /** @use HasFactory<OrderFactory> */
    use HasFactory;

    use HasVersion7Uuids;

    protected $fillable = [
        'client_id',
        'category_id',
        'city_id',
        'district_id',
        'title',
        'description',
        'budget_tjs',
        'address_text',
        'location_latitude',
        'location_longitude',
        'desired_date',
        'urgency',
        'status',
        'chosen_specialist_id',
        'bids_count',
    ];

    protected function casts(): array
    {
        return [
            'budget_tjs' => 'decimal:2',
            'location_latitude' => 'decimal:7',
            'location_longitude' => 'decimal:7',
            'desired_date' => 'datetime',
            'urgency' => OrderUrgency::class,
            'status' => OrderStatus::class,
            'bids_count' => 'integer',
        ];
    }

    public function client(): BelongsTo
    {
        return $this->belongsTo(User::class, 'client_id');
    }

    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class);
    }

    public function city(): BelongsTo
    {
        return $this->belongsTo(City::class);
    }

    public function district(): BelongsTo
    {
        return $this->belongsTo(District::class);
    }

    public function chosenSpecialist(): BelongsTo
    {
        return $this->belongsTo(User::class, 'chosen_specialist_id');
    }

    public function attachments(): HasMany
    {
        return $this->hasMany(OrderAttachment::class)->orderBy('sort_order');
    }

    public function bids(): HasMany
    {
        return $this->hasMany(OrderBid::class);
    }

    public function review(): HasOne
    {
        return $this->hasOne(Review::class);
    }

    protected static function newFactory(): OrderFactory
    {
        return OrderFactory::new();
    }
}
