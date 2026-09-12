<?php

namespace App\Http\Resources;

use App\Support\ImagePathNormalizer;
use Illuminate\Http\Resources\Json\JsonResource;

class UserResource extends JsonResource
{
    public function toArray($request): array
    {
        $profilePhoto = ImagePathNormalizer::normalize(
            $this->avatar,
            $request->getSchemeAndHttpHost()
        );

        return [
            'id' => $this->id,
            'name' => $this->name,
            'email' => $this->email,
            'role' => $this->role->name ?? 'User',
            // Keep the stored value available for backward compatibility while
            // clients render the environment-safe normalized URL.
            'avatar' => $this->avatar,
            'profile_photo' => $profilePhoto,
            'created_at' => $this->created_at,
        ];
    }
}
