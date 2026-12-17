<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class OtpChallenge extends Model
{
    public const REGISTER = 'register';

    public const PASSWORD_RESET = 'password_reset';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'payload' => 'encrypted:array',
            'expires_at' => 'datetime',
        ];
    }
}
