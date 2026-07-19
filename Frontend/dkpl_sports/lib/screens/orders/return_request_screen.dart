import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import '../../core/constants/api_config.dart';
import '../../core/constants/app_colors.dart';
import '../../services/api_client.dart';
import '../../services/secure_storage_service.dart';

class ReturnRequestScreen extends StatefulWidget {
  final String orderId;
  final String orderCode;

  const ReturnRequestScreen({super.key, required this.orderId, required this.orderCode});

  @override
  State<ReturnRequestScreen> createState() => _ReturnRequestScreenState();
}

class _ReturnRequestScreenState extends State<ReturnRequestScreen> {
  // Loại: return = trả hàng, exchange = đổi hàng
  String _returnType = 'return';
  String? _selectedReason;
  final _customReasonController = TextEditingController();
  bool _isSubmitting = false;
  bool _isUploadingImage = false;
  final List<File> _localImages = [];
  final List<String> _uploadedUrls = [];

  static const _reasons = [
    'Sản phẩm bị lỗi, hư hỏng',
    'Sản phẩm không đúng mô tả',
    'Sai size, màu sắc',
    'Không còn nhu cầu sử dụng',
    'Lý do khác',
  ];

  String get _finalReason {
    if (_selectedReason == 'Lý do khác') return _customReasonController.text.trim();
    return _selectedReason ?? '';
  }

