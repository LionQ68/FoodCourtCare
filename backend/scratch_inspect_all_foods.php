<?php

require __DIR__.'/vendor/autoload.php';
$app = require_once __DIR__.'/bootstrap/app.php';
$kernel = $app->make(Kernel::class);
$kernel->bootstrap();

use App\Models\Food;
use Illuminate\Contracts\Console\Kernel;

$foods = Food::with('category')->get();

echo '=== All Foods in Database ('.count($foods)." items) ===\n\n";
foreach ($foods as $food) {
    $catName = $food->category ? $food->category->name : 'N/A';
    echo "ID: {$food->id} | Vendor ID: {$food->vendor_id} | Category ID: {$food->category_id} ({$catName}) | Name: {$food->name}\n";
}
