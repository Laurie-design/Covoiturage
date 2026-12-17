<?php

return [
    'required' => 'Le champ :attribute est obligatoire.',
    'string' => 'Le champ :attribute est invalide.',
    'regex' => 'Le format du champ :attribute est invalide.',
    'digits' => 'Le champ :attribute doit contenir :digits chiffres.',
    'size' => ['string' => 'Le champ :attribute est invalide.'],
    'max' => ['string' => 'Le champ :attribute ne doit pas dépasser :max caractères.'],
    'min' => ['string' => 'Le champ :attribute doit contenir au moins :min caractères.'],
    'unique' => 'Ce :attribute est déjà utilisé.',
    'password' => [
        'letters' => 'Le mot de passe doit contenir au moins une lettre.',
        'numbers' => 'Le mot de passe doit contenir au moins un chiffre.',
    ],
    'attributes' => [
        'first_name' => 'prénom',
        'last_name' => 'nom',
        'phone' => 'numéro de téléphone',
        'password' => 'mot de passe',
        'code' => 'code',
    ],
];
