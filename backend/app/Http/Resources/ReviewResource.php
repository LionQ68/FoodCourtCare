<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ReviewResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'user_id' => $this->user_id,
            'order_id' => $this->order_id,
            'vendor_id' => $this->vendor_id,
            'menu_id' => $this->vendor_menu_id,
            'rating' => $this->rating,
            'comment' => $this->comment,
            'is_edited' => $this->edited_at !== null,
            'edited_at' => $this->edited_at,
            'vendor_reply' => $this->vendor_reply,
            'vendor_replied_at' => $this->vendor_replied_at,
            'menu' => new MenuResource($this->whenLoaded('menu')),
            'vendor' => new VendorResource($this->whenLoaded('vendor')),
            'user' => $this->whenLoaded('user', fn () => [
                'id' => $this->user->id,
                'name' => $this->user->name,
                'avatar' => $this->user->avatar,
            ]),
            'order' => $this->whenLoaded('order', fn () => [
                'id' => $this->order->id,
                'order_number' => $this->order->order_number,
            ]),
            $this->mergeWhen($request->user()?->role?->slug === 'admin', [
                'moderation_status' => $this->moderation_status,
                'moderation_note' => $this->moderation_note,
                'moderated_at' => $this->moderated_at,
                'deleted_at' => $this->deleted_at,
            ]),
            'created_at' => $this->created_at,
            'updated_at' => $this->updated_at,
        ];
    }
}
