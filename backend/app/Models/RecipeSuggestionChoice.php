<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class RecipeSuggestionChoice extends Model
{
    protected $fillable = [
        'vendor_id',
        'normalized_menu_name',
        'lookup_hash',
        'candidate_key',
        'candidate_name',
        'recipe_id',
        'selection_count',
        'last_selected_at',
    ];

    protected function casts(): array
    {
        return [
            'selection_count' => 'integer',
            'last_selected_at' => 'datetime',
        ];
    }

    public function vendor()
    {
        return $this->belongsTo(Vendor::class);
    }

    public function recipe()
    {
        return $this->belongsTo(Recipe::class);
    }
}
