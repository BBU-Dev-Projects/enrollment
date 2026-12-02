<?php

namespace App\Services;

use App\Exceptions\PayWayException;
use App\Models\Enrollment;
use App\Models\Payment;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

class PayWayService
{
    private const PURCHASE_HASH_FIELDS = [
        'req_time', 'merchant_id', 'tran_id', 'amount', 'items', 'shipping',
        'firstname', 'lastname', 'email', 'phone', 'type', 'payment_option',
        'return_url', 'cancel_url', 'continue_success_url', 'return_deeplink',
        'currency', 'custom_fields', 'return_params', 'payout', 'lifetime',
        'additional_params', 'google_pay_token', 'skip_success_page',
    ];

    public function isConfigured(): bool
    {
        return (bool) config('payway.enabled')
            && filled(config('payway.api_key')) && filled(config('payway.merchant_id'));
    }

    public function purchaseFields(Payment $payment): array
    {
        $this->assertConfigured();
        $student = $payment->enrollment->student;
        $names = explode(' ', trim($student->name), 2);
        $fields = [
            'req_time' => $payment->created_at->copy()->utc()->format('YmdHis'),
            'merchant_id' => (string) config('payway.merchant_id'),
            'tran_id' => $payment->gateway_transaction_id,
            'amount' => number_format((float) $payment->amount, 2, '.', ''),
            'firstname' => mb_substr($names[0], 0, 100),
            'lastname' => mb_substr($names[1] ?? '', 0, 100),
            'email' => mb_strlen($student->email) <= 50 ? $student->email : '',
            'phone' => $student->phone ?? '',
            'type' => 'purchase',
            'payment_option' => 'abapay_khqr_deeplink',
            'return_url' => base64_encode(config('payway.callback_url') ?: route('payway.callback')),
            'cancel_url' => route('payway.return'),
            'continue_success_url' => route('payway.return'),
            'return_deeplink' => base64_encode(json_encode([
                'ios_scheme' => config('payway.ios_scheme'),
                'android_scheme' => config('payway.android_scheme'),
            ], JSON_THROW_ON_ERROR)),
            'currency' => 'USD',
            'lifetime' => (string) config('payway.lifetime'),
        ];
        $fields['hash'] = $this->hash(implode('', array_map(fn ($field) => $fields[$field] ?? '', self::PURCHASE_HASH_FIELDS)));

        return $fields;
    }

    public function initialize(Payment $payment): Payment
    {
        try {
            $response = $this->request('purchase', $this->purchaseFields($payment), multipart: true);
        } catch (PayWayException $error) {
            $payment->update(['gateway_status' => 'UNKNOWN']);
            throw $error;
        }
        $code = (string) data_get($response, 'status.code', '');
        if ($code === '') {
            $payment->update(['gateway_status' => 'UNKNOWN']);
            throw new PayWayException('PayWay returned an incomplete response. Check payment status before trying again.', 502);
        }
        if (! in_array($code, ['0', '00'], true)) {
            $this->finish($payment, 'FAILED');
            throw new PayWayException('ABA PayWay could not create checkout. Choose Cash or try again.', 502);
        }
        // PayWay answers with a KHQR (qrString + qrImage) and an ABA Mobile
        // deeplink; older responses carried a hosted checkout_qr_url instead.
        $checkout = $response['checkout_qr_url'] ?? null;
        $checkout = is_string($checkout) && $this->isCheckoutUrl($checkout) ? $checkout : null;
        $qrString = $response['qrString'] ?? $response['qr_string'] ?? null;
        $qrString = is_string($qrString) && $qrString !== '' && strlen($qrString) <= 1000 ? $qrString : null;
        $qrImage = $response['qrImage'] ?? null;
        $qrImage = is_string($qrImage) && str_starts_with($qrImage, 'data:image/png;base64,') && strlen($qrImage) <= 200_000
            ? $qrImage : null;
        $deeplink = $response['abapay_deeplink'] ?? null;
        if (! is_string($deeplink) || parse_url($deeplink, PHP_URL_SCHEME) !== 'abamobilebank'
            || parse_url($deeplink, PHP_URL_HOST) !== 'ababank.com') {
            $deeplink = null;
        }
        if (data_get($response, 'status.tran_id') !== $payment->gateway_transaction_id
            || ($checkout === null && $qrString === null && $deeplink === null)) {
            $payment->update(['gateway_status' => 'UNKNOWN']);
            throw new PayWayException('Checkout could not be opened. Check the payment status before trying again.', 502);
        }
        $payment->update([
            'gateway_checkout_url' => $checkout,
            'gateway_deeplink' => $deeplink,
            'gateway_qr_string' => $qrString,
            'gateway_qr_image' => $qrImage,
        ]);
        Payment::whereKey($payment->id)->where('status', 'pending')->update(['gateway_status' => 'PENDING']);

        return $payment->fresh();
    }

