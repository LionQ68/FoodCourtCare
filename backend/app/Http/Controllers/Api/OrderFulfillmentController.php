<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Order;
use App\Models\Vendor;
use App\Services\OrderFulfillmentService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\ValidationException;

class OrderFulfillmentController extends Controller
{
    protected OrderFulfillmentService $fulfillmentService;

    public function __construct(OrderFulfillmentService $fulfillmentService)
    {
        $this->fulfillmentService = $fulfillmentService;
    }

    /*
    |--------------------------------------------------------------------------
    | Customer Endpoints
    |--------------------------------------------------------------------------
    */

    public function indexCustomer(Request $request)
    {
        $orders = Order::where('user_id', $request->user()->id)
            ->with(['items.menu.food', 'vendor', 'review'])
            ->orderBy('created_at', 'desc')
            ->get();

        return response()->json([
            'success' => true,
            'data' => $orders,
        ]);
    }

    public function showCustomer(Request $request, int $id)
    {
        $order = Order::where('user_id', $request->user()->id)
            ->where('id', $id)
            ->with(['items.menu.food', 'vendor', 'payment', 'queue', 'review'])
            ->firstOrFail();

        return response()->json([
            'success' => true,
            'data' => $order,
        ]);
    }

    public function timeline(Request $request, int $id)
    {
        $order = Order::where('id', $id)->firstOrFail();

        // Check permission: customer who made the order, vendor who owns it, or admin
        $user = $request->user();
        $vendor = Vendor::where('user_id', $user->id)->first();
        if ($order->user_id !== $user->id && (! $vendor || $order->vendor_id !== $vendor->id) && $user->role?->slug !== 'admin') {
            return response()->json([
                'success' => false,
                'message' => 'คุณไม่มีสิทธิ์เข้าถึงไทม์ไลน์นี้',
            ], 403);
        }

        return response()->json([
            'success' => true,
            'data' => $order->events()->get(),
        ]);
    }

    public function status(Request $request, int $id)
    {
        $order = Order::where('id', $id)->firstOrFail();

        // Check permission
        $user = $request->user();
        if ($order->user_id !== $user->id && $user->role?->slug !== 'admin') {
            return response()->json(['success' => false, 'message' => 'Unauthorized'], 403);
        }

        return response()->json([
            'success' => true,
            'data' => [
                'id' => $order->id,
                'status' => $order->status,
                'estimated_ready_at' => $order->estimated_ready_at,
                'estimated_complete_at' => $order->estimated_complete_at,
            ],
        ]);
    }

    public function cancelCustomer(Request $request, int $id)
    {
        $order = Order::where('user_id', $request->user()->id)
            ->where('id', $id)
            ->firstOrFail();

        $this->fulfillmentService->changeStatus(
            $order,
            'cancelled',
            'user',
            $request->user()->id,
            'ยกเลิกโดยผู้ใช้งาน'
        );

        return response()->json([
            'success' => true,
            'message' => 'ยกเลิกคำสั่งซื้อเรียบร้อยแล้ว',
        ]);
    }

    public function reorder(Request $request, int $id)
    {
        $summary = $this->fulfillmentService->reorder($id, $request->user());

        return response()->json([
            'success' => true,
            'message' => 'เตรียมรายการสั่งซื้อซ้ำเรียบร้อยแล้ว ย้ายสินค้าไปยังตะกร้าใหม่แล้ว',
            'data' => $summary,
        ]);
    }

    /*
    |--------------------------------------------------------------------------
    | Vendor Endpoints
    |--------------------------------------------------------------------------
    */

    protected function getVendor(Request $request): Vendor
    {
        $vendor = Vendor::where('user_id', $request->user()->id)->first();
        if (! $vendor) {
            throw ValidationException::withMessages(['vendor' => ['บัญชีนี้ไม่ได้เชื่อมต่อกับร้านค้าใดๆ']]);
        }

        return $vendor;
    }

    public function indexVendor(Request $request)
    {
        $vendor = $this->getVendor($request);
        $orders = Order::where('vendor_id', $vendor->id)
            ->whereIn('status', ['pending', 'paid', 'accepted', 'preparing', 'ready'])
            ->with(['items.menu.food', 'user', 'payment:id,status,payment_method'])
            ->orderBy('created_at', 'asc')
            ->get();

        return response()->json([
            'success' => true,
            'data' => $orders,
        ]);
    }

