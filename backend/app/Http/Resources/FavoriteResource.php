<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class FavoriteResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'user_id' => $this->user_id,
            'menu_id' => $this->vendor_menu_id,
            'menu' => new MenuResource($this->whenLoaded('menu')),
            'created_at' => $this->created_at,
            'updated_at' => $this->updated_at,
        ];
    }
}
