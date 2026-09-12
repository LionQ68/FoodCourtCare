<?php

require __DIR__.'/vendor/autoload.php';
$app = require_once __DIR__.'/bootstrap/app.php';
$kernel = $app->make(Kernel::class);
$kernel->bootstrap();

use App\Models\Food;
use Illuminate\Contracts\Console\Kernel;

$foods = Food::where('category_id', 9)->with('activeRecipe.ingredients.ingredient')->get();

echo "=== Rice with Curry / Dishes Foods (Category ID 9) ===\n\n";
foreach ($foods as $food) {
    echo "Food ID: {$food->id} | Name: {$food->name} | Price: ฿{$food->price}\n";
    $recipe = $food->activeRecipe;
    if ($recipe) {
        echo "  Recipe ID: {$recipe->id} | Name: {$recipe->name}\n";
        foreach ($recipe->ingredients as $ri) {
            $ingName = $ri->ingredient ? $ri->ingredient->name_th : 'UNKNOWN';
            echo "    - {$ri->ingredient->name} ({$ingName}): {$ri->quantity} {$ri->unit}\n";
        }
    } else {
        echo "  No Active Recipe\n";
    }
    echo "--------------------------------------------------------\n";
}
