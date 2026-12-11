<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Modules\Catalog\Models\Category;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Category>
 */
class CategoryFactory extends Factory
{
    protected $model = Category::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            // Цены отклика и открытия контакта есть только у конечных
            // (листовых) категорий: у корня их нет вовсе, поэтому заказ
            // нельзя создать в корневой категории. Категория из фабрики —
            // лист, а его корневой родитель создаётся автоматически.
            'parent_id' => fn (): string => Category::factory()->create(['parent_id' => null])->id,
            'slug' => fake()->unique()->slug(2),
            'name_ru' => fake()->words(2, true),
            'name_tg' => fake()->words(2, true),
            'icon_svg' => null,
            'lead_price_tjs' => fake()->randomElement(['3.00', '4.00', '5.00', '6.00', '7.00', '8.00']),
            'contact_open_price_tjs' => '10.00',
            'sort_order' => 0,
            'is_active' => true,
        ];
    }

    /**
     * Корневая (группирующая) категория — без родителя.
     */
    public function root(): static
    {
        return $this->state(fn (): array => ['parent_id' => null]);
    }
}
