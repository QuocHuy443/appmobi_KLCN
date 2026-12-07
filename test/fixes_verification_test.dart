import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:appmobi/core/patient_format.dart';
import 'package:appmobi/screens/articles_screen.dart';
import 'package:appmobi/screens/auth_screen.dart';
import 'package:appmobi/screens/medical_records_screen.dart';
import 'package:appmobi/screens/payment_qr_screen.dart';
import 'package:appmobi/services/auth_service.dart';
import 'package:appmobi/services/patient_api_service.dart';
import 'package:appmobi/widgets/appointment_booking_form.dart';
import 'auth_repository_contract_test.dart' show ContractAdapter;

class _TrackingAuthRepo implements AuthRepository {
  final List<(String, String)> loginCalls = [];
  final Completer<User> result = Completer<User>();

  @override
  Future<User> login(String identifier, String password) {
    loginCalls.add((identifier, password));
    return result.future;
  }

  @override
  Future<void> logout() async {}

  @override
  Future<User?> restoreSession() async => null;

  @override
  Future<User> register({
    required String name,
    required String phone,
    required String birthDate,
    required String gender,
    required String password,
    String email = '',
  }) =>
      throw UnimplementedError();
}

class _SlowPaymentApi extends PatientApiService {
  final Completer<Map<String, dynamic>> pending =
      Completer<Map<String, dynamic>>();
  int calls = 0;

  @override
  Future<Map<String, dynamic>> paymentStatus(
      String token, int invoiceId) async {
    calls++;
    return pending.future;
  }
}

