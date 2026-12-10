<?php

declare(strict_types=1);

namespace App\Support\Concerns;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Support\Str;

/**
 * UUID v7 для всех публичных таблиц (ROADMAP §1.2, правило AGENTS.md №4).
 *
 * В Laravel 12.73+ фреймворковый HasUuids уже генерирует Str::uuid7();
 * этот трейт сохраняет имя из спеки и явно фиксирует v7 независимо
 * от дефолтов фреймворка (HasVersion4Uuids — легаси v4, не использовать).
 */
trait HasVersion7Uuids
{
    use HasUuids;

    /**
     * @return string UUID v7 (time-ordered)
     */
    public function newUniqueId()
    {
        return (string) Str::uuid7();
    }
}
