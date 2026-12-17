<?php

namespace App\Support;

class Phone
{
    public const PATTERN = '/^\+228[0-9]{8}$/';

    /** Accepte « 90 12 34 56 », « 0022890123456 » ou « +228 90 12 34 56 ». */
    public static function normalize(mixed $value): string
    {
        if (! is_string($value)) {
            return '';
        }

        $phone = preg_replace('/[\s.\-()]/', '', $value);
        $phone = preg_replace('/^00/', '+', $phone);

        return preg_match('/^[0-9]{8}$/', $phone) ? '+228'.$phone : $phone;
    }
}
