<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\LoginRequest;
use App\Models\Organisation;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\Hash;

class AuthController extends Controller
{
    public function login(LoginRequest $request): JsonResponse
    {
        $credentials = $request->validated();

        $organisation = Organisation::query()
            ->where('code', $credentials['organisation_code'])
            ->first();

        if (! $organisation) {
            $message = 'No organisation found with this code.';

            return response()->json([
                'message' => $message,
                'errors' => [
                    'organisation_code' => [$message],
                ],
            ], 401);
        }

        $user = User::query()
            ->where('organisation_id', $organisation->id)
            ->where('email', $credentials['email'])
            ->first();

        if (! $user) {
            $message = 'No account found with this email for this organisation.';

            return response()->json([
                'message' => $message,
                'errors' => [
                    'email' => [$message],
                ],
            ], 401);
        }

        if (! Hash::check($credentials['password'], $user->password)) {
            $message = 'Incorrect password. Please try again.';

            return response()->json([
                'message' => $message,
                'errors' => [
                    'password' => [$message],
                ],
            ], 401);
        }

        $token = $user->createToken('tenure-ledger')->plainTextToken;

        return response()->json([
            'token' => $token,
            'user' => [
                'id' => $user->id,
                'name' => $user->name,
                'email' => $user->email,
            ],
            'organisation' => [
                'id' => $organisation->id,
                'name' => $organisation->name,
                'code' => $organisation->code,
            ],
        ]);
    }

    public function logout(Request $request): Response
    {
        $request->user()->currentAccessToken()?->delete();

        return response()->noContent();
    }
}
