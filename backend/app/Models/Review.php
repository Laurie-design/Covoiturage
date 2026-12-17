<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

// Aucun champ assignable en masse : tout est fixé par le serveur.
class Review extends Model
{
    public const TAGS = ['punctual', 'careful', 'clean', 'friendly'];

    protected $guarded = ['*'];

    protected function casts(): array
    {
        return ['tags' => 'array', 'rating' => 'integer'];
    }
}
