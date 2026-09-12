<?php

use App\Models\Food;
use App\Services\MenuSearchIndexer;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('food_search_terms', function (Blueprint $table) {
            $table->id();
            $table->foreignId('food_id')->constrained('foods')->cascadeOnDelete();
            $table->string('term', 150);
            $table->string('term_type', 30);
            $table->decimal('weight', 4, 2)->default(1);
            $table->timestamps();
            $table->unique(['food_id', 'term', 'term_type']);
            $table->index(['term', 'term_type']);
        });

        Schema::create('recipe_suggestion_choices', function (Blueprint $table) {
            $table->id();
            $table->foreignId('vendor_id')->constrained('vendors')->cascadeOnDelete();
            $table->string('normalized_menu_name', 191);
            $table->char('lookup_hash', 64);
            $table->string('candidate_key', 191);
            $table->string('candidate_name')->nullable();
            $table->foreignId('recipe_id')->nullable()->constrained('recipes')->nullOnDelete();
            $table->unsignedInteger('selection_count')->default(1);
            $table->timestamp('last_selected_at')->nullable();
            $table->timestamps();
            $table->unique(['vendor_id', 'lookup_hash']);
            $table->index(['vendor_id', 'normalized_menu_name']);
        });

        $indexer = app(MenuSearchIndexer::class);
        Food::query()->chunkById(100, function ($foods) use ($indexer): void {
            foreach ($foods as $food) {
                $indexer->index($food);
            }
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('recipe_suggestion_choices');
        Schema::dropIfExists('food_search_terms');
    }
};
