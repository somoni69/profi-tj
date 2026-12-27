<?php

declare(strict_types=1);

namespace App\Modules\Orders\Models;

use App\Support\Concerns\HasVersion7Uuids;
use Database\Factories\ClientRequestFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

/**
 * Заявка заказчика с сайта без регистрации.
 *
 * Это не Order: телефон не подтверждён кодом, в ленту мастеров заявка не
 * попадает и денег не касается. Её разбирает администратор вручную.
 */
class ClientRequest extends Model
{
    /** @use HasFactory<ClientRequestFactory> */
    use HasFactory;

    use HasVersion7Uuids;

    protected $fillable = [
        'phone',
        'city_slug',
        'category_slug',
        'description',
        'status',
    ];

    protected static function newFactory(): ClientRequestFactory
    {
        return ClientRequestFactory::new();
    }
}
