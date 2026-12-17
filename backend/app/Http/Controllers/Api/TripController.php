<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Trip;
use App\Models\Verification;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Str;

class TripController extends Controller
{
    /** Recherche ouverte à tout compte : l'identité ne sera exigée qu'à la réservation. */
    /** Un conducteur dont les trois documents sont validés publie un trajet. */
    public function store(Request $request): JsonResponse
    {
        $user = $request->user();
        abort_unless($user->canPublishTrips(), 403, "Faites d'abord valider vos documents.");

        $data = $request->validate([
            'origin_city' => ['required', 'string', 'max:60'],
            'origin_place' => ['required', 'string', 'max:60'],
            'destination_city' => ['required', 'string', 'max:60'],
            'destination_place' => ['required', 'string', 'max:60'],
            'departs_at' => ['required', 'date_format:Y-m-d H:i', 'after:now'],
            'arrives_at' => ['required', 'date_format:Y-m-d H:i', 'after:departs_at'],
            'seats' => ['required', 'integer', 'between:1,8'],
            'price' => ['required', 'integer', 'between:100,200000'],
            'air_conditioned' => ['sometimes', 'boolean'],
            'luggage' => ['sometimes', 'boolean'],
            'non_smoking' => ['sometimes', 'boolean'],
        ]);

        // Jamais plus de places que le véhicule validé n'en a.
        $vehicleSeats = (int) ($user->verifications()->where('type', 'vehicle')->value('details')['seats'] ?? 0);
        abort_if($data['seats'] > $vehicleSeats, 422, "Votre véhicule a {$vehicleSeats} places.");

        abort_if(
            Trip::where('driver_id', $user->id)->where('departs_at', Carbon::createFromFormat('Y-m-d H:i', $data['departs_at'])->startOfMinute())->exists(),
            409,
            'Vous avez déjà un trajet à cette heure.'
        );

        $trip = new Trip;
        $trip->forceFill([
            'driver_id' => $user->id,
            'origin_city' => trim($data['origin_city']),
            'origin_place' => trim($data['origin_place']),
            'destination_city' => trim($data['destination_city']),
            'destination_place' => trim($data['destination_place']),
            'departs_at' => $data['departs_at'],
            'arrives_at' => $data['arrives_at'],
            'price' => $data['price'],
            'seats_total' => $data['seats'],
            'seats_left' => $data['seats'],
            'air_conditioned' => $request->boolean('air_conditioned'),
            'luggage' => $request->boolean('luggage'),
            'non_smoking' => $request->boolean('non_smoking'),
        ])->save();

        return response()->json(['trip' => ['id' => $trip->id]], 201);
    }

    public function index(Request $request): JsonResponse
    {
        $data = $request->validate([
            'from' => ['required', 'string', 'max:60'],
            'to' => ['required', 'string', 'max:60'],
            'date' => ['required', 'date_format:Y-m-d', 'after_or_equal:today'],
            'seats' => ['sometimes', 'integer', 'between:1,8'],
            'sort' => ['sometimes', 'in:price,time'],
            'ac' => ['sometimes', 'boolean'],
        ]);

        $day = Carbon::createFromFormat('Y-m-d', $data['date'])->startOfDay();

        $trips = Trip::with('driver')
            ->where('origin_key', Trip::cityKey($data['from']))
            ->where('destination_key', Trip::cityKey($data['to']))
            // Jamais un trajet déjà parti.
            ->whereBetween('departs_at', [$day->max(now()), $day->copy()->endOfDay()])
            ->where('seats_left', '>=', $data['seats'] ?? 1)
            ->when($request->boolean('ac'), fn ($query) => $query->where('air_conditioned', true))
            ->orderBy(($data['sort'] ?? 'price') === 'price' ? 'price' : 'departs_at')
            ->orderBy('departs_at')
            ->limit(50)
            ->get();

        return response()->json(['trips' => $trips->map($this->summary(...))]);
    }

    public function show(Request $request, Trip $trip): JsonResponse
    {
        abort_if($trip->departs_at->isPast(), 404, 'Trajet introuvable.');

        $vehicle = $trip->driver->verifications()
            ->where('type', 'vehicle')
            ->where('status', Verification::APPROVED)
            ->first();

        return response()->json([
            'trip' => [
                ...$this->summary($trip),
                'from_city' => $trip->origin_city,
                'to_city' => $trip->destination_city,
                'date' => $trip->departs_at->format('Y-m-d'),
                'seats_total' => $trip->seats_total,
                'luggage' => $trip->luggage,
                'car' => $vehicle?->details['model'] ?? null,
                'driver_verified' => $trip->driver->canPublishTrips(),
            ],
            // Informatif pour l'écran : la réservation devra le revérifier elle-même.
            'can_book' => $request->user()->verifications()
                ->where('type', 'identity')
                ->where('status', Verification::APPROVED)
                ->exists(),
        ]);
    }

    /** Seules ces informations sortent : ni téléphone ni nom complet du conducteur. */
    private function summary(Trip $trip): array
    {
        $first = $trip->driver->first_name;
        $last = Str::upper(Str::substr($trip->driver->last_name, 0, 1));

        return [
            'id' => $trip->id,
            'from' => $trip->origin_place,
            'to' => $trip->destination_place,
            'departure' => $trip->departs_at->format('H:i'),
            'arrival' => $trip->arrives_at->format('H:i'),
            'price' => $trip->price,
            'seats_left' => $trip->seats_left,
            'air_conditioned' => $trip->air_conditioned,
            'driver' => "{$first} {$last}.",
            'initials' => Str::upper(Str::substr($first, 0, 1)).$last,
        ];
    }
}
