<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

// status et reviewed_* ne sont volontairement pas assignables en masse.
#[Fillable(['type', 'files', 'details'])]
#[Hidden(['files', 'reviewed_by'])] // les chemins des documents ne sortent jamais
class Verification extends Model
{
    public const PENDING = 'pending';

    public const APPROVED = 'approved';

    public const REJECTED = 'rejected';

    /** Photos attendues pour chaque type de vérification. */
    public const FILES = [
        'identity' => ['front', 'back', 'selfie'],
        'license' => ['front', 'back'],
        'vehicle' => ['photo'],
    ];

    protected function casts(): array
    {
        return [
            'files' => 'array',
            'details' => 'array',
            'reviewed_at' => 'datetime',
            'submitted_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
