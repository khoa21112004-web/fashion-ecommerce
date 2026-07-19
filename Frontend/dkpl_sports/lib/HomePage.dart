import 'dart:async';

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'core/constants/app_colors.dart';
import 'core/user_session.dart';
import 'core/widgets/product_card.dart';
import 'models/category_model.dart';
import 'models/chat_message_model.dart';
import 'models/product_model.dart';
import 'screens/auth/login_screen.dart';
import 'screens/chat/chat_list_screen.dart';
import 'screens/notifications/notification_list_screen.dart';
import 'screens/orders/cart_page.dart';
import 'screens/products/search_page.dart';
import 'screens/profile/favorites_page.dart';
import 'screens/profile/profile_screen.dart';
import 'services/api_client.dart';
import 'services/chat_service.dart';
import 'services/event_service.dart';
import 'services/product_repository.dart';
import 'services/signalr_notification_service.dart';

class Homepage extends StatefulWidget {
  const Homepage({super.key});

  @override
  State<Homepage> createState() => _HomepageState();
}

class _HomepageState extends State<Homepage> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  bool isLogin = false;
  late Future<List<ProductModel>> _productsFuture;
  String? _selectedCategory;
  int _currentPage = 1;
  static const int _itemsPerPage = 10;
  int _unreadNotifications = 0;
  int _unreadChat = 0;
  StreamSubscription<ChatMessage>? _chatNotifSub;
  StreamSubscription<AppNotification>? _notifSub;
  StreamSubscription<Map<String, dynamic>>? _sysNotifSub;
  Map<String, int> _salePercentByProduct = {};
  String _priceFilter = 'all';
  String _sortMode = 'default';

  final Map<String, String> _categoryImages = const {
    'Bóng đá': 'assets/images/bongda.jpg',
    'Bóng rổ': 'assets/images/bongro.jpg',
    'Cầu lông': 'assets/images/caulong.jpg',
    'Tennis': 'assets/images/tennis.jpg',
  };

  // Khai báo key để có thể mở Drawer (Menu bên trái)
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _checkLogin();
    _requestPermissions();
    _initSignalRNotifications();
    _productsFuture = ProductRepository.loadProducts();
    _loadSaleProductIds();
    _checkLoginStatus();
    _loadUnreadCounts();
    WidgetsBinding.instance.addObserver(this);
    ChatService.instance.isAppActive = true;

    // Lắng nghe tin nhắn mới để hiện số báo đỏ
    _chatNotifSub = ChatService.instance.onNewMessageAlert.listen((msg) {
      if (mounted) {
        setState(() {
          _unreadChat++;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Tin nhắn mới từ DKPL Shop: ${msg.content}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white),
            ),
            backgroundColor: AppColors.primaryBlue,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    });

    // Lắng nghe thông báo chung
    _notifSub = ChatService.instance.onNewNotification.listen((notif) {
      if (mounted) {
        setState(() {
          _unreadNotifications++;
        });

        // Hiển thị thông báo đẹp mắt
        IconData icon = Icons.notifications_active;
        Color color = AppColors.primaryBlue;

        if (notif.type == 'voucher') {
          icon = Icons.local_offer;
          color = Colors.orange;
        } else if (notif.type == 'event') {
          icon = Icons.event;
          color = Colors.purple;
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(icon, color: Colors.white, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notif.title,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        notif.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            backgroundColor: color,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            margin: const EdgeInsets.all(12),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _chatNotifSub?.cancel();
    _notifSub?.cancel();
    _sysNotifSub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      ChatService.instance.isAppActive = true;
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      ChatService.instance.isAppActive = false;
    }
  }

  Future<void> _requestPermissions() async {
    // Xin quyền hiển thị thông báo (Dành cho Android 13 trở lên)
    if (await Permission.notification.isDenied) {
      await Permission.notification.request();
    }
  }

  void _initSignalRNotifications() {
    SignalRNotificationService.instance.init();
    _sysNotifSub = SignalRNotificationService.instance.onNewNotification.listen(
      (data) {
        if (!mounted) return;
        setState(() => _unreadNotifications++); // Tăng số chuông lên 1

        // Hiện SnackBar ngay bên trong App khi đang lướt
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${data['title']}: ${data['message']}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white),
            ),
            backgroundColor: AppColors.accentBlue,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
          ),
        );
      },
    );
  }

  void _checkLogin() {
    final localLoggedIn = UserSession().uid != null;
    if (mounted) {
      setState(() {
        isLogin = localLoggedIn;
      });
      if (localLoggedIn) {
        _loadUnreadCounts();
        ChatService.instance.connect();
      }
    }
  }

  void _checkLoginStatus() {
    // Logic kiểm tra trạng thái đăng nhập riêng nếu cần
  }

  Future<void> _loadSaleProductIds() async {
    try {
      final sale = await EventService.instance.getActiveSaleSnapshot();

      if (mounted) {
        setState(() {
          _salePercentByProduct = sale.discountPercentByProductId;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _salePercentByProduct = <String, int>{};
        });
      }
    }
  }

  Future<void> _loadUnreadCounts() async {
    if (!isLogin) return;
    try {
      // Lấy số lượng tin nhắn chưa đọc từ API
      final res = await ApiClient.instance.getMap('/api/chat/unread-count');
      if (mounted) {
        setState(() {
          _unreadChat = int.tryParse(res['count']?.toString() ?? '0') ?? 0;
        });
      }

      final raw = await ApiClient.instance.getMap(
        '/api/notifications',
        query: {'pageSize': '1'},
      );
      final data = raw['data'] is Map
          ? raw['data'] as Map<String, dynamic>
          : raw;
      final count = (data['unreadCount'] as int?) ?? 0;
      if (mounted) setState(() => _unreadNotifications = count);
    } catch (_) {}
  }

  void _handleProfileClick() {
    _checkLogin();
    setState(() => _selectedIndex = 4);
  }

  void _swapTab(int index) {
    if (index == 3) {
      setState(() => _unreadChat = 0);
    }
    if (index == 4) {
      _checkLogin();
    }
    setState(() {
      _selectedIndex = index;
    });
  }

  void _reloadProducts() {
    ProductRepository.clearCache();
    setState(() {
      _currentPage = 1;
      _productsFuture = ProductRepository.loadProducts();
    });
    _loadSaleProductIds();
  }

  Future<void> _refreshHome() async {
    ProductRepository.clearCache();
    setState(() {
      _currentPage = 1;
      _productsFuture = ProductRepository.loadProducts();
    });
    await Future.wait([
      _productsFuture,
      _loadSaleProductIds(),
      _loadUnreadCounts(),
    ]);
  }

  List<CategoryModel> _buildCategories(List<ProductModel> products) {
    // Dùng Map để lưu id làm key và name làm value
    final categoryMap = <String, String>{};
    for (final item in products) {
      if (item.categoryId.isNotEmpty) {
        // Lấy tên thật, nếu tên rỗng thì mới hiển thị ID
        categoryMap[item.categoryId] = item.categoryName.isNotEmpty
            ? item.categoryName
            : item.categoryId;
      }
    }
    return categoryMap.entries
        .map(
          (entry) => CategoryModel(
            id: entry.key,
            name: entry.value, // Đã lấy được tên thật (VD: 'Bóng đá')
            // Khi có tên thật, Map _categoryImages sẽ lấy được đúng ảnh
            image: _categoryImages[entry.value] ?? 'assets/images/bongda.jpg',
          ),
        )
        .toList();
  }

  List<ProductModel> _filterProducts(List<ProductModel> products) {
    var result = _selectedCategory == null
        ? products
        : products.where((p) => p.categoryId == _selectedCategory).toList();

    result = result.where((p) {
      final price = _effectiveProductPrice(p);
      switch (_priceFilter) {
        case 'under200':
          return price < 200000;
        case '200to500':
          return price >= 200000 && price <= 500000;
        case 'over500':
          return price > 500000;
        default:
          return true;
      }
    }).toList();

    switch (_sortMode) {
      case 'priceAsc':
        result.sort(
          (a, b) =>
              _effectiveProductPrice(a).compareTo(_effectiveProductPrice(b)),
        );
        break;
      case 'priceDesc':
        result.sort(
          (a, b) =>
              _effectiveProductPrice(b).compareTo(_effectiveProductPrice(a)),
        );
        break;
      case 'bestSelling':
        result.sort((a, b) => b.sold.compareTo(a.sold));
        break;
    }

    return result;
  }

  double _effectiveProductPrice(ProductModel product) {
    final percent =
        _salePercentByProduct[product.id] ?? product.salePercent ?? 0;
    if (percent > 0 && percent < 100) {
      return product.basePrice * (100 - percent) / 100;
    }
    return product.price;
  }

  void _selectCategory(String? categoryId) {
    setState(() {
      _selectedCategory = categoryId;
      _selectedIndex = 0;
      _currentPage = 1;
    });
    Navigator.of(context).pop();
  }

  Widget _buildDrawerCategories() {
    return FutureBuilder<List<ProductModel>>(
      future: _productsFuture,
      builder: (context, snapshot) {
        final products = snapshot.data ?? ProductRepository.cache;
        final categories = _buildCategories(products);
        return ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              color: AppColors.primaryBlue,
              child: const Text(
                'Danh mục',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(
                Icons.grid_view_rounded,
                color: AppColors.textDark,
              ),
              title: const Text('Tất cả sản phẩm'),
              selected: _selectedCategory == null,
              onTap: () => _selectCategory(null),
            ),
            ...categories.map(
              (c) => ListTile(
                leading: const Icon(
                  Icons.sell_outlined,
                  color: AppColors.textDark,
                ),
                title: Text(c.name),
                selected: _selectedCategory == c.id,
                onTap: () => _selectCategory(c.id),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,

      // ================= DRAWER (MENU BÊN TRÁI) =================
      drawer: SizedBox(
        width: MediaQuery.of(context).size.width * 0.7,
        child: Drawer(child: SafeArea(child: _buildDrawerCategories())),
      ),

      // ================= APPBAR CHÍNH =================
      appBar: _selectedIndex == 0
          ? AppBar(
              backgroundColor: Colors.white,
              elevation: 0,
              automaticallyImplyLeading: false,
              title: Row(
                children: const [
                  Text(
                    'DKPL',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryBlue,
                      letterSpacing: 0.5,
                    ),
                  ),
                  Text(
                    ' SPORTS',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ),
              actions: [
                if (isLogin)
                  Stack(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.notifications_outlined,
                          color: AppColors.textDark,
                        ),
                        onPressed: () =>
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const NotificationListScreen(),
                              ),
                            ).then((_) {
                              setState(() => _unreadNotifications = 0);
                              _loadUnreadCounts();
                            }),
                      ),
                      if (_unreadNotifications > 0)
                        Positioned(
                          right: 6,
                          top: 6,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '$_unreadNotifications',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                GestureDetector(
                  onTap: _handleProfileClick,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 16.0),
                    child: CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.primaryBlue.withOpacity(.1),
                      backgroundImage:
                          (() {
                                final avatar =
                                    UserSession().avatar?.trim() ?? '';
                                if (isLogin && avatar.isNotEmpty) {
                                  return NetworkImage(avatar);
                                }
                                return const AssetImage(
                                  'assets/images/avatar.jpg',
                                );
                              })()
                              as ImageProvider<Object>,
                    ),
                  ),
                ),
              ],
            )
          : null,

      // ================= PHẦN THÂN CỦA APP (BODY) =================
      body: _buildBody(),

      // ================= THANH ĐIỀU HƯỚNG DƯỚI (BOTTOM NAV) =================
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.primaryBlue,
        unselectedItemColor: Colors.grey,
        showUnselectedLabels: true,
        currentIndex: _selectedIndex,
        onTap: _swapTab,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Trang chủ',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.shopping_cart),
            label: 'Giỏ hàng',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.favorite),
            label: 'Yêu thích',
          ),
          BottomNavigationBarItem(
            icon: Badge(
              isLabelVisible: _unreadChat > 0,
              label: Text('$_unreadChat'),
              child: const Icon(Icons.chat_bubble_outline),
            ),
            label: 'Chat',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Tài khoản',
          ),
        ],
      ),
    );
  }

  // Quản lý việc hiển thị nội dung dựa trên tab đang chọn
  Widget _buildBody() {
    switch (_selectedIndex) {
      case 0:
        return _buildHomeTab(); // Trang chủ
      case 1:
        return const CartPage(); // Trang Giỏ hàng
      case 2:
        return const FavoritesPage(); // Trang Yêu thích
      case 3:
        return const ChatListScreen();
      case 4:
        return _buildAccountTab();
      default:
        return const SizedBox();
    }
  }

  Widget _buildAccountTab() {
    if (isLogin) {
      return ProfileScreen(
        embedded: true,
        onLoggedOut: () {
          _checkLogin();
        },
      );
    }
    return LoginScreen(
      embedded: true,
      onLoginSuccess: () {
        _checkLogin();
        setState(() => _selectedIndex = 4);
      },
    );
  }

  // ================= GIAO DIỆN TAB TRANG CHỦ =================
  Widget _buildHomeTab() {
    return FutureBuilder<List<ProductModel>>(
      future: _productsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return _buildLoadingHome();
        }
        if (snapshot.hasError) {
          return _buildErrorHome(snapshot.error);
        }

        final products = snapshot.data ?? [];
        if (products.isEmpty) {
          return _buildEmptyHome();
        }

        final categories = _buildCategories(products);
        final filteredProducts = _filterProducts(products);
        final saleProducts = filteredProducts.where((p) {
          final percent = _salePercentByProduct[p.id] ?? p.salePercent ?? 0;
          return percent > 0;
        }).toList();
        if (filteredProducts.isEmpty) {
          return _buildEmptyCategory();
        }

        final totalPages = (filteredProducts.length / _itemsPerPage)
            .ceil()
            .clamp(1, 9999);
        final safePage = _currentPage.clamp(1, totalPages);
        final startIndex = (safePage - 1) * _itemsPerPage;
        final displayProducts = filteredProducts
            .skip(startIndex)
            .take(_itemsPerPage)
            .toList();

        // TÌM TÊN DANH MỤC ĐỂ HIỂN THỊ TRÊN TIÊU ĐỀ
        String? selectedCategoryName;
        if (_selectedCategory != null) {
          final matched = categories.where((c) => c.id == _selectedCategory);
          selectedCategoryName = matched.isNotEmpty
              ? matched.first.name
              : _selectedCategory;
        }

        return RefreshIndicator(
          onRefresh: _refreshHome,
          color: AppColors.primaryBlue,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeroSection(),
                const SizedBox(height: 6),
                _buildSearchRow(),
                const SizedBox(height: 12),
                _buildFilterRow(),
                const SizedBox(height: 24),
                _buildSectionHeader(
                  title: 'Sản phẩm đang Sale',
                  subtitle: 'Sản phẩm thuộc sự kiện giảm giá đang diễn ra',
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: saleProducts.isEmpty
                      ? Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'Hiện chưa có sản phẩm sale trong danh mục đang chọn.',
                            style: TextStyle(color: AppColors.textLight),
                          ),
                        )
                      : GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: saleProducts.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 14,
                                mainAxisSpacing: 14,
                                childAspectRatio: 0.62,
                              ),
                          itemBuilder: (context, index) {
                            final p = saleProducts[index];
                            return Stack(
                              children: [
                                ProductCard(
                                  product: p,
                                  salePercentOverride:
                                      _salePercentByProduct[p.id] ??
                                      p.salePercent,
                                ),
                              ],
                            );
                          },
                        ),
                ),
                const SizedBox(height: 16),
                _buildSectionHeader(
                  title: _selectedCategory == null
                      ? 'Tất cả sản phẩm'
                      : 'Danh mục: $selectedCategoryName',
                  subtitle: _selectedCategory == null
                      ? 'Khám phá đầy đủ sản phẩm'
                      : 'Bấm lại danh mục để bỏ lọc',
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: displayProducts.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                          childAspectRatio: 0.62,
                        ),
                    itemBuilder: (context, index) {
                      return ProductCard(product: displayProducts[index]);
                    },
                  ),
                ),
                _buildPagination(totalPages, safePage),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeroSection() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [AppColors.primaryBlue, AppColors.accentBlue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlue.withOpacity(.25),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Sẵn sàng bứt phá',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Chọn đồ thể thao chính hãng, chuẩn phong độ.',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(.2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.sports_soccer, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildHeroChip('Giao nhanh 2H', Icons.local_shipping),
              _buildHeroChip('Đổi trả 7 ngày', Icons.verified),
              _buildHeroChip('Ưu đãi mỗi tuần', Icons.local_offer),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeroChip(String text, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8),
              ],
            ),
            child: IconButton(
              icon: const Icon(Icons.menu, color: AppColors.textDark),
              onPressed: () => _scaffoldKey.currentState!.openDrawer(),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SearchPage()),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 14,
                  horizontal: 16,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: const [
                    Icon(Icons.search, color: AppColors.textLight),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Bạn cần tìm sản phẩm nào?',
                        style: TextStyle(
                          color: AppColors.textLight,
                          fontSize: 15,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterRow() {
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _filterChip('Tất cả giá', _priceFilter == 'all', () {
            setState(() {
              _priceFilter = 'all';
              _currentPage = 1;
            });
          }),
          _filterChip('< 200K', _priceFilter == 'under200', () {
            setState(() {
              _priceFilter = 'under200';
              _currentPage = 1;
            });
          }),
          _filterChip('200K - 500K', _priceFilter == '200to500', () {
            setState(() {
              _priceFilter = '200to500';
              _currentPage = 1;
            });
          }),
          _filterChip('> 500K', _priceFilter == 'over500', () {
            setState(() {
              _priceFilter = 'over500';
              _currentPage = 1;
            });
          }),
          _filterChip(
            'Bán chạy',
            _sortMode == 'bestSelling',
            () {
              setState(() {
                _sortMode = _sortMode == 'bestSelling'
                    ? 'default'
                    : 'bestSelling';
                _currentPage = 1;
              });
            },
            icon: Icons.local_fire_department_outlined,
          ),
          _filterChip('Giá tăng', _sortMode == 'priceAsc', () {
            setState(() {
              _sortMode = _sortMode == 'priceAsc' ? 'default' : 'priceAsc';
              _currentPage = 1;
            });
          }, icon: Icons.arrow_upward),
          _filterChip('Giá giảm', _sortMode == 'priceDesc', () {
            setState(() {
              _sortMode = _sortMode == 'priceDesc' ? 'default' : 'priceDesc';
              _currentPage = 1;
            });
          }, icon: Icons.arrow_downward),
        ],
      ),
    );
  }

  Widget _filterChip(
    String label,
    bool selected,
    VoidCallback onTap, {
    IconData? icon,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        selected: selected,
        onSelected: (_) => onTap(),
        avatar: icon == null
            ? null
            : Icon(
                icon,
                size: 15,
                color: selected ? Colors.white : AppColors.textLight,
              ),
        label: Text(label),
        selectedColor: AppColors.primaryBlue,
        backgroundColor: Colors.white,
        labelStyle: TextStyle(
          color: selected ? Colors.white : AppColors.textDark,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          fontSize: 12,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: selected ? AppColors.primaryBlue : Colors.grey.shade300,
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(color: AppColors.textLight, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingHome() {
    return const Center(
      child: CircularProgressIndicator(color: AppColors.primaryBlue),
    );
  }

  Widget _buildErrorHome(Object? error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off, color: AppColors.textLight, size: 36),
            const SizedBox(height: 12),
            Text(
              'Không thể tải dữ liệu sản phẩm.\n${error ?? ''}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textLight),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _reloadProducts,
              icon: const Icon(Icons.refresh),
              label: const Text('Thử lại'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyHome() {
    return const Center(
      child: Text(
        'Chưa có dữ liệu sản phẩm.',
        style: TextStyle(color: AppColors.textLight),
      ),
    );
  }

  Widget _buildEmptyCategory() {
    return const Center(
      child: Text(
        'Danh mục này chưa có sản phẩm.',
        style: TextStyle(color: AppColors.textLight),
      ),
    );
  }

  Widget _buildPagination(int totalPages, int currentPage) {
    if (totalPages <= 1) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Center(
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: List.generate(totalPages, (index) {
            final page = index + 1;
            final isActive = page == currentPage;
            return GestureDetector(
              onTap: () {
                setState(() => _currentPage = page);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isActive ? AppColors.primaryBlue : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isActive
                        ? AppColors.primaryBlue
                        : Colors.grey.shade300,
                  ),
                  boxShadow: [
                    if (isActive)
                      BoxShadow(
                        color: AppColors.primaryBlue.withOpacity(.25),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                  ],
                ),
                child: Text(
                  '$page',
                  style: TextStyle(
                    color: isActive ? Colors.white : AppColors.textDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
