import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/patient_format.dart';

class BillingStatsSummary extends StatelessWidget {
  final Map<String, dynamic> stats;
  final List<Map<String, dynamic>> invoices;
  final List<Map<String, dynamic>> unpaidList;
  final bool Function(Map<String, dynamic>) isCanceled;
  final bool Function(Map<String, dynamic>) isPaid;

  const BillingStatsSummary({
    super.key,
    required this.stats,
    required this.invoices,
    required this.unpaidList,
    required this.isCanceled,
    required this.isPaid,
  });

  num _parseNum(dynamic value) {
    if (value is num) return value;
    return num.tryParse(value?.toString() ?? '0') ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    final activeInvoices = invoices.where((inv) => !isCanceled(inv)).toList();
    final paidInvoices = activeInvoices.where(isPaid).toList();

    final num totalGross = stats['tong_tien'] != null
        ? _parseNum(stats['tong_tien'])
        : activeInvoices.fold<num>(
            0, (sum, inv) => sum + _parseNum(inv['tong_tien']));
    final num totalBhyt = stats['tien_bhyt'] != null
        ? _parseNum(stats['tien_bhyt'])
        : activeInvoices.fold<num>(
            0,
            (sum, inv) =>
                sum + _parseNum(inv['tien_bhyt_chi_tra'] ?? inv['tien_bhyt']));
    final num totalPaid = stats['da_thanh_toan'] != null
        ? _parseNum(stats['da_thanh_toan'])
        : paidInvoices.fold<num>(
            0, (sum, inv) => sum + _parseNum(inv['thanh_tien']));
    final num totalUnpaid = stats['chua_thanh_toan'] != null
        ? _parseNum(stats['chua_thanh_toan'])
        : unpaidList.fold<num>(
            0, (sum, inv) => sum + _parseNum(inv['thanh_tien']));
    final int totalCount = stats['tong_so_hoa_don'] != null
        ? _parseNum(stats['tong_so_hoa_don']).toInt()
        : activeInvoices.length;
    final int pendingCount = stats['so_hoa_don_cho'] != null
        ? _parseNum(stats['so_hoa_don_cho']).toInt()
        : unpaidList.length;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _BillingStatCard(
                  label: 'Tổng viện phí KCB',
                  value: patientMoney(totalGross),
                  subtext: '$totalCount hóa đơn phát sinh',
                  valueColor: AppColors.slate800,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _BillingStatCard(
                  label: 'BHYT đồng chi trả',
                  value: patientMoney(totalBhyt),
                  subtext: 'Khấu trừ BHYT hợp lệ',
                  valueColor: AppColors.emerald500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _BillingStatCard(
                  label: 'Đã thanh toán',
                  value: patientMoney(totalPaid),
                  subtext: 'Đã xuất biên lai điện tử',
                  valueColor: AppColors.medical600,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _BillingStatCard(
                  label: 'Cần thanh toán',
                  value: patientMoney(totalUnpaid),
                  subtext: '$pendingCount hóa đơn chờ',
                  valueColor: AppColors.amber500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BillingStatCard extends StatelessWidget {
  final String label;
  final String value;
  final String subtext;
  final Color valueColor;

  const _BillingStatCard({
    required this.label,
    required this.value,
    required this.subtext,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.slate200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: AppColors.slate500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: valueColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtext,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              color: AppColors.slate400,
            ),
          ),
        ],
      ),
    );
  }
}
