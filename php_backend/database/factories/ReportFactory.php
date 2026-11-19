<?php

declare(strict_types=1);

namespace Database\Factories;

use App\Modules\Reviews\Models\Report;
use App\Modules\Auth\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Report>
 */
class ReportFactory extends Factory
{
    protected $model = Report::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'reporter_id' => User::factory(),
            'reportable_type' => 'user',
            'reportable_id' => User::factory(),
            'reason' => 'spam',
            'comment' => null,
            'status' => 'pending',
            'resolved_by' => null,
        ];
    }
}
