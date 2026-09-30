<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\DB;

class IngredientSourceReference extends Model
{
    use HasFactory;

    protected $fillable = [
        'ingredient_id',
        'nutrition_source_id',
        'source_record_id',
        'reference_name',
        'reference_name_th',
        'dataset_name',
        'dataset_version',
        'source_url',
        'reference_basis_amount',
        'reference_basis_unit',
        'verification_status',
        'is_primary',
        'verified_at',
        'metadata',
    ];

    protected function casts(): array
    {
        return [
            'reference_basis_amount' => 'decimal:3',
            'is_primary' => 'boolean',
            'verified_at' => 'datetime',
            'metadata' => 'array',
        ];
    }

    public function ingredient()
    {
        return $this->belongsTo(Ingredient::class);
    }

    public function source()
    {
        return $this->belongsTo(NutritionSource::class, 'nutrition_source_id');
    }

    public function nutrientValues()
    {
        return $this->hasMany(IngredientNutrientValue::class, 'source_reference_id');
    }

    public function scopePrimary(Builder $query): Builder
    {
        return $query->where('is_primary', true);
    }

    public function markAsPrimary(): self
    {
        return DB::transaction(function () {
            self::query()
                ->where('ingredient_id', $this->ingredient_id)
                ->whereKeyNot($this->getKey())
                ->update(['is_primary' => false]);

            $this->forceFill(['is_primary' => true])->save();

            return $this->refresh();
        });
    }
}
