<?php
// app/Application/UseCases/User/CreateUserUseCase.php
namespace App\Application\UseCases\User;

use App\Application\DTO\RegisterUserDTO;
use App\Domain\User\Entities\User;
use App\Domain\User\Repositories\UserRepositoryInterface;
use App\Domain\User\ValueObjects\NewUser;


final class CreateUserUseCase
{
    public function __construct(
        private UserRepositoryInterface $users,
    ) {}

    public function execute(RegisterUserDTO $dto): User
    {
        if ($this->users->findByEmail($dto->email) !== null) {
            throw new \DomainException('This email is already registered.');
        }

        return $this->users->save(new NewUser(
            name: $dto->name,
            email: $dto->email,
            hashedPassword: md5($dto->password),
            profilePicture: $dto->profilePicture,
        ));
    }
}