<?php

declare(strict_types=1);

namespace Database\Seeders;

use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Catalog\Models\District;
use Illuminate\Database\Seeder;

/**
 * Идемпотентный каталог Таджикистана: города, районы Душанбе,
 * 5 корневых категорий и 25 подкатегорий (ru/tg, цены отклика 3–10 TJS).
 * Повторный запуск не создаёт дублей (updateOrCreate по slug / city+name_ru).
 */
class TajikistanCatalogSeeder extends Seeder
{
    public function run(): void
    {
        $this->seedCities();
        $this->seedDistricts();
        $this->seedCategories();
    }

    private function seedCities(): void
    {
        $cities = [
            ['slug' => 'dushanbe', 'name_ru' => 'Душанбе', 'name_tg' => 'Душанбе', 'center_lat' => '38.5598000', 'center_lng' => '68.7870000'],
            ['slug' => 'khujand', 'name_ru' => 'Худжанд', 'name_tg' => 'Хуҷанд', 'center_lat' => '40.2833000', 'center_lng' => '69.6333000'],
            ['slug' => 'bokhtar', 'name_ru' => 'Бохтар', 'name_tg' => 'Бохтар', 'center_lat' => '37.8364000', 'center_lng' => '68.7803000'],
            ['slug' => 'kulob', 'name_ru' => 'Куляб', 'name_tg' => 'Кӯлоб', 'center_lat' => '37.9131000', 'center_lng' => '69.7828000'],
            ['slug' => 'kanibadam', 'name_ru' => 'Канибадам', 'name_tg' => 'Конибодом', 'center_lat' => '40.2944000', 'center_lng' => '69.6313000'],
            ['slug' => 'istaravshan', 'name_ru' => 'Истаравшан', 'name_tg' => 'Истаравшан', 'center_lat' => '39.9106000', 'center_lng' => '69.0064000'],
        ];

        foreach ($cities as $city) {
            City::updateOrCreate(['slug' => $city['slug']], $city + ['is_active' => true]);
        }
    }

    private function seedDistricts(): void
    {
        $dushanbe = City::where('slug', 'dushanbe')->firstOrFail();

        $districts = [
            ['name_ru' => 'И. Сомони', 'name_tg' => 'И. Сомонӣ'],
            ['name_ru' => 'Сино', 'name_tg' => 'Сино'],
            ['name_ru' => 'Фирдавси', 'name_tg' => 'Фирдавсӣ'],
            ['name_ru' => 'Шохмансур', 'name_tg' => 'Шоҳмансур'],
            ['name_ru' => '103 мкр', 'name_tg' => '103 мкр'],
        ];

        foreach ($districts as $district) {
            District::updateOrCreate(
                ['city_id' => $dushanbe->id, 'name_ru' => $district['name_ru']],
                ['name_tg' => $district['name_tg']],
            );
        }
    }

