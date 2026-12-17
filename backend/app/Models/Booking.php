<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasOne;

// Aucun champ assignable en masse : tout est fixé par le serveur.
class Booking extends Model
{
    public const PENDING = 'pending';

    public const PAID = 'paid';

    public const FAILED = 'failed';

    protected $guarded = ['*'];

    public function trip(): BelongsTo
    {
        return $this->belongsTo(Trip::class);
    }

    public function review(): HasOne
    {
        return $this->hasOne(Review::class);
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    protected function casts(): array
    {
        return ['paid_at' => 'datetime', 'seats' => 'integer', 'amount' => 'integer'];
    }
}
