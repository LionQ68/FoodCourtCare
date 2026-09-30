<?php

namespace App\Services;

use App\Models\AdminAnnouncement;
use App\Models\Notification;
use App\Models\User;

class AdminAnnouncementService
{
    public function syncRecipients(AdminAnnouncement $announcement): void
    {
        $roles = $announcement->target_role === 'all'
            ? ['member', 'vendor']
            : [$announcement->target_role];

        $recipientIds = User::query()
            ->where('is_active', true)
            ->whereHas('role', fn ($query) => $query->whereIn('slug', $roles))
            ->pluck('id');

        Notification::withTrashed()
            ->where('admin_announcement_id', $announcement->id)
            ->whereNotIn('user_id', $recipientIds)
            ->get()
            ->each(fn (Notification $notification) => $notification->forceDelete());

        foreach ($recipientIds as $userId) {
            $notification = Notification::withTrashed()->firstOrNew([
                'admin_announcement_id' => $announcement->id,
                'user_id' => $userId,
            ]);
            $notification->fill([
                'type' => 'admin.announcement',
                'title' => $announcement->title,
                'message' => $announcement->message,
                'data' => [
                    'admin_announcement_id' => $announcement->id,
                    'target_role' => $announcement->target_role,
                ],
                'event_key' => hash('sha256', "admin-announcement:{$announcement->id}:user:{$userId}"),
            ]);
            $notification->deleted_at = null;
            $notification->save();
        }
    }

    public function deleteRecipients(AdminAnnouncement $announcement): void
    {
        Notification::query()
            ->where('admin_announcement_id', $announcement->id)
            ->delete();
    }
}
