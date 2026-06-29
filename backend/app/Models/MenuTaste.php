<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class MenuTaste extends Model
{
    use HasFactory;

    protected $fillable = ['menu_id', 'taste_tag_id'];

}
