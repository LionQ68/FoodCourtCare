<?php

require __DIR__.'/vendor/autoload.php';
$app = require_once __DIR__.'/bootstrap/app.php';
$kernel = $app->make(Kernel::class);
$kernel->bootstrap();

use App\Models\Category;
use App\Models\Food;
use App\Models\Ingredient;
use Illuminate\Contracts\Console\Kernel;

$cat = Category::where('name', 'like', '%อาหารตามสั่ง%')->orWhere('slug', 'made-to-order')->first();
echo 'Category: '.($cat ? $cat->name." (ID: {$cat->id})" : 'NOT FOUND')."\n\n";

if ($cat) {
    $foods = Food::where('category_id', $cat->id)->with('activeRecipe.ingredients.ingredient')->get();
    echo "Total Foods found in Category '{$cat->name}': ".$foods->count()."\n";
    echo str_repeat('=', 70)."\n\n";

    foreach ($foods as $food) {
        echo "Food ID {$food->id}: {$food->name}\n";
        $recipe = $food->activeRecipe;
        if ($recipe) {
            echo "  Recipe: {$recipe->name} (ID: {$recipe->id})\n";
            foreach ($recipe->ingredients as $ri) {
                $ingName = $ri->ingredient ? $ri->ingredient->name : 'UNKNOWN';
                echo "    - Ingredient #{$ri->ingredient_id}: {$ingName} | Qty: {$ri->quantity} {$ri->unit}\n";
            }
        } else {
            echo "  [NO RECIPE ATTACHED]\n";
        }
        echo str_repeat('-', 50)."\n";
    }
}

echo "\n================ ALL EXISTING INGREDIENTS IN DB ================\n";
$allIngredients = Ingredient::with('aliases', 'category')->get();
foreach ($allIngredients as $ing) {
    $aliasesStr = $ing->aliases->pluck('alias')->implode(', ');
    $catName = $ing->category ? $ing->category->name : 'No Category';
    echo "ID {$ing->id}: {$ing->name} ({$catName}) | BaseUnit: {$ing->base_unit} | DisplayUnit: {$ing->display_unit} | Weight/Unit: {$ing->weight_per_unit}g | Aliases: [{$aliasesStr}]\n";
}
