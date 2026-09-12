<?php

require __DIR__.'/vendor/autoload.php';
$app = require_once __DIR__.'/bootstrap/app.php';
$kernel = $app->make(Kernel::class);
$kernel->bootstrap();

use App\Models\Ingredient;
use Illuminate\Contracts\Console\Kernel;

// Check all ingredients with base_unit = ml
echo "=== Ingredients with base_unit = ml ===\n";
$mlIngs = Ingredient::where('base_unit', 'ml')->get(['id', 'name', 'base_unit', 'density_g_per_ml']);
foreach ($mlIngs as $i) {
    echo "ID:{$i->id} | {$i->name} | base_unit:{$i->base_unit} | density:{$i->density_g_per_ml}\n";
}
echo 'Total ml ingredients: '.$mlIngs->count()."\n\n";

// Also check ones that DONT have base_unit=ml but are used with ml unit in recipes
echo "=== All ingredients (first 20) with density ===\n";
$allIngs = Ingredient::orderBy('id')->get(['id', 'name', 'base_unit', 'density_g_per_ml']);
foreach ($allIngs as $i) {
    if ($i->density_g_per_ml || $i->base_unit === 'ml') {
        echo "ID:{$i->id} | {$i->name} | base_unit:{$i->base_unit} | density:{$i->density_g_per_ml}\n";
    }
}
