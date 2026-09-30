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
        $input = $request->validate([
            'unread' => 'sometimes|boolean', 'page' => 'sometimes|integer|min:1',
            'per_page' => 'sometimes|integer|min:1|max:50',
        ]);
        $query = $request->user()->notifications();
        if ($request->boolean('unread')) {
            $query->whereNull('read_at');
        }

        return NotificationResource::collection($query->latest()->orderByDesc('id')->paginate($input['per_page'] ?? 20))
            ->additional(['success' => true, 'unread_count' => $request->user()->notifications()->whereNull('read_at')->count()]);
    }

    public function unreadCount(Request $request)
    {
        return response()->json(['unread_count' => $request->user()->notifications()->whereNull('read_at')->count()]);
    }

    public function readAll(Request $request)
    {
        $count = $request->user()->notifications()->whereNull('read_at')->update(['read_at' => now()]);

        return response()->json(['success' => true, 'updated_count' => $count]);
    }

    public function read(Request $request, Notification $notification)
    {
        abort_unless((int) $notification->user_id === (int) $request->user()->id, 404);
        Notification::whereKey($notification->id)->whereNull('read_at')->update(['read_at' => now()]);
        $notification->refresh();

        return new NotificationResource($notification);
    }
}