    private function seedCategories(): void
    {
        // lead_price_tjs — стоимость отклика (3–10 TJS),
        // contact_open_price_tjs — прямое открытие контакта (lead + 5 TJS).
        $tree = [
            [
                'slug' => 'santehnika-i-elektrika',
                'name_ru' => 'Сантехника и электрика',
                'name_tg' => 'Сантехника ва барқ',
                'children' => [
                    ['slug' => 'santekhniki', 'name_ru' => 'Сантехники', 'name_tg' => 'Сантехникҳо', 'lead' => '5.00'],
                    ['slug' => 'elektriki', 'name_ru' => 'Электрики', 'name_tg' => 'Барқчиҳо', 'lead' => '5.00'],
                    ['slug' => 'ustanovka-vodonagrevateley', 'name_ru' => 'Установка водонагревателей', 'name_tg' => 'Насби обгармкунакҳо', 'lead' => '6.00'],
                    ['slug' => 'prochistka-kanalizatsii', 'name_ru' => 'Прочистка канализации', 'name_tg' => 'Тозакунии канализатсия', 'lead' => '7.00'],
                    ['slug' => 'zamena-smesiteley-i-trub', 'name_ru' => 'Замена смесителей и труб', 'name_tg' => 'Иваз кардани кранҳо ва қубурҳо', 'lead' => '6.00'],
                ],
            ],
            [
                'slug' => 'remont-bytovoy-tehniki',
                'name_ru' => 'Ремонт бытовой техники и кондиционеров',
                'name_tg' => 'Таъмири техникаи маишӣ ва кондитсионерҳо',
                'children' => [
                    ['slug' => 'stiralnye-mashiny', 'name_ru' => 'Стиральные машины', 'name_tg' => 'Мошинҳои ҷомашӯӣ', 'lead' => '7.00'],
                    ['slug' => 'holodilniki', 'name_ru' => 'Холодильники', 'name_tg' => 'Яхдонҳо', 'lead' => '8.00'],
                    ['slug' => 'konditsionery', 'name_ru' => 'Кондиционеры', 'name_tg' => 'Кондитсионерҳо', 'lead' => '8.00'],
                    ['slug' => 'televizory-i-melkaya-tehnika', 'name_ru' => 'Телевизоры и мелкая техника', 'name_tg' => 'Телевизорҳо ва техникаи хурд', 'lead' => '5.00'],
                    ['slug' => 'mikrovolnovki-i-pylesosy', 'name_ru' => 'Микроволновки и пылесосы', 'name_tg' => 'Микроволновкаҳо ва чангкашакҳо', 'lead' => '5.00'],
                ],
            ],
            [
                'slug' => 'klining',
                'name_ru' => 'Клининг',
                'name_tg' => 'Тозакунӣ (клининг)',
                'children' => [
                    ['slug' => 'uborka-kvartir', 'name_ru' => 'Уборка квартир', 'name_tg' => 'Тозакунии хонаҳо', 'lead' => '4.00'],
                    ['slug' => 'generalnaya-uborka', 'name_ru' => 'Генеральная уборка', 'name_tg' => 'Тозакунии умумӣ', 'lead' => '6.00'],
                    ['slug' => 'moyka-okon', 'name_ru' => 'Мойка окон', 'name_tg' => 'Шустани тирезаҳо', 'lead' => '4.00'],
                    ['slug' => 'himchistka-mebeli', 'name_ru' => 'Химчистка мебели', 'name_tg' => 'Тозакунии кимиёвии мебел', 'lead' => '6.00'],
                    ['slug' => 'uborka-posle-remonta', 'name_ru' => 'Уборка после ремонта', 'name_tg' => 'Тозакунӣ пас аз таъмир', 'lead' => '7.00'],
                ],
            ],
            [
                'slug' => 'usto-na-chas',
                'name_ru' => 'Мелкий бытовой ремонт «Усто на час»',
                'name_tg' => 'Таъмири хурди маишӣ «Усто барои як соат»',
                'children' => [
                    ['slug' => 'sborka-mebeli', 'name_ru' => 'Сборка мебели', 'name_tg' => 'Ҷамъоварии мебел', 'lead' => '4.00'],
                    ['slug' => 'melkiy-remont', 'name_ru' => 'Мелкий ремонт', 'name_tg' => 'Таъмири хурд', 'lead' => '3.00'],
                    ['slug' => 'naveshka-polok-i-karnizov', 'name_ru' => 'Навеска полок и карнизов', 'name_tg' => 'Насби рафҳо ва карнизҳо', 'lead' => '3.00'],
                    ['slug' => 'ustanovka-dverey', 'name_ru' => 'Установка дверей', 'name_tg' => 'Насби дарҳо', 'lead' => '6.00'],
                    ['slug' => 'remont-okon-i-balkonov', 'name_ru' => 'Ремонт окон и балконов', 'name_tg' => 'Таъмири тирезаҳо ва балконҳо', 'lead' => '5.00'],
                ],
            ],
            [
                'slug' => 'repetitory-i-avtoinstruktory',
                'name_ru' => 'Репетиторы и автоинструкторы',
                'name_tg' => 'Репетиторҳо ва мураббиёни мошинронӣ',
                'children' => [
                    ['slug' => 'matematika', 'name_ru' => 'Математика', 'name_tg' => 'Математика', 'lead' => '5.00'],
                    ['slug' => 'angliyskiy-yazyk', 'name_ru' => 'Английский язык', 'name_tg' => 'Забони англисӣ', 'lead' => '5.00'],
                    ['slug' => 'russkiy-yazyk', 'name_ru' => 'Русский язык', 'name_tg' => 'Забони русӣ', 'lead' => '5.00'],
                    ['slug' => 'avtoinstruktory', 'name_ru' => 'Автоинструкторы', 'name_tg' => 'Мураббиёни мошинронӣ', 'lead' => '8.00'],
                    ['slug' => 'fizika', 'name_ru' => 'Физика', 'name_tg' => 'Физика', 'lead' => '5.00'],
                ],
            ],
        ];

        foreach ($tree as $sortOrder => $root) {
            $rootModel = Category::updateOrCreate(
                ['slug' => $root['slug']],
                [
                    'parent_id' => null,
                    'name_ru' => $root['name_ru'],
                    'name_tg' => $root['name_tg'],
                    'lead_price_tjs' => '0.00',
                    'contact_open_price_tjs' => '0.00',
                    'sort_order' => $sortOrder,
                    'is_active' => true,
                ],
            );

            foreach ($root['children'] as $childOrder => $child) {
                $lead = $child['lead'];
                $contactOpen = number_format((float) $lead + 5.0, 2, '.', '');

                Category::updateOrCreate(
                    ['slug' => $child['slug']],
                    [
                        'parent_id' => $rootModel->id,
                        'name_ru' => $child['name_ru'],
                        'name_tg' => $child['name_tg'],
                        'lead_price_tjs' => $lead,
                        'contact_open_price_tjs' => $contactOpen,
                        'sort_order' => $childOrder,
                        'is_active' => true,
                    ],
                );
            }
        }
    }
}
