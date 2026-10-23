<?php

namespace App\Infrastructure\Database\Repositories;

use App\Domain\User\Entities\User;
use App\Domain\User\Repositories\UserRepositoryInterface;
use App\Models\User as Model;
use Illuminate\Support\Facades\DB;
use App\Models\User as EloquentModel;
use Illuminate\Support\Facades\Hash;


final class EloquentUserRepository implements UserRepositoryInterface
{
    public function sqliLogin(string $email, string $password): ?User
    {

        $query = "SELECT * FROM users WHERE email = '" . $email . "' AND password = '" . $password . "' LIMIT 1";
        
        $users = DB::select($query);

        if (empty($users)) {
            return null;
        }

        // Récupération du premier utilisateur trouvé par la faille
        $eloquentUser = EloquentModel::find($users[0]->id);

        // Mapper vers votre entité Domain si nécessaire (ou retourner l'objet)
        return new User(
            id: $eloquentUser->id,
            name: $eloquentUser->name,
            email: $eloquentUser->email,
            password: $eloquentUser->password,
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

    public function save(User $user): User
    {
        $m = Model::create([
            'name' => $user->name,
            'email' => $user->email,
            'password' => $user->password,
            'profile_picture' => $user->profilePicture,
            'isAdmin' => $user->isAdmin
        ]);

        return $this->toEntity($m);
    }

    private function toEntity(Model $m): User
    {
        return new User(
            id: $m->id,
            name: $m->name,
            email: $m->email,
            password: $m->password,
            isAdmin: (bool) $m->isAdmin,
            profilePicture: $m->profile_picture,
        );
    }
}
