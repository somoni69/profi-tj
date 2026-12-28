<?php

declare(strict_types=1);

/*
| Данные для стресс-теста (.github/workflows/stress.yml).
|
| Использование:
|   php tools/stress/seed.php seed <users.json>  — пользователи, услуги, отклики, токены;
|   php tools/stress/seed.php verify             — сверка таблиц (только SELECT), JSON в stdout.
|
| Отклики начисляются только через ResponseLedger: остаток и историю пишет
| он сам. Скрипт отказывается работать где-либо,
| кроме раннера GitHub Actions и его локальной базы profi_stress.
*/

use App\Enums\PriceUnit;
use App\Enums\PurchaseKind;
use App\Enums\PurchaseStatus;
use App\Enums\UserRole;
use App\Enums\UserStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Auth\Services\AccountService;
use App\Modules\Billing\Models\Purchase;
use App\Modules\Billing\Services\ResponseLedger;
use App\Modules\Catalog\Contracts\CatalogReader;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Specialist\Models\SpecialistService;
use App\Modules\Specialist\Services\SpecialistApprovalService;
use Illuminate\Contracts\Console\Kernel;
use Illuminate\Support\Facades\DB;

require dirname(__DIR__, 2).'/vendor/autoload.php';

$app = require dirname(__DIR__, 2).'/bootstrap/app.php';
$app->make(Kernel::class)->bootstrap();

$fail = function (string $message): never {
    fwrite(STDERR, $message."\n");

    exit(1);
};

$connection = DB::connection();

if (getenv('GITHUB_ACTIONS') !== 'true'
    || ! $app->environment('local')
    || $connection->getDriverName() !== 'pgsql'
    || $connection->getConfig('host') !== '127.0.0.1'
    || $connection->getConfig('database') !== 'profi_stress') {
    $fail('Скрипт работает только в GitHub Actions с локальной базой profi_stress.');
}

$mode = $argv[1] ?? '';

if ($mode === 'seed') {
    $path = $argv[2] ?? null;

    if ($path === null) {
        $fail('Использование: php tools/stress/seed.php seed <users.json>');
    }

    if (User::query()->exists()) {
        $fail('В базе уже есть пользователи: стресс-тесту нужна чистая база.');
    }

    $ledger = $app->make(ResponseLedger::class);
    $approvals = $app->make(SpecialistApprovalService::class);
    $accounts = $app->make(AccountService::class);

    $city = City::query()->where('slug', 'dushanbe')->firstOrFail();
    // Конечная категория: в корневой отклики не принимаются.
    $category = Category::query()->where('slug', 'santekhniki')->firstOrFail();

    if (! $app->make(CatalogReader::class)->acceptsOrders($category->id)) {
        $fail('Нужна активная подкатегория.');
    }

    $number = 0;

    // Тот же путь, что у входа по коду: пользователь и токен «api».
    $createUser = function (string $name) use (&$number, $city): User {
        $number++;

        return User::query()->create([
            'phone' => '+992'.(900000000 + $number),
            'name' => $name,
            'city_id' => $city->id,
            'active_role' => UserRole::Client,
            'status' => UserStatus::Active,
            'is_specialist_activated' => false,
            'locale' => $number % 2 === 0 ? 'tg' : 'ru',
        ]);
    };

    $credentials = fn (User $user): array => [
        'id' => $user->id,
        'token' => $user->createToken('api', ['api'])->plainTextToken,
    ];

    $createMaster = function (string $name, int $responses) use ($createUser, $credentials, $accounts, $approvals, $ledger, $category): array {
        $user = $createUser($name);

        // Активация создаёт анкету мастера (событие SpecialistActivated).
        $accounts->switchRole($user, UserRole::Specialist);

        SpecialistService::query()->create([
            'user_id' => $user->id,
            'category_id' => $category->id,
            'price_from_tjs' => '50.00',
            'price_unit' => PriceUnit::Project,
        ]);

        $approvals->approve($user->id);

        $purchase = Purchase::query()->create([
            'user_id' => $user->id,
            'kind' => PurchaseKind::Responses,
            'responses' => $responses,
            'status' => PurchaseStatus::Paid,
        ]);
        $ledger->addForPurchase($user->id, $responses, $purchase->id);

        return $credentials($user);
    };

    $clients = [];

    for ($i = 1; $i <= 10; $i++) {
        $clients[] = $credentials($createUser("Клиент {$i}"));
    }

    $masters = [];

    for ($i = 1; $i <= 50; $i++) {
        $masters[] = $createMaster("Мастер {$i}", 1000);
    }

    $data = [
        'category_id' => $category->id,
        'city_id' => $city->id,
        'clients' => $clients,
        // Отдельный клиент для повторов POST /orders: у него считаются все заказы.
        'order_client' => $credentials($createUser('Клиент повторов')),
        'masters' => $masters,
        'poor_master' => $createMaster('Мастер с тремя откликами', 3),
    ];

    if (file_put_contents($path, json_encode($data, JSON_THROW_ON_ERROR)) === false) {
        $fail('Не удалось записать файл с токенами.');
    }

    chmod($path, 0600);

    echo 'Создано: клиентов '.(count($clients) + 1).', мастеров '.(count($masters) + 1).".\n";

    exit(0);
}

