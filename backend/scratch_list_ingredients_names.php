<?php

require __DIR__.'/vendor/autoload.php';
$app = require_once __DIR__.'/bootstrap/app.php';
$kernel = $app->make(Kernel::class);
$kernel->bootstrap();

use App\Models\Ingredient;
use Illuminate\Contracts\Console\Kernel;

$ings = Ingredient::select('id', 'name', 'name_th')->orderBy('id')->get();
foreach ($ings as $ing) {
    echo "ID: {$ing->id} | Name: {$ing->name} | Name TH: {$ing->name_th}\n";
}
