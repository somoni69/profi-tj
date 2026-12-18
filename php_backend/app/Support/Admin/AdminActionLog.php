<?php

declare(strict_types=1);

namespace App\Support\Admin;

use App\Modules\Auth\Models\User;

/**
 * Запись действий администраторов в журнал (append-only).
 *
 * Живёт в app/Support — нейтральное ядро: журналом пользуются и JSON-деск,
 * и Filament, и любые будущие точки входа. Пишет ровно одна строка на
 * действие; значения action/target_type — единый словарь (см. ROADMAP).
 *
 * Исключения НЕ проглатываются: если журнал не записался — действие админа
 * тоже должно упасть, иначе действие останется без следа.
 */
final class AdminActionLog
{
    /**
     * Записать действие администратора.
     *
     * @param  array<string, mixed>  $meta  детали (from/to, status, reason…); пустой массив пишется как null
     */
    public function record(
        ?User $actor,
        string $action,
        string $targetType,
        ?string $targetId = null,
        array $meta = [],
    ): AdminAction {
        $row = new AdminAction;

        // forceFill: журнал пишет только сервис, created_at не даём подменить
        // извне (в $fillable его нет).
        $row->forceFill([
            'actor_id' => $actor?->id,
            'actor_name' => $actor?->name,
            'action' => $action,
            'target_type' => $targetType,
            'target_id' => $targetId,
            'meta' => $meta === [] ? null : $meta,
            'created_at' => now(),
        ]);

        $row->save();

        return $row;
    }
}
