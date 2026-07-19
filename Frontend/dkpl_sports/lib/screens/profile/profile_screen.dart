import 'package:flutter/material.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/user_session.dart';
import '../../core/constants/app_colors.dart';
import '../../services/api_client.dart';
import '../../services/auth_service.dart';
import '../../services/order_service.dart';
import '../../services/review_refresh_bus.dart'; // Đã thêm import ReviewRefreshBus
import '../orders/order_history_screen.dart';
import '../orders/return_history_screen.dart';
import '../../services/profile_service.dart';
import '../auth/login_screen.dart';
import 'edit_profile_screen.dart';
import 'voucher_screen.dart';
import 'address_book_screen.dart';
import '../orders/order_status_screen.dart';

class ProfileScreen extends StatefulWidget {
  final bool embedded;
  final VoidCallback? onLoggedOut;

  const ProfileScreen({super.key, this.embedded = false, this.onLoggedOut});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final session = UserSession();
  bool _isInitialLoading = true;
  bool _isLoading = false;
  int _pendingCount = 0;
  int _shippingCount = 0;
  int _deliveredCount = 0;
  int _reviewCount = 0;
  int _deliveredTotal = 0;

  String _seenDeliveredKey(String uid) => 'seen_delivered_count_$uid';

  @override
  void initState() {
    super.initState();
    _bootstrapProfile();
    // Đồng bộ: Lắng nghe sự kiện ReviewRefreshBus
    ReviewRefreshBus.tick.addListener(_handleReviewRefresh);
  }

  // Đồng bộ: Thêm dispose để dọn dẹp listener
  Future<void> _bootstrapProfile() async {
    await Future.wait([_loadOrderCounts(), _refreshUserData()]);
    if (!mounted) return;
    setState(() => _isInitialLoading = false);
  }

