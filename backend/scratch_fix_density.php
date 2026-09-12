<?php

require __DIR__.'/vendor/autoload.php';
$app = require_once __DIR__.'/bootstrap/app.php';
$kernel = $app->make(Kernel::class);
$kernel->bootstrap();

use App\Models\Ingredient;
use Illuminate\Contracts\Console\Kernel;

// Real-world density values (g/ml) for each liquid ingredient
$densities = [
    40 => 1.025,   // Lime Juice     — slightly denser than water
    41 => 1.175,   // Dark Soy Sauce — thick, salty, ~1.17-1.18 g/ml
    60 => 1.040,   // Coconut Milk   — creamy, ~1.03-1.05 g/ml
    104 => 0.920,   // Sesame Oil     — oil, ~0.916-0.920 g/ml
    109 => 1.070,   // Evaporated Milk— concentrated milk, ~1.06-1.07 g/ml
    111 => 1.005,   // Fresh Coconut Water — slightly denser than water
    117 => 1.300,   // Simple Syrup   — 1:1 sugar:water solution, ~1.30 g/ml
    129 => 0.910,   // Olive Oil      — oil, ~0.910 g/ml
    130 => 1.060,   // Balsamic Salad Dressing — vinegar base, ~1.05-1.07 g/ml
    131 => 1.050,   // Japanese Sesame Dressing — sesame + vinegar, ~1.04-1.05 g/ml
];

echo "=== Setting density_g_per_ml for liquid ingredients ===\n\n";

foreach ($densities as $id => $density) {
    $ing = Ingredient::find($id);
    if (! $ing) {
        echo "⚠️  Ingredient ID {$id} not found.\n";

        continue;
    }
    $ing->density_g_per_ml = $density;
    $ing->save();
    echo "✓ ID:{$id} | {$ing->name} → density_g_per_ml = {$density} g/ml\n";
}

echo "\n=== DONE. All liquid ingredients now have valid density values. ===\n";
