<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Verification;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\ValidationException;

class VerificationController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $mine = $request->user()->verifications()->get()->keyBy('type');

        return response()->json([
            'verifications' => collect(Verification::FILES)
                ->map(fn ($files, $type) => $mine->get($type)?->status ?? 'missing'),
            'can_publish' => $request->user()->canPublishTrips(),
        ]);
    }

    public function store(Request $request, string $type): JsonResponse
    {
        $rules = [];
        foreach (Verification::FILES[$type] as $name) {
            // 2 Mo : l'appli réduit la photo avant l'envoi.
            $rules[$name] = ['required', 'file', 'mimes:jpg,jpeg,png', 'max:2048'];
        }

        if ($type === 'vehicle') {
            $rules += [
                'brand' => ['required', 'string', 'max:40'],
                'model' => ['required', 'string', 'max:40'],
                'plate' => ['required', 'string', 'max:15'],
                'color' => ['required', 'string', 'max:30'],
                'seats' => ['required', 'integer', 'between:1,8'],
            ];
        }

        $data = $request->validate($rules);
        $user = $request->user();
        $this->ensureCanSubmit($user->verifications()->where('type', $type)->first());

        // Disque privé, nom aléatoire : aucune URL publique.
        $files = [];
        foreach (Verification::FILES[$type] as $name) {
            $files[$name] = $request->file($name)->store("verifications/{$user->id}", 'local');
        }

        $details = $type === 'vehicle'
            ? [...collect($data)->only('brand', 'model', 'plate', 'color')->all(), 'seats' => (int) $data['seats']]
            : null;

        try {
            [$verification, $old] = DB::transaction(function () use ($user, $type, $files, $details) {
                $verification = $user->verifications()->where('type', $type)->lockForUpdate()->first();
                $this->ensureCanSubmit($verification);

                $verification ??= $user->verifications()->make(['type' => $type]);
                $old = $verification->files ?? [];
                $verification->fill(['files' => $files, 'details' => $details]);
                $verification->forceFill([
                    'status' => Verification::PENDING,
                    'submitted_at' => now(),
                    'reviewed_by' => null,
                    'reviewed_at' => null,
                ])->save();

                return [$verification, $old];
            });
        } catch (\Throwable $e) {
            Storage::disk('local')->delete(array_values($files));
            throw $e;
        }

        Storage::disk('local')->delete(array_values($old));

        return response()->json(['verification' => $verification], 201);
    }

    private function ensureCanSubmit(?Verification $verification): void
    {
        // Un véhicule approuvé peut être remplacé : il repasse alors en attente.
        $blocked = $verification && ($verification->status === Verification::PENDING
            || ($verification->status === Verification::APPROVED && $verification->type !== 'vehicle'));

        if ($blocked) {
            throw ValidationException::withMessages(['type' => 'Document déjà envoyé ou validé.']);
        }
    }
}