  Future<void> _refreshUserData() async {
    final uid = session.uid;
    if (uid == null) return;
    try {
      final data = await ApiClient.instance.get('/api/users/$uid');
      if (data is Map<String, dynamic>) {
        session.updateUser(data);
        if (mounted) setState(() {});
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    ReviewRefreshBus.tick.removeListener(_handleReviewRefresh);
    super.dispose();
  }

  // Đồng bộ: Hàm xử lý khi có sự kiện refresh
  void _handleReviewRefresh() {
    _loadOrderCounts();
  }

  Future<void> _loadOrderCounts() async {
    final uid = session.uid;
    if (uid == null) return;
    final counts = await LocalOrderService.instance.getStatusCounts(uid);
    final prefs = await SharedPreferences.getInstance();
    final deliveredTotal = counts['delivered'] ?? 0;
    final seenDelivered = prefs.getInt(_seenDeliveredKey(uid)) ?? 0;

    if (!mounted) return;

    setState(() {
      _pendingCount = counts['pending'] ?? 0;
      _shippingCount = counts['shipping'] ?? 0;
      _deliveredTotal = deliveredTotal;
      _deliveredCount = (deliveredTotal - seenDelivered).clamp(
        0,
        deliveredTotal,
      );
      _reviewCount = counts['review'] ?? 0;
    });
  }

  Future<void> _markDeliveredSeen() async {
    final uid = session.uid;
    if (uid == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_seenDeliveredKey(uid), _deliveredTotal);
    if (mounted) {
      setState(() => _deliveredCount = 0);
    }
  }

  Future<void> _updateAvatar() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() => _isLoading = true);

      // GỌI SERVICE XỬ LÝ UP ẢNH
      final error = await ProfileService.instance.uploadAvatar(
        File(pickedFile.path),
      );

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (error == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Cập nhật ảnh thành công!"),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primaryBlue,
        elevation: 0,
        title: const Text(
          "Hồ sơ cá nhân",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isInitialLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primaryBlue),
            )
          : Stack(
              children: [
                RefreshIndicator(
                  onRefresh: _loadOrderCounts,
                  color: AppColors.primaryBlue,
                  child: SingleChildScrollView(
                    physics:
                        const AlwaysScrollableScrollPhysics(), // Đảm bảo trang luôn có thể cuộn để kích hoạt vuốt
                    child: Column(
                      children: [
                        _buildHeaderSection(),
                        const SizedBox(height: 20),
                        _buildMembershipSection(), // Giữ lại khối Membership Luxury từ file gốc
                        const SizedBox(height: 20),
                        _buildOrderStatusSection(),
                        const SizedBox(height: 20),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20.0),
                          child: Column(
                            children: [
                              _buildMenuTile(
                                icon: Icons.confirmation_number_outlined,
                                title: "Kho Voucher",
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const VoucherScreen(),
                                    ),
                                  );
                                },
                              ),
                              _buildMenuTile(
                                icon: Icons.location_on_outlined,
                                title: "Địa chỉ nhận hàng",
                                onTap: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const AddressBookScreen(),
                                    ),
                                  );
                                  _loadOrderCounts();
                                },
                              ),
                              const SizedBox(height: 20),
                              _buildMenuTile(
                                icon: Icons.receipt_long,
                                title: "Lịch sử mua hàng",
                                onTap: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const OrderHistoryScreen(),
                                    ),
                                  );
                                  _loadOrderCounts();
                                },
                              ),
                              _buildMenuTile(
                                icon: Icons.swap_horiz_rounded,
                                title: "Lịch sử đổi / trả hàng",
                                iconColor: Colors.orange,
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const ReturnHistoryScreen(),
                                    ),
                                  );
                                },
                              ),
                              _buildMenuTile(
                                icon: Icons.logout,
                                title: "Đăng xuất",
                                textColor: Colors.red,
                                iconColor: Colors.red,
                                onTap: () async {
                                  final navigator = Navigator.of(context);
                                  await LocalAuthService.instance.logout();
                                  if (!mounted) return;
                                  widget.onLoggedOut?.call();
                                  navigator.pushAndRemoveUntil(
                                    MaterialPageRoute(
                                      builder: (_) => const LoginScreen(),
                                    ),
                                    (route) => false,
                                  );
                                },
                              ),
                              const SizedBox(
                                height: 40,
                              ), // Đệm dưới cùng cho đỡ sát mép
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_isLoading)
                  const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primaryBlue,
                    ),
                  ),
              ],
            ),
    );
  }

  // ==========================================
  // 1. PHẦN HEADER (AVATAR & THÔNG TIN CƠ BẢN)
  // ==========================================
  Widget _buildHeaderSection() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
      decoration: const BoxDecoration(
        color: AppColors.primaryBlue,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              CircleAvatar(
                radius: 60,
                backgroundColor: Colors.white,
                backgroundImage: NetworkImage(
                  session.avatar ??
                      "https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcRD0Y5uEmFetc0Xb25SAiiO4ZwYE8g7r8HBug&s",
                ),
              ),
              GestureDetector(
                onTap: _updateAvatar,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: AppColors.accentBlue,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.camera_alt,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Text(
            session.fullName ?? "Khách hàng mới",
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          Text(
            session.email ?? "Chưa liên kết email",
            style: const TextStyle(fontSize: 16, color: Colors.white70),
          ),
          const SizedBox(height: 15),
          ElevatedButton.icon(
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const EditProfileScreen()),
              );
              setState(() {}); // Refresh sau khi sửa xong
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentBlue,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            icon: const Icon(Icons.edit, size: 16),
            label: const Text("Chỉnh sửa hồ sơ"),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // 1.5. PHẦN THÀNH VIÊN (MEMBERSHIP) LUXURY
  // ==========================================
  Widget _buildMembershipSection() {
    final points = session.rewardPoints ?? 0;
    final tier = session.membershipTier ?? 'Thành viên mới';
    final rankColor = _getRankColor(tier);

    // Tính toán giả lập phần trăm progress bar
    double progress = (points % 1000) / 1000.0;
    if (points == 0) progress = 0.0;
    if (tier.toLowerCase().contains('vip')) progress = 1.0;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: rankColor.withOpacity(0.25),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF2C2D35), // Xám đen bóng
                Color(0xFF0F0F11), // Đen nhám sâu
              ],
            ),
            border: Border.all(color: rankColor.withOpacity(0.5), width: 1.5),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Stack(
            children: [
              // Hiệu ứng icon chìm làm Watermark siêu sang
              Positioned(
                right: -20,
                bottom: -20,
                child: Icon(
                  Icons.workspace_premium,
                  size: 140,
                  color: Colors.white.withOpacity(0.04),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            // Khối Icon hạng phát sáng
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: rankColor.withOpacity(0.15),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: rankColor.withOpacity(0.5),
                                    blurRadius: 12,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.diamond_outlined,
                                color: rankColor,
                                size: 26,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "HẠNG THÀNH VIÊN",
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.white60,
                                    letterSpacing: 1.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  tier.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: rankColor,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        // Khối hiển thị điểm bo tròn góc sang trọng
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.4),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: rankColor.withOpacity(0.3),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.stars, color: rankColor, size: 16),
                              const SizedBox(width: 6),
                              Text(
                                "$points",
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),
                    // Thanh tiến trình (Progress Bar) Gradient nổi khối
                    Stack(
                      children: [
                        Container(
                          height: 8,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        FractionallySizedBox(
                          widthFactor: progress,
                          child: Container(
                            height: 8,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [rankColor.withOpacity(0.4), rankColor],
                              ),
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: [
                                BoxShadow(
                                  color: rankColor.withOpacity(0.8),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          tier.toLowerCase().contains('vip')
                              ? "Bạn đang sở hữu đặc quyền tối thượng"
                              : "Tích lũy để thăng hạng tiếp theo",
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white60,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                        Text(
                          tier.toLowerCase().contains('vip')
                              ? "MAX"
                              : "${(progress * 100).toInt()}%",
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: rankColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getRankColor(String tier) {
    final lowerTier = tier.toLowerCase();
    // Đã nâng cấp các mã màu kim loại để chúng phát sáng rực rỡ nhất trên nền đen
    if (lowerTier.contains('đồng')) return const Color(0xFFF1A66A); // Đồng sáng
    if (lowerTier.contains('bạc'))
      return const Color(0xFFE0E0E0); // Bạc kim loại
    if (lowerTier.contains('vàng')) return const Color(0xFFFFD700); // Vàng óng
    if (lowerTier.contains('bạch kim'))
      return const Color(0xFF82C8FA); // Bạch kim
    if (lowerTier.contains('kim cương'))
      return const Color(0xFF18FFFF); // Diamond
    if (lowerTier.contains('vip'))
      return const Color(0xFFE040FB); // Tím hoàng gia chớp
    return AppColors.accentBlue; // Mặc định
  }

  // ==========================================
  // 2. KHỐI TÌNH TRẠNG ĐƠN HÀNG ĐÃ ĐƯỢC PHỤC HỒI
  // ==========================================
  Widget _buildOrderStatusSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Đơn hàng của tôi",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
              GestureDetector(
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const OrderHistoryScreen(),
                    ),
                  );
                  _loadOrderCounts();
                },
                child: Text(
                  "Xem tất cả",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accentBlue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildStatusIcon(
                Icons.inventory_2_outlined,
                "Chờ xác nhận",
                _pendingCount,
                () => _openStatus('pending', 'Chờ xác nhận'),
              ),
              _buildStatusIcon(
                Icons.local_shipping_outlined,
                "Đang giao",
                _shippingCount,
                () => _openStatus('shipping', 'Đang giao'),
              ),
              _buildStatusIcon(
                Icons.check_circle_outline,
                "Đã giao",
                _deliveredCount,
                () => _openStatus('delivered', 'Đã giao'),
              ),
              _buildStatusIcon(
                Icons.star_outline,
                "Đánh giá",
                _reviewCount,
                () => _openStatus('review', 'Đánh giá'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Tiện ích vẽ icon cho phần Tình trạng đơn hàng
  Widget _buildStatusIcon(
    IconData icon,
    String label,
    int count,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppColors.primaryBlue, size: 26),
              ),
              if (count > 0)
                Positioned(
                  right: -4,
                  top: -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$count',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textLight,
            ),
          ),
        ],
      ),
    );
  }

  // Đồng bộ: Hàm mới _statusTitleFromKey để parse tiêu đề
  String _statusTitleFromKey(String status) {
    switch (status) {
      case 'pending':
        return 'Chờ xác nhận';
      case 'shipping':
        return 'Đang giao';
      case 'delivered':
        return 'Đã giao';
      case 'review':
        return 'Đánh giá';
      default:
        return status;
    }
  }

  // Đồng bộ: Cập nhật hàm _openStatus hỗ trợ title tuỳ chọn
  void _openStatus(String status, [String? title]) async {
    if (status == 'delivered') {
      await _markDeliveredSeen();
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrderStatusScreen(
          status: status,
          title: title ?? _statusTitleFromKey(status),
        ),
      ),
    );
    _loadOrderCounts();
  }

  // ==========================================
  // 3. WIDGET TẠO MENU TILE ĐÃ ĐƯỢC PHỤC HỒI ĐẸP MẮT
  // ==========================================
  Widget _buildMenuTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color iconColor = AppColors.primaryBlue,
    Color textColor = AppColors.textDark,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: iconColor, size: 24),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios,
          size: 16,
          color: Colors.grey.shade400,
        ),
      ),
    );
  }
}
