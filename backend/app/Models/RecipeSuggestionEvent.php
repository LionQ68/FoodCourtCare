<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class RecipeSuggestionEvent extends Model
{
    protected $fillable = [
        'session_id', 'vendor_id', 'menu_name', 'normalized_menu_name',
        'event_type', 'decision', 'candidate_key', 'semantic_signals', 'metadata',
    ];

    protected function casts(): array
    {
        return ['semantic_signals' => 'array', 'metadata' => 'array'];
    }
}
