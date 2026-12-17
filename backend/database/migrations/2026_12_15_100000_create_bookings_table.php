<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('bookings', function (Blueprint $table) {
            $table->id();
            $table->foreignId('trip_id')->constrained()->cascadeOnDelete();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->unsignedTinyInteger('seats');
            $table->unsignedInteger('amount');  // FCFA, calculé par le serveur
            $table->string('method', 10);       // mixx, moov
            $table->string('payer_phone', 12);
            $table->string('status', 10);       // pending, paid, failed
            $table->string('code', 8)->nullable()->unique(); // TP-XXXXX, donné au paiement
            $table->string('idempotency_key', 64);
            $table->timestamp('paid_at')->nullable();
            $table->timestamps();
            $table->unique(['user_id', 'idempotency_key']);
            $table->index(['trip_id', 'user_id', 'status']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('bookings');
    }
};
