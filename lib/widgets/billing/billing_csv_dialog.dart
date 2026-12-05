import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_colors.dart';

Future<void> showBillingCsvDialog(
  BuildContext context, {
  required String filename,
  required String csvContent,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(
        'Bảng kê viện phí ($filename)',
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: SelectableText(
            csvContent.isEmpty ? 'Chưa có dữ liệu hóa đơn.' : csvContent,
            style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Đóng'),
        ),
        FilledButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: csvContent));
            if (!ctx.mounted) return;
            Navigator.pop(ctx);
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                backgroundColor: AppColors.medical600,
                content: Text('Đã sao chép bảng kê CSV vào bộ nhớ tạm!'),
              ),
            );
          },
          icon: const Icon(Icons.copy, size: 16),
          label: const Text('Sao chép CSV'),
        ),
      ],
    ),
  );
}
