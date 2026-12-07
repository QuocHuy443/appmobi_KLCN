import '../widgets/request_error.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
import '../core/app_colors.dart';
import '../core/patient_format.dart';
import '../services/auth_service.dart';
import '../services/patient_api_service.dart';
import 'auth_screen.dart';

class VitalEvaluation {
  final String displayValue;
  final String unit;
  final String status;
  final Color statusColor;

  const VitalEvaluation({
    required this.displayValue,
    required this.unit,
    required this.status,
    required this.statusColor,
  });
}

/// Chuẩn hóa và đánh giá lâm sàng các chỉ số sinh tồn từ backend.
VitalEvaluation evaluateVitalMetric(String kind, dynamic rawValue,
    {dynamic secondaryRawValue}) {
  String cleanRaw(dynamic v) => (v ?? '').toString().trim();

  bool isUnmeasured(String text) {
    final lower = text.toLowerCase();
    return text.isEmpty ||
        text == '—' ||
        text == '-' ||
        lower == 'chưa đo' ||
        lower == 'chua do' ||
        lower == 'null';
  }

  double? extractFirstNumber(String text) {
    final match = RegExp(r'-?\d+(?:[.,]\d+)?').firstMatch(text);
    if (match == null) return null;
    return double.tryParse(match.group(0)!.replaceAll(',', '.'));
  }

  String stripKnownUnits(String text, List<String> units) {
    var result = text.trim();
    for (final unit in units) {
      result = result.replaceAll(
          RegExp('\\s*${RegExp.escape(unit)}\\s*', caseSensitive: false), ' ');
    }
    return result.trim();
  }

  if (kind == 'heart_rate') {
    final text = cleanRaw(rawValue);
    if (isUnmeasured(text)) {
      return const VitalEvaluation(
        displayValue: 'Chưa đo',
        unit: '',
        status: 'Chưa đo',
        statusColor: AppColors.slate500,
      );
    }
    final numVal = extractFirstNumber(text);
    final valuePart = stripKnownUnits(text, ['bpm', 'lần/phút', 'lan/phut']);
    final display = valuePart.isNotEmpty ? valuePart : text;
    if (numVal == null) {
      return VitalEvaluation(
        displayValue: display,
        unit: 'bpm',
        status: 'Đã ghi nhận',
        statusColor: AppColors.slate600,
      );
    }
    if (numVal < 60) {
      return VitalEvaluation(
        displayValue: display,
        unit: 'bpm',
        status: 'Nhịp chậm',
        statusColor: AppColors.amber500,
      );
    }
    if (numVal > 100) {
      return VitalEvaluation(
        displayValue: display,
        unit: 'bpm',
        status: 'Nhịp nhanh',
        statusColor: AppColors.rose500,
      );
    }
    return VitalEvaluation(
      displayValue: display,
      unit: 'bpm',
      status: 'Bình thường',
      statusColor: AppColors.emerald500,
    );
  }

  if (kind == 'blood_pressure') {
    final text = cleanRaw(rawValue);
    if (isUnmeasured(text)) {
      return const VitalEvaluation(
        displayValue: 'Chưa đo',
        unit: '',
        status: 'Chưa đo',
        statusColor: AppColors.slate500,
      );
    }
    final valuePart = stripKnownUnits(text, ['mmhg']);
    final display = valuePart.isNotEmpty ? valuePart : text;
    final bpMatch = RegExp(r'(\d{2,3})\s*/\s*(\d{2,3})').firstMatch(display);
    if (bpMatch == null) {
      return VitalEvaluation(
        displayValue: display,
        unit: 'mmHg',
        status: 'Đã ghi nhận',
        statusColor: AppColors.slate600,
      );
    }
    final systolic = int.tryParse(bpMatch.group(1)!) ?? 0;
    final diastolic = int.tryParse(bpMatch.group(2)!) ?? 0;
    if (systolic < 90 || diastolic < 60) {
      return VitalEvaluation(
        displayValue: display,
        unit: 'mmHg',
        status: 'Huyết áp thấp',
        statusColor: AppColors.amber500,
      );
    }
    if (systolic >= 140 || diastolic >= 90) {
      return VitalEvaluation(
        displayValue: display,
        unit: 'mmHg',
        status: 'Huyết áp cao',
        statusColor: AppColors.rose500,
      );
    }
    if (systolic >= 130 || diastolic >= 85) {
      return VitalEvaluation(
        displayValue: display,
        unit: 'mmHg',
        status: 'Hơi cao',
        statusColor: AppColors.amber500,
      );
    }
    return VitalEvaluation(
      displayValue: display,
      unit: 'mmHg',
      status: 'Bình thường',
      statusColor: AppColors.emerald500,
    );
  }

  if (kind == 'temperature') {
    final text = cleanRaw(rawValue);
    if (isUnmeasured(text)) {
      return const VitalEvaluation(
        displayValue: 'Chưa đo',
        unit: '',
        status: 'Chưa đo',
        statusColor: AppColors.slate500,
      );
    }
    final valuePart = stripKnownUnits(text, ['°c', '℃', 'do c']);
    final display = valuePart.isNotEmpty ? valuePart : text;
    final temp = extractFirstNumber(display);
    if (temp == null) {
      return VitalEvaluation(
        displayValue: display,
        unit: '°C',
        status: 'Đã ghi nhận',
        statusColor: AppColors.slate600,
      );
    }
    if (temp < 36.0) {
      return VitalEvaluation(
        displayValue: display,
        unit: '°C',
        status: 'Hạ thân nhiệt',
        statusColor: AppColors.amber500,
      );
    }
    if (temp <= 37.5) {
      return VitalEvaluation(
        displayValue: display,
        unit: '°C',
        status: 'Bình thường',
        statusColor: AppColors.emerald500,
      );
    }
    if (temp <= 38.5) {
      return VitalEvaluation(
        displayValue: display,
        unit: '°C',
        status: 'Sốt nhẹ',
        statusColor: AppColors.amber500,
      );
    }
    return VitalEvaluation(
      displayValue: display,
      unit: '°C',
      status: 'Sốt cao',
      statusColor: AppColors.rose500,
    );
  }

  // kind == 'body_size': rawValue = cân nặng, secondaryRawValue = chiều cao
  final weightRaw = cleanRaw(rawValue);
  final heightRaw = cleanRaw(secondaryRawValue);
  final weightMissing = isUnmeasured(weightRaw);
  final heightMissing = isUnmeasured(heightRaw);
  if (weightMissing && heightMissing) {
    return const VitalEvaluation(
      displayValue: 'Chưa đo',
      unit: '',
      status: 'Chưa đo',
      statusColor: AppColors.slate500,
    );
  }
  final weightClean =
      weightMissing ? '—' : '${stripKnownUnits(weightRaw, ['kg'])} kg';
  final heightClean =
      heightMissing ? '—' : '${stripKnownUnits(heightRaw, ['cm'])} cm';
  final display = '$weightClean / $heightClean';
  final weightKg = weightMissing ? null : extractFirstNumber(weightRaw);
  final heightCm = heightMissing ? null : extractFirstNumber(heightRaw);
  if (weightKg == null || heightCm == null || heightCm <= 0) {
    return VitalEvaluation(
      displayValue: display,
      unit: '',
      status: 'Đã ghi nhận',
      statusColor: AppColors.slate600,
    );
  }
  final heightM = heightCm > 3 ? heightCm / 100.0 : heightCm;
  final bmi = weightKg / (heightM * heightM);
  if (bmi < 18.5) {
    return VitalEvaluation(
      displayValue: display,
      unit: '',
      status: 'Thiếu cân',
      statusColor: AppColors.amber500,
    );
  }
  if (bmi < 25.0) {
    return VitalEvaluation(
      displayValue: display,
      unit: '',
      status: 'Bình thường',
      statusColor: AppColors.emerald500,
    );
  }
  if (bmi < 30.0) {
    return VitalEvaluation(
      displayValue: display,
      unit: '',
      status: 'Thừa cân',
      statusColor: AppColors.amber500,
    );
  }
  return VitalEvaluation(
    displayValue: display,
    unit: '',
    status: 'Béo phì',
    statusColor: AppColors.rose500,
  );
}

