<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\OtpChallenge;
use App\Models\User;
use App\Services\OtpService;
use App\Support\Phone;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\Rules\Password;
use Illuminate\Validation\ValidationException;

class AuthController extends Controller
{
    public function __construct(private OtpService $otp) {}

    public function register(Request $request): JsonResponse
    {
        $data = $this->validatePhone($request, [
            'first_name' => ['required', 'string', 'max:60'],
            'last_name' => ['required', 'string', 'max:60'],
            'password' => $this->passwordRules(),
        ]);

        $exists = User::where('phone', $data['phone'])->exists();

        // Le compte n'est créé qu'après confirmation du numéro.
        $token = $this->otp->start(
            OtpChallenge::REGISTER,
            $data['phone'],
            [
                'first_name' => $data['first_name'],
                'last_name' => $data['last_name'],
                'password' => Hash::make($data['password']),
            ],
            sendCode: ! $exists,
            notice: 'TransPorto : ce numéro a déjà un compte. Connectez-vous ou réinitialisez le mot de passe.',
        );

        return response()->json(['verification_token' => $token], 202);
    }

    public function verifyRegistration(Request $request): JsonResponse
    {
        $data = $this->validateCode($request);
        $challenge = $this->otp->verify(OtpChallenge::REGISTER, $data['verification_token'], $data['code']);

        $user = DB::transaction(function () use ($challenge) {
            if (User::where('phone', $challenge->phone)->exists()) {
                throw ValidationException::withMessages(['code' => 'Code invalide ou expiré.']);
            }

            $user = new User([...$challenge->payload, 'phone' => $challenge->phone]);
            $user->phone_verified_at = now();
            $user->save();

            return $user;
        });

        return $this->session($user, 201);
    }

    public function resend(Request $request): JsonResponse
    {
        $data = $request->validate(['verification_token' => ['required', 'string', 'size:64']]);
        $this->otp->resend($data['verification_token']);

        return response()->json(status: 202);
    }

    public function login(Request $request): JsonResponse
    {
        $data = $this->validatePhone($request, ['password' => ['required', 'string', 'max:72']]);

        $user = User::where('phone', $data['phone'])->first();
        // Comparaison faite même sans compte, pour ne pas le révéler par le temps de réponse.
        $valid = Hash::check($data['password'], $user?->password ?? $this->dummyHash());

        if (! $user || ! $valid) {
            throw ValidationException::withMessages(['phone' => 'Numéro ou mot de passe incorrect.']);
        }

        return $this->session($user);
    }

    public function forgotPassword(Request $request): JsonResponse
    {
        $data = $this->validatePhone($request);

        $token = $this->otp->start(
            OtpChallenge::PASSWORD_RESET,
            $data['phone'],
            sendCode: User::where('phone', $data['phone'])->exists(),
        );

        return response()->json(['verification_token' => $token], 202);
    }

    public function resetPassword(Request $request): JsonResponse
    {
        $data = $this->validateCode($request, ['password' => $this->passwordRules()]);
        $challenge = $this->otp->verify(OtpChallenge::PASSWORD_RESET, $data['verification_token'], $data['code']);

        $user = User::where('phone', $challenge->phone)->firstOrFail();
        $user->update(['password' => $data['password']]);
        $user->tokens()->delete(); // déconnecte tous les appareils

        return $this->session($user);
    }

    public function me(Request $request): JsonResponse
    {
        return response()->json(['user' => $request->user()]);
    }

    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()->delete();

        return response()->json(status: 204);
    }

    private function session(User $user, int $status = 200): JsonResponse
    {
        // Jeton plus court pour l'administration.
        $expires = $user->is_admin ? now()->addHours(8) : now()->addDays(30);

        return response()->json([
            'token' => $user->createToken('app', ['*'], $expires)->plainTextToken,
            'user' => $user,
        ], $status);
    }

    private function validatePhone(Request $request, array $rules = []): array
    {
        $request->merge(['phone' => Phone::normalize($request->input('phone'))]);

        return $request->validate(['phone' => ['required', 'regex:'.Phone::PATTERN], ...$rules]);
    }

    private function validateCode(Request $request, array $rules = []): array
    {
        return $request->validate([
            'verification_token' => ['required', 'string', 'size:64'],
            'code' => ['required', 'digits:6'],
            ...$rules,
        ]);
    }

    private function passwordRules(): array
    {
        // 72 octets : au-delà, bcrypt ignore la suite.
        return ['required', 'string', 'max:72', Password::min(8)->letters()->numbers()];
    }

    private function dummyHash(): string
    {
        static $hash;

        return $hash ??= Hash::make('mot-de-passe-inexistant');
    }
}