if ($mode !== 'verify') {
    $fail('Использование: php tools/stress/seed.php seed <users.json> | verify');
}

// Каждый запрос возвращает id нарушителей; пустой ответ — инвариант соблюдён.
$queries = [
    'остаток откликов равен сумме истории' => <<<'SQL'
        SELECT a.user_id AS id
        FROM response_accounts a
        LEFT JOIN response_entries e ON e.user_id = a.user_id
        GROUP BY a.user_id, a.responses_left
        HAVING a.responses_left <> COALESCE(SUM(e.delta), 0)
        SQL,
    'нет отрицательных остатков' => <<<'SQL'
        SELECT user_id AS id FROM response_accounts WHERE responses_left < 0
        UNION ALL
        SELECT id FROM response_entries WHERE balance_after < 0
        SQL,
    'bids_count равен числу откликов' => <<<'SQL'
        SELECT o.id
        FROM orders o
        LEFT JOIN order_bids b ON b.order_id = o.id
        GROUP BY o.id
        HAVING o.bids_count <> COUNT(b.id)
        SQL,
    'за каждый отклик одно списание, лишних списаний нет' => <<<'SQL'
        SELECT COALESCE(b.id, c.id) AS id
        FROM order_bids b
        FULL JOIN (SELECT * FROM response_entries WHERE order_id IS NOT NULL) c
            ON c.user_id = b.specialist_id AND c.order_id = b.order_id
        WHERE b.id IS NULL OR c.id IS NULL OR c.delta <> -1
        SQL,
    'выбранный мастер один и совпадает с принятым откликом' => <<<'SQL'
        SELECT o.id
        FROM orders o
        LEFT JOIN order_bids a ON a.order_id = o.id AND a.status = 'accepted'
        GROUP BY o.id
        HAVING COUNT(a.id) <> (CASE WHEN o.chosen_specialist_id IS NULL THEN 0 ELSE 1 END)
            OR COALESCE(BOOL_OR(a.specialist_id <> o.chosen_specialist_id), false)
            OR (o.status = 'in_progress' AND o.chosen_specialist_id IS NULL)
            OR (o.status = 'published' AND o.chosen_specialist_id IS NOT NULL)
        SQL,
    'у каждого отклика есть чат' => <<<'SQL'
        SELECT b.id
        FROM order_bids b
        LEFT JOIN chats c ON c.order_id = b.order_id AND c.specialist_id = b.specialist_id
        WHERE c.id IS NULL
        SQL,
];

$checks = [];

foreach ($queries as $title => $sql) {
    $ids = array_column(DB::select($sql), 'id');

    $checks[] = [
        'title' => $title,
        'violations' => count($ids),
        'sample' => array_slice($ids, 0, 3),
    ];
}

echo json_encode([
    'checks' => $checks,
    'info' => [
        // Включая те, что DB::transaction успешно повторил: сами по себе не ошибка.
        'deadlocks' => (int) DB::scalar('SELECT deadlocks FROM pg_stat_database WHERE datname = current_database()'),
        'failed_jobs' => DB::table('failed_jobs')->count(),
    ],
], JSON_THROW_ON_ERROR | JSON_UNESCAPED_UNICODE)."\n";
