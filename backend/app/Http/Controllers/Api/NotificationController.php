<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\NotificationResource;
use App\Models\Notification;
use Illuminate\Http\Request;

class NotificationController extends Controller
{
    public function index(Request $request)
    {
        return NotificationResource::collection($request->user()->notifications()->latest()->paginate());
    }

    public function read(Notification $notification)
    {
        $notification->update(['read_at' => now()]);

        return new NotificationResource($notification);
    }
}
