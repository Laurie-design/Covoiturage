<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Booking;
use App\Models\Review;
use App\Models\Verification;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class ProfileController extends Controller
{
    /** Ce que l'écran Profil affiche : rien de plus que le nécessaire. */
    public function show(Request $request): JsonResponse
    {
        $user = $request->user();

        return response()->json(['profile' => [
            'name' => $user->first_name.' '.$user->last_name,
            'initials' => Str::upper(Str::substr($user->first_name, 0, 1).Str::substr($user->last_name, 0, 1)),
            'verified' => $user->verifications()->where('type', 'identity')->where('status', Verification::APPROVED)->exists(),
            'rating' => ($avg = Review::where('driver_id', $user->id)->avg('rating')) ? round($avg, 1) : null,
            'driver' => $user->canPublishTrips(),
            'trips' => $user->bookings()->where('status', Booking::PAID)->count(),
        ]]);
    }
}
