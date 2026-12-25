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

        $user = $organisation
            ? User::query()
                ->where('organisation_id', $organisation->id)
                ->where('email', $credentials['email'])
                ->first()
            : null;

        if (! $organisation || ! $user || ! Hash::check($credentials['password'], $user->password)) {
            return response()->json([
                'message' => 'Invalid login details.',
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
