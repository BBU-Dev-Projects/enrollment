<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Payment;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\StreamedResponse;

class PaymentReceiptController extends Controller
{
    public function show(Request $request, int $id): StreamedResponse
    {
        $user = $request->user();
        $payment = Payment::query()
            ->when(! in_array($user->role, ['admin', 'staff'], true), fn ($query) => $query
                ->whereHas('enrollment', fn ($query) => $query->where('student_id', $user->id)))
            ->findOrFail($id);

        abort_unless($payment->receipt_image && Storage::disk('local')->exists($payment->receipt_image), 404);

        return Storage::disk('local')->response($payment->receipt_image, null, [
            'Cache-Control' => 'private, no-store',
            'X-Content-Type-Options' => 'nosniff',
        ]);
    }
}
