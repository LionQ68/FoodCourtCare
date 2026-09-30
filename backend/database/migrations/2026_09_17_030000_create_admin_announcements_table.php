<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('admin_announcements', function (Blueprint $table) {
            $table->id();
            $table->foreignId('admin_id')->constrained('users')->cascadeOnDelete();
            $table->string('target_role', 20);
            $table->string('title', 150);
            $table->text('message');
            $table->timestamps();
            $table->softDeletes();
            $table->index(['admin_id', 'created_at']);
        });

        Schema::table('notifications', function (Blueprint $table) {
            $table->foreignId('admin_announcement_id')
                ->nullable()
                ->after('event_key')
                ->constrained('admin_announcements')
                ->nullOnDelete();
            $table->softDeletes();
        });
    }

    public function down(): void
    {
        Schema::table('notifications', function (Blueprint $table) {
            $table->dropConstrainedForeignId('admin_announcement_id');
            $table->dropSoftDeletes();
        });

        Schema::dropIfExists('admin_announcements');
    }
};
