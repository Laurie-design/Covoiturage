<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Booking;
use App\Models\Trip;
use App\Models\Verification;
use App\Services\Payments\PaymentGateway;
use App\Support\Phone;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class BookingController extends Controller
{
    private const ALPHABET = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789'; // sans I, L, O, 0, 1

    public function __construct(private PaymentGateway $gateway) {}

    public function store(Request $request, Trip $trip): JsonResponse
    {
        $request->merge(['payer_phone' => Phone::normalize($request->input('payer_phone'))]);
        $data = $request->validate([
            'method' => ['required', 'in:mixx,moov'],
            'payer_phone' => ['required', 'regex:'.Phone::PATTERN],
            'seats' => ['sometimes', 'integer', 'between:1,8'],
            'idempotency_key' => ['required', 'string', 'between:16,64'],
        ]);
        $user = $request->user();

        // Même clé : c'est le même envoi répété (double appui, coupure réseau).
        $previous = $user->bookings()->where('idempotency_key', $data['idempotency_key'])->first();
        if ($previous) {
            return $this->respond($previous, 200);
        }

        // Contrôlé ici, jamais seulement dans l'appli.
        abort_unless(
            $user->verifications()->where('type', 'identity')->where('status', Verification::APPROVED)->exists(),
            403,
            "Vérifiez d'abord votre identité."
        );

        $booking = DB::transaction(function () use ($data, $trip, $user) {
            $trip = Trip::whereKey($trip->id)->lockForUpdate()->firstOrFail();
            $seats = $data['seats'] ?? 1;

            $this->refuse($trip->driver_id === $user->id, 'Vous ne pouvez pas réserver votre propre trajet.');
            $this->refuse($trip->departs_at->isPast(), 'Ce trajet est déjà parti.');
            $this->refuse($trip->seats_left < $seats, 'Plus assez de places.');
            $this->refuse(
                $trip->bookings()->where('user_id', $user->id)->whereIn('status', [Booking::PENDING, Booking::PAID])->exists(),
                'Vous avez déjà réservé ce trajet.'
            );

            // Les places sont retenues pendant le paiement.
            $trip->decrement('seats_left', $seats);

            $booking = new Booking;
            $booking->forceFill([
                'trip_id' => $trip->id,
                'user_id' => $user->id,
                'seats' => $seats,
                'amount' => $trip->price * $seats, // jamais lu depuis la requête
                'method' => $data['method'],
                'payer_phone' => $data['payer_phone'],
                'status' => Booking::PENDING,
                'idempotency_key' => $data['idempotency_key'],
            ])->save();

            return $booking;
        });

        try {
            $paid = $this->gateway->charge($booking->method, $booking->payer_phone, $booking->amount, 'booking-'.$booking->id);
        } catch (\Throwable $e) {
            $this->release($booking);
            throw $e;
        }

        if (! $paid) {
            $this->release($booking);
            throw ValidationException::withMessages(['payer_phone' => 'Paiement refusé.']);
        }

        $booking->forceFill(['status' => Booking::PAID, 'paid_at' => now(), 'code' => $this->newCode()])->save();

        return $this->respond($booking, 201);
    }

    /** Réservations payées du passager : à venir (les plus proches d'abord) ou passées. */
    public function index(Request $request): JsonResponse
    {
        $past = $request->query('period') === 'past';

        $bookings = $request->user()->bookings()
            ->where('status', Booking::PAID)
            ->whereHas('trip', fn ($q) => $q->where('departs_at', $past ? '<' : '>=', now()))
            ->with('trip.driver')
            ->withExists('review')
            ->latest('id')
            ->limit(100)
            ->get()
            ->sortBy(fn (Booking $b) => ($past ? -1 : 1) * $b->trip->departs_at->timestamp)
            ->values();

        return response()->json([
            'bookings' => $bookings->map(fn (Booking $b) => $this->payload($b)),
        ]);
    }

    public function show(Request $request, Booking $booking): JsonResponse
    {
        abort_unless($booking->user_id === $request->user()->id, 404);

        return $this->respond($booking, 200);
    }

    private function refuse(bool $condition, string $message): void
    {
        if ($condition) {
            abort(409, $message);
        }
    }

    /** Paiement échoué : les places retenues sont rendues. */
    private function release(Booking $booking): void
    {
        DB::transaction(function () use ($booking) {
            $updated = Booking::whereKey($booking->id)->where('status', Booking::PENDING)->update(['status' => Booking::FAILED]);

            if ($updated) {
                Trip::whereKey($booking->trip_id)->increment('seats_left', $booking->seats);
            }
        });
    }

    private function newCode(): string
    {
        for ($i = 0; $i < 10; $i++) {
            $code = 'TP-'.collect(range(1, 5))->map(fn () => self::ALPHABET[random_int(0, strlen(self::ALPHABET) - 1)])->implode('');

            if (! Booking::where('code', $code)->exists()) {
                return $code;
            }
        }

        throw new \RuntimeException('Code de réservation introuvable.');
    }

    /** Le numéro du conducteur n'apparaît qu'ici, une fois la réservation payée. */
    private function respond(Booking $booking, int $status): JsonResponse
    {
        return response()->json(['booking' => $this->payload($booking)], $status);
    }

    private function payload(Booking $booking): array
    {
        $booking->loadMissing('trip.driver');
        $trip = $booking->trip;
        $paid = $booking->status === Booking::PAID;

        return [
            'id' => $booking->id,
            'method' => $booking->method,
            'reviewed' => (bool) ($booking->review_exists ?? $booking->review()->exists()),
            'departs_at' => $trip->departs_at->toIso8601String(),
            'initials' => Str::upper(Str::substr($trip->driver->first_name, 0, 1).Str::substr($trip->driver->last_name, 0, 1)),
            'status' => $booking->status,
            'code' => $booking->code,
            'seats' => $booking->seats,
            'amount' => $booking->amount,
            'from_city' => $trip->origin_city,
            'to_city' => $trip->destination_city,
            'departure' => $trip->departs_at->format('H:i'),
            'arrival' => $trip->arrives_at->format('H:i'),
            'date' => $trip->departs_at->format('Y-m-d'),
            'driver' => $trip->driver->first_name.' '.Str::upper(Str::substr($trip->driver->last_name, 0, 1)).'.',
            'driver_phone' => $paid ? $trip->driver->phone : null,
        ];
    }
}
