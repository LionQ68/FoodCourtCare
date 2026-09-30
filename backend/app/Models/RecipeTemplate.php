<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;

class RecipeTemplate extends Model
{
    use SoftDeletes;

    protected $fillable = [
        'key', 'label', 'menu_group', 'name_pattern', 'aliases', 'semantic_tags',
        'prefer_minced_pork', 'version', 'status', 'is_active',
        'created_by', 'reviewed_by', 'reviewed_at', 'review_note',
    ];

    protected function casts(): array
    {
        return [
            'aliases' => 'array',
            'semantic_tags' => 'array',
            'prefer_minced_pork' => 'boolean',
            'version' => 'integer',
            'is_active' => 'boolean',
            'reviewed_at' => 'datetime',
            'deleted_at' => 'datetime',
        ];
    }

    public function ingredients()
    {
        return $this->hasMany(RecipeTemplateIngredient::class)->orderBy('sort_order');
    }

    public function reviewer()
    {
        return $this->belongsTo(User::class, 'reviewed_by');
    }
}
