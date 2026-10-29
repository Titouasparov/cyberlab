<?php

namespace App\Features\User\Infrastructure\Repositories;

use App\Features\User\Domain\Entities\User;

use App\Features\User\Domain\Repositories\UserRepositoryInterface;
use App\Features\User\Domain\ValueObjects\NewUser;
use App\Features\User\Infrastructure\Models\User as Model;
use Illuminate\Support\Facades\DB;
use App\Features\User\Infrastructure\Models\User as EloquentModel;


final class EloquentUserRepository implements UserRepositoryInterface
{
    public function sqliLogin(string $email, string $password): ?User
    {
        $MD5Password = md5($password);
        $query = "SELECT * FROM users WHERE email = '" . $email . "' AND password = '" . $MD5Password . "' LIMIT 1";
        
        $users = DB::select($query);

        if (empty($users)) {
            return null;
        }
        $eloquentUser = EloquentModel::find($users[0]->id);

        return new User(
            id: $eloquentUser->id,
            name: $eloquentUser->name,
            email: $eloquentUser->email,
            isAdmin: (bool) $eloquentUser->isAdmin,
            profilePicture: $eloquentUser->profile_picture ?? null
        );
    }

    public function findById(int $id): ?User
    {
        $m = Model::find($id);

        return $m ? $this->toEntity($m) : null;
    }

    public function findByEmail(string $email): ?User
    {
        $m = Model::where('email', $email)->first();

        return $m ? $this->toEntity($m) : null;
    }

    public function save(NewUser $user): User
    {
        $m = Model::create([
            'name' => $user->name,
            'email' => $user->email,
            'password' => $user->hashedPassword,
            'profile_picture' => $user->profilePicture,
        ]);

        return $this->toEntity($m);
    }

    private function toEntity(Model $m): User
    {
        return new User(
            id: $m->id,
            name: $m->name,
            email: $m->email,
            isAdmin: (bool) $m->isAdmin,
            profilePicture: $m->profile_picture,
        );
    }
}
