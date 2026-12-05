import 'package:appmobi/core/vietqr_helper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('VietQrHelper', () {
    test('prefers backend qr_payload when provided', () {
      const backendPayload = '00020101021238540010A00000072701240006970436011012345678900208QRIBFTTA53037045802VN6304ABCD';
      final resolved = VietQrHelper.resolvePayload({
        'qr_payload': backendPayload,
        'bank_id': 'MB',
        'bank_account_no': '999999',
      });
      expect(resolved, backendPayload);
    });

    test('returns null instead of falling back to personal account or MB BIN', () {
      expect(
        VietQrHelper.resolvePayload({'amount': 100000, 'reference': 'H2T1'}),
        isNull,
      );
      expect(
        VietQrHelper.resolvePayload({
          'bank_id': 'UNKNOWN_BANK',
          'bank_account_no': '123456789',
          'amount': 100000,
        }),
        isNull,
      );
    });

    test('uses backend bank_bin and normalizes Vietnamese reference to ASCII', () {
      final payload = VietQrHelper.resolvePayload({
        'bank_id': 'CUSTOM',
        'bank_bin': '970436',
        'bank_account_no': '1234567890',
        'amount': 150000,
        'reference': 'Thanh toán hóa đơn H2T15',
      });
      expect(payload, isNotNull);
      expect(payload, contains('970436'));
      expect(payload, contains('thanh toan hoa don h2t15'));
      expect(payload, isNot(contains('á')));
    });

    test('calculates TLV length in UTF-8 bytes', () {
      expect(VietQrHelper.tlv('08', 'H2T10'), '0805H2T10');
      expect(VietQrHelper.tlv('08', 'Đ'), '0802Đ');
    });
  });
}
