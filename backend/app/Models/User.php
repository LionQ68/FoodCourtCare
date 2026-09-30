<?php

namespace App\Models;

use Database\Factories\UserFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

class User extends Authenticatable
{
    /** @use HasFactory<UserFactory> */
    use HasApiTokens, HasFactory, Notifiable;

    protected $fillable = ['role_id', 'name', 'email', 'phone', 'avatar', 'is_active', 'password'];

    protected $hidden = ['password', 'remember_token'];

    protected function casts(): array
    {
        return ['email_verified_at' => 'datetime', 'password' => 'hashed', 'is_active' => 'boolean'];
    }

    public function role()
    {
        return $this->belongsTo(Role::class);
    }

    public function healthProfile()
    {
        return $this->hasOne(HealthProfile::class);
    }

    public function dailyWaterIntakes()
    {
        return $this->hasMany(DailyWaterIntake::class);
    }

    public function diseases()
    {
        return $this->belongsToMany(Disease::class, 'user_diseases')->withPivot([
            'severity',
            'stage_system',
            'stage_code',
            'secondary_stage_code',
            'dialysis_status',
            'clinician_confirmed',
            'clinical_metadata',
            'verified_at',
        ])->withTimestamps();
    }

    public function allergens()
    {
        return $this->belongsToMany(Allergen::class, 'user_allergies')->withPivot('severity')->withTimestamps();
    }

    public function vendors()
    {
        return $this->hasMany(Vendor::class);
    }

    public function orders()
    {
        return $this->hasMany(Order::class);
    }

    public function payments()
    {
        return $this->hasMany(Payment::class);
    }

    public function favorites()
    {
        return $this->hasMany(Favorite::class);
    }

    public function favoriteVendors()
    {
        return $this->hasMany(FavoriteVendor::class);
    }

    public function reviews()
    {
        return $this->hasMany(Review::class);
    }

    public function notifications()
    {
        return $this->hasMany(Notification::class);
    }

    public function adminAnnouncements()
    {
        return $this->hasMany(AdminAnnouncement::class, 'admin_id');
    }

    public function recommendations()
    {
        return $this->hasMany(Recommendation::class);
    }

    public function hasRole(string ...$roles): bool
    {
        return $this->role !== null && in_array($this->role->slug, $roles, true);
    }
}
