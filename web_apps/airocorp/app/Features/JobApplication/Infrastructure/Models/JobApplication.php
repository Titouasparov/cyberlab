<?php

namespace App\Features\JobApplication\Infrastructure\Models;

use App\Features\JobOffer\Infrastructure\Models\JobOffer;
use App\Features\User\Infrastructure\Models\User;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class JobApplication extends Model
{
    protected $table = 'applications';

    protected $fillable = ['job_offer_id', 'user_id', 'state', 'resume_path', 'motivation_letter'];

    public function jobOffer(): BelongsTo
    {
        return $this->belongsTo(JobOffer::class);
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
