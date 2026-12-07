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

/// Định dạng chỉ số sinh tồn kèm đơn vị mà không bị lặp đơn vị sẵn có từ CSDL.
String formatVitalUnit(dynamic rawValue, String unit) {
  final text = (rawValue ?? '').toString().trim();
  if (text.isEmpty || text == '--' || text == '-' || text.toLowerCase() == 'chưa đo') {
    return 'Chưa đo';
  }
  final escaped = RegExp.escape(unit.trim());
  final cleaned = text
      .replaceAll(RegExp(r'\s*' + escaped + r'\s*$', caseSensitive: false), '')
      .trim();
  if (cleaned.isEmpty) return 'Chưa đo';
  return '$cleaned $unit';
}

/// Ghép học vị và họ tên bác sĩ mà không lặp tiền tố BS.
String formatDoctorName(dynamic hocVi, dynamic hoTen) {
  final degree = (hocVi ?? '').toString().trim();
  final name = (hoTen ?? '').toString().trim();
  if (degree.isEmpty) return name.isEmpty ? 'Bác sĩ điều trị' : name;
  if (name.isEmpty) return degree;

  final degreeLower = degree.toLowerCase();
  final nameLower = name.toLowerCase();
  if (nameLower.startsWith(degreeLower)) {
    return name;
  }
  if (degreeLower.contains('bs') &&
      RegExp(r'^bs\.?\s+', caseSensitive: false).hasMatch(name)) {
    final strippedName =
        name.replaceFirst(RegExp(r'^bs\.?\s+', caseSensitive: false), '').trim();
    return '$degree $strippedName'.trim();
  }
  return '$degree $name'.trim();
}

/// Định dạng thông tin kinh nghiệm bác sĩ mà không nối thừa chữ khi dữ liệu đã là mô tả.
String formatDoctorExperience(dynamic rawExp) {
  final text = (rawExp ?? '').toString().trim();
  if (text.isEmpty) return 'Bác sĩ chuyên khoa';
  if (RegExp(r'^\d+$').hasMatch(text)) {
    return '$text năm kinh nghiệm';
  }
  return text;
}

/// Việt hóa mã trạng thái cận lâm sàng (CLS) cũ dạng enum.
String formatLabStatus(dynamic rawStatus) {
  final text = (rawStatus ?? '').toString().trim();
  if (text.isEmpty) return 'Đã có kết quả';
  switch (text.toUpperCase()) {
    case 'DA_DUYET':
      return 'Đã duyệt';
    case 'DA_CO_KET_QUA':
      return 'Đã có kết quả';
    case 'HOAN_THANH':
      return 'Hoàn thành';
    case 'CHO_THUC_HIEN':
      return 'Chờ thực hiện';
    case 'DANG_THUC_HIEN':
      return 'Đang thực hiện';
    case 'DA_HUY':
      return 'Đã hủy';
    default:
      return text;
  }
}

/// Tạo 2 chữ cái viết tắt từ họ tên bệnh nhân để hiển thị trên ảnh đại diện dự phòng.
String patientInitials(String? fullName) {
  final parts = (fullName ?? '')
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
      .toUpperCase();
}
