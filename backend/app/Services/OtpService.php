<?php

namespace App\Services;

use App\Models\OtpChallenge;
use App\Services\Sms\SmsSender;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class OtpService
{
    private const LIFETIME_MINUTES = 10;

    private const MAX_ATTEMPTS = 5;

    private const SENDS_PER_HOUR = 5;

    public function __construct(private SmsSender $sms) {}

    /**
     * Crée une demande et renvoie son jeton. Avec $sendCode à false, rien n'est
     * envoyé : la réponse reste identique et ne révèle pas si le compte existe.
     */
    public function start(string $purpose, string $phone, ?array $payload = null, bool $sendCode = true, ?string $notice = null): string
    {
        $this->throttle($phone);

        OtpChallenge::where('expires_at', '<', now())->delete();

        $token = Str::random(64);
        $challenge = OtpChallenge::create([
            'token_hash' => hash('sha256', $token),
            'purpose' => $purpose,
            'phone' => $phone,
            'payload' => $payload,
            'expires_at' => now()->addMinutes(self::LIFETIME_MINUTES),
        ]);

        if ($sendCode) {
            $this->sendCode($challenge);
        } elseif ($notice !== null) {
            $this->sms->send($phone, $notice);
        }

        return $token;
    }

    public function resend(string $token): void
    {
        $challenge = $this->find($token);

        if (! $challenge) {
            return;
        }

        $this->throttle($challenge->phone);
        $challenge->expires_at = now()->addMinutes(self::LIFETIME_MINUTES);
        $challenge->attempts = 0;
        $challenge->save();

        if ($challenge->code_hash !== null) {
            $this->sendCode($challenge);
        }
    }

    /** Vérifie le code et consomme la demande (usage unique). */
    public function verify(string $purpose, string $token, string $code): OtpChallenge
    {
        $challenge = $this->find($token);

        if ($challenge && $challenge->purpose === $purpose) {
            // Incrément conditionnel : des essais simultanés ne dépassent pas la limite.
            $allowed = OtpChallenge::whereKey($challenge->id)
                ->where('attempts', '<', self::MAX_ATTEMPTS)
                ->increment('attempts');

            if ($allowed
                && $challenge->code_hash !== null
                && hash_equals($challenge->code_hash, $this->hash($code))
                && OtpChallenge::whereKey($challenge->id)->delete()) {
                return $challenge;
            }
        }

        throw ValidationException::withMessages(['code' => 'Code invalide ou expiré.']);
    }

    private function find(string $token): ?OtpChallenge
    {
        return OtpChallenge::where('token_hash', hash('sha256', $token))
            ->where('expires_at', '>', now())
            ->first();
    }

    private function sendCode(OtpChallenge $challenge): void
    {
        $code = str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);

        $challenge->code_hash = $this->hash($code);
        $challenge->save();

        $this->sms->send($challenge->phone, "TransPorto : votre code est {$code}");
    }

    private function hash(string $code): string
    {
        return hash_hmac('sha256', $code, config('app.key'));
    }

    /** Limite le nombre de SMS par numéro (coût et harcèlement). */
    private function throttle(string $phone): void
    {
        $key = 'otp-send:'.$phone;

        abort_if(
            RateLimiter::tooManyAttempts($key, self::SENDS_PER_HOUR),
            429,
            'Trop de demandes. Réessayez plus tard.'
        );

        RateLimiter::hit($key, 3600);
    }
}