void main() {
  test('patientMoney xử lý số thực dạng chuỗi, số nguyên và số âm', () {
    expect(patientMoney('2000.0'), '2.000 ₫');
    expect(patientMoney(150000), '150.000 ₫');
    expect(patientMoney(-50000), '-50.000 ₫');
    expect(patientMoney(null), '0 ₫');
  });

  test('normalizeVietnamese hỗ trợ tìm kiếm không dấu tiếng Việt', () {
    expect(
      normalizeVietnamese('Khám Tim Mạch - Đặng Văn Đức'),
      'kham tim mach - dang van duc',
    );
  });

  test('formatReadableArticleContent giải mã đầy đủ HTML entities', () {
    const raw =
        '<p>Bệnh viện H2T &amp; Đối tác: &ldquo;Khám nhanh&rdquo;, '
        '&quot;An toàn&quot;, &#39;Chuẩn mực&#39; &lt;2026&gt;&nbsp;!</p>';
    expect(
      formatReadableArticleContent(raw),
      'Bệnh viện H2T & Đối tác: "Khám nhanh", "An toàn", \'Chuẩn mực\' <2026> !',
    );
  });

  test('evaluateVitalMetric đánh giá lâm sàng và không lặp đơn vị', () {
    final unmeasuredHr = evaluateVitalMetric('heart_rate', 'Chưa đo');
    expect(unmeasuredHr.displayValue, 'Chưa đo');
    expect(unmeasuredHr.unit, '');
    expect(unmeasuredHr.status, 'Chưa đo');

    final normalBp = evaluateVitalMetric('blood_pressure', '120/80 mmHg');
    expect(normalBp.displayValue, '120/80');
    expect(normalBp.unit, 'mmHg');
    expect(normalBp.status, 'Bình thường');

    final elevatedBp = evaluateVitalMetric('blood_pressure', '135/85 mmHg');
    expect(elevatedBp.status, 'Hơi cao');

    final highBp = evaluateVitalMetric('blood_pressure', '160/100 mmHg');
    expect(highBp.displayValue, '160/100');
    expect(highBp.unit, 'mmHg');
    expect(highBp.status, 'Huyết áp cao');

    final fever = evaluateVitalMetric('temperature', '39.2 °C');
    expect(fever.displayValue, '39.2');
    expect(fever.unit, '°C');
    expect(fever.status, 'Sốt cao');

    final normalBody = evaluateVitalMetric(
      'body_size',
      '65 kg',
      secondaryRawValue: '170 cm',
    );
    expect(normalBody.displayValue, '65 kg / 170 cm');
    expect(normalBody.status, 'Bình thường');
  });

  testWidgets(
      'AuthScreen cho phép đăng nhập mật khẩu 123 nhưng chặn < 6 ký tự khi đăng ký',
      (tester) async {
    final repo = _TrackingAuthRepo();
    final auth = AuthViewModel(authRepository: repo);
    addTearDown(auth.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: auth,
        child: const MaterialApp(home: AuthScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'hoangbaonam');
    await tester.enterText(fields.at(1), '123');
    final loginBtn = find.text('Đăng nhập');
    await tester.ensureVisible(loginBtn);
    await tester.tap(loginBtn);
    await tester.pump();

    expect(find.text('Mật khẩu cần ít nhất 6 ký tự'), findsNothing);
    expect(repo.loginCalls, [('hoangbaonam', '123')]);
    repo.result.complete(const User(
      id: '1',
      accountId: '1',
      name: 'Nam',
      email: '',
      phone: '0901234561',
      patientCode: 'BN01',
      role: 'BENHNHAN',
      token: 'tok',
    ));
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: auth,
        child: const MaterialApp(
          key: ValueKey('register-mode'),
          home: AuthScreen(initialMode: AuthMode.register),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final registerFields = find.byType(TextFormField);
    await tester.enterText(registerFields.last, '123');
    final registerBtn = find.text('Đăng ký tài khoản');
    await tester.ensureVisible(registerBtn);
    await tester.tap(registerBtn);
    await tester.pump();

    expect(find.text('Mật khẩu cần ít nhất 6 ký tự'), findsOneWidget);
  });

  testWidgets(
      'PaymentQrScreen đếm ngược từng giây ngay cả khi request poll đang chờ',
      (tester) async {
    final slowApi = _SlowPaymentApi();
    await tester.pumpWidget(
      MaterialApp(
        home: PaymentQrScreen(
          token: 'tok',
          payment: const {
            'invoice_id': 10,
            'ma_hoa_don': 'HD-10',
            'amount': 50000,
            'reference': 'H2T10',
            'bank_id': 'MB',
            'bank_account_no': '0123456789',
            'bank_account_name': 'H2T',
            'expires_in_seconds': 65,
          },
          api: slowApi,
        ),
      ),
    );

    expect(find.text('Thời gian chờ: 01:05'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Thời gian chờ: 01:04'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    expect(slowApi.calls, 1);
    expect(find.text('Thời gian chờ: 01:01'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Thời gian chờ: 01:00'), findsOneWidget);

    slowApi.pending.complete({'status': 'PENDING'});
    await tester.pump();
  });

  test('PatientApiService encode slug và lọc hợp lý khi tăng dataRevision',
      () async {
    final adapter = ContractAdapter()
      ..respond = (_) => {'success': true, 'notifications': []};
    final api = PatientApiService(
      dio: Dio(BaseOptions(baseUrl: 'http://localhost'))
        ..httpClientAdapter = adapter,
    );

    await api.getPublicArticleDetail('bai viet/1?a=b');
    expect(
      adapter.calls.last.path,
      '/api/v1/mobile/public/articles/bai%20viet%2F1%3Fa%3Db',
    );

    final revBefore = PatientApiService.dataRevision.value;
    await api.markNotificationRead(token: 'tok', markAll: true);
    await api.paymentInstructions('tok', 1);
    await api.sendForgotPasswordOtp('test@example.com');
    expect(PatientApiService.dataRevision.value, revBefore);

    await api.cancelAppointment(token: 'tok', appointmentId: 7);
    expect(PatientApiService.dataRevision.value, revBefore + 1);
  });

  test('AuthRepositoryImpl.normalizeBaseUrl bỏ dấu gạch chéo cuối và khoảng trắng',
      () {
    expect(
      AuthRepositoryImpl.normalizeBaseUrl('  https://h2tcare.id.vn///  '),
      'https://h2tcare.id.vn',
    );
    expect(AuthRepositoryImpl.normalizeBaseUrl('   '), '');
  });

  testWidgets('AppointmentBookingForm hiển thị lời nhắc đăng nhập cho khách thay vì gọi API 401',
      (tester) async {
    final auth = AuthViewModel(authRepository: _TrackingAuthRepo());
    addTearDown(auth.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: auth,
        child: MaterialApp(
          home: Scaffold(
            body: AppointmentBookingForm(onSaved: () {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Đăng nhập / Đăng ký'), findsOneWidget);
    expect(find.textContaining('Cần Bearer token'), findsNothing);
  });

  test('formatVitalUnit, formatDoctorName và formatDoctorExperience chuẩn hóa chuỗi hiển thị',
      () {
    expect(formatVitalUnit('170 cm', 'cm'), '170 cm');
    expect(formatVitalUnit('65 kg', 'kg'), '65 kg');
    expect(formatVitalUnit(78, 'bpm'), '78 bpm');
    expect(formatVitalUnit(null, 'cm'), 'Chưa đo');

    expect(formatDoctorName('ThS.BS', 'BS. Trần Minh Quân'), 'ThS.BS Trần Minh Quân');
    expect(formatDoctorName('BSCKII', 'Phạm Anh Tuấn'), 'BSCKII Phạm Anh Tuấn');
    expect(formatDoctorName('BS', 'BS. Nguyễn Lan'), 'BS. Nguyễn Lan');

    expect(formatDoctorExperience(12), '12 năm kinh nghiệm');
    expect(
      formatDoctorExperience('15 năm kinh nghiệm Nội Tim mạch'),
      '15 năm kinh nghiệm Nội Tim mạch',
    );
    expect(formatDoctorExperience(null), 'Bác sĩ chuyên khoa');

    expect(formatLabStatus('DA_DUYET'), 'Đã duyệt');
    expect(formatLabStatus('CHO_THUC_HIEN'), 'Chờ thực hiện');
    expect(formatLabStatus('Đã có kết quả'), 'Đã có kết quả');
    expect(patientInitials('Hoàng Bảo Nam'), 'HN');
    expect(patientInitials(''), '');
  });
}
