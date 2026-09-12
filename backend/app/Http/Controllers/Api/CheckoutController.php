<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\CheckoutService;
use Illuminate\Http\Request;

class CheckoutController extends Controller
{
    protected CheckoutService $checkoutService;

    public function __construct(CheckoutService $checkoutService)
    {
        $this->checkoutService = $checkoutService;
    }

    /**
     * POST /api/checkout
     * Converts user's current Cart items into a draft Checkout Session.
     */
    public function store(Request $request)
    {
        $session = $this->checkoutService->createSession($request->user());

        return response()->json([
            'success' => true,
            'message' => 'สร้างรายการเช็คเอาต์สำเร็จ',
            'data' => $session,
        ], 201);
    }

    /**
     * GET /api/checkout/{uuid}
     * Retrieves the checkout session and summary details.
     */
    public function show(string $uuid)
    {
        $session = $this->checkoutService->getSession($uuid);

        return response()->json([
            'success' => true,
            'data' => $session,
        ]);
    }

    /**
     * DELETE /api/checkout/{uuid}
     * Cancels the active checkout session.
     */
    public function destroy(string $uuid)
    {
        $cancelled = $this->checkoutService->cancelSession($uuid);

        if ($cancelled) {
            return response()->json([
                'success' => true,
                'message' => 'ยกเลิกรายการเช็คเอาต์เรียบร้อยแล้ว',
            ]);
        }

        return response()->json([
            'success' => false,
            'message' => 'รายการเช็คเอาต์นี้ไม่สามารถยกเลิกได้',
        ], 400);
    }
}
