<?php
// app/Application/UseCases/User/CreateUserUseCase.php
namespace App\Features\User\Application\UseCases;

use App\Features\User\Application\DTO\RegisterUserDTO;
use App\Features\User\Domain\Entities\User;
use App\Features\User\Domain\Repositories\UserRepositoryInterface;
use App\Features\User\Domain\ValueObjects\NewUser;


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