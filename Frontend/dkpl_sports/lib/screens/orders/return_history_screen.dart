import 'dart:convert';

import 'package:flutter/material.dart';

import '../../core/constants/api_config.dart';
import '../../core/constants/app_colors.dart';
import '../../services/api_client.dart';

class ReturnHistoryScreen extends StatefulWidget {
  const ReturnHistoryScreen({super.key});

  @override
  State<ReturnHistoryScreen> createState() => _ReturnHistoryScreenState();
}

class _ReturnHistoryScreenState extends State<ReturnHistoryScreen> {
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = _fetchReturns();
  }

  Future<List<Map<String, dynamic>>> _fetchReturns() async {
    final raw = await ApiClient.instance.getList('/api/returns/me');
    return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Lịch sử Đổi / Trả hàng', style: TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: AppColors.textDark),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => setState(_load),
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primaryBlue));
          }
          final returns = snapshot.data ?? [];
          if (returns.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.inbox_outlined, size: 52, color: AppColors.primaryBlue),
                  ),
                  const SizedBox(height: 16),
                  const Text('Chưa có yêu cầu đổi/trả nào', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 6),
                  const Text('Các yêu cầu bạn gửi sẽ hiện ở đây', style: TextStyle(color: AppColors.textLight)),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: returns.length,
            itemBuilder: (context, i) => _ReturnCard(data: returns[i]),
          );
        },
      ),
    );
  }
}

class _ReturnCard extends StatelessWidget {
  final Map<String, dynamic> data;
  const _ReturnCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final status = (data['status'] ?? 'pending').toString();
    final returnType = (data['returnType'] ?? 'return').toString();
    final reason = (data['reason'] ?? '').toString();
    final adminNote = (data['adminNote'] ?? '').toString();
    final orderId = (data['orderId'] ?? '').toString();
    final createdAt = _formatDate(data['createdAt']);
    final updatedAt = data['updatedAt'] != null ? _formatDate(data['updatedAt']) : null;
    final images = _parseImages(data['images']);

