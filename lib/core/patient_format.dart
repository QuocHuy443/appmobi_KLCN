import 'package:intl/intl.dart';

String patientMoney(dynamic value) {
  final parsed = value is num ? value : num.tryParse('${value ?? ''}'.trim()) ?? 0;
  final formatted = NumberFormat.decimalPattern('vi_VN').format(parsed.round());
  return '$formatted ₫';
}

String patientDate(dynamic value) {
  final text = value?.toString() ?? '';
  final parsed = DateTime.tryParse(text);
  if (parsed == null) return text;
  return DateFormat(text.length > 10 ? 'dd/MM/yyyy HH:mm' : 'dd/MM/yyyy').format(parsed);
}

/// Chuyển chuỗi tiếng Việt sang chữ thường không dấu để phục vụ tìm kiếm.
String normalizeVietnamese(String input) {
  if (input.isEmpty) return '';
  const diacriticMap = <String, String>{
    'à': 'a', 'á': 'a', 'ạ': 'a', 'ả': 'a', 'ã': 'a',
    'â': 'a', 'ầ': 'a', 'ấ': 'a', 'ậ': 'a', 'ẩ': 'a', 'ẫ': 'a',
    'ă': 'a', 'ằ': 'a', 'ắ': 'a', 'ặ': 'a', 'ẳ': 'a', 'ẵ': 'a',
    'è': 'e', 'é': 'e', 'ẹ': 'e', 'ẻ': 'e', 'ẽ': 'e',
    'ê': 'e', 'ề': 'e', 'ế': 'e', 'ệ': 'e', 'ể': 'e', 'ễ': 'e',
    'ì': 'i', 'í': 'i', 'ị': 'i', 'ỉ': 'i', 'ĩ': 'i',
    'ò': 'o', 'ó': 'o', 'ọ': 'o', 'ỏ': 'o', 'õ': 'o',
    'ô': 'o', 'ồ': 'o', 'ố': 'o', 'ộ': 'o', 'ổ': 'o', 'ỗ': 'o',
    'ơ': 'o', 'ờ': 'o', 'ớ': 'o', 'ợ': 'o', 'ở': 'o', 'ỡ': 'o',
    'ù': 'u', 'ú': 'u', 'ụ': 'u', 'ủ': 'u', 'ũ': 'u',
    'ư': 'u', 'ừ': 'u', 'ứ': 'u', 'ự': 'u', 'ử': 'u', 'ữ': 'u',
    'ỳ': 'y', 'ý': 'y', 'ỵ': 'y', 'ỷ': 'y', 'ỹ': 'y',
    'đ': 'd',
  };
  final lower = input.toLowerCase();
  final buffer = StringBuffer();
  for (var i = 0; i < lower.length; i++) {
    final ch = lower[i];
    buffer.write(diacriticMap[ch] ?? ch);
  }
  return buffer.toString();
}
