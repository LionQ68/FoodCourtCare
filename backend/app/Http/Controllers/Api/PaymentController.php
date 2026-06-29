<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\PaymentRequest;
use App\Http\Resources\PaymentResource;
use App\Models\Order;
use App\Models\Payment;
use Illuminate\Http\Request;

class PaymentController extends Controller
{
    public function store(PaymentRequest $request)
    {
        $order = Order::query()->findOrFail($request->validated('order_id'));
        $payment = Payment::query()->updateOrCreate(['order_id' => $order->id], $request->validated() + ['user_id' => $request->user()->id, 'amount' => $order->total, 'status' => 'paid', 'paid_at' => now()]);

        return new PaymentResource($payment);
    }

    public function show(Payment $payment) { return new PaymentResource($payment->load('order')); }
    public function history(Request $request) { return PaymentResource::collection($request->user()->payments()->latest()->paginate()); }
}