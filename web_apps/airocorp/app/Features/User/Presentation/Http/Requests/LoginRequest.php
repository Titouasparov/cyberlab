<?php

namespace App\Features\User\Presentation\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Validator; // <-- Import important

class LoginRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'email' => ['required', 'string'],
            'password' => ['required', 'string'],
        ];
    }

    public function withValidator(Validator $validator): void
    {
        $validator->after(function ($validator) {
            $email = $this->input('email', '');

            if (! $this->checkEmailFormat($email)) {
                $validator->errors()->add(
                    'email', 
                    'The email is not valid. Please provide a valid email address.'
                );
            }
        });
    }

    private function checkEmailFormat(string $email): bool
    {
        if (preg_match('/.*@.*\..*/', $email)) {
            return true;
        }
        
        return false;
    }
}