<?php

declare(strict_types=1);

namespace Database\Seeders;

use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Catalog\Models\District;
use Illuminate\Database\Seeder;

/**
 * Идемпотентный каталог Таджикистана: города, районы Душанбе,
 * 5 корневых категорий и 25 подкатегорий (ru/tg, цены отклика 3–8 TJS).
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
        $tree = [
            [
                'slug' => 'santehnika-i-elektrika',
                'name_ru' => 'Сантехника и электрика',
                'name_tg' => 'Сантехника ва барқ',
                'children' => [
                    ['slug' => 'santekhniki', 'name_ru' => 'Сантехники', 'name_tg' => 'Сантехникҳо'],
                    ['slug' => 'elektriki', 'name_ru' => 'Электрики', 'name_tg' => 'Барқчиҳо'],
                    ['slug' => 'ustanovka-vodonagrevateley', 'name_ru' => 'Установка водонагревателей', 'name_tg' => 'Насби обгармкунакҳо'],
                    ['slug' => 'prochistka-kanalizatsii', 'name_ru' => 'Прочистка канализации', 'name_tg' => 'Тозакунии канализатсия'],
                    ['slug' => 'zamena-smesiteley-i-trub', 'name_ru' => 'Замена смесителей и труб', 'name_tg' => 'Иваз кардани кранҳо ва қубурҳо'],
                ],
            ],
            [
                'slug' => 'remont-bytovoy-tehniki',
                'name_ru' => 'Ремонт бытовой техники и кондиционеров',
                'name_tg' => 'Таъмири техникаи маишӣ ва кондитсионерҳо',
                'children' => [
                    ['slug' => 'stiralnye-mashiny', 'name_ru' => 'Стиральные машины', 'name_tg' => 'Мошинҳои ҷомашӯӣ'],
                    ['slug' => 'holodilniki', 'name_ru' => 'Холодильники', 'name_tg' => 'Яхдонҳо'],
                    ['slug' => 'konditsionery', 'name_ru' => 'Кондиционеры', 'name_tg' => 'Кондитсионерҳо'],
                    ['slug' => 'televizory-i-melkaya-tehnika', 'name_ru' => 'Телевизоры и мелкая техника', 'name_tg' => 'Телевизорҳо ва техникаи хурд'],
                    ['slug' => 'mikrovolnovki-i-pylesosy', 'name_ru' => 'Микроволновки и пылесосы', 'name_tg' => 'Микроволновкаҳо ва чангкашакҳо'],
                ],
            ],
            [
                'slug' => 'klining',
                'name_ru' => 'Клининг',
                'name_tg' => 'Тозакунӣ (клининг)',
                'children' => [
                    ['slug' => 'uborka-kvartir', 'name_ru' => 'Уборка квартир', 'name_tg' => 'Тозакунии хонаҳо'],
                    ['slug' => 'generalnaya-uborka', 'name_ru' => 'Генеральная уборка', 'name_tg' => 'Тозакунии умумӣ'],
                    ['slug' => 'moyka-okon', 'name_ru' => 'Мойка окон', 'name_tg' => 'Шустани тирезаҳо'],
                    ['slug' => 'himchistka-mebeli', 'name_ru' => 'Химчистка мебели', 'name_tg' => 'Тозакунии кимиёвии мебел'],
                    ['slug' => 'uborka-posle-remonta', 'name_ru' => 'Уборка после ремонта', 'name_tg' => 'Тозакунӣ пас аз таъмир'],
                ],
            ],
            [
                'slug' => 'usto-na-chas',
                'name_ru' => 'Мелкий бытовой ремонт «Усто на час»',
                'name_tg' => 'Таъмири хурди маишӣ «Усто барои як соат»',
                'children' => [
                    ['slug' => 'sborka-mebeli', 'name_ru' => 'Сборка мебели', 'name_tg' => 'Ҷамъоварии мебел'],
                    ['slug' => 'melkiy-remont', 'name_ru' => 'Мелкий ремонт', 'name_tg' => 'Таъмири хурд'],
                    ['slug' => 'naveshka-polok-i-karnizov', 'name_ru' => 'Навеска полок и карнизов', 'name_tg' => 'Насби рафҳо ва карнизҳо'],
                    ['slug' => 'ustanovka-dverey', 'name_ru' => 'Установка дверей', 'name_tg' => 'Насби дарҳо'],
                    ['slug' => 'remont-okon-i-balkonov', 'name_ru' => 'Ремонт окон и балконов', 'name_tg' => 'Таъмири тирезаҳо ва балконҳо'],
                ],
            ],
            [
                'slug' => 'repetitory-i-avtoinstruktory',
                'name_ru' => 'Репетиторы и автоинструкторы',
                'name_tg' => 'Репетиторҳо ва мураббиёни мошинронӣ',
                'children' => [
                    ['slug' => 'matematika', 'name_ru' => 'Математика', 'name_tg' => 'Математика'],
                    ['slug' => 'angliyskiy-yazyk', 'name_ru' => 'Английский язык', 'name_tg' => 'Забони англисӣ'],
                    ['slug' => 'russkiy-yazyk', 'name_ru' => 'Русский язык', 'name_tg' => 'Забони русӣ'],
                    ['slug' => 'avtoinstruktory', 'name_ru' => 'Автоинструкторы', 'name_tg' => 'Мураббиёни мошинронӣ'],
                    ['slug' => 'fizika', 'name_ru' => 'Физика', 'name_tg' => 'Физика'],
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
                    'sort_order' => $sortOrder,
                    'is_active' => true,
                ],
            );

            foreach ($root['children'] as $childOrder => $child) {
                Category::updateOrCreate(
                    ['slug' => $child['slug']],
                    [
                        'parent_id' => $rootModel->id,
                        'name_ru' => $child['name_ru'],
                        'name_tg' => $child['name_tg'],
                        'sort_order' => $childOrder,
                        'is_active' => true,
                    ],
                );
            }
        }
    }
}
