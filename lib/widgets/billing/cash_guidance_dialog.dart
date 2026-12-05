import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/patient_format.dart';

Future<void> showCashGuidanceDialog(
  BuildContext context, {
  required Map<String, dynamic> invoice,
  required Future<void> Function()? onRefreshPayment,
}) {
  final code =
      (invoice['ma_hoa_don'] ?? invoice['ma_hd'] ?? 'HD-${invoice['id']}')
          .toString();
  final amount =
      patientMoney(invoice['thanh_tien'] ?? invoice['thuc_thu'] ?? 0);

  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: const Row(
        children: [
          Icon(Icons.payments_outlined, color: AppColors.amber500, size: 22),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Chỉ dẫn nộp viện phí bằng tiền mặt',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.slate50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.slate200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Địa điểm: Quầy Tiếp Tân và Thu Ngân (Tầng 1 - Sảnh chính)',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.slate800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Mã hóa đơn: $code',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.medical700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Số tiền nộp: $amount',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.rose500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            '• Vui lòng di chuyển đến Quầy Tiếp tân và đọc Mã hóa đơn hoặc Họ tên / SĐT của bạn.\n'
            '• Sau khi Tiếp tân xác nhận thu tiền mặt, hóa đơn sẽ tự động chuyển sang trạng thái Đã thanh toán và đơn thuốc sẽ được chuyển sang Nhà thuốc.',
            style:
                TextStyle(fontSize: 12, color: AppColors.slate600, height: 1.4),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Đóng'),
        ),
        if (onRefreshPayment != null)
          FilledButton.icon(
            onPressed: () async {
              Navigator.pop(ctx);
              await onRefreshPayment();
            },
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('Kiểm tra thanh toán'),
          ),
      ],
    ),
  );
}
