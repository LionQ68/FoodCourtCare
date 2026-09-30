<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\KitchenListRequest;
use App\Http\Requests\KitchenLiveRequest;
use App\Http\Resources\KitchenLiveResource;
use App\Http\Resources\KitchenTicketResource;
use App\Models\KitchenTicket;
use App\Services\KitchenRealtimeService;
use Illuminate\Http\Request;

class VendorKitchenController extends Controller
{
    private function getVendor(Request $request)
    {
        $vendor = $request->user()->vendors()->first();
        if (! $vendor) {
            abort(403, 'ผู้ใช้นี้ไม่ได้รับอนุญาตให้จัดการระบบครัวร้านค้า');
        }

        return $vendor;
    }

    public function index(KitchenListRequest $request)
    {
        $vendor = $this->getVendor($request);
        $query = KitchenTicket::query()
            ->where('vendor_id', $vendor->id)
            ->where(function ($query) {
                $query->where('status', '!=', 'served')
                    ->orWhereDate('served_at', now()->toDateString());
            })
            ->with(['items.vendorMenu', 'vendor', 'order.queue']);

        if ($request->has('status')) {
            $query->where('status', $request->validated('status'));
        }
        if ($request->has('priority')) {
            $query->where('priority', $request->validated('priority'));
        }

        return KitchenTicketResource::collection($query->latest()->get());
    }

    public function current(KitchenListRequest $request)
    {
        $vendor = $this->getVendor($request);
        $query = KitchenTicket::query()
            ->where('vendor_id', $vendor->id)
            ->whereIn('status', ['pending', 'accepted', 'cooking', 'ready'])
            ->with(['items.vendorMenu', 'vendor', 'order.queue']);

        if ($request->has('priority')) {
            $query->where('priority', $request->validated('priority'));
        }

        return KitchenTicketResource::collection($query->latest()->get());
    }

    public function history(KitchenListRequest $request)
    {
        $vendor = $this->getVendor($request);
        $query = KitchenTicket::query()
            ->where('vendor_id', $vendor->id)
            ->whereIn('status', ['served', 'cancelled'])
            ->with(['items.vendorMenu', 'vendor', 'order.queue']);

        if ($request->has('priority')) {
            $query->where('priority', $request->validated('priority'));
        }

        return KitchenTicketResource::collection($query->latest()->get());
    }

    public function live(KitchenLiveRequest $request)
    {
        $vendor = $this->getVendor($request);
        $realtimeService = app(KitchenRealtimeService::class);
        $stats = $realtimeService->getLiveStats($vendor->id);

        return new KitchenLiveResource($stats);
    }
}
