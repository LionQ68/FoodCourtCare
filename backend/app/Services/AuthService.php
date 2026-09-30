<?php

namespace App\Services;

use App\Models\Role;
use App\Models\User;
use App\Models\WebPushSubscription;
use App\Repositories\Contracts\UserRepositoryInterface;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;

class AuthService extends BaseService
{
    private UserRepositoryInterface $userRepository;

    public function __construct(UserRepositoryInterface $userRepository)
    {
        $this->userRepository = $userRepository;
    }

    public function register(array $data): array
    {
        $role = Role::query()->firstOrCreate(
            ['slug' => 'member'],
            ['name' => 'Member']
        );

        $user = $this->userRepository->create([
            'name' => $data['name'],
            'email' => $data['email'],
            'password' => Hash::make($data['password']),
            'role_id' => $role->id,
        ]);

        $token = $user->createToken('auth_token')->plainTextToken;

        return ['user' => $user, 'token' => $token];
    }

    public function login(array $data): array
    {
        $user = $this->userRepository->findByEmail($data['email']);

        if (! $user || ! Hash::check($data['password'], $user->password)) {
            throw ValidationException::withMessages([
                'email' => ['Invalid credentials.'],
            ]);
        }

        if ($user->hasRole('vendor')) {
            $vendor = $user->vendors()->first();
            if (! $vendor && $user->vendors()->onlyTrashed()->exists()) {
                abort(403, 'Your shop has been moved to trash by the administrator.');
            }
            if ($vendor) {
                if ($vendor->status === 'pending') {
                    abort(403, 'Your shop is waiting for administrator approval.');
                } elseif ($vendor->status === 'rejected') {
                    abort(403, 'Your vendor application has been rejected.');
                }
            }
        }

        $token = $user->createToken('auth_token')->plainTextToken;

        return ['user' => $user, 'token' => $token];
    }

    public function logout(User $user): void
    {
        WebPushSubscription::where('user_id', $user->id)->delete();
        $user->tokens()->delete();
    }
}