    public function indexVendorHistory(Request $request)
    {
        $vendor = $this->getVendor($request);
        $orders = Order::where('vendor_id', $vendor->id)
            ->whereIn('status', ['completed', 'cancelled', 'refunded'])
            ->with(['items.menu.food', 'user', 'payment:id,status,payment_method'])
            ->orderBy('updated_at', 'desc')
            ->get();

        return response()->json([
            'success' => true,
            'data' => $orders,
        ]);
    }

    public function acceptVendor(Request $request, int $id)
    {
        $vendor = $this->getVendor($request);
        $order = Order::where('vendor_id', $vendor->id)
            ->with('items.menu.food.activeRecipe')
            ->findOrFail($id);

        $order = $this->fulfillmentService->changeStatus($order, 'accepted', 'vendor', $request->user()->id, 'ร้านค้ายอมรับออเดอร์');
        $allItemsReadyToServe = $order->items->isNotEmpty()
            && $order->items->every(fn ($item) => $item->menu?->isReadyToServe());

        if ($allItemsReadyToServe) {
            $order = $this->fulfillmentService->changeStatus(
                $order,
                'preparing',
                'system',
                null,
                'เมนูแบบหม้อเตรียมไว้แล้ว ระบบกำลังจัดจาน',
                ['automatic' => true, 'reason_code' => 'batch_ready_to_serve']
            );
            $this->fulfillmentService->changeStatus(
                $order,
                'ready',
                'system',
                null,
                'เมนูแบบหม้อพร้อมเสิร์ฟทันทีหลังร้านรับออเดอร์',
                ['automatic' => true, 'reason_code' => 'batch_ready_to_serve']
            );
        }

        return response()->json([
            'success' => true,
            'message' => $allItemsReadyToServe
                ? 'ยอมรับคำสั่งซื้อแล้ว อาหารพร้อมเสิร์ฟทันที'
                : 'ยอมรับคำสั่งซื้อแล้ว',
        ]);
    }

    public function preparingVendor(Request $request, int $id)
    {
        $vendor = $this->getVendor($request);
        $order = Order::where('vendor_id', $vendor->id)->findOrFail($id);

        $this->fulfillmentService->changeStatus($order, 'preparing', 'vendor', $request->user()->id, 'พ่อครัวกำลังเริ่มปรุงอาหาร');

        return response()->json([
            'success' => true,
            'message' => 'เริ่มดำเนินการปรุงอาหารแล้ว',
        ]);
    }

    public function readyVendor(Request $request, int $id)
    {
        $vendor = $this->getVendor($request);
        $order = Order::where('vendor_id', $vendor->id)->findOrFail($id);

        $this->fulfillmentService->changeStatus($order, 'ready', 'vendor', $request->user()->id, 'ปรุงเสร็จแล้วพร้อมส่งมอบ');

        return response()->json([
            'success' => true,
            'message' => 'ทำอาหารเสร็จสิ้น พร้อมส่งมอบแก่ลูกค้า',
        ]);
    }

    public function completeVendor(Request $request, int $id)
    {
        $vendor = $this->getVendor($request);
        $order = Order::where('vendor_id', $vendor->id)->findOrFail($id);

        $this->fulfillmentService->changeStatus($order, 'completed', 'vendor', $request->user()->id, 'เสิร์ฟและส่งมอบออเดอร์เสร็จสิ้น');

        return response()->json([
            'success' => true,
            'message' => 'ส่งมอบออเดอร์เรียบร้อยแล้ว',
        ]);
    }

    public function cancelVendor(Request $request, int $id)
    {
        $vendor = $this->getVendor($request);
        $order = Order::where('vendor_id', $vendor->id)->findOrFail($id);

        $reason = $request->input('reason', 'ยกเลิกโดยผู้ขายเนื่องจากวัตถุดิบหมดหรือปัญหาภายในครัว');

        $this->fulfillmentService->changeStatus($order, 'cancelled', 'vendor', $request->user()->id, $reason);

        return response()->json([
            'success' => true,
            'message' => 'ยกเลิกคำสั่งซื้อเรียบร้อยแล้ว',
        ]);
    }

    /*
    |--------------------------------------------------------------------------
    | Admin Endpoints
    |--------------------------------------------------------------------------
    */

    public function indexAdmin(Request $request)
    {
        $orders = Order::with(['items.menu.food', 'vendor', 'user'])
            ->orderBy('created_at', 'desc')
            ->get();

        return response()->json([
            'success' => true,
            'data' => $orders,
        ]);
    }

