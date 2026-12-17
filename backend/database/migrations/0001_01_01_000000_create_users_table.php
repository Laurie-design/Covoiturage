<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('users', function (Blueprint $table) {
            $table->id();
            $table->string('first_name', 60);
            $table->string('last_name', 60);
            $table->string('phone', 12)->unique(); // +228XXXXXXXX
            $table->string('password');
            $table->boolean('is_admin')->default(false);
            $table->timestamp('phone_verified_at')->nullable();
            $table->rememberToken();
            $table->timestamps();
        });

        // Codes SMS en attente (inscription et mot de passe oublié).
        Schema::create('otp_challenges', function (Blueprint $table) {
            $table->id();
            $table->string('token_hash', 64)->unique(); // jeton remis à l'appli qui a fait la demande
            $table->string('purpose', 20);
            $table->string('phone', 12)->index();
            $table->string('code_hash', 64)->nullable(); // null : aucun code envoyé
            $table->text('payload')->nullable();         // inscription en attente, chiffrée
            $table->unsignedTinyInteger('attempts')->default(0);
            $table->timestamp('expires_at');
            $table->timestamps();
        });

        Schema::create('sessions', function (Blueprint $table) {
            $table->string('id')->primary();
            $table->foreignId('user_id')->nullable()->index();
            $table->string('ip_address', 45)->nullable();
            $table->text('user_agent')->nullable();
            $table->longText('payload');
            $table->integer('last_activity')->index();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('users');
        Schema::dropIfExists('otp_challenges');
        Schema::dropIfExists('sessions');
    }
};
