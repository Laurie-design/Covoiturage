<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Verification;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\StreamedResponse;

class AdminVerificationController extends Controller
{
    private const USER = 'user:id,first_name,last_name,phone';

    public function index(): JsonResponse
    {
        return response()->json(
            Verification::with(self::USER)
                ->where('status', Verification::PENDING)
                ->orderBy('submitted_at')
                ->paginate(20),
        );
    }

    public function show(Verification $verification): JsonResponse
    {
        return response()->json([
            'verification' => $verification->load(self::USER),
            'files' => array_keys($verification->files),
        ]);
    }

    public function file(Verification $verification, string $name): StreamedResponse
    {
        $path = $verification->files[$name] ?? abort(404);

        return Storage::disk('local')->response($path, headers: [
            'Cache-Control' => 'no-store, private',
            'X-Content-Type-Options' => 'nosniff',
        ]);
    }

    public function approve(Request $request, Verification $verification): JsonResponse
    {
        return $this->review($request, $verification, Verification::APPROVED);
    }

    public function reject(Request $request, Verification $verification): JsonResponse
    {
        return $this->review($request, $verification, Verification::REJECTED);
    }

    private function review(Request $request, Verification $verification, string $status): JsonResponse
    {
        // Mise à jour conditionnelle : un document ne se juge qu'une fois.
        $updated = Verification::whereKey($verification->getKey())
            ->where('status', Verification::PENDING)
            ->update(['status' => $status, 'reviewed_by' => $request->user()->id, 'reviewed_at' => now()]);

        abort_unless($updated, 409, 'Ce document a déjà été traité.');

        return response()->json(['verification' => $verification->refresh()]);
    }
}
