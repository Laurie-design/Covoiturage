<?php

namespace App\Providers;

use App\Services\Payments\PaymentGateway;
use App\Services\Payments\SimulatedGateway;
use App\Services\Sms\LogSmsSender;
use App\Services\Sms\SmsSender;
use App\Support\Phone;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->bind(SmsSender::class, LogSmsSender::class);
        $this->app->bind(PaymentGateway::class, SimulatedGateway::class);
    }

    public function boot(): void
    {
        RateLimiter::for('auth', fn (Request $request) => Limit::perMinute(20)->by($request->ip()));

        // Essais de mot de passe : par numéro et appareil, puis par numéro seul.
        RateLimiter::for('login', function (Request $request) {
            $phone = Phone::normalize($request->input('phone'));

            return [
                Limit::perMinute(20)->by('ip:'.$request->ip()),
                Limit::perMinute(5)->by('pair:'.$phone.'|'.$request->ip()),
                Limit::perHour(30)->by('phone:'.$phone),
            ];
        });
    }
}
