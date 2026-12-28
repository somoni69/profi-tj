<?php

declare(strict_types=1);

/*
| Данные для стресс-теста (.github/workflows/stress.yml).
|
| Использование:
|   php tools/stress/seed.php seed <users.json>  — пользователи, услуги, деньги, токены;
|   php tools/stress/seed.php verify             — сверка таблиц (только SELECT), JSON в stdout.
|
| Деньги зачисляются только через WalletService (creditTopup): баланс и ledger
| пишет он сам, бонус не начисляется. Скрипт отказывается работать где-либо,
| кроме раннера GitHub Actions и его локальной базы profi_stress.
*/

use App\Enums\PriceUnit;
use App\Enums\UserRole;
use App\Enums\UserStatus;
use App\Modules\Auth\Models\User;
use App\Modules\Auth\Services\AccountService;
use App\Modules\Billing\Contracts\WalletServiceInterface;
use App\Modules\Billing\Support\Money;
use App\Modules\Catalog\Contracts\CatalogReader;
use App\Modules\Catalog\Models\Category;
use App\Modules\Catalog\Models\City;
use App\Modules\Specialist\Models\SpecialistService;
use Illuminate\Contracts\Console\Kernel;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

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

    $wallets = $app->make(WalletServiceInterface::class);
    $accounts = $app->make(AccountService::class);

    $city = City::query()->where('slug', 'dushanbe')->firstOrFail();
    // Конечная категория: у корневой нет своих цен, заказ в ней создать нельзя.
    $category = Category::query()->where('slug', 'santekhniki')->firstOrFail();
    $pricing = $app->make(CatalogReader::class)->pricing($category->id);

    if ($pricing === null || $pricing->leadPriceTjs === $pricing->contactOpenPriceTjs) {
        // По сумме тест отличает списание за отклик от списания за контакт.
        $fail('Нужна активная подкатегория с разными ценами отклика и контакта.');
    }

    $number = 0;

    // Тот же путь, что у входа по коду: пользователь, кошелёк, токен «api».
    $createUser = function (string $name) use (&$number, $city, $wallets): User {
        $number++;

        $user = User::query()->create([
            'phone' => '+992'.(900000000 + $number),
            'name' => $name,
            'city_id' => $city->id,
            'active_role' => UserRole::Client,
            'status' => UserStatus::Active,
            'is_specialist_activated' => false,
            'locale' => $number % 2 === 0 ? 'tg' : 'ru',
        ]);

        $wallets->createWallet($user);

        return $user;
    };

    $credentials = fn (User $user): array => [
        'id' => $user->id,
        'token' => $user->createToken('api', ['api'])->plainTextToken,
    ];

    $createMaster = function (string $name, string $amountTjs) use ($createUser, $credentials, $accounts, $wallets, $category): array {
        $user = $createUser($name);

        // Активация создаёт анкету мастера (событие SpecialistActivated).
        $accounts->switchRole($user, UserRole::Specialist);

        SpecialistService::query()->create([
            'user_id' => $user->id,
            'category_id' => $category->id,
            'price_from_tjs' => '50.00',
            'price_unit' => PriceUnit::Project,
        ]);

        $wallets->creditTopup($user, $amountTjs, (string) Str::uuid7(), 'stress');

        return $credentials($user);
    };

    $clients = [];

    for ($i = 1; $i <= 10; $i++) {
        $clients[] = $credentials($createUser("Клиент {$i}"));
    }

    $masters = [];

    for ($i = 1; $i <= 50; $i++) {
        $masters[] = $createMaster("Мастер {$i}", '1000.00');
    }

    $data = [
        'category_id' => $category->id,
        'city_id' => $city->id,
        'lead_price_tjs' => $pricing->leadPriceTjs,
        'contact_price_tjs' => $pricing->contactOpenPriceTjs,
        'clients' => $clients,
        // Отдельный клиент для повторов POST /orders: у него считаются все заказы.
        'order_client' => $credentials($createUser('Клиент повторов')),
        'masters' => $masters,
        // Денег ровно на три отклика.
        'poor_master' => $createMaster('Мастер без денег', Money::format(Money::toCents($pricing->leadPriceTjs) * 3)),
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
    'баланс кошелька равен сумме ledger по balance_type' => <<<'SQL'
        SELECT w.user_id AS id
        FROM wallets w
        LEFT JOIN (
            SELECT user_id,
                SUM(amount_tjs) FILTER (WHERE balance_type = 'real') AS real_sum,
                SUM(amount_tjs) FILTER (WHERE balance_type = 'bonus') AS bonus_sum
            FROM wallet_transactions
            GROUP BY user_id
        ) l ON l.user_id = w.user_id
        WHERE w.balance_tjs <> COALESCE(l.real_sum, 0)
            OR w.bonus_balance_tjs <> COALESCE(l.bonus_sum, 0)
        SQL,
    'нет отрицательных балансов' => <<<'SQL'
        SELECT user_id AS id FROM wallets WHERE balance_tjs < 0 OR bonus_balance_tjs < 0
        UNION ALL
        SELECT id FROM wallet_transactions WHERE balance_after_tjs < 0
        SQL,
    'bids_count равен числу откликов' => <<<'SQL'
        SELECT o.id
        FROM orders o
        LEFT JOIN order_bids b ON b.order_id = o.id
        GROUP BY o.id
        HAVING o.bids_count <> COUNT(b.id)
        SQL,
    'за каждый отклик одно списание, лишних списаний нет' => <<<'SQL'
        SELECT COALESCE(b.id, c.order_id) AS id
        FROM order_bids b
        FULL JOIN (
            SELECT user_id, reference_id AS order_id, SUM(amount_tjs) AS total
            FROM wallet_transactions
            WHERE type = 'bid_charge' AND reference_type = 'order_bid'
            GROUP BY user_id, reference_id
        ) c ON c.user_id = b.specialist_id AND c.order_id = b.order_id
        WHERE b.id IS NULL OR c.order_id IS NULL OR c.total <> -b.paid_amount_tjs
        SQL,
    'возврат есть ровно у откликов в статусе refunded' => <<<'SQL'
        SELECT b.id
        FROM order_bids b
        LEFT JOIN (
            SELECT reference_id AS bid_id, SUM(amount_tjs) AS total
            FROM wallet_transactions
            WHERE type = 'bid_refund' AND reference_type = 'order_bid'
            GROUP BY reference_id
        ) r ON r.bid_id = b.id
        WHERE (b.status = 'refunded' AND COALESCE(r.total, 0) <> b.paid_amount_tjs)
            OR (b.status <> 'refunded' AND r.total IS NOT NULL)
        SQL,
    'контакт оплачен ровно у откликов с открытым контактом' => <<<'SQL'
        SELECT b.id
        FROM order_bids b
        JOIN orders o ON o.id = b.order_id
        JOIN categories k ON k.id = o.category_id
        LEFT JOIN (
            SELECT reference_id AS bid_id, SUM(amount_tjs) AS total
            FROM wallet_transactions
            WHERE type = 'bid_charge' AND reference_type = 'contact_open'
            GROUP BY reference_id
        ) c ON c.bid_id = b.id
        WHERE (b.status IN ('contacts_exchanged', 'accepted') AND COALESCE(c.total, 0) <> -k.contact_open_price_tjs)
            OR (b.status NOT IN ('contacts_exchanged', 'accepted') AND c.total IS NOT NULL)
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
    'в отменённых заказах нет невозвращённых откликов' => <<<'SQL'
        SELECT b.id
        FROM order_bids b
        JOIN orders o ON o.id = b.order_id
        WHERE o.status = 'cancelled' AND b.status IN ('sent', 'viewed_by_client', 'rejected')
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
