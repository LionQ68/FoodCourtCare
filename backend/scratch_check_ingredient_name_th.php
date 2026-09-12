<?php

require __DIR__.'/vendor/autoload.php';
$app = require_once __DIR__.'/bootstrap/app.php';
$kernel = $app->make(Kernel::class);
$kernel->bootstrap();

use App\Models\Ingredient;
use Illuminate\Contracts\Console\Kernel;

$missingNameTh = Ingredient::whereNull('name_th')->orWhere('name_th', '')->get();

echo 'Ingredients missing name_th: '.count($missingNameTh)."\n";
foreach ($missingNameTh as $i) {
    echo "ID {$i->id}: {$i->name}\n";
}
