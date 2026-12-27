<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Modules\Orders\Models\ClientRequest;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<ClientRequest>
 */
class ClientRequestFactory extends Factory
{
    protected $model = ClientRequest::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'phone' => '+992'.fake()->unique()->numerify('#########'),
            'city_slug' => 'dushanbe',
            'category_slug' => 'santekhniki',
            'description' => 'Течёт кран на кухне',
            'status' => 'new',
        ];
    }
}
