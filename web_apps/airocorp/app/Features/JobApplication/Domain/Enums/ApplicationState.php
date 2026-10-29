<?php

namespace App\Features\JobApplication\Domain\Enums;

enum ApplicationState: string
{
    case Pending = 'pending';
    case Reviewing = 'reviewing';
    case Accepted = 'accepted';
    case Rejected = 'rejected';

    public function label(): string
    {
        return match ($this) {
            self::Pending => 'Received',
            self::Reviewing => 'In review',
            self::Accepted => 'Accepted',
            self::Rejected => 'Not selected',
        };
    }

    /** Position on the progress track (0 = received, 1 = in review, 2 = decision). */
    public function step(): int
    {
        return match ($this) {
            self::Pending => 0,
            self::Reviewing => 1,
            self::Accepted, self::Rejected => 2,
        };
    }
}