  Future<void> _pickImage() async {
    if (_localImages.length >= 4) {
      _showSnack('Tối đa 4 ảnh minh chứng', Colors.orange);
      return;
    }
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
      if (picked == null) return;

      final file = File(picked.path);
      setState(() { _localImages.add(file); _isUploadingImage = true; });

      final token = await SecureStorageService.instance.getAccessToken();
      final req = http.MultipartRequest('POST', Uri.parse('${ApiConfig.baseUrl}/api/returns/upload'))
        ..headers['Authorization'] = 'Bearer ${token ?? ''}'
        ..files.add(await http.MultipartFile.fromPath('file', file.path));

      final streamed = await req.send();
      final res = await http.Response.fromStream(streamed);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final parsed = jsonDecode(res.body);
        final url = (parsed['data']?['url'] ?? '').toString();
        if (url.isNotEmpty) _uploadedUrls.add(url);
      }
    } catch (e) {
      _showSnack('Lỗi tải ảnh: $e', Colors.red);
    } finally {
      if (mounted) setState(() => _isUploadingImage = false);
    }
  }

  void _removeImage(int index) {
    setState(() {
      _localImages.removeAt(index);
      if (index < _uploadedUrls.length) _uploadedUrls.removeAt(index);
    });
  }

  Future<void> _submit() async {
    if (_finalReason.isEmpty) {
      _showSnack('Vui lòng chọn lý do', Colors.orange);
      return;
    }
    if (_isUploadingImage) {
      _showSnack('Đang tải ảnh, vui lòng chờ...', Colors.orange);
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      await ApiClient.instance.post('/api/returns', {
        'orderId': widget.orderId,
        'returnType': _returnType,
        'reason': _finalReason,
        'images': _uploadedUrls,
      });
      if (mounted) {
        _showSnack('Yêu cầu đã gửi thành công! Chúng tôi sẽ liên hệ sớm.', Colors.green);
        await Future.delayed(const Duration(milliseconds: 800));
        if (mounted) Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) _showSnack('Lỗi: $e', Colors.red);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color, behavior: SnackBarBehavior.floating),
    );
  }

  @override
  void dispose() {
    _customReasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Yêu cầu Đổi / Trả hàng', style: TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: AppColors.textDark),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Thẻ mã đơn
                  _card(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.primaryBlue.withValues(alpha:0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.receipt_long_outlined, color: AppColors.primaryBlue, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Mã đơn hàng', style: TextStyle(color: AppColors.textLight, fontSize: 12)),
                            Text('#${widget.orderCode}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Chọn loại: Trả / Đổi
                  _sectionLabel('Bạn muốn *'),
                  const SizedBox(height: 8),
                  _card(
                    child: Row(
                      children: [
                        Expanded(child: _typeOption(
                          icon: Icons.undo_rounded,
                          label: 'Trả hàng',
                          sub: 'Hoàn tiền lại',
                          value: 'return',
                          color: Colors.orange,
                        )),
                        const SizedBox(width: 12),
                        Expanded(child: _typeOption(
                          icon: Icons.swap_horiz_rounded,
                          label: 'Đổi hàng',
                          sub: 'Đổi size / màu khác',
                          value: 'exchange',
                          color: Colors.teal,
                        )),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Lý do
                  _sectionLabel('Lý do *'),
                  const SizedBox(height: 8),
                  _card(
                    child: Column(
                      children: [
                        ..._reasons.map((reason) => _reasonTile(reason)),
                        if (_selectedReason == 'Lý do khác') ...[
                          const SizedBox(height: 8),
                          TextField(
                            controller: _customReasonController,
                            maxLines: 3,
                            decoration: InputDecoration(
                              hintText: 'Mô tả chi tiết lý do...',
                              filled: true,
                              fillColor: AppColors.background,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                              contentPadding: const EdgeInsets.all(12),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Upload ảnh
                  _sectionLabel('Ảnh minh chứng (không bắt buộc)'),
                  const SizedBox(height: 8),
                  _card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Đính kèm ảnh sản phẩm bị lỗi / sai (tối đa 4 ảnh)',
                          style: TextStyle(color: AppColors.textLight, fontSize: 12),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            ..._localImages.asMap().entries.map((e) => _imageThumbnail(e.value, e.key)),
                            if (_localImages.length < 4)
                              GestureDetector(
                                onTap: _isUploadingImage ? null : _pickImage,
                                child: Container(
                                  width: 76,
                                  height: 76,
                                  decoration: BoxDecoration(
                                    color: AppColors.background,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid),
                                  ),
                                  child: _isUploadingImage
                                      ? const Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)))
                                      : const Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.add_photo_alternate_outlined, color: AppColors.textLight, size: 26),
                                            SizedBox(height: 4),
                                            Text('Thêm ảnh', style: TextStyle(color: AppColors.textLight, fontSize: 10)),
                                          ],
                                        ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Lưu ý chính sách
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.orange.shade200),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline_rounded, color: Colors.orange, size: 18),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Chính sách đổi/trả áp dụng trong 7 ngày kể từ ngày nhận hàng. Sản phẩm phải còn nguyên tem, chưa qua sử dụng.',
                            style: TextStyle(color: Colors.deepOrange, fontSize: 12, height: 1.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),

          // Nút gửi
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha:0.06), blurRadius: 10, offset: const Offset(0, -4))],
            ),
            child: SafeArea(
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: (_isSubmitting || _isUploadingImage) ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  child: _isSubmitting
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(_returnType == 'exchange' ? Icons.swap_horiz_rounded : Icons.undo_rounded, color: Colors.white, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              _returnType == 'exchange' ? 'Gửi yêu cầu đổi hàng' : 'Gửi yêu cầu trả hàng',
                              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha:0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: child,
    );
  }

  Widget _sectionLabel(String text) {
    return Text(text, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.textDark));
  }

  Widget _typeOption({
    required IconData icon,
    required String label,
    required String sub,
    required String value,
    required Color color,
  }) {
    final selected = _returnType == value;
    return GestureDetector(
      onTap: () => setState(() => _returnType = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha:0.1) : AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? color : Colors.grey.shade300, width: selected ? 2 : 1),
        ),
        child: Column(
          children: [
            Icon(icon, color: selected ? color : AppColors.textLight, size: 28),
            const SizedBox(height: 6),
            Text(label, style: TextStyle(fontWeight: FontWeight.bold, color: selected ? color : AppColors.textDark, fontSize: 13)),
            Text(sub, style: const TextStyle(color: AppColors.textLight, fontSize: 10), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _reasonTile(String reason) {
    final selected = _selectedReason == reason;
    return GestureDetector(
      onTap: () => setState(() => _selectedReason = reason),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryBlue.withValues(alpha:0.07) : AppColors.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? AppColors.primaryBlue : Colors.transparent),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
              color: selected ? AppColors.primaryBlue : AppColors.textLight,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(reason, style: TextStyle(color: selected ? AppColors.primaryBlue : AppColors.textDark, fontWeight: selected ? FontWeight.w600 : FontWeight.normal))),
          ],
        ),
      ),
    );
  }

  Widget _imageThumbnail(File file, int index) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(file, width: 76, height: 76, fit: BoxFit.cover),
        ),
        Positioned(
          top: 2,
          right: 2,
          child: GestureDetector(
            onTap: () => _removeImage(index),
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
              child: const Icon(Icons.close, color: Colors.white, size: 14),
            ),
          ),
        ),
      ],
    );
  }
}
