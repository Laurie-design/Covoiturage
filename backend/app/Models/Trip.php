<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Str;

// driver_id n'est pas assignable en masse : il vient toujours du compte connecté.
#[Fillable(['origin_city', 'origin_place', 'destination_city', 'destination_place', 'departs_at', 'arrives_at', 'price', 'seats_left', 'air_conditioned', 'seats_total', 'luggage', 'non_smoking'])]
class Trip extends Model
{
    protected static function booted(): void
    {
        static::saving(function (Trip $trip) {
            $trip->origin_key = self::cityKey($trip->origin_city);
            $trip->destination_key = self::cityKey($trip->destination_city);
        });
    }

    /** « Kpalimé », « kpalime » et « KPALIMÉ » désignent la même ville. */
    public static function cityKey(string $city): string
    {
        return Str::slug($city);
    }

    public function bookings(): HasMany
    {
        return $this->hasMany(Booking::class);
    }

    public function driver(): BelongsTo
    {
        return $this->belongsTo(User::class, 'driver_id');
    }

    protected function casts(): array
    {
        return [
            'departs_at' => 'datetime',
            'arrives_at' => 'datetime',
            'price' => 'integer',
            'seats_left' => 'integer',
            'air_conditioned' => 'boolean',
            'seats_total' => 'integer',
            'luggage' => 'boolean',
            'non_smoking' => 'boolean',
        ];
    }
}
