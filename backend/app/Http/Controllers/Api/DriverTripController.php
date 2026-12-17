<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Booking;
use App\Models\Trip;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class DriverTripController extends Controller
{
    /** Trajets publiés par le conducteur : à venir (les plus proches d'abord) ou passés. */
    public function index(Request $request): JsonResponse
    {
        $past = $request->query('period') === 'past';

        $trips = Trip::where('driver_id', $request->user()->id)
            ->where('departs_at', $past ? '<' : '>=', now())
            ->withSum(['bookings as paid_amount' => fn ($q) => $q->where('status', Booking::PAID)], 'amount')
            ->withSum(['bookings as paid_seats' => fn ($q) => $q->where('status', Booking::PAID)], 'seats')
            ->orderBy('departs_at', $past ? 'desc' : 'asc')
            ->limit(100)
            ->get();

        return response()->json(['trips' => $trips->map(fn (Trip $t) => [
            'id' => $t->id,
            'date' => $t->departs_at->format('Y-m-d'),
            'departure' => $t->departs_at->format('H:i'),
            'from_city' => $t->origin_city,
            'to_city' => $t->destination_city,
            'seats_total' => $t->seats_total,
            'seats_left' => $t->seats_left,
            'booked' => (int) $t->paid_seats,
            'total' => (int) $t->paid_amount,
        ])]);
    }

    /** Passagers ayant payé. Leur code n'est jamais envoyé : il se saisit, il ne se lit pas. */
    public function show(Request $request, Trip $trip): JsonResponse
    {
        $this->own($request, $trip);

        $passengers = $trip->bookings()->where('status', Booking::PAID)->with('user')->orderBy('paid_at')->get();

        return response()->json(['trip' => [
            'id' => $trip->id,
            'date' => $trip->departs_at->format('Y-m-d'),
            'departure' => $trip->departs_at->format('H:i'),
            'from_city' => $trip->origin_city,
            'to_city' => $trip->destination_city,
            'seats_left' => $trip->seats_left,
            'passengers' => $passengers->map(fn (Booking $b) => [
                'id' => $b->id,
                'initials' => Str::upper(Str::substr($b->user->first_name, 0, 1).Str::substr($b->user->last_name, 0, 1)),
                'name' => $b->user->first_name.' '.Str::upper(Str::substr($b->user->last_name, 0, 1)).'.',
                'seats' => $b->seats,
                'phone' => $b->user->phone, // réservation payée : le conducteur peut appeler
                'checked' => $b->checked_at !== null,
            ])->values(),
        ]]);
    }

    /** Au départ, le conducteur saisit le code montré par le passager. */
    public function verify(Request $request, Trip $trip): JsonResponse
    {
        $this->own($request, $trip);

        $data = $request->validate(['code' => ['required', 'string', 'max:12']]);
        $code = Str::upper(trim($data['code']));
        if (! str_starts_with($code, 'TP-')) {
            $code = 'TP-'.$code;
        }

        // Seulement parmi les réservations payées de CE trajet.
        $booking = $trip->bookings()->where('status', Booking::PAID)->where('code', $code)->with('user')->first();
        abort_unless($booking, 422, 'Code inconnu pour ce trajet.');

        $already = $booking->checked_at !== null;
        if (! $already) {
            $booking->forceFill(['checked_at' => now()])->save();
        }

        return response()->json(['passenger' => [
            'id' => $booking->id,
            'initials' => Str::upper(Str::substr($booking->user->first_name, 0, 1).Str::substr($booking->user->last_name, 0, 1)),
            'name' => $booking->user->first_name.' '.Str::upper(Str::substr($booking->user->last_name, 0, 1)).'.',
            'seats' => $booking->seats,
            'already_checked' => $already,
            'checked_count' => $trip->bookings()->where('status', Booking::PAID)->whereNotNull('checked_at')->count(),
            'passengers_count' => $trip->bookings()->where('status', Booking::PAID)->count(),
            'from_city' => $trip->origin_city,
            'to_city' => $trip->destination_city,
        ]]);
    }

    private function own(Request $request, Trip $trip): void
    {
        // Le trajet d'un autre conducteur n'existe pas pour vous.
        abort_unless($trip->driver_id === $request->user()->id, 404);
    }
}
