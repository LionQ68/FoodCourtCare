<?php

use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Schedule;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

Schedule::command('kitchen:metrics')->hourly();
Schedule::command('notifications:deliver')->everyMinute()->withoutOverlapping();
Schedule::command('notifications:push')->everyMinute()->withoutOverlapping();
