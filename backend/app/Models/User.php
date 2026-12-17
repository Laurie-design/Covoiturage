<?php

namespace App\Models;

use Database\Factories\UserFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

// is_admin et phone_verified_at ne sont volontairement pas assignables en masse.
#[Fillable(['first_name', 'last_name', 'phone', 'password'])]
#[Hidden(['password', 'remember_token'])]
class User extends Authenticatable
{
    /** @use HasFactory<UserFactory> */
    use HasApiTokens, HasFactory, Notifiable;

    protected $attributes = ['is_admin' => false];

    public function bookings(): HasMany
    {
        return $this->hasMany(Booking::class);
    }

    public function verifications(): HasMany
    {
        return $this->hasMany(Verification::class);
    }

    /** Identité, permis et véhicule approuvés. */
    public function canPublishTrips(): bool
    {
        return $this->verifications()->where('status', Verification::APPROVED)->count() === count(Verification::FILES);
    }

    protected function casts(): array
    {
        return [
            'is_admin' => 'boolean',
            'phone_verified_at' => 'datetime',
            'password' => 'hashed',
        ];
    }
}
