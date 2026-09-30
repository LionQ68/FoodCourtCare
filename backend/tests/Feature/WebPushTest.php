<?php

namespace Tests\Feature;

use App\Models\Notification;
use App\Models\User;
use App\Services\AuthService;
use App\Services\WebPushTransport;
use GuzzleHttp\Client;
use GuzzleHttp\Handler\MockHandler;
use GuzzleHttp\HandlerStack;
use GuzzleHttp\Middleware;
use GuzzleHttp\Psr7\Response;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Minishlink\WebPush\VAPID;
use Tests\TestCase;

class WebPushTest extends TestCase
{
    use RefreshDatabase;

    public function test_real_transport_encrypts_with_a_mock_http_client(): void
    {
        if (! @openssl_pkey_new(['curve_name' => 'prime256v1', 'private_key_type' => OPENSSL_KEYTYPE_EC])) {
            $this->markTestSkipped('Set OPENSSL_CONF before starting PHP to run real encryption on XAMPP.');
        }
        $keys = VAPID::createVapidKeys();
        config(['webpush.public_key' => $keys['publicKey'], 'webpush.private_key' => $keys['privateKey'], 'webpush.subject' => 'mailto:test@example.com']);
        $history = [];
        $handler = HandlerStack::create(new MockHandler([new Response(201)]));
        $handler->push(Middleware::history($history));
        $transport = new WebPushTransport(new Client(['handler' => $handler]));
        $result = $transport->send(['endpoint' => 'https://fcm.googleapis.com/fcm/send/test', 'keys' => ['p256dh' => $keys['publicKey'], 'auth' => rtrim(strtr(base64_encode(random_bytes(16)), '+/', '-_'), '=')]], '{"tag":"test"}');
        $this->assertSame('sent', $result);
        $this->assertCount(1, $history);
        $this->assertNotSame('{"tag":"test"}', (string) $history[0]['request']->getBody());
    }

    private function enable(User $user): array
    {
        config(['webpush.public_key' => 'test', 'webpush.private_key' => 'private', 'webpush.subject' => 'mailto:test@example.com']);
        $token = $user->createToken('test');
        $data = ['endpoint' => 'https://fcm.googleapis.com/fcm/send/test', 'keys' => ['p256dh' => base64_encode(str_repeat('a', 65)), 'auth' => base64_encode(str_repeat('b', 16))]];
        $this->withToken($token->plainTextToken)->postJson('/api/notifications/push', $data)->assertOk();

        return $data;
    }

    public function test_subscription_security_and_logout(): void
    {
        $user = User::factory()->create();
        $data = $this->enable($user);
        $this->postJson('/api/notifications/push', $data)->assertOk();
        $this->assertDatabaseCount('web_push_subscriptions', 1);
        $this->assertStringNotContainsString('fcm.googleapis', DB::table('web_push_subscriptions')->value('subscription'));
        $this->postJson('/api/notifications/push', array_replace($data, ['endpoint' => 'https://127.0.0.1/private']))->assertUnprocessable();
        $this->getJson('/api/notifications/push/config')->assertOk()->assertJsonMissing(['private_key' => 'private']);
        app(AuthService::class)->logout($user);
        $this->assertDatabaseCount('web_push_subscriptions', 0);
    }

    public function test_delivery_is_private_retries_and_deduplicates(): void
    {
        $user = User::factory()->create();
        $old = Notification::create(['user_id' => $user->id, 'type' => 'test', 'title' => 'old', 'message' => 'old']);
        $this->enable($user);
        $new = Notification::create(['user_id' => $user->id, 'type' => 'test', 'title' => 'Secret', 'message' => 'Private order']);
        Notification::create(['user_id' => User::factory()->create()->id, 'type' => 'test', 'title' => 'other', 'message' => 'other']);
        $mock = $this->mock(WebPushTransport::class);
        $mock->shouldReceive('send')->once()->withArgs(fn ($sub, $payload) => json_decode($payload, true) === ['tag' => 'fcc-'.$new->id])->andReturn('retry');
        $this->artisan('notifications:push')->assertSuccessful();
        $this->assertDatabaseHas('web_push_deliveries', ['notification_id' => $new->id, 'attempts' => 1, 'status' => 'pending']);
        $this->assertDatabaseMissing('web_push_deliveries', ['notification_id' => $old->id]);
        $this->artisan('notifications:push')->assertSuccessful();
        $this->travel(2)->minutes();
        $mock->shouldReceive('send')->once()->andReturn('sent');
        $this->artisan('notifications:push')->assertSuccessful();
        $this->artisan('notifications:push')->assertSuccessful();
        $this->assertDatabaseCount('web_push_deliveries', 1);
        $this->assertDatabaseHas('web_push_deliveries', ['status' => 'sent', 'attempts' => 2]);
    }

    public function test_expired_subscription_removed_and_revoked_token_not_sent(): void
    {
        $user = User::factory()->create();
        $this->enable($user);
        Notification::create(['user_id' => $user->id, 'type' => 'test', 'title' => 'a', 'message' => 'b']);
        $this->mock(WebPushTransport::class)->shouldReceive('send')->once()->andReturn('expired');
        $this->artisan('notifications:push')->assertSuccessful();
        $this->assertDatabaseCount('web_push_subscriptions', 0);
        $this->enable($user);
        $user->tokens()->delete();
        $this->artisan('notifications:push')->assertSuccessful();
        $this->assertDatabaseCount('web_push_subscriptions', 0);
    }
}
