import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/utils/checkout_url.dart';

void main() {
  test('принимает https на хосте платёжного провайдера', () {
    expect(
      isSafeCheckoutUrl('https://pay.smartpay.tj/checkout?invoice=1'),
      isTrue,
    );
    expect(isSafeCheckoutUrl('https://alif.tj/payment/checkout'), isTrue);
    expect(isSafeCheckoutUrl('https://dcnext-ecom.dc.tj/pay'), isTrue);
    expect(isSafeCheckoutUrl('https://www.eskhata.com/pay'), isTrue);
  });

  test('отклоняет чужую схему, userinfo и чужой хост', () {
    expect(isSafeCheckoutUrl('javascript:alert(1)'), isFalse);
    expect(isSafeCheckoutUrl('http://smartpay.tj/pay'), isFalse);
    expect(isSafeCheckoutUrl('https://user:pass@smartpay.tj/pay'), isFalse);
    expect(isSafeCheckoutUrl('https://evilsmartpay.tj/pay'), isFalse);
    expect(isSafeCheckoutUrl('https://example.com/pay'), isFalse);
    expect(isSafeCheckoutUrl('not a url'), isFalse);
  });
}