    public function refresh(Payment $payment): Payment
    {
        if ($payment->status === 'verified') {
            return $payment;
        }
        $endpoint = $payment->created_at->lt(now()->subDays(7)) ? 'transaction-detail' : 'check-transaction-2';
        $result = $this->request($endpoint, $this->controlFields($payment));
        if (! in_array((string) data_get($result, 'status.code'), ['0', '00'], true)) {
            throw new PayWayException('PayWay has not confirmed this payment yet. Check again shortly.', 409);
        }
        if (data_get($result, 'status.tran_id') !== $payment->gateway_transaction_id) {
            throw new PayWayException('The PayWay transaction could not be matched. Contact the school.', 409);
        }
        $data = $result['data'] ?? [];
        $status = $data['payment_status'] ?? '';
        if ($status === 'APPROVED' && in_array($data['payment_status_code'] ?? null, [0, '0'], true)) {
            if (! isset($data['original_currency']) && ($data['payment_currency'] ?? '') !== 'USD') {
                $details = $this->request('transaction-detail', $this->controlFields($payment));
                if (! in_array((string) data_get($details, 'status.code'), ['0', '00'], true)
                    || data_get($details, 'status.tran_id') !== $payment->gateway_transaction_id
                    || data_get($details, 'data.payment_status') !== 'APPROVED') {
                    throw new PayWayException('The payment currency could not be verified. Contact the school.', 409);
                }
                $data = $details['data'];
            }
            $amount = $data['original_amount'] ?? null;
            $currency = $data['original_currency'] ?? $data['payment_currency'] ?? '';
            if (! is_numeric($amount) || (int) round((float) $amount * 100) !== (int) round((float) $payment->amount * 100)
                || $currency !== 'USD' || (float) ($data['refund_amount'] ?? 0) !== 0.0) {
                throw new PayWayException('The payment amount or currency could not be verified. Contact the school.', 409);
            }

            return $this->finish($payment, 'APPROVED', $data['apv'] ?? null);
        }
        if (in_array($status, ['DECLINED', 'CANCELLED'], true)) {
            return $this->finish($payment, $status);
        }
        Payment::whereKey($payment->id)->where('status', 'pending')->update(['gateway_status' => 'PENDING', 'gateway_checked_at' => now()]);

        return $payment->fresh();
    }

    public function cancel(Payment $payment): Payment
    {
        if ($payment->status !== 'pending') {
            return $payment;
        }
        $result = $this->request('close-transaction', $this->controlFields($payment));
        if (! in_array((string) data_get($result, 'status.code'), ['0', '00'], true)
            || data_get($result, 'status.tran_id') !== $payment->gateway_transaction_id) {
            $current = $this->refresh($payment);
            if ($current->status === 'verified') {
                return $current;
            }
            throw new PayWayException('PayWay could not close this payment yet. Check its status before choosing another method.', 409);
        }

        return $this->finish($payment, 'CANCELLED');
    }

    public function validCallback(array $body, string $signature): bool
    {
        if (! $this->isConfigured() || $signature === '') {
            return false;
        }
        ksort($body, SORT_STRING);
        $values = array_map(fn ($value) => is_array($value) ? json_encode($value, JSON_THROW_ON_ERROR) : (string) $value, $body);

        return hash_equals($this->hash(implode('', $values)), $signature);
    }

    private function finish(Payment $payment, string $gatewayStatus, ?string $reference = null): Payment
    {
        return DB::transaction(function () use ($payment, $gatewayStatus, $reference) {
            $enrollment = Enrollment::lockForUpdate()->findOrFail($payment->enrollment_id);
            $current = Payment::lockForUpdate()->findOrFail($payment->id);
            if ($current->status === 'verified') {
                return $current;
            }
            $paid = $gatewayStatus === 'APPROVED';
            $current->update([
                'status' => $paid ? 'verified' : 'rejected',
                'gateway_status' => $gatewayStatus,
                'gateway_reference' => $reference,
                'gateway_checked_at' => now(),
                'paid_at' => $paid ? now() : null,
            ]);
            if ($paid && $enrollment->status === 'pending') {
                $enrollment->load(['course', 'payments']);
                if ($enrollment->paymentSummary()['is_fully_paid']) {
                    $enrollment->update(['status' => 'approved']);
                }
            }

            return $current;
        }, 3);
    }

    private function controlFields(Payment $payment): array
    {
        $fields = [
            'req_time' => now()->utc()->format('YmdHis'),
            'merchant_id' => (string) config('payway.merchant_id'),
            'tran_id' => $payment->gateway_transaction_id,
        ];
        $fields['hash'] = $this->hash(implode('', $fields));

        return $fields;
    }

    private function request(string $endpoint, array $fields, bool $multipart = false): array
    {
        $this->assertConfigured();
        $url = preg_replace('~/purchase$~', '/'.$endpoint, (string) config('payway.api_url'));
        try {
            $request = Http::acceptJson()->connectTimeout(5)->timeout(15);
            $response = ($multipart ? $request->asMultipart() : $request)->post($url, $fields);
        } catch (ConnectionException) {
            throw new PayWayException('PayWay is taking too long to respond. Check the payment status before trying again.');
        }
        $body = $response->json();
        $code = (string) data_get($body, 'status.code', '');
        $configurationRejected = $endpoint === 'purchase'
            && in_array($response->status(), [400, 401, 403, 422], true)
            && in_array($code, ['1', '21', '22', '23', '26'], true);
        if ($configurationRejected) {
            Log::warning('PayWay rejected checkout configuration.', [
                'http_status' => $response->status(),
                'gateway_code' => $code,
            ]);
        }
        if ((! $response->successful() && ! $configurationRejected) || ! is_array($body)) {
            throw new PayWayException('PayWay is temporarily unavailable. Check the payment status before trying again.');
        }

        return $body;
    }

    private function assertConfigured(): void
    {
        if (! $this->isConfigured()) {
            throw new PayWayException('ABA PayWay is not available yet. Choose Cash or try later.');
        }
    }

    private function hash(string $value): string
    {
        return base64_encode(hash_hmac('sha512', $value, (string) config('payway.api_key'), true));
    }

    private function isCheckoutUrl(string $url): bool
    {
        $host = parse_url($url, PHP_URL_HOST);

        return parse_url($url, PHP_URL_SCHEME) === 'https' && is_string($host) && str_ends_with($host, '.payway.com.kh');
    }
}
