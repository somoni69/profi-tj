<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Http\Controllers;

use App\Modules\Specialist\Http\Requests\StoreMasterLeadRequest;
use App\Modules\Specialist\Models\MasterLead;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\RateLimiter;

/**
 * Предрегистрация мастера с SEO-лендинга (public).
 *
 * Rate limit: 5 заявок в сутки на IP + 3 заявки в сутки на телефон.
 * IP берётся у края прокси (Laravel при trustProxies(at: '*') доверяет только
 * адресу, открывшему соединение), но лимит по телефону нужен отдельно: он
 * защищает и от прямых обращений мимо прокси, и просто от спама одним
 * номером. Ключ — нормализованный номер (+992 + 9 цифр).
 */
class MasterLeadController
{
    private const DAILY_LIMIT = 5;

    private const DAILY_PHONE_LIMIT = 3;

    private const WINDOW_SECONDS = 86400;

    public function store(StoreMasterLeadRequest $request): JsonResponse
    {
        $data = $request->validated();

        $ipKey = 'master-lead:'.$request->ip();
        $phoneKey = 'master-lead:phone:'.self::normalizePhone($data['phone']);

        foreach ([$ipKey => self::DAILY_LIMIT, $phoneKey => self::DAILY_PHONE_LIMIT] as $key => $limit) {
            if (RateLimiter::tooManyAttempts($key, $limit)) {
                return response()->json([
                    'message' => 'Слишком много заявок. Попробуйте завтра.',
                ], 429)->header('Retry-After', (string) RateLimiter::availableIn($key));
            }
        }

        // Счётчики лимитов считают КАЖДУЮ попытку (в том числе повтор той же
        // анкеты): квота по телефону должна защищать и от спама одинаковыми
        // заявками.
        RateLimiter::hit($ipKey, self::WINDOW_SECONDS);
        RateLimiter::hit($phoneKey, self::WINDOW_SECONDS);

        // Повтор той же анкеты (обрыв ответа, повторный клик) не должен создавать
        // вторую строку: в очереди модератора дубли мешают. Совпадение — по
        // телефону, имени, городу и категории за сутки: та же анкета, а
        // перезаявка с другими данными — новая строка.
        $existing = MasterLead::query()
            ->where('phone', $data['phone'])
            ->where('name', $data['name'])
            ->where('city_slug', $data['city_slug'])
            ->where('category_slug', $data['category_slug'])
            ->where('created_at', '>=', now()->subDay())
            ->latest()
            ->first();

        if ($existing !== null) {
            return response()->json([
                'data' => ['id' => $existing->id, 'status' => $existing->status],
            ], 201);
        }

        $lead = MasterLead::query()->create([
            'name' => $data['name'],
            'phone' => $data['phone'],
            'city_slug' => $data['city_slug'],
            'category_slug' => $data['category_slug'],
            'experience_years' => $data['experience_years'] ?? null,
            'comment' => $data['comment'] ?? null,
            'status' => 'new',
        ]);

        return response()->json(['data' => ['id' => $lead->id, 'status' => $lead->status]], 201);
    }

    /**
     * Ключ лимита по телефону: только цифры (валидация уже требует +992 + 9 цифр).
     */
    private static function normalizePhone(string $phone): string
    {
        return preg_replace('/\D+/', '', $phone) ?? $phone;
    }
}
