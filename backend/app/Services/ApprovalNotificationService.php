<?php

namespace App\Services;

use App\Models\Menu;
use App\Models\User;
use App\Models\Vendor;
use Illuminate\Support\Str;

class ApprovalNotificationService
{
    public function notify(Menu|Vendor $record, string $status, bool $submission = false): void
    {
        $menu = $record instanceof Menu;
        $kind = $menu ? 'menu' : 'vendor';
        $vendor = $menu ? $record->vendor : $record;
        $name = $menu ? ($record->food?->name ?? 'เมนูอาหาร') : $record->name;
        // Call only on an actual transition under the record lock. Each review
        // cycle gets a new key; retried no-op status requests never call here.
        $key = $submission ? "$kind:{$record->id}:submitted" : "$kind:{$record->id}:review:".Str::uuid();
        $data = ['vendor_id' => $vendor->id, 'status' => $status];
        if ($menu) {
            $data['menu_id'] = $record->id;
        }
        $notifications = app(NotificationService::class);
        if ($submission || $status === 'pending') {
            User::where('is_active', true)->whereHas('role', fn ($q) => $q->where('slug', 'admin'))
                ->each(fn ($admin) => $notifications->enqueue($admin, $key, "$kind.submitted",
                    $menu ? 'มีเมนูรออนุมัติ' : 'มีร้านค้ารออนุมัติ', "$name — กรุณาตรวจสอบคำขอ", $data));
        }
        if ($vendor->owner) {
            $label = match ($status) {
                'approved' => 'อนุมัติแล้ว',
                'rejected' => 'ไม่ผ่านการอนุมัติ',
                default => 'อยู่ระหว่างรออนุมัติ',
            };
            $message = "$name — $label";
            if (! $menu && $status === 'rejected' && $vendor->rejection_note) {
                $message .= ' เหตุผล: '.$vendor->rejection_note;
            }
            $event = $notifications->enqueue($vendor->owner, $key, "$kind.$status",
                ($menu ? 'เมนูอาหาร' : 'ร้านค้า').$label, $message, $data);
            $notifications->deliverAfterCommit($event);
        }
    }
}
