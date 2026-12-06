import 'dart:convert';

import 'patient_format.dart';

/// Tiện ích chuẩn hóa và sinh chuỗi EMVCo/NAPAS VietQR theo chuẩn UTF-8 byte.
class VietQrHelper {
  VietQrHelper._();

  static const Map<String, String> _bankBins = {
    'MB': '970422',
    'MBBANK': '970422',
    'VCB': '970436',
    'VIETCOMBANK': '970436',
    'TCB': '970407',
    'TECHCOMBANK': '970407',
    'BIDV': '970418',
    'ICB': '970415',
    'CTG': '970415',
    'VIETINBANK': '970415',
    'ACB': '970416',
    'VPB': '970432',
    'VPBANK': '970432',
    'TPB': '970423',
    'TPBANK': '970423',
    'STB': '970403',
    'SACOMBANK': '970403',
    'VIB': '970441',
    'SHB': '970443',
    'MSB': '970426',
    'HDB': '970437',
    'OCB': '970448',
    'AGRIBANK': '970405',
    'VBA': '970405',
  };

  /// Ưu tiên `backendBin` từ máy chủ; trả về null nếu không xác định được BIN hợp lệ.
  static String? resolveBankBin(String bankId, {String? backendBin}) {
    final cleanBackendBin = (backendBin ?? '').trim();
    if (RegExp(r'^\d{6}$').hasMatch(cleanBackendBin)) {
      return cleanBackendBin;
    }
    final normalized = bankId.trim().toUpperCase();
    if (RegExp(r'^\d{6}$').hasMatch(normalized)) {
      return normalized;
    }
    return _bankBins[normalized];
  }

  static String _stripDiacriticsPreserveCase(String input) {
    final buffer = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      final stripped = normalizeVietnamese(ch);
      buffer.write(ch != ch.toLowerCase() ? stripped.toUpperCase() : stripped);
    }
    return buffer.toString();
  }

  /// Chuẩn hóa nội dung chuyển khoản sang ASCII không dấu (giữ nguyên chữ hoa/thường) và giới hạn tối đa 99 byte.
  static String sanitizeTransferReference(String reference) {
    final ascii = _stripDiacriticsPreserveCase(reference)
        .replaceAll(RegExp(r'[^\x20-\x7E]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (ascii.length <= 99) return ascii;
    return ascii.substring(0, 99).trimRight();
  }

  /// Tạo trường TLV với độ dài tính theo số byte UTF-8.
  static String tlv(String tag, String value) {
    final byteLen = utf8.encode(value).length;
    return '$tag${byteLen.toString().padLeft(2, '0')}$value';
  }

  /// Tính mã kiểm tra CRC16-CCITT (đa thức 0x1021) trên chuỗi byte UTF-8.
  static String crc16Ccitt(String input) {
    var crc = 0xFFFF;
    for (final byte in utf8.encode(input)) {
      crc ^= (byte & 0xFF) << 8;
      for (var i = 0; i < 8; i++) {
        crc = (crc & 0x8000) != 0
            ? ((crc << 1) ^ 0x1021) & 0xFFFF
            : (crc << 1) & 0xFFFF;
      }
    }
    return crc.toRadixString(16).toUpperCase().padLeft(4, '0');
  }

  /// Sinh payload VietQR chuẩn EMVCo/NAPAS; trả về null nếu thiếu cấu hình ngân hàng.
  static String? buildPayload({
    required String bankId,
    required String accountNo,
    required String amount,
    String reference = '',
    String? backendBin,
  }) {
    final bin = resolveBankBin(bankId, backendBin: backendBin);
    final acc = accountNo.trim();
    if (bin == null || bin.isEmpty || acc.isEmpty) {
      return null;
    }

    final beneficiary = tlv('00', bin) + tlv('01', acc);
    final merchantInfo = tlv('00', 'A000000727') +
        tlv('01', beneficiary) +
        tlv('02', 'QRIBFTTA');

    final amt = (num.tryParse(amount.trim()) ?? 0).round();
    final amountField = amt > 0 ? tlv('54', amt.toString()) : '';
    final cleanRef = sanitizeTransferReference(reference);
    final extra = cleanRef.isNotEmpty ? tlv('62', tlv('08', cleanRef)) : '';

    final unsigned = '${tlv('00', '01')}'
        '${tlv('01', amt > 0 ? '12' : '11')}'
        '${tlv('38', merchantInfo)}'
        '${tlv('53', '704')}'
        '$amountField'
        '${tlv('58', 'VN')}'
        '${extra}6304';
    return '$unsigned${crc16Ccitt(unsigned)}';
  }

  /// Ưu tiên dùng `qr_payload` do Backend trả về; chỉ tự dựng khi thiếu và đủ thông tin.
  static String? resolvePayload(Map<String, dynamic> payment) {
    final backendPayload = (payment['qr_payload'] ?? '').toString().trim();
    if (backendPayload.isNotEmpty) {
      return backendPayload;
    }
    return buildPayload(
      bankId: (payment['bank_id'] ?? '').toString(),
      accountNo: (payment['bank_account_no'] ?? '').toString(),
      amount: (payment['amount'] ?? 0).toString(),
      reference: (payment['reference'] ?? '').toString(),
      backendBin: payment['bank_bin']?.toString(),
    );
  }
}
