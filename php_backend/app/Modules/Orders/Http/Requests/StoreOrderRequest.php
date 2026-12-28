<?php

declare(strict_types=1);

namespace App\Modules\Orders\Http\Requests;

use App\Enums\OrderUrgency;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\District;
use App\Modules\Orders\Http\Requests\Concerns\AcceptsIdempotencyKey;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

class StoreOrderRequest extends FormRequest
{
    use AcceptsIdempotencyKey;

    public function authorize(): bool
    {
        return true; // auth:sanctum на маршруте; заказ может создать любой авторизованный клиент
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'category_id' => ['required', 'uuid', 'exists:categories,id'],
            'city_id' => ['required', 'uuid', 'exists:cities,id'],
            'district_id' => ['nullable', 'uuid', 'exists:districts,id'],
            'title' => ['required', 'string', 'max:200'],
            'description' => ['required', 'string', 'max:10000'],
            'budget_tjs' => ['nullable', 'numeric', 'min:0', 'max:99999999.99'],
            'address_text' => ['nullable', 'string', 'max:255'],
            'latitude' => ['nullable', 'numeric', 'between:-90,90'],
            'longitude' => ['nullable', 'numeric', 'between:-180,180'],
            // Вчера допускается: у клиента в UTC+5 дата может отличаться от серверной.
            'desired_date' => ['bail', 'nullable', 'date', 'after_or_equal:yesterday'],
            'urgency' => ['required', Rule::enum(OrderUrgency::class)],
            'photos' => ['nullable', 'array', 'max:5'],
            'photos.*' => ['required', 'image', 'mimes:jpg,jpeg,png,webp', 'max:5120'],
            // Заголовок Idempotency-Key: повтор создания заказа не плодит дубли.
            ...$this->idempotencyKeyRules(),
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'desired_date.after_or_equal' => 'Желаемая дата уже прошла. Укажите сегодняшний день или позже.',
            ...$this->idempotencyKeyMessages(),
        ];
    }

    public function withValidator(Validator $validator): void
    {
        $validator->after(function (Validator $validator): void {
            $categoryId = $this->input('category_id');

            if ($categoryId) {
                $category = Category::query()->find($categoryId);

                if ($category !== null) {
                    if (! $category->is_active) {
                        $validator->errors()->add('category_id', 'Категория недоступна.');
                    } elseif ($category->parent_id === null || $category->children()->exists()) {
                        // Заказ создаётся только в конечной категории: у корневой
                        // нет своих цен отклика и контакта.
                        $validator->errors()->add('category_id', 'Выберите подкатегорию (конечную категорию).');
                    }
                }
            }

            $districtId = $this->input('district_id');
            $cityId = $this->input('city_id');

            if ($districtId && $cityId) {
                $belongs = District::query()
                    ->whereKey($districtId)
                    ->where('city_id', $cityId)
                    ->exists();

                if (! $belongs) {
                    $validator->errors()->add('district_id', 'Район не относится к выбранному городу.');
                }
            }
        });
    }
}
