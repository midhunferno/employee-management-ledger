<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\StoreEmployeeRequest;
use App\Http\Requests\UpdateEmployeeRequest;
use App\Http\Resources\EmployeeResource;
use App\Models\Employee;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Http\Response;

class EmployeeController extends Controller
{
    public function index(Request $request): AnonymousResourceCollection
    {
        $employees = $request->user()
            ->organisation
            ->employees()
            ->orderBy('joining_date')
            ->orderBy('name')
            ->get();

        return EmployeeResource::collection($employees)->additional([
            'meta' => [
                'five_year_cutoff' => Carbon::today()->subYears(5)->toDateString(),
            ],
        ]);
    }

    public function show(Request $request, Employee $employee): EmployeeResource
    {
        $this->ensureSameOrganisation($request, $employee);

        return new EmployeeResource($employee);
    }

    public function store(StoreEmployeeRequest $request): JsonResponse
    {
        $employee = $request->user()
            ->organisation
            ->employees()
            ->create($request->validated());

        return (new EmployeeResource($employee))
            ->response()
            ->setStatusCode(201);
    }

    public function update(UpdateEmployeeRequest $request, Employee $employee): EmployeeResource
    {
        $this->ensureSameOrganisation($request, $employee);

        $employee->update($request->validated());

        return new EmployeeResource($employee->fresh());
    }

    public function destroy(Request $request, Employee $employee): Response
    {
        $this->ensureSameOrganisation($request, $employee);

        $employee->delete();

        return response()->noContent();
    }

    /**
     * Return 404 (not 403) so employee IDs cannot be enumerated across organisations.
     */
    private function ensureSameOrganisation(Request $request, Employee $employee): void
    {
        abort_unless($employee->organisation_id === $request->user()->organisation_id, 404);
    }
}
