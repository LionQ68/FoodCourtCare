<?php

namespace App\Http\Controllers\Api\Discovery;

use App\Http\Controllers\Controller;
use App\Http\Resources\VendorResource;
use App\Repositories\Contracts\VendorRepositoryInterface;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class VendorController extends Controller
{
    private VendorRepositoryInterface $vendorRepository;

    public function __construct(VendorRepositoryInterface $vendorRepository)
    {
        $this->vendorRepository = $vendorRepository;
    }

    public function index(): JsonResponse
    {
        return response()->json(VendorResource::collection($this->vendorRepository->all()));
    }

    public function show(int $id): JsonResponse
    {
        $vendor = $this->vendorRepository->find($id);

        return $vendor
            ? response()->json(new VendorResource($vendor))
            : response()->json(['message' => 'Vendor not found'], 404);
    }

    public function popular(): JsonResponse
    {
        return response()->json(VendorResource::collection($this->vendorRepository->getPopular()));
    }

    public function search(Request $request): JsonResponse
    {
        $query = $request->get('q', '');

        return response()->json(VendorResource::collection($this->vendorRepository->search($query)));
    }
}
