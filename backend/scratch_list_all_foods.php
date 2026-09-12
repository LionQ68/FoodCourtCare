<?php

require __DIR__.'/vendor/autoload.php';
$app = require_once __DIR__.'/bootstrap/app.php';
$kernel = $app->make(Kernel::class);
$kernel->bootstrap();

use App\Models\Food;
use Illuminate\Contracts\Console\Kernel;

$foods = Food::with('category')->get();
echo 'Total foods: '.$foods->count()."\n";
echo str_repeat('=', 70)."\n";
foreach ($foods as $f) {
    $catName = $f->category ? $f->category->name : 'NONE';
    echo "ID {$f->id} | Name: {$f->name} | Category: {$catName} (ID: {$f->category_id})\n";
}
