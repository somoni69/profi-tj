<?php

declare(strict_types=1);

use App\Modules\Specialist\Support\SocialHandle;

it('takes the instagram username out of what people type', function (string $input, ?string $expected): void {
    expect(SocialHandle::instagram($input))->toBe($expected);
})->with([
    ['usto.ali', 'usto.ali'],
    [' @Usto_Ali ', 'usto_ali'],
    ['https://www.instagram.com/Usto.Ali/', 'usto.ali'],
    ['http://instagram.com/usto.ali?igsh=abc%3D%3D', 'usto.ali'],
    ['instagram.com/usto.ali/?hl=ru', 'usto.ali'],
    [str_repeat('a', 30), str_repeat('a', 30)],
    [str_repeat('a', 31), null],
    ['instagram.com', null],
    ['https://instagram.com/', null],
    ['instagram.com/p/Cabc123', null],
    ['https://t.me/usto_ali', null],
    ['усто', null],
    ['usto ali', null],
    ['@', null],
]);

it('takes the telegram username out of what people type', function (string $input, ?string $expected): void {
    expect(SocialHandle::telegram($input))->toBe($expected);
})->with([
    ['@Usto_Ali', 'usto_ali'],
    ['https://t.me/usto_ali', 'usto_ali'],
    ['www.t.me/usto_ali/?start=1', 'usto_ali'],
    ['usto', null],
    ['1usto_ali', null],
    ['usto.ali', null],
    [str_repeat('a', 33), null],
    ['t.me/+AbCdEf12345', null],
    ['t.me/joinchat/AbCdEf', null],
    ['+992900000000', null],
]);
