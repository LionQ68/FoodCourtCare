<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Payment;
use App\Services\Payments\VendorPaymentReviewService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;

class VendorPaymentReviewController extends Controller
{
    private function owned(Request $r)
    {
        return Payment::whereHas('vendor', fn ($q) => $q->where('user_id', $r->user()->id));
    }

    public function index(Request $r)
    {
        return response()->json(['data' => $this->owned($r)->where('status', 'pending')->where('raw_payload->review->status', 'pending')->with('checkoutSession.items.vendorMenu.food')->orderBy('id')->get()->map(fn ($p) => [
            'id' => $p->id, 'amount' => $p->amount, 'currency' => $p->currency, 'review' => data_get($p->raw_payload, 'review'),
            'receiver' => data_get($p->raw_payload, 'receiver'), 'customer' => $p->checkoutSession->user->name,
            'items' => $p->checkoutSession->items->filter(fn ($i) => (int) $i->vendorMenu->vendor_id === (int) $p->vendor_id)->map(fn ($i) => ['name' => $i->vendorMenu->food?->name, 'quantity' => $i->quantity])->values(),
        ])]);
    }

    public function slip(Request $r, int $id)
    {
        $p = $this->owned($r)->findOrFail($id);
        $attempt = $p->verificationAttempts()->whereKey(data_get($p->raw_payload, 'review.attempt_id'))->firstOrFail();
        abort_unless(Storage::disk('local')->exists($attempt->slip_path), 404);

        return Storage::disk('local')->response($attempt->slip_path, 'slip', ['Cache-Control' => 'private, no-store']);
    }

    public function decide(Request $r, int $id, VendorPaymentReviewService $service)
    {
        $v = $r->validate([
            'attempt_id' => 'required|integer',
            'approve' => 'required|boolean',
            'note' => [
                Rule::requiredIf(fn () => ! $r->boolean('approve')),
                'nullable',
                'string',
                'min:3',
                'max:255',
            ],
        ]);
        $p = $service->decide($id, $r->user()->id, $v['attempt_id'], $v['approve'], trim($v['note'] ?? ''));

        return response()->json(['data' => ['id' => $p->id, 'status' => $p->status]]);
    }
}
