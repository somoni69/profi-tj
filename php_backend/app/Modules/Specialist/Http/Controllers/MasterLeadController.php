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
 * IP-лимита недостаточно: при trustProxies(at: '*') $request->ip() берётся из
 * X-Forwarded-For, который клиент может подменить. Лимит по нормализованному
 * номеру (+992 + 9 цифр) обходит подмену IP.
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

        RateLimiter::hit($ipKey, self::WINDOW_SECONDS);
        RateLimiter::hit($phoneKey, self::WINDOW_SECONDS);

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
