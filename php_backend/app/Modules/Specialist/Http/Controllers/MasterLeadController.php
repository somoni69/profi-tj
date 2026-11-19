<?php

declare(strict_types=1);

namespace App\Modules\Specialist\Http\Controllers;

use App\Modules\Specialist\Http\Requests\StoreMasterLeadRequest;
use App\Modules\Specialist\Models\MasterLead;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\RateLimiter;

/**
 * Предрегистрация мастера с SEO-лендинга (public). Rate limit: 5/сутки на IP.
 */
class MasterLeadController
{
    private const DAILY_LIMIT = 5;

    public function store(StoreMasterLeadRequest $request): JsonResponse
    {
        $key = 'master-lead:'.$request->ip();

        if (RateLimiter::tooManyAttempts($key, self::DAILY_LIMIT)) {
            return response()->json([
                'message' => 'Слишком много заявок. Попробуйте завтра.',
            ], 429)->header('Retry-After', (string) RateLimiter::availableIn($key));
        }

        RateLimiter::hit($key, 86400);

        $data = $request->validated();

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
}