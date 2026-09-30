<?php

namespace App\Console\Commands;

use App\Models\Notification;
use App\Models\WebPushSubscription;
use App\Services\WebPushTransport;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\PersonalAccessToken;

class DeliverWebPush extends Command
{
    protected $signature = 'notifications:push';

    protected $description = 'Deliver generic opt-in browser push notifications';

    public function handle(): int
    {
        $lock = Cache::lock('notifications:webpush-delivery', 3600);
        if (! $lock->get()) {
            return self::SUCCESS;
        }
        try {
            return $this->deliver();
        } finally {
            $lock->release();
        }
    }

    private function deliver(): int
    {
        if (! config('webpush.private_key') || ! config('webpush.public_key') || ! config('webpush.subject')) {
            return self::SUCCESS;
        }
        $push = app(WebPushTransport::class);
        foreach (WebPushSubscription::cursor() as $sub) {
            $token = PersonalAccessToken::find($sub->token_id);
            if (! $token || (int) $token->tokenable_id !== (int) $sub->user_id || ($token->expires_at && $token->expires_at->isPast())) {
                $sub->delete();

                continue;
            }
            foreach (Notification::where('user_id', $sub->user_id)->where('id', '>', $sub->start_id)->whereNull('read_at')->where('created_at', '>=', now()->subDay())->orderBy('id')->limit(100)->get() as $notice) {
                DB::table('web_push_deliveries')->insertOrIgnore(['subscription_id' => $sub->id, 'notification_id' => $notice->id, 'available_at' => now(), 'created_at' => now(), 'updated_at' => now()]);
            }
            foreach (DB::table('web_push_deliveries')->where('subscription_id', $sub->id)->where('status', 'pending')->where('attempts', '<', 5)->where('available_at', '<=', now())->limit(100)->get() as $delivery) {
                $notice = Notification::find($delivery->notification_id);
                if (! $notice || $notice->read_at || $notice->created_at->lt(now()->subDay())) {
                    DB::table('web_push_deliveries')->where('id', $delivery->id)->update(['status' => 'skipped']);

                    continue;
                }
                try {
                    $result = $push->send($sub->subscription, json_encode(['tag' => 'fcc-'.$notice->id]));
                    if ($result === 'expired') {
                        $sub->delete();
                        break;
                    }
                    $sent = $result === 'sent';
                } catch (\Throwable) {
                    $sent = false;
                }
                DB::table('web_push_deliveries')->where('id', $delivery->id)->update(['status' => $sent ? 'sent' : 'pending', 'attempts' => $delivery->attempts + 1,
                    'available_at' => now()->addMinutes(2 ** $delivery->attempts), 'updated_at' => now()]);
            }
            // Advance scan cursor past rows already materialized; retries remain in delivery table.
            $max = DB::table('web_push_deliveries')->where('subscription_id', $sub->id)->max('notification_id');
            if ($max && $sub->exists) {
                $sub->update(['start_id' => max($sub->start_id, $max)]);
            }
        }

        return self::SUCCESS;
    }
}
