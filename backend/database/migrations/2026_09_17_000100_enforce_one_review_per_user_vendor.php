<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        $duplicateGroups = DB::table('reviews')
            ->select('user_id', 'vendor_id')
            ->groupBy('user_id', 'vendor_id')
            ->havingRaw('COUNT(*) > 1')
            ->get();

        foreach ($duplicateGroups as $group) {
            $reviews = DB::table('reviews')
                ->where('user_id', $group->user_id)
                ->where('vendor_id', $group->vendor_id)
                ->orderByRaw('CASE WHEN deleted_at IS NULL THEN 0 ELSE 1 END')
                ->orderByDesc('updated_at')
                ->orderByDesc('id')
                ->pluck('id');

            DB::table('reviews')->whereIn('id', $reviews->skip(1)->values()->all())->delete();
        }

        Schema::table('reviews', function (Blueprint $table) {
            $table->unique(['user_id', 'vendor_id'], 'reviews_user_vendor_unique');
        });

        DB::table('vendors')->select('id')->orderBy('id')->each(function ($vendor) {
            $average = DB::table('reviews')
                ->where('vendor_id', $vendor->id)
                ->whereNull('deleted_at')
                ->where('moderation_status', 'published')
                ->avg('rating');
            DB::table('vendors')->where('id', $vendor->id)->update([
                'rating' => round((float) ($average ?? 0), 2),
            ]);
        });
    }

    public function down(): void
    {
        Schema::table('reviews', function (Blueprint $table) {
            $table->dropUnique('reviews_user_vendor_unique');
        });
    }
};
