<?php

namespace Database\Seeders;

use App\Models\Trip;
use App\Models\User;
use App\Models\Verification;
use Illuminate\Database\Seeder;
use Illuminate\Support\Str;

/** Trajets fictifs pour essayer la recherche : « php artisan db:seed --class=TripDemoSeeder ». */
class TripDemoSeeder extends Seeder
{
    public function run(): void
    {
        if (! app()->isLocal()) {
            $this->command?->error('Données fictives : environnement local seulement.');

            return;
        }

        $drivers = collect([['Kossi', 'Agbeko', '00000001'], ['Essi', 'Mensah', '00000002'], ['Yao', 'Doe', '00000003'], ['Afi', 'Koffi', '00000004']])
            ->map(function (array $d) {
                // Mot de passe aléatoire : personne ne peut se connecter à ces comptes.
                return User::firstOrCreate(
                    ['phone' => '+228'.$d[2]],
                    ['first_name' => $d[0], 'last_name' => $d[1], 'password' => Str::random(40)],
                );
            });

        // Vérifications fictives approuvées (sans photos) pour le badge et le véhicule.
        foreach ($drivers->values() as $i => $driver) {
            foreach (array_keys(Verification::FILES) as $type) {
                $verification = $driver->verifications()->firstOrNew(['type' => $type]);
                $verification->fill([
                    'files' => [],
                    'details' => $type === 'vehicle' ? ['model' => ['Corolla', 'Yaris', 'RAV4', 'Accent'][$i]] : null,
                ]);
                $verification->forceFill(['status' => Verification::APPROVED, 'submitted_at' => now()])->save();
            }
        }

        Trip::whereIn('driver_id', $drivers->pluck('id'))->delete();

        // départ, durée (min), prix, places, clim, quartier
        $slots = [['07:30', 135, 0, 3, true, 'Adidogomé'], ['10:00', 140, 500, 1, false, 'Agoè'], ['14:30', 135, 200, 2, false, 'Bè'], ['18:00', 140, 500, 4, true, 'Tokoin'], ['21:00', 135, 300, 3, false, 'Agoè']];
        $cities = ['Kpalimé' => 2500, 'Atakpamé' => 3500, 'Kara' => 8000];

        for ($day = 0; $day < 14; $day++) {
            foreach ($cities as $city => $price) {
                foreach ($slots as $i => [$time, $minutes, $extra, $seats, $ac, $place]) {
                    $departure = today()->addDays($day)->setTimeFromTimeString($time);
                    $trip = new Trip([
                        'origin_city' => 'Lomé', 'origin_place' => $place,
                        'destination_city' => $city, 'destination_place' => $city,
                        'departs_at' => $departure,
                        'arrives_at' => $departure->copy()->addMinutes($city === 'Kara' ? $minutes * 3 : $minutes),
                        'price' => $price + $extra, 'seats_left' => $seats, 'air_conditioned' => $ac,
                        'seats_total' => 4, 'luggage' => $i % 2 === 0,
                    ]);
                    $trip->driver_id = $drivers[$i % $drivers->count()]->id;
                    $trip->save();
                }
            }
        }
    }
}
