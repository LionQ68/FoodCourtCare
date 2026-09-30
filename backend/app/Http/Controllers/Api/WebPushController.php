<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\WebPushSubscription;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class WebPushController extends Controller
{
    public function config()
    {
        return response()->json(['public_key' => config('webpush.public_key'),
            'enabled' => (bool) (config('webpush.public_key') && config('webpush.private_key') && config('webpush.subject'))]);
    }

    public function store(Request $request)
    {
        abort_unless(config('webpush.public_key') && config('webpush.private_key') && config('webpush.subject'), 503, 'Push ยังไม่ได้ตั้งค่าฝั่งเซิร์ฟเวอร์');
        $data = $request->validate(['endpoint' => 'required|url:https|max:2048',
            'keys.p256dh' => 'required|string|max:100', 'keys.auth' => 'required|string|max:100']);
        $url = parse_url($data['endpoint']);
        abort_if(preg_match('/[\x00-\x20\\\\]/', $data['endpoint']), 422);
        $host = strtolower($url['host'] ?? '');
        $allowed = in_array($host, ['fcm.googleapis.com', 'updates.push.services.mozilla.com', 'web.push.apple.com'], true)
            || str_ends_with($host, '.push.services.mozilla.com') || str_ends_with($host, '.notify.windows.com');
        abort_unless($allowed && ! isset($url['user']) && ! isset($url['pass']) && ! isset($url['fragment']) && ($url['port'] ?? 443) === 443, 422);
        foreach (['p256dh' => 65, 'auth' => 16] as $key => $length) {
            $decoded = base64_decode(strtr($data['keys'][$key], '-_', '+/'), true);
            abort_unless($decoded !== false && strlen($decoded) === $length, 422);
        }
        $token = $request->user()->currentAccessToken();
        abort_unless($token?->id, 401);
        DB::transaction(function () use ($request, $data, $token) {
            $hash = hash('sha256', $data['endpoint']);
            $existing = WebPushSubscription::where('endpoint_hash', $hash)->lockForUpdate()->first();
            if ($existing && ((int) $existing->user_id !== $request->user()->id || (int) $existing->token_id !== $token->id)) {
                $existing->delete();
                $existing = null;
            }
            if (! $existing) {
                WebPushSubscription::create(['user_id' => $request->user()->id, 'token_id' => $token->id,
                    'endpoint_hash' => $hash, 'subscription' => $data,
                    'start_id' => $request->user()->notifications()->max('id') ?? 0]);
            } else {
                $existing->update(['subscription' => $data]);
            }
        });

        return response()->json(['success' => true]);
    }

    public function destroy(Request $request)
    {
        $data = $request->validate(['endpoint' => 'required|string|max:2048']);
        WebPushSubscription::where('user_id', $request->user()->id)->where('endpoint_hash', hash('sha256', $data['endpoint']))->delete();

        return response()->json(['success' => true]);
    }
}
