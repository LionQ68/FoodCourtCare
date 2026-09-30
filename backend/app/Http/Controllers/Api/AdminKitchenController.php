<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\KitchenDashboardRequest;
use App\Http\Requests\KitchenListRequest;
use App\Http\Requests\KitchenStatusActionRequest;
use App\Http\Resources\KitchenDashboardResource;
use App\Http\Resources\KitchenTicketResource;
use App\Models\KitchenTicket;
use App\Services\KitchenRealtimeService;
use App\Services\KitchenService;

class AdminKitchenController extends Controller
{
    public function __construct(private KitchenService $kitchenService) {}

    public function index(KitchenListRequest $request)
    {
        $query = KitchenTicket::query()->with(['items.vendorMenu', 'vendor', 'order.queue']);

        if ($request->has('status')) {
            $query->where('status', $request->validated('status'));
        }
        if ($request->has('priority')) {
            $query->where('priority', $request->validated('priority'));
        }

        return KitchenTicketResource::collection($query->latest()->get());
    }

    public function show(int $id)
    {
        $ticket = KitchenTicket::query()->with(['items.vendorMenu', 'vendor', 'order.queue'])->findOrFail($id);

        return new KitchenTicketResource($ticket);
    }

    public function accept(KitchenStatusActionRequest $request, int $id)
    {
        try {
            $ticket = $this->kitchenService->acceptTicket($id);
            if ($request->filled('notes')) {
                $ticket->update(['notes' => $request->validated('notes')]);
            }

            return new KitchenTicketResource($ticket->load(['items.vendorMenu', 'vendor', 'order.queue']));
        } catch (\InvalidArgumentException $e) {
            return response()->json(['message' => $e->getMessage()], 422);
        }
    }

    public function cooking(KitchenStatusActionRequest $request, int $id)
    {
        try {
            $ticket = $this->kitchenService->startCooking($id);
            if ($request->filled('notes')) {
                $ticket->update(['notes' => $request->validated('notes')]);
            }

            return new KitchenTicketResource($ticket->load(['items.vendorMenu', 'vendor', 'order.queue']));
        } catch (\InvalidArgumentException $e) {
            return response()->json(['message' => $e->getMessage()], 422);
        }
    }

    public function ready(KitchenStatusActionRequest $request, int $id)
    {
        try {
            $ticket = $this->kitchenService->markReady($id);
            if ($request->filled('notes')) {
                $ticket->update(['notes' => $request->validated('notes')]);
            }

            return new KitchenTicketResource($ticket->load(['items.vendorMenu', 'vendor', 'order.queue']));
        } catch (\InvalidArgumentException $e) {
            return response()->json(['message' => $e->getMessage()], 422);
        }
    }

    public function served(KitchenStatusActionRequest $request, int $id)
    {
        try {
            $ticket = $this->kitchenService->markServed($id);
            if ($request->filled('notes')) {
                $ticket->update(['notes' => $request->validated('notes')]);
            }

            return new KitchenTicketResource($ticket->load(['items.vendorMenu', 'vendor', 'order.queue']));
        } catch (\InvalidArgumentException $e) {
            return response()->json(['message' => $e->getMessage()], 422);
        }
    }

    public function cancel(KitchenStatusActionRequest $request, int $id)
    {
        try {
            $ticket = $this->kitchenService->cancelTicket($id);
            if ($request->filled('notes')) {
                $ticket->update(['notes' => $request->validated('notes')]);
            }

            return new KitchenTicketResource($ticket->load(['items.vendorMenu', 'vendor', 'order.queue']));
        } catch (\InvalidArgumentException $e) {
            return response()->json(['message' => $e->getMessage()], 422);
        }
    }

    public function dashboard(KitchenDashboardRequest $request)
    {
        $realtimeService = app(KitchenRealtimeService::class);
        $stats = $realtimeService->getAdminDashboardStats();

        return new KitchenDashboardResource($stats);
    }
}