    public function showAdmin(Request $request, int $id)
    {
        $order = Order::with(['items.menu.food', 'vendor', 'user', 'payment', 'queue'])
            ->findOrFail($id);

        return response()->json([
            'success' => true,
            'data' => $order,
        ]);
    }

    public function statusAdmin(Request $request, int $id)
    {
        $request->validate([
            'status' => 'required|string',
            'reason' => 'nullable|string',
        ]);

        $order = Order::findOrFail($id);
        $this->fulfillmentService->changeStatus(
            $order,
            $request->input('status'),
            'admin',
            $request->user()->id,
            $request->input('reason', 'อัปเดตโดยผู้ดูแลระบบ')
        );

        return response()->json([
            'success' => true,
            'message' => 'ผู้ดูแลระบบอัปเดตสถานะออเดอร์เรียบร้อยแล้ว',
        ]);
    }

    public function approvePaymentVendor(Request $request, int $id)
    {
        $vendor = $this->getVendor($request);
        $order = Order::where('vendor_id', $vendor->id)->findOrFail($id);

        if ($order->payment?->payment_method === 'bank_transfer') {
            throw ValidationException::withMessages(['payment' => ['การโอนเงินต้องผ่านระบบตรวจสอบสลิป ไม่สามารถยืนยันแทนได้']]);
        }

        if ($order->status !== 'pending') {
            throw ValidationException::withMessages(['status' => ['คำสั่งซื้อนี้ไม่ได้อยู่ในสถานะรอชำระเงิน']]);
        }

        DB::transaction(function () use ($order, $request) {
            // 1. Confirm order payment status (transitions order status to paid, which also triggers KDS ticket)
            $this->fulfillmentService->changeStatus($order, 'paid', 'vendor', $request->user()->id, 'ยืนยันการรับชำระเงินที่หน้าร้าน');

            // 2. Mark payment status as paid
            $payment = $order->payment;
            if ($payment) {
                $payment->update([
                    'status' => 'paid',
                    'paid_at' => now(),
                ]);
            }
        });

        return response()->json([
            'success' => true,
            'message' => 'ยืนยันการชำระเงินและรับออเดอร์สำเร็จ',
        ]);
    }

    public function paymentProofVendor(Request $request, int $id)
    {
        $vendor = $this->getVendor($request);
        $order = Order::query()
            ->where('vendor_id', $vendor->id)
            ->with('payment.verifiedAttempt')
            ->findOrFail($id);
        $attempt = $order->payment?->verifiedAttempt;

        abort_if($attempt === null, 404, 'ไม่พบหลักฐานการชำระเงินของออเดอร์นี้');

        return response()->json([
            'success' => true,
            'data' => [
                'payment_id' => $order->payment_id,
                'verification_method' => $attempt->provider,
                'bank_verified' => $attempt->provider === 'easyslip',
                'verification_warning' => $attempt->provider === 'image_ocr' ? 'ผ่านการตรวจข้อมูลจากรูป — ยังไม่ได้ยืนยันกับธนาคาร' : null,
                'status' => $attempt->status,
                'amount' => $attempt->detected_amount,
                'order_amount' => $order->total,
                'payment_scope' => data_get($order->payment->raw_payload, 'flow') === 'central_transfer_v1' ? 'central' : 'vendor',
                'transferred_at' => $attempt->transferred_at,
                'sender_name' => $attempt->sender_name,
                'receiver_name' => $attempt->receiver_name,
                'receiver_account' => $attempt->receiver_account,
                'transaction_reference' => $attempt->transaction_reference,
                'verified_at' => $attempt->verified_at,
            ],
        ]);
    }

    public function paymentSlipVendor(Request $request, int $id)
    {
        $vendor = $this->getVendor($request);
        $order = Order::query()
            ->where('vendor_id', $vendor->id)
            ->with('payment.verifiedAttempt')
            ->findOrFail($id);
        $attempt = $order->payment?->verifiedAttempt;

        abort_if($attempt === null, 404, 'ไม่พบรูปสลิปของออเดอร์นี้');
        abort_unless(Storage::disk('local')->exists($attempt->slip_path), 404);

        return Storage::disk('local')->response(
            $attempt->slip_path,
            'payment-slip-'.$order->order_number.'.jpg',
            ['Cache-Control' => 'private, max-age=60'],
        );
    }
}
