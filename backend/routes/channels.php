<?php

use Illuminate\Support\Facades\Broadcast;

Broadcast::channel('App.Models.User.{id}', function ($user, $id) {
    return (int) $user->id === (int) $id;
});

Broadcast::channel('vendor.{vendorId}', function ($user, $vendorId) {
    if ($user->hasRole('admin')) {
        return true;
    }
    if ($user->hasRole('vendor')) {
        return $user->vendors()->where('id', $vendorId)->exists();
    }

    return false;
});

Broadcast::channel('kitchen.{vendorId}', function ($user, $vendorId) {
    if ($user->hasRole('admin')) {
        return true;
    }
    if ($user->hasRole('vendor')) {
        return $user->vendors()->where('id', $vendorId)->exists();
    }

    return false;
});

Broadcast::channel('admin.kitchen', function ($user) {
    return $user->hasRole('admin');
});
