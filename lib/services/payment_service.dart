import 'dart:async';

import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:supabase/supabase.dart' show FunctionException;

import 'supabase_service.dart';

class RazorpayPaymentResult {
  final bool success;
  final String? paymentId;
  final String? errorMessage;

  const RazorpayPaymentResult.success(this.paymentId)
      : success = true,
        errorMessage = null;

  const RazorpayPaymentResult.failure(this.errorMessage)
      : success = false,
        paymentId = null;
}

/// Wraps the Razorpay Checkout SDK's event-based API in a `Future`, backed
/// by the `create-razorpay-order` / `verify-razorpay-payment` edge functions.
/// The server (not this client) decides how much is actually payable, so
/// nothing here passes an amount to Razorpay directly.
class PaymentService {
  /// Opens Razorpay Checkout for the signed-in user's current cart and
  /// resolves once the payment is either verified or abandoned/failed.
  static Future<RazorpayPaymentResult> payForCart({
    String? contactPhone,
    String? contactEmail,
    String couponCode = '',
    int walletAmount = 0,
    int tip = 0,
  }) {
    final completer = Completer<RazorpayPaymentResult>();
    final razorpay = Razorpay();
    bool _cleanedUp = false;
    // The Razorpay order the payment is riding on: the error event does not
    // carry it, but a capture that succeeded while the callback was lost can
    // only be confirmed against the order the checkout was opened with.
    String? _orderId;

    void cleanup() {
      if (!_cleanedUp) {
        _cleanedUp = true;
        razorpay.clear();
      }
    }

    // Every path ends here, and only the first one counts: the SDK's
    // callbacks, the timeout and the verify round-trip can race, and a
    // second complete() on a Completer throws — out of an SDK callback,
    // where nothing catches it.
    void finish(RazorpayPaymentResult result) {
      if (!completer.isCompleted) completer.complete(result);
      cleanup();
    }

    // Safety timeout: if no event fires within 15 minutes, give up.
    // (The user may have closed the checkout sheet without completing or
    // abandoning.) It used to be 5, which is shorter than a slow bank OTP
    // flow — the money was captured while the app said "timed out". A
    // capture that lands after this still gets recorded by the webhook
    // and picked up by claim-razorpay-payment on the next attempt.
    final timeout = Timer(const Duration(minutes: 15), () {
      finish(
        const RazorpayPaymentResult.failure(
          'Payment timed out. If money was taken, it will be matched to '
          'your next attempt.',
        ),
      );
    });

    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, (
      PaymentSuccessResponse response,
    ) async {
      timeout.cancel();
      try {
        final verifyResponse = await SupabaseService.client.functions.invoke(
          'verify-razorpay-payment',
          body: {
            'order_id': response.orderId,
            'payment_id': response.paymentId,
            'signature': response.signature,
          },
        );
        final valid = verifyResponse.data is Map
            ? verifyResponse.data['valid'] == true
            : false;
        if (valid) {
          finish(RazorpayPaymentResult.success(response.paymentId));
        } else {
          finish(
            const RazorpayPaymentResult.failure(
              'Payment could not be verified. Please try again.',
            ),
          );
        }
      } catch (_) {
        // Verification could not run (offline, function down). The webhook
        // still records the capture server-side; the next attempt claims it.
        finish(
          const RazorpayPaymentResult.failure(
            'Payment could not be verified. Please try again.',
          ),
        );
      }
    });

    razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, (
      PaymentFailureResponse response,
    ) async {
      timeout.cancel();
      final message = response.message ?? 'Payment was not completed.';
      // The known Razorpay handoff bug (razorpay-flutter #408, and seen live
      // on our own checkout on 23-Oct: the money is captured on Razorpay's
      // side while the "Something went wrong" dialog eats both callbacks).
      // Before declaring the failure, ask the gateway whether it actually
      // took this order's payment. A user backing out of the sheet already
      // carries no charge, so it skips the extra round trip only after the
      // claim returns paid: false.
      if (_orderId != null && !completer.isCompleted) {
        try {
          final claim = await SupabaseService.client.functions.invoke(
            'claim-razorpay-payment',
            body: {'order_id': _orderId},
          );
          final paid = claim.data is Map ? claim.data['paid'] == true : false;
          final claimedId = claim.data is Map
              ? claim.data['payment_id'] as String?
              : null;
          if (paid && claimedId != null) {
            finish(RazorpayPaymentResult.success(claimedId));
            return;
          }
        } catch (_) {
          // The claim could not run (offline, edge function down); the failure
          // event stands as-is rather than being swallowed.
        }
      }
      finish(RazorpayPaymentResult.failure(message));
    });

    razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, (
      ExternalWalletResponse response,
    ) {
      timeout.cancel();
      finish(
        const RazorpayPaymentResult.failure(
          'External wallet payments are not supported yet.',
        ),
      );
    });

    () async {
      try {
        final orderResponse = await SupabaseService.client.functions.invoke(
          'create-razorpay-order',
          body: {
            'receipt': 'infinity_${DateTime.now().millisecondsSinceEpoch}',
            'coupon_code': couponCode,
            'wallet_amount': walletAmount,
            'tip': tip,
          },
        );
        final data = orderResponse.data as Map;
        _orderId = data['order_id'] as String?;
        final options = {
          'key': data['key_id'],
          'amount': data['amount'],
          'order_id': data['order_id'],
          'currency': 'INR',
          'name': 'Infinity',
          'description': 'Order payment',
          if (contactPhone != null || contactEmail != null)
            'prefill': {
              if (contactPhone != null) 'contact': contactPhone,
              if (contactEmail != null) 'email': contactEmail,
            },
        };
        razorpay.open(options);
      } on FunctionException catch (e) {
        timeout.cancel();
        final message = e.details is Map ? e.details['error'] as String? : null;
        finish(
          RazorpayPaymentResult.failure(
            message ?? 'Could not start the payment.',
          ),
        );
      } catch (_) {
        timeout.cancel();
        finish(
          const RazorpayPaymentResult.failure(
            'Could not start the payment.',
          ),
        );
      }
    }();

    return completer.future;
  }
}
