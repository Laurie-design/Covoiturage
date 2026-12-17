<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Booking;
use App\Models\Review;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class ReviewController extends Controller
{
    /** Le passager note le conducteur, une fois le trajet fait. */
    public function store(Request $request, Booking $booking): JsonResponse
    {
        // Le trajet d'un autre n'existe pas pour vous.
        abort_unless($booking->user_id === $request->user()->id, 404);

        $data = $request->validate([
            'rating' => ['required', 'integer', 'between:1,5'],
            'tags' => ['sometimes', 'array', 'max:4'],
            'tags.*' => ['string', Rule::in(Review::TAGS), 'distinct'],
            'comment' => ['nullable', 'string', 'max:300'],
        ]);

        $booking->load('trip');
        abort_unless($booking->status === Booking::PAID, 409, 'Réservation non payée.');
        abort_unless($booking->trip->departs_at->isPast(), 409, "Le trajet n'a pas encore eu lieu.");

        // L'index unique garantit l'avis unique même si deux requêtes se croisent.
        abort_if(Review::where('booking_id', $booking->id)->exists(), 409, 'Déjà noté.');

        $review = new Review;
        $review->forceFill([
            'booking_id' => $booking->id,
            'reviewer_id' => $request->user()->id,
            'driver_id' => $booking->trip->driver_id,
            'rating' => $data['rating'],
            'tags' => array_values($data['tags'] ?? []),
            'comment' => filled($data['comment'] ?? null) ? trim(strip_tags($data['comment'])) : null,
        ])->save();

        return response()->json(['review' => ['rating' => $review->rating]], 201);
    }
}
