<?php

namespace App\Services\Payments;

interface PaymentGateway
{
    /** Débite le numéro Mobile Money. Renvoie false si le paiement est refusé. */
    public function charge(string $method, string $phone, int $amount, string $reference): bool;
}
