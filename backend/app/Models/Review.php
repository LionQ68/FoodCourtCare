<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;
use Illuminate\Support\Facades\Cache;

class Review extends Model
{
    use HasFactory, SoftDeletes;

    protected $fillable = ['user_id', 'order_id', 'vendor_id', 'vendor_menu_id', 'rating', 'comment', 'edited_at', 'vendor_reply', 'vendor_replied_at', 'vendor_replied_by', 'moderation_status', 'moderation_note', 'moderated_at', 'moderated_by'];

    protected function casts(): array
    {
        return [
            'edited_at' => 'datetime',
            'vendor_replied_at' => 'datetime',
            'moderated_at' => 'datetime',
        ];
    }

    protected static function booted(): void
    {
        static::saved(fn (Review $review) => static::refreshReviewAggregates($review));
        static::deleted(fn (Review $review) => static::refreshReviewAggregates($review));
        static::restored(fn (Review $review) => static::refreshReviewAggregates($review));
    }

    protected static function refreshReviewAggregates(Review $review): void
    {
        static::syncVendorRating($review->vendor_id);
        Cache::forget('bi_review_analytics_v2');
    }

    public static function syncVendorRating(int $vendorId): void
    {
        $average = static::query()->published()->where('vendor_id', $vendorId)->avg('rating');
        Vendor::query()->whereKey($vendorId)->update([
            'rating' => round((float) ($average ?? 0), 2),
        ]);
    }

    public function user()
    {
        return $this->belongsTo(User::class);
    }

    public function vendor()
    {
        return $this->belongsTo(Vendor::class);
    }

    public function order()
    {
        return $this->belongsTo(Order::class);
    }

    public function menu()
    {
        return $this->belongsTo(VendorMenu::class, 'vendor_menu_id');
    }

    public function repliedBy()
    {
        return $this->belongsTo(User::class, 'vendor_replied_by');
    }

    public function moderatedBy()
    {
        return $this->belongsTo(User::class, 'moderated_by');
    }

    public function scopePublished($query)
    {
        return $query->where('moderation_status', 'published');
    }
}
