<?php

use App\Models\User;
use App\Support\Phone;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Validator;
use Illuminate\Validation\Rules\Password;

// Seul moyen de créer un administrateur : aucun compte par défaut.
Artisan::command('admin:create', function () {
    $data = [
        'first_name' => $this->ask('Prénom'),
        'last_name' => $this->ask('Nom'),
        'phone' => Phone::normalize($this->ask('Téléphone (+228)')),
        'password' => $this->secret('Mot de passe (12 caractères minimum)'),
    ];

    $validator = Validator::make($data, [
        'first_name' => ['required', 'max:60'],
        'last_name' => ['required', 'max:60'],
        'phone' => ['required', 'regex:'.Phone::PATTERN, 'unique:users,phone'],
        'password' => ['required', 'max:72', Password::min(12)->letters()->numbers()],
    ]);

    if ($validator->fails()) {
        foreach ($validator->errors()->all() as $error) {
            $this->error($error);
        }

        return 1;
    }

    $user = new User($data);
    $user->is_admin = true;
    $user->phone_verified_at = now();
    $user->save();

    $this->info('Administrateur créé.');
})->purpose('Créer un compte administrateur');

// Essais sans écran admin. N'existe pas hors de l'environnement local.
if (app()->isLocal()) {
    Artisan::command('verifications:approve {phone}', function (string $phone) {
        $user = User::where('phone', Phone::normalize($phone))->first();

        if (! $user) {
            $this->error('Aucun compte avec ce numéro.');

            return 1;
        }

        $count = $user->verifications()->where('status', 'pending')
            ->update(['status' => 'approved', 'reviewed_at' => now()]);

        $this->info("{$count} document(s) approuvé(s).");
    })->purpose('Approuver les documents en attente (local seulement)');
}