    final statusInfo = _statusInfo(status);
    final typeInfo = _typeInfo(returnType);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: statusInfo.bg,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
            ),
            child: Row(
              children: [
                Icon(statusInfo.icon, color: statusInfo.color, size: 18),
                const SizedBox(width: 8),
                Text(statusInfo.label, style: TextStyle(color: statusInfo.color, fontWeight: FontWeight.bold)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: typeInfo.bg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(typeInfo.icon, size: 13, color: typeInfo.color),
                      const SizedBox(width: 4),
                      Text(typeInfo.label, style: TextStyle(fontSize: 11, color: typeInfo.color, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Mã đơn + ngày
                Row(
                  children: [
                    const Icon(Icons.receipt_outlined, size: 14, color: AppColors.textLight),
                    const SizedBox(width: 4),
                    Text('Đơn #${orderId.length >= 8 ? orderId.substring(0, 8).toUpperCase() : orderId}',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    const Spacer(),
                    Text(createdAt, style: const TextStyle(color: AppColors.textLight, fontSize: 11)),
                  ],
                ),
                const SizedBox(height: 12),

                // Lý do
                if (reason.isNotEmpty) ...[
                  const Text('Lý do:', style: TextStyle(color: AppColors.textLight, fontSize: 12)),
                  const SizedBox(height: 4),
                  Text(reason, style: const TextStyle(fontSize: 13)),
                  const SizedBox(height: 10),
                ],

                // Ảnh minh chứng
                if (images.isNotEmpty) ...[
                  const Text('Ảnh minh chứng:', style: TextStyle(color: AppColors.textLight, fontSize: 12)),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 70,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: images.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, i) {
                        final url = ApiConfig.resolveUrl(images[i]);
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            url,
                            width: 70,
                            height: 70,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              width: 70,
                              height: 70,
                              color: AppColors.background,
                              child: const Icon(Icons.broken_image_outlined, color: AppColors.textLight),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                ],

                // Ghi chú admin
                if (adminNote.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.blue.shade100),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.support_agent, size: 14, color: AppColors.primaryBlue),
                            SizedBox(width: 4),
                            Text('Phản hồi từ DKPL Sports:', style: TextStyle(color: AppColors.primaryBlue, fontSize: 12, fontWeight: FontWeight.w600)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(adminNote, style: const TextStyle(fontSize: 13)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],

                // Thời gian cập nhật
                if (updatedAt != null)
                  Text('Cập nhật: $updatedAt', style: const TextStyle(color: AppColors.textLight, fontSize: 11)),

                // Progress steps
                const SizedBox(height: 14),
                _StatusTimeline(status: status),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _formatDate(dynamic d) {
    if (d == null) return '';
    final dt = DateTime.tryParse(d.toString());
    if (dt == null) return d.toString();
    final local = dt.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year} ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }

  static List<String> _parseImages(dynamic json) {
    if (json == null || json.toString().isEmpty) return [];
    try { return List<String>.from(jsonDecode(json.toString())); } catch (_) { return []; }
  }

  static ({Color color, Color bg, IconData icon, String label}) _statusInfo(String status) {
    return switch (status) {
      'approved'  => (color: Colors.green.shade700, bg: Colors.green.shade50, icon: Icons.check_circle_outline, label: 'Đã duyệt'),
      'rejected'  => (color: Colors.red.shade700,   bg: Colors.red.shade50,   icon: Icons.cancel_outlined,      label: 'Bị từ chối'),
      'completed' => (color: Colors.blue.shade700,  bg: Colors.blue.shade50,  icon: Icons.task_alt,             label: 'Hoàn tất'),
      _           => (color: Colors.orange.shade700, bg: Colors.orange.shade50, icon: Icons.hourglass_top_rounded, label: 'Đang xử lý'),
    };
  }

  static ({Color color, Color bg, IconData icon, String label}) _typeInfo(String type) {
    if (type == 'exchange') {
      return (color: Colors.teal.shade700, bg: Colors.teal.shade50, icon: Icons.swap_horiz_rounded, label: 'Đổi hàng');
    }
    return (color: Colors.orange.shade700, bg: Colors.orange.shade50, icon: Icons.undo_rounded, label: 'Trả hàng');
  }
}

class _StatusTimeline extends StatelessWidget {
  final String status;
  const _StatusTimeline({required this.status});

  static const _steps = ['pending', 'approved', 'completed'];
  static const _labels = ['Gửi yêu cầu', 'Đã duyệt', 'Hoàn tất'];

  @override
  Widget build(BuildContext context) {
    if (status == 'rejected') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(8)),
        child: Row(
          children: [
            Icon(Icons.info_outline, size: 14, color: Colors.red.shade400),
            const SizedBox(width: 6),
            Text('Yêu cầu đã bị từ chối', style: TextStyle(color: Colors.red.shade600, fontSize: 12)),
          ],
        ),
      );
    }

    final currentStep = _steps.indexOf(status).clamp(0, _steps.length - 1);

    return Row(
      children: List.generate(_steps.length * 2 - 1, (i) {
        if (i.isOdd) {
          final lineStep = i ~/ 2;
          final active = lineStep < currentStep;
          return Expanded(
            child: Container(height: 2, color: active ? AppColors.primaryBlue : Colors.grey.shade200),
          );
        }
        final step = i ~/ 2;
        final done = step <= currentStep;
        return Column(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: done ? AppColors.primaryBlue : Colors.grey.shade200,
                shape: BoxShape.circle,
              ),
              child: done
                  ? const Icon(Icons.check, size: 13, color: Colors.white)
                  : null,
            ),
            const SizedBox(height: 4),
            Text(_labels[step], style: TextStyle(fontSize: 10, color: done ? AppColors.primaryBlue : AppColors.textLight, fontWeight: done ? FontWeight.w600 : FontWeight.normal)),
          ],
        );
      }),
    );
  }
}
