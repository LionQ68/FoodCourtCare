<?php

require __DIR__.'/vendor/autoload.php';
$app = require_once __DIR__.'/bootstrap/app.php';
$kernel = $app->make(Kernel::class);
$kernel->bootstrap();

use App\Models\Ingredient;
use Illuminate\Contracts\Console\Kernel;

$ings = Ingredient::whereNull('vendor_id')->get(['id', 'name', 'name_th', 'base_unit', 'display_unit']);
echo 'Total Global Ingredients: '.count($ings)."\n";
foreach ($ings as $i) {
    echo "ID {$i->id}: {$i->name} ({$i->name_th}) - Base: {$i->base_unit}, Display: {$i->display_unit}\n";
}