class MedicalRecordsScreen extends StatefulWidget {
  const MedicalRecordsScreen({super.key, this.refreshVersion = 0});

  final int refreshVersion;

  @override
  State<MedicalRecordsScreen> createState() => _MedicalRecordsScreenState();
}

class _MedicalRecordsScreenState extends State<MedicalRecordsScreen> {
  final PatientApiService _apiService = PatientApiService.shared;
  String? _lastToken;
  bool _isLoading = false;
  bool _purchaseBusy = false;
  String? _error;
  Map<String, dynamic> _vitals = {};
  List<Map<String, dynamic>> _records = [];

  @override
  void initState() {
    super.initState();
    PatientApiService.dataRevision.addListener(_onDataRevisionChanged);
  }

  @override
  void dispose() {
    PatientApiService.dataRevision.removeListener(_onDataRevisionChanged);
    super.dispose();
  }

  void _onDataRevisionChanged() {
    final token = _lastToken;
    if (mounted && token != null && token.isNotEmpty && !_isLoading) {
      _loadRecords(token);
    }
  }

  @override
  void didUpdateWidget(covariant MedicalRecordsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshVersion != widget.refreshVersion && !_isLoading) {
      final token = context.read<AuthViewModel>().currentUser?.token;
      if (token != null && token.isNotEmpty) {
        _loadRecords(token);
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final token = context.watch<AuthViewModel>().currentUser?.token;
    if (token != _lastToken) {
      _lastToken = token;
      if (token != null && token.isNotEmpty) {
        _loadRecords(token);
      } else {
        setState(() {
          _records = [];
          _vitals = {};
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadRecords(String token) async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final data = await _apiService.getMedicalRecords(token);
      if (!mounted || token != _lastToken) return;
      setState(() {
        final vitals = data['vitals'] ?? data['latest_vitals'];
        _vitals = vitals is Map ? Map<String, dynamic>.from(vitals) : {};
        _records = List<Map<String, dynamic>>.from(data['records'] ?? []);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted || token != _lastToken) return;
      setState(() { _isLoading = false; _error = '$e'; });
    }
  }

  Future<void> _selectPurchaseOption(
    int donThuocId,
    String option,
  ) async {
    if (_purchaseBusy) return;

    final token = context.read<AuthViewModel>().currentUser?.token;
    if (token == null) return;
    setState(() => _purchaseBusy = true);
    try {
      final msg = await _apiService.choosePrescriptionPurchaseOption(
        token: token,
        donThuocId: donThuocId,
        option: option,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.emerald500,
          content: Text(msg),
        ),
      );
      await _loadRecords(token);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.rose500,
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _purchaseBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthViewModel>().currentUser;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.slate50,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0.5,
          title: const Text(
            'Hồ sơ bệnh án',
            style: TextStyle(
              color: AppColors.slate800,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          actions: [
            if (user != null)
              IconButton(
                tooltip: 'Làm mới bệnh án',
                onPressed: () => _loadRecords(user.token),
                icon: const Icon(Icons.refresh, color: AppColors.medical600),
              ),
          ],
          bottom: const TabBar(
            labelColor: AppColors.medical600,
            unselectedLabelColor: AppColors.slate400,
            indicatorColor: AppColors.medical600,
            indicatorWeight: 3,
            labelPadding: EdgeInsets.symmetric(horizontal: 8),
            labelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
            tabs: [
              Tab(text: 'Khám bệnh và Đơn thuốc'),
              Tab(text: 'Chỉ số sinh tồn'),
            ],
          ),
        ),
        body: _error != null && user != null ? Center(child: RequestError(message: _error!, onRetry: () => _loadRecords(user.token))) : user == null
            ? _buildGuestPrompt(context)
            : (_isLoading
                ? const Center(child: CircularProgressIndicator())
                : TabBarView(
                    children: [
                      _buildHistoryTab(),
                      _buildVitalsTab(),
                    ],
                  )),
      ),
    );
  }

  Widget _buildGuestPrompt(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const FaIcon(
              FontAwesomeIcons.fileWaveform,
              size: 48,
              color: AppColors.medical600,
            ),
            const SizedBox(height: 16),
            const Text(
              'Đăng nhập để xem Bệnh án điện tử (EMR), Đơn thuốc và Chỉ số sinh tồn của bạn.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppColors.slate600),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AuthScreen()),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.medical600,
                foregroundColor: Colors.white,
              ),
              child: const Text('Đăng nhập tài khoản bệnh nhân'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryTab() {
    if (_records.isEmpty) {
      return const Center(
        child: Text(
          'Chưa có hồ sơ khám bệnh nào trong cơ sở dữ liệu.',
          style: TextStyle(color: AppColors.slate500, fontSize: 14),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: _records.length,
      separatorBuilder: (_, __) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        final rec = _records[index];
        return _buildRecordCard(rec);
      },
    );
  }

  Widget _buildRecordCard(Map<String, dynamic> rec) {
    // 1. Chẩn đoán và Chuyên khoa (hỗ trợ cả SQL Server và Local Store)
    final diagnosis = (rec['chan_doan'] ??
            rec['chan_doan_icd'] ??
            rec['chan_doan_so_bo'] ??
            'Khám chuyên khoa')
        .toString();
    final department = (rec['ten_chuyen_khoa'] ??
            rec['khoa'] ??
            rec['chuyen_khoa'] ??
            'Đa khoa')
        .toString();
    final doctorName =
        (rec['ten_bac_si'] ?? rec['bac_si'] ?? 'Bác sĩ điều trị').toString();
    final hocVi = (rec['hoc_vi'] ?? '').toString();
    final fullDoctor = formatDoctorName(hocVi, doctorName);
    final rawDate = (rec['ngay_kham'] ?? rec['thoi_gian_kham'] ?? '').toString();
    final date = rawDate.isNotEmpty ? patientDate(rawDate) : '';
    final status = (rec['trang_thai'] ?? 'Hoàn thành').toString();
    final symptoms = (rec['trieu_chung'] ?? '').toString();
    final treatment =
        (rec['ket_luan'] ?? rec['huong_dieu_tri'] ?? '').toString();
    final advice = (rec['loi_dan'] ?? '').toString();
    final followUp =
        (rec['lich_tai_kham'] ?? rec['ngay_tai_kham'] ?? '').toString();

    // 2. Cận lâm sàng / Xét nghiệm
    List<Map<String, dynamic>> labs = [];
    if (rec['lab_orders'] is List) {
      labs = List<Map<String, dynamic>>.from(rec['lab_orders']);
    } else if (rec['can_lam_sang'] is List) {
      labs = List<Map<String, dynamic>>.from(rec['can_lam_sang']);
    }

    // 3. Đơn thuốc điện tử và Hình thức nhận thuốc
    final presMap = rec['prescription'] is Map
        ? Map<String, dynamic>.from(rec['prescription'] as Map)
        : null;
    final donThuocId = presMap?['id'] as int? ?? rec['don_thuoc_id'] as int?;
    final maDonThuoc =
        (presMap?['ma_don_thuoc'] ?? rec['ma_don_thuoc'] ?? '').toString();
    final donThuocTrangThai = (presMap?['trang_thai_duyet'] ??
            presMap?['trang_thai'] ??
            rec['trang_thai_don_thuoc'] ??
            rec['don_thuoc_trang_thai'] ??
            'Đã kê đơn')
        .toString();
    final hinhThucMua =
        (presMap?['hinh_thuc_mua'] ?? rec['hinh_thuc_mua'] ?? 'Chưa chọn')
            .toString();

    List<Map<String, dynamic>> medicines = [];
    if (presMap != null && presMap['items'] is List) {
      medicines = List<Map<String, dynamic>>.from(presMap['items']);
    } else if (rec['don_thuoc'] is List) {
      medicines = List<Map<String, dynamic>>.from(rec['don_thuoc']);
    }

    final isDispensed = donThuocTrangThai == 'Đã cấp thuốc' ||
        donThuocTrangThai == 'Đã nhận thuốc' ||
        donThuocTrangThai == 'Đã cấp phát' ||
        donThuocTrangThai == 'Đã phát' ||
        hinhThucMua == 'Mua tại quầy';
    final isApproved = donThuocTrangThai.contains('Đã duyệt') ||
        donThuocTrangThai == 'Chờ nhận thuốc' ||
        donThuocTrangThai == 'Chưa nhận thuốc';
    final isCanceled = donThuocTrangThai == 'Đã hủy';
    final isInvoicePaid = rec['hoa_don_da_thanh_toan'] == true ||
        rec['is_prescription_locked'] == true ||
        presMap?['hoa_don_da_thanh_toan'] == true;
    final isLocked = isDispensed || isApproved || isCanceled || isInvoicePaid;

    String effectiveHinhThuc = hinhThucMua;
    if (effectiveHinhThuc == 'Chưa chọn' || effectiveHinhThuc.isEmpty) {
      if (isDispensed || isApproved) {
        effectiveHinhThuc = 'Mua tại bệnh viện';
      }
    }

    final isHospital = effectiveHinhThuc == 'Mua tại bệnh viện' ||
        effectiveHinhThuc == 'Mua tại quầy' ||
        effectiveHinhThuc == 'BENH_VIEN' ||
        effectiveHinhThuc == 'hospital';
    final isOutside = effectiveHinhThuc == 'Tự mua ngoài' ||
        effectiveHinhThuc == 'NGOAI' ||
        effectiveHinhThuc == 'outside' ||
        effectiveHinhThuc == 'Mua ngoài';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.slate200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Chuyên khoa và Ngày khám
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.medical50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.medical200),
                  ),
                  child: Text(
                    department,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.medical700,
                    ),
                  ),
                ),
              ),
              if (date.isNotEmpty) ...[
                const SizedBox(width: 8),
                Text(
                  date,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.slate500,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),

          // Chẩn đoán bệnh (ICD-10)
          Text(
            diagnosis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.slate800,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 6),

          // Bác sĩ điều trị và Trạng thái
          Row(
            children: [
              const FaIcon(
                FontAwesomeIcons.userDoctor,
                size: 13,
                color: AppColors.medical600,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$fullDoctor • Trạng thái: $status',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.slate600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),

          // Triệu chứng lâm sàng
          if (symptoms.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.slate50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Triệu chứng: ',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.slate700,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      symptoms,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.slate600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Kết luận / Hướng điều trị
          if (treatment.isNotEmpty) ...[
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                'Kết luận điều trị: $treatment',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.slate700,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],

          // Lời dặn bác sĩ
          if (advice.isNotEmpty) ...[
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                'Lời dặn bác sĩ: $advice',
                style: const TextStyle(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  color: AppColors.slate600,
                ),
              ),
            ),
          ],

          // Hẹn tái khám
          if (followUp.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.amber500.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppColors.amber500.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.event_repeat,
                    size: 15,
                    color: AppColors.amber500,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Lịch hẹn tái khám: $followUp',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.amber500,
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Cận lâm sàng thực hiện
          if (labs.isNotEmpty) ...[
            const Divider(height: 24, color: AppColors.slate200),
            const Row(
              children: [
                Icon(
                  Icons.biotech,
                  size: 16,
                  color: AppColors.medical600,
                ),
                SizedBox(width: 6),
                Text(
                  'Cận lâm sàng và Xét nghiệm:',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.slate800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...labs.map((l) {
              final testName =
                  (l['ten_dich_vu'] ?? l['ten'] ?? 'Xét nghiệm').toString();
              final testResult = (l['ket_qua'] ?? 'Đã hoàn thành').toString();
              final testStatus =
                  (l['trang_thai'] ?? 'Đã có kết quả').toString();
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.slate50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '• ',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.medical600,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            testName,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.slate800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Kết quả: $testResult ($testStatus)',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.slate600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],

          // KHỐI ĐƠN THUỐC ĐIỆN TỬ VÀ NÚT MUA THUỐC
          if (medicines.isNotEmpty || donThuocId != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4), // soft emerald tint
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.medical300.withValues(alpha: 0.6),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Tiêu đề Đơn thuốc và Trạng thái duyệt
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.medical100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.medication,
                          size: 18,
                          color: AppColors.medical700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Đơn thuốc điện tử',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppColors.slate800,
                              ),
                            ),
                            if (maDonThuoc.isNotEmpty)
                              Text(
                                'Mã đơn: $maDonThuoc',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.slate500,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (donThuocTrangThai.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Builder(
                      builder: (_) {
                        final statusLower = donThuocTrangThai.toLowerCase();
                        final isRejected = statusLower.contains('từ chối') ||
                            statusLower.contains('hủy');
                        final isPendingStatus = statusLower.contains('chờ');
                        final badgeBg = isRejected
                            ? AppColors.rose500.withValues(alpha: 0.12)
                            : (isPendingStatus
                                ? AppColors.amber500.withValues(alpha: 0.14)
                                : AppColors.emerald500.withValues(alpha: 0.15));
                        final badgeText = isRejected
                            ? AppColors.rose500
                            : (isPendingStatus
                                ? AppColors.amber500
                                : AppColors.medical700);
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            donThuocTrangThai,
                            softWrap: true,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: badgeText,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 12),
                  const Divider(height: 1, color: AppColors.medical200),
                  const SizedBox(height: 10),

                  // Danh sách từng loại thuốc trong đơn
                  if (medicines.isNotEmpty) ...[
                    ...medicines.asMap().entries.map((entry) {
                      final idx = entry.key + 1;
                      final m = entry.value;
                      final name =
                          (m['ten_thuoc'] ?? m['ten'] ?? 'Thuốc điều trị')
                              .toString();
                      final qty = (m['so_luong'] ?? '').toString();
                      final unit =
                          (m['don_vi'] ?? m['don_vi_tinh'] ?? '').toString();
                      final qtyDisplay = unit.isNotEmpty && !qty.endsWith(unit)
                          ? '$qty $unit'
                          : qty;
                      final dosage =
                          (m['lieu_dung'] ?? m['cach_dung'] ?? '').toString();
                      final price = m['gia'] ?? m['don_gia'];
                      final priceStr = price != null
                          ? patientMoney(price)
                          : '';

                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.slate200),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 22,
                              height: 22,
                              margin: const EdgeInsets.only(top: 1),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: AppColors.medical50,
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(color: AppColors.medical300),
                              ),
                              child: Text(
                                '$idx',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.medical700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          name,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.slate800,
                                          ),
                                        ),
                                      ),
                                      if (qtyDisplay.isNotEmpty)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.medical50,
                                            borderRadius:
                                                BorderRadius.circular(6),
                                            border: Border.all(
                                              color: AppColors.medical200,
                                            ),
                                          ),
                                          child: Text(
                                            'SL: $qtyDisplay',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.medical700,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  if (dosage.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      'Hướng dẫn: $dosage',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.slate600,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                  ],
                                  if (priceStr.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      'Đơn giá: $priceStr',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.slate500,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],

                  const SizedBox(height: 6),

                  // Thanh trạng thái lựa chọn hình thức nhận thuốc
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: isHospital
                          ? AppColors.medical50
                          : (isOutside
                              ? AppColors.slate100
                              : Colors.amber.shade50),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isHospital
                            ? AppColors.medical300
                            : (isOutside
                                ? AppColors.slate300
                                : Colors.amber.shade300),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isHospital
                              ? Icons.check_circle
                              : (isOutside
                                  ? Icons.storefront
                                  : Icons.info_outline),
                          size: 16,
                          color: isHospital
                              ? AppColors.medical700
                              : (isOutside
                                  ? AppColors.slate700
                                  : Colors.amber.shade800),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isDispensed
                                ? 'Hình thức nhận: Mua tại bệnh viện (Đơn đã hoàn tất cấp phát tại Quầy dược bệnh viện)'
                                : (isApproved
                                    ? 'Hình thức nhận: Mua tại bệnh viện (Đơn đã được duyệt, vui lòng thanh toán và nhận thuốc tại quầy)'
                                    : (isInvoicePaid
                                        ? 'Hình thức nhận: ${isOutside ? 'Tự mua ngoài' : 'Mua tại bệnh viện'} (Hóa đơn viện phí đã thanh toán - Đơn thuốc đã khóa)'
                                        : (isHospital
                                            ? 'Hình thức nhận: Mua tại bệnh viện (Đơn chờ duyệt tại quầy thu ngân và kho dược)'
                                            : (isOutside
                                                ? 'Hình thức nhận: Tự mua ngoài (Bệnh nhân tự mua tại nhà thuốc bên ngoài)'
                                                : 'Vui lòng chọn hình thức nhận thuốc:')))),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: isHospital
                                  ? AppColors.medical700
                                  : (isOutside
                                      ? AppColors.slate800
                                      : Colors.amber.shade900),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),

                  // 2 Nút hành động: "Mua tại bệnh viện" / "Tự mua ngoài"
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: (_purchaseBusy ||
                                  isLocked ||
                                  isHospital ||
                                  donThuocId == null)
                              ? null
                              : () => _selectPurchaseOption(
                                    donThuocId,
                                    'Mua tại bệnh viện',
                                  ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isHospital
                                ? AppColors.medical600
                                : Colors.white,
                            foregroundColor: isHospital
                                ? Colors.white
                                : AppColors.medical700,
                            disabledBackgroundColor: isHospital
                                ? AppColors.medical600
                                : AppColors.slate100,
                            disabledForegroundColor: isHospital
                                ? Colors.white
                                : AppColors.slate400,
                            elevation: isHospital ? 2 : 0,
                            side: BorderSide(
                              color: isHospital
                                  ? AppColors.medical600
                                  : (isLocked
                                      ? AppColors.slate200
                                      : AppColors.medical400),
                              width: 1.5,
                            ),
                            padding: const EdgeInsets.symmetric(
                              vertical: 11,
                              horizontal: 6,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: Icon(
                            isHospital
                                ? Icons.check_circle_rounded
                                : (isLocked
                                    ? Icons.lock_outline
                                    : Icons.local_hospital_outlined),
                            size: 16,
                            color: isHospital
                                ? Colors.white
                                : (isLocked
                                    ? AppColors.slate400
                                    : AppColors.medical600),
                          ),
                          label: const Text(
                            'Mua tại bệnh viện',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: (_purchaseBusy ||
                                  isLocked ||
                                  isOutside ||
                                  donThuocId == null)
                              ? null
                              : () => _selectPurchaseOption(
                                    donThuocId,
                                    'Tự mua ngoài',
                                  ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                isOutside ? AppColors.slate800 : Colors.white,
                            foregroundColor:
                                isOutside ? Colors.white : AppColors.slate700,
                            disabledBackgroundColor: isOutside
                                ? AppColors.slate800
                                : AppColors.slate100,
                            disabledForegroundColor:
                                isOutside ? Colors.white : AppColors.slate400,
                            elevation: isOutside ? 2 : 0,
                            side: BorderSide(
                              color: isOutside
                                  ? AppColors.slate800
                                  : (isLocked
                                      ? AppColors.slate200
                                      : AppColors.slate300),
                              width: 1.5,
                            ),
                            padding: const EdgeInsets.symmetric(
                              vertical: 11,
                              horizontal: 6,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: Icon(
                            isOutside
                                ? Icons.check_circle_rounded
                                : (isLocked
                                    ? Icons.lock_outline
                                    : Icons.storefront_outlined),
                            size: 16,
                            color: isOutside
                                ? Colors.white
                                : (isLocked
                                    ? AppColors.slate400
                                    : AppColors.slate600),
                          ),
                          label: const Text(
                            'Tự mua ngoài',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildVitalsTab() {
    final heartEval = evaluateVitalMetric(
      'heart_rate',
      _vitals['nhip_tim'] ?? _vitals['mach'],
    );
    final bpEval = evaluateVitalMetric('blood_pressure', _vitals['huyet_ap']);
    final sizeEval = evaluateVitalMetric(
      'body_size',
      _vitals['can_nang'],
      secondaryRawValue: _vitals['chieu_cao'],
    );
    final tempEval = evaluateVitalMetric('temperature', _vitals['nhiet_do']);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _buildVitalCard(
          FontAwesomeIcons.heartPulse,
          'Nhịp tim',
          heartEval.displayValue,
          heartEval.unit,
          heartEval.status,
          AppColors.rose500,
          statusColor: heartEval.statusColor,
        ),
        const SizedBox(height: 12),
        _buildVitalCard(
          FontAwesomeIcons.droplet,
          'Huyết áp',
          bpEval.displayValue,
          bpEval.unit,
          bpEval.status,
          AppColors.medical600,
          statusColor: bpEval.statusColor,
        ),
        const SizedBox(height: 12),
        _buildVitalCard(
          FontAwesomeIcons.weightScale,
          'Cân nặng và Chiều cao',
          sizeEval.displayValue,
          sizeEval.unit,
          sizeEval.status,
          AppColors.emerald500,
          statusColor: sizeEval.statusColor,
        ),
        const SizedBox(height: 12),
        _buildVitalCard(
          FontAwesomeIcons.temperatureHalf,
          'Nhiệt độ cơ thể',
          tempEval.displayValue,
          tempEval.unit,
          tempEval.status,
          AppColors.amber500,
          statusColor: tempEval.statusColor,
        ),
      ],
    );
  }

  Widget _buildVitalCard(
    IconData icon,
    String title,
    String value,
    String unit,
    String status,
    Color color, {
    Color? statusColor,
  }) {
    final effectiveStatusColor = statusColor ?? AppColors.slate600;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.slate200),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(child: FaIcon(icon, color: color, size: 20)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style:
                      const TextStyle(fontSize: 13, color: AppColors.slate500),
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Flexible(
                      child: Text(
                        value,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.slate800,
                        ),
                      ),
                    ),
                    if (unit.isNotEmpty) ...[
                      const SizedBox(width: 4),
                      Text(
                        unit,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.slate400,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: effectiveStatusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              status,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: effectiveStatusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
