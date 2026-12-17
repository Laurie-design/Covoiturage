<?php

namespace App\Services\Payments;

use RuntimeException;

/** Simulation : le paiement réussit, sauf pour un numéro finissant par 0000. */
class SimulatedGateway implements PaymentGateway
{
    public function charge(string $method, string $phone, int $amount, string $reference): bool
    {
        // Un faux paiement réussi sur un serveur réel serait une faille.
        if (app()->isProduction()) {
            throw new RuntimeException('Aucun agrégateur de paiement configuré.');
        }

        return ! str_ends_with($phone, '0000');
    }
}
