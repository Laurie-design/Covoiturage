<?php

namespace App\Services\Sms;

use Illuminate\Support\Facades\Log;
use RuntimeException;

/** Simulation : le SMS est écrit dans storage/logs/laravel.log. */
class LogSmsSender implements SmsSender
{
    public function send(string $phone, string $message): void
    {
        // Des codes dans les journaux d'un serveur réel seraient une faille.
        if (app()->isProduction()) {
            throw new RuntimeException('Aucun fournisseur SMS configuré.');
        }

        Log::info("SMS simulé vers {$phone} : {$message}");
    }
}
