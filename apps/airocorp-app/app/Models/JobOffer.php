<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class JobOffer extends Model
{
    protected $fillable = ['title', 'description'];

    public function applications(): HasMany
    {
        return $this->hasMany(JobApplication::class);
    }
}
