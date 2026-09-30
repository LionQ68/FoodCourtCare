<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\PaymentResource;
use App\Models\CheckoutSession;
use App\Models\Payment;
use App\Services\Payments\SlipPaymentService;
use App\Services\PaymentService;
use Illuminate\Http\Request;
use RuntimeException;

class PaymentController extends Controller
{
    public function __construct(private PaymentService $paymentService, private SlipPaymentService $slips) {}

    public function store(Request $request)
    {
        $request->validate([
            'checkout_session_uuid' => 'required|string|exists:checkout_sessions,uuid',
            'provider' => 'required|in:counter,bank_transfer',
        ]);
        $session = CheckoutSession::where('uuid', $request->input('checkout_session_uuid'))->firstOrFail();
        abort_unless($session->user_id === $request->user()->id, 403);
        if ($request->input('provider') === 'bank_transfer') {
            $payments = $this->paymentService->createTransferPayments($session->uuid)
                ->each->load(['vendor', 'orders', 'verificationAttempts']);

            return response()->json([
                'success' => true,
                'message' => 'สร้างรายการชำระเงินสำเร็จ กรุณาตรวจบัญชีผู้รับก่อนโอน',
                'data' => [
                    'status' => $payments->every(fn ($p) => $p->status === 'paid') ? 'paid' : 'pending',
                    'payment_method' => 'bank_transfer',
                    'payments' => PaymentResource::collection($payments),
                ],
            ], 201);
        }
        $payment = $this->paymentService->createPaymentIntent($session->uuid, 'counter');

        return response()->json(['success' => true, 'data' => new PaymentResource($payment->load(['vendor', 'orders', 'verificationAttempts']))], 201);
    }

    public function storeLegacy(Request $request)
    {
        abort(410, 'ยกเลิกการยืนยันยอดจากข้อมูลที่ลูกค้าส่งโดยตรง กรุณาใช้การตรวจสอบสลิป');
    }

    public function callback(Request $request)
    {
        // No signed gateway integration exists. Authenticated customer input is not proof of payment.
        abort(403, 'ไม่อนุญาตให้ยืนยันการชำระเงินผ่าน callback จำลอง');
    }

    public function show(Request $request, int $id)
    {
        $payment = $this->ownedPayment($request, $id);

        // Status reads must never invoke the dummy gateway and mark a payment paid.
        return response()->json(['success' => true, 'data' => $this->resource($payment)]);
    }

    public function uploadSlip(Request $request, int $id)
    {
        $payment = $this->ownedPayment($request, $id);
        $request->validate(['slip' => ['required', 'image', 'mimes:jpg,jpeg,png,webp', 'max:4096']]);
        try {
            $payment = $this->slips->submit($payment, $request->file('slip'), $request->user()->id);
        } catch (RuntimeException $e) {
            return response()->json(['success' => false, 'message' => $e->getMessage(), 'data' => $this->resource($payment->refresh())], 503);
        }

        return response()->json([
            'success' => true,
            'message' => $payment->status === 'paid' ? 'ร้านค้ายืนยันการชำระเงินแล้ว' : 'ส่งสลิปแล้ว รอร้านค้าตรวจสอบและยืนยัน',
            'data' => $this->resource($payment),
        ]);
    }

    public function refund(Request $request, int $id)
    {
        $this->ownedPayment($request, $id);
        // A dummy gateway cannot return real transferred funds.
        abort(422, 'กรุณาติดต่อผู้ดูแลเพื่อดำเนินการคืนเงินจริงและตรวจสอบหลักฐาน');
    }

    private function ownedPayment(Request $request, int $id): Payment
    {
        $payment = Payment::with('checkoutSession')->findOrFail($id);
        abort_unless($payment->checkoutSession?->user_id === $request->user()->id, 403);

        return $payment;
    }

    private function resource(Payment $payment): PaymentResource
    {
        return new PaymentResource($payment->load(['vendor', 'orders', 'verifiedAttempt', 'verificationAttempts']));
    }
}
