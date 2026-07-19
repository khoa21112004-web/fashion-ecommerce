import 'package:flutter/material.dart';
import '../../models/product_review_model.dart';
import '../../models/product_model.dart';
import '../../models/product_variant_model.dart';
import '../../models/model_utils.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/product_image.dart';
import '../orders/order_confirmation_screen.dart';
import '../../services/product_repository.dart';
import '../../core/user_session.dart';
import '../../services/cart_service.dart';
import '../../services/favorites_service.dart';
import '../../services/review_refresh_bus.dart';
import '../../services/review_service.dart';
import '../chat/chat_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final ProductModel product;
  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late ProductModel _product;
  int currentImage = 0;
  int quantity = 1;
  bool isFavorite = false;
  bool _isLoadingReviewEligibility = true;
  bool _isLoadingReviews = true;
  bool _isSubmittingReview = false;
  String? _selectedVariantId;
  String? _reviewError;
  ReviewEligibility? _reviewEligibility;
  List<ProductReviewModel> _reviews = const [];
  int _selectedReviewFilter = 0;
  int _draftRating = 5;
  final TextEditingController _reviewController = TextEditingController();
  final _session = UserSession();

  @override
  void initState() {
    super.initState();
    _product = widget.product;
    _loadFavorite();
    _loadReviewEligibility();
    _loadReviews();
    _refreshProductOnOpen();
    ReviewRefreshBus.tick.addListener(_handleReviewRefresh);
    final variants = _product.variants;
    if (variants.isNotEmpty) {
      _selectedVariantId = variants.first.id;
    }
  }

  @override
  void dispose() {
    ReviewRefreshBus.tick.removeListener(_handleReviewRefresh);
    _reviewController.dispose();
    super.dispose();
  }

  Future<void> _loadFavorite() async {
    final uid = _session.uid;
    if (uid == null) return;
    final fav = await LocalFavoritesService.instance.isFavorite(
      uid,
      _product.id,
    );
    if (mounted) {
      setState(() => isFavorite = fav);
    }
  }

  Future<void> _loadReviewEligibility() async {
    final uid = _session.uid;
    if (uid == null) {
      if (!mounted) return;
      setState(() {
        _reviewEligibility = null;
        _isLoadingReviewEligibility = false;
      });
      return;
    }

    setState(() => _isLoadingReviewEligibility = true);

    try {
      final eligibility = await ReviewService.instance.getEligibility(
        uid: uid,
        productId: _product.id,
      );
      if (!mounted) return;
      setState(() => _reviewEligibility = eligibility);
    } finally {
      if (mounted) {
        setState(() => _isLoadingReviewEligibility = false);
      }
    }
  }

  Future<void> _reloadProduct() async {
    ProductRepository.clearCache();
    final refreshed = await ProductRepository.getById(_product.id);
    try {
      await ProductRepository.loadProducts();
    } catch (_) {}
    if (!mounted || refreshed == null) return;

    setState(() {
      _product = refreshed;
      final variants = refreshed.variants;
      if (variants.isEmpty) {
        _selectedVariantId = null;
      } else if (_selectedVariantId == null ||
          !variants.any((variant) => variant.id == _selectedVariantId)) {
        _selectedVariantId = variants.first.id;
      }
    });
  }

  Future<void> _refreshProductOnOpen() async {
    final refreshed = await ProductRepository.getById(_product.id);
    if (!mounted || refreshed == null) return;

    setState(() {
      _product = refreshed;
      final variants = refreshed.variants;
      if (variants.isEmpty) {
        _selectedVariantId = null;
      } else if (_selectedVariantId == null ||
          !variants.any((variant) => variant.id == _selectedVariantId)) {
        _selectedVariantId = variants.first.id;
      }
    });
  }

  void _handleReviewRefresh() {
    _syncReviewState();
  }

  Future<void> _syncReviewState() async {
    await _reloadProduct();
    await _loadReviewEligibility();
    await _loadReviews(showLoading: false);
  }

  Future<void> _loadReviews({bool showLoading = true}) async {
    if (showLoading && mounted) {
      setState(() {
        _isLoadingReviews = true;
        _reviewError = null;
      });
    }

    try {
      final reviews = await ReviewService.instance.getProductReviews(
        productId: _product.id,
      );
      if (!mounted) return;
      setState(() {
        _reviews = reviews;
        _reviewError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _reviewError = 'Không tải được đánh giá lúc này.';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoadingReviews = false);
      }
    }
  }

  Future<void> _submitInlineReview() async {
    if (_isSubmittingReview) return;

    final eligibility = _reviewEligibility;
    final orderId = eligibility?.orderId;
    if (eligibility == null || !eligibility.canReview || orderId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bạn cần mua hàng và chờ đơn ở trạng thái đã giao.'),
        ),
      );
      return;
    }

    setState(() => _isSubmittingReview = true);

    try {
      await ReviewService.instance.submitReview(
        productId: _product.id,
        orderId: orderId,
        rating: _draftRating,
        content: _reviewController.text,
      );

      if (!mounted) return;
      _reviewController.clear();
      setState(() {
        _draftRating = 5;
        _selectedReviewFilter = 0;
      });
      await _syncReviewState();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đánh giá của bạn đã được gửi.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Không gửi được đánh giá: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmittingReview = false);
      }
    }
  }

  List<ProductModel> get relatedProducts {
    final allProducts = ProductRepository.cache;
    if (allProducts.isEmpty) return [];
    return allProducts
        .where(
          (p) => p.categoryId == _product.categoryId && p.id != _product.id,
        )
        .take(8)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final product = _product;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          _buildBrandHeader(context),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  _buildImageGallery(product),
                  _buildProductInfo(product),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(product),
    );
  }

  Widget _buildBrandHeader(BuildContext context) {
    return Container(
      color: AppColors.primaryBlue, // ÄÃ£ sá»­a
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'DKPL SPORTS',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    fontSize: 18,
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  icon: Icon(
                    isFavorite ? Icons.favorite : Icons.favorite_border,
                    color: isFavorite ? Colors.red.shade300 : Colors.white,
                  ),
                  onPressed: _toggleFavorite,
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: Colors.white,
                  backgroundImage:
                      (() {
                            final avatar = _session.avatar?.trim() ?? '';
                            if (avatar.isNotEmpty) {
                              return NetworkImage(avatar);
                            }
                            return const AssetImage('assets/images/avatar.jpg');
                          })()
                          as ImageProvider<Object>,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImageGallery(ProductModel product) {
    final gallery = product.gallery;
    return Column(
      children: [
        SizedBox(
          height: 320,
          child: PageView.builder(
            itemCount: gallery.length,
            onPageChanged: (index) => setState(() => currentImage = index),
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(.06),
                        blurRadius: 15,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: ProductImage(
                      src: gallery[index],
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        _buildIndicator(gallery.length),
      ],
    );
  }

  Widget _buildIndicator(int totalImages) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        totalImages,
        (index) => AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: currentImage == index ? 24 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: currentImage == index
                ? AppColors.primaryBlue
                : Colors.grey.shade300, // ÄÃ£ sá»­a
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }

  Widget _buildProductInfo(ProductModel product) {
    final selectedVariant = _getSelectedVariant(product);
    final hasVariants = product.variants.isNotEmpty;
    final displayPrice = selectedVariant.id.isNotEmpty
        ? product.applySaleFor(selectedVariant.price)
        : product.price;
    final displayOldPrice = selectedVariant.id.isNotEmpty
        ? selectedVariant.price
        : product.oldPrice;
    final displayStock = selectedVariant.id.isNotEmpty
        ? selectedVariant.quantity
        : product.quantity;
    return Container(
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            product.name,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 12),
          if (product.isOnSale)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Đang giảm ${product.salePercent}%',
                style: const TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          if (product.isOnSale) const SizedBox(height: 8),
          if (product.isOnSale)
            Text(
              ModelUtils.formatVnd(displayOldPrice),
              style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 14,
                decoration: TextDecoration.lineThrough,
              ),
            ),
          Builder(
            builder: (context) {
              final total = _reviews.length;
              final effectiveRating = total == 0
                  ? product.rating
                  : _reviews.fold<double>(0, (sum, r) => sum + r.rating) /
                        total;
              final effectiveCount = total > 0 ? total : product.ratingCount;

              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.star, color: Colors.amber.shade600, size: 18),
                    const SizedBox(width: 6),
                    Text(
                      effectiveRating.toStringAsFixed(1),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.amber.shade800,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '($effectiveCount đánh giá)',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildMetaChip("${product.sold} đã bán"),
              _buildMetaChip("Còn $displayStock"),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Text(
                ModelUtils.formatVnd(displayPrice),
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryBlue,
                ),
              ), // ÄÃ£ sá»­a
            ],
          ),
          const SizedBox(height: 24),
          if (hasVariants) ...[
            const Text(
              "Chọn size",
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: product.variants.map((variant) {
                final isSelected = variant.id == selectedVariant.id;
                final isOutOfStock = variant.quantity <= 0;
                final sizeLabel = variant.size.isNotEmpty ? variant.size : '--';
                return InkWell(
                  onTap: isOutOfStock
                      ? null
                      : () => setState(() => _selectedVariantId = variant.id),
                  borderRadius: BorderRadius.circular(10),
                  child: Opacity(
                    opacity: isOutOfStock ? 0.6 : 1,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primaryBlue.withOpacity(0.12)
                            : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primaryBlue
                              : Colors.transparent,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            sizeLabel,
                            style: TextStyle(
                              color: isOutOfStock
                                  ? Colors.grey.shade500
                                  : (isSelected
                                        ? AppColors.primaryBlue
                                        : Colors.black87),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (isOutOfStock) ...[
                            const SizedBox(height: 2),
                            Text(
                              "Hết hàng",
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.red.shade400,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
          ],
          Row(
            children: [
              const Text(
                "Số lượng",
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
              ),
              const SizedBox(width: 20),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300, width: 1.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.remove,
                        color: AppColors.primaryBlue,
                      ),
                      onPressed: () {
                        if (quantity > 1) setState(() => quantity--);
                      },
                    ), // ÄÃ£ sá»­a
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        quantity.toString(),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add, color: AppColors.primaryBlue),
                      onPressed: () => setState(() => quantity++),
                    ), // ÄÃ£ sá»­a
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 30),
          const Divider(height: 1),
          const SizedBox(height: 24),
          const Text(
            "Mô tả sản phẩm",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Text(
            product.description,
            style: TextStyle(
              fontSize: 15,
              color: Colors.grey.shade700,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 16),
          if (product.materialName != null && product.materialName!.isNotEmpty)
            _buildDetailRow("Chất liệu:", product.materialName!),
          if (product.neckStyleName != null &&
              product.neckStyleName!.isNotEmpty)
            _buildDetailRow("Kiểu cổ:", product.neckStyleName!),
          if (product.sleeveStyleName != null &&
              product.sleeveStyleName!.isNotEmpty)
            _buildDetailRow("Kiểu tay áo:", product.sleeveStyleName!),
          const SizedBox(height: 24),
          _buildReviewSection(),
          const SizedBox(height: 32),
          const Text(
            "Sản phẩm liên quan",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 250,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: relatedProducts.length,
              padding: const EdgeInsets.only(right: 20),
              itemBuilder: (context, index) =>
                  _RelatedCard(product: relatedProducts[index]),
            ),
          ),
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _buildReviewSection() {
    final eligibility = _reviewEligibility;
    final loggedIn = _session.uid != null;
    final visibleReviews = _filteredReviews;
    final ratingCounts = _buildRatingCounts(_reviews);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF7FAFF),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.primaryBlue.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Đánh giá sản phẩm',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${_product.ratingCount} đánh giá',
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _buildReviewSummaryCard(ratingCounts),
          const SizedBox(height: 18),
          if (_isLoadingReviewEligibility)
            _buildReviewNotice(
              icon: Icons.hourglass_top_rounded,
              color: Colors.orange,
              text: 'Đang kiểm tra điều kiện đánh giá cho tài khoản của bạn...',
            )
          else if (!loggedIn)
            _buildReviewNotice(
              icon: Icons.login_rounded,
              color: AppColors.primaryBlue,
              text: 'Đăng nhập và mua hàng để có thể đánh giá ngay tại đây.',
            )
          else if (eligibility?.canReview == true)
            _buildInlineReviewComposer()
          else if (eligibility?.hasPurchased == true &&
              eligibility?.hasReviewed != true)
            _buildReviewNotice(
              icon: Icons.local_shipping_outlined,
              color: Colors.orange,
              text: 'Đơn hàng của bạn chưa ở trạng thái được phép đánh giá.',
            )
          else
            _buildReviewNotice(
              icon: Icons.lock_outline_rounded,
              color: Colors.orange,
              text: 'Chỉ khách đã mua hàng mới có thể gửi đánh giá.',
            ),
          const SizedBox(height: 18),
          _buildReviewFilterWrap(ratingCounts),
          const SizedBox(height: 18),
          if (_isLoadingReviews)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
            ),
          if (!_isLoadingReviews && _reviewError != null)
            _buildReviewErrorCard(),
          if (!_isLoadingReviews &&
              _reviewError == null &&
              visibleReviews.isEmpty)
            _buildReviewEmptyState(),
          if (!_isLoadingReviews &&
              _reviewError == null &&
              visibleReviews.isNotEmpty)
            Column(
              children: visibleReviews
                  .map((review) => _buildReviewCard(review))
                  .toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildReviewSummaryCard(Map<int, int> ratingCounts) {
    final total = _reviews.length;

    final effectiveRating = total == 0
        ? 0.0
        : _reviews.fold<double>(0, (sum, r) => sum + r.rating) / total;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.white, AppColors.primaryBlue.withOpacity(0.06)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 104,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  effectiveRating.toStringAsFixed(1),
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textDark,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 8),
                _buildStaticStars(effectiveRating),
                const SizedBox(height: 8),
                Text(
                  total > 0 ? 'Từ $total người mua' : 'Chưa có đánh giá',
                  style: TextStyle(color: Colors.grey.shade700, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              children: List.generate(5, (index) {
                final star = 5 - index;
                final count = ratingCounts[star] ?? 0;
                final progress = total == 0 ? 0.0 : count / total;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 38,
                        child: Text(
                          '$star sao',
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: progress <= 0
                                ? 0.0
                                : progress >= 1
                                ? 1.0
                                : progress,
                            minHeight: 10,
                            backgroundColor: Colors.white,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              _barColorForStar(star),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 26,
                        child: Text(
                          '$count',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewFilterWrap(Map<int, int> ratingCounts) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _buildFilterChip(label: 'Tất cả', count: _reviews.length, value: 0),
        for (int star = 5; star >= 1; star--)
          _buildFilterChip(
            label: '$star sao',
            count: ratingCounts[star] ?? 0,
            value: star,
          ),
      ],
    );
  }

  Widget _buildFilterChip({
    required String label,
    required int count,
    required int value,
  }) {
    final selected = _selectedReviewFilter == value;
    return InkWell(
      onTap: () => setState(() => _selectedReviewFilter = value),
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryBlue : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppColors.primaryBlue : Colors.grey.shade300,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.primaryBlue.withOpacity(0.18),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (value != 0) ...[
              Icon(
                Icons.star_rounded,
                size: 16,
                color: selected ? Colors.white : Colors.amber.shade700,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              '$label ($count)',
              style: TextStyle(
                color: selected ? Colors.white : AppColors.textDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInlineReviewComposer() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.primaryBlue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.rate_review_outlined,
                  color: AppColors.primaryBlue,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Bạn đã mua sản phẩm này. Để lại đánh giá ngay tại đây.',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _buildInteractiveStars(),
          const SizedBox(height: 14),
          TextField(
            controller: _reviewController,
            maxLines: 4,
            maxLength: 500,
            decoration: InputDecoration(
              hintText:
                  'Chia sẻ cảm nhận của bạn về chất liệu, form, độ thoải mái...',
              filled: true,
              fillColor: const Color(0xFFF6F8FC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.all(16),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _isSubmittingReview ? null : _submitInlineReview,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: _isSubmittingReview
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.2,
                      ),
                    )
                  : const Icon(Icons.send_rounded),
              label: Text(
                _isSubmittingReview ? 'Đang gửi...' : 'Gửi đánh giá',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInteractiveStars() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Chấm điểm của bạn',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        Row(
          children: List.generate(5, (index) {
            final star = index + 1;
            final selected = star <= _draftRating;
            return InkWell(
              onTap: () => setState(() => _draftRating = star),
              borderRadius: BorderRadius.circular(999),
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Icon(
                  selected ? Icons.star_rounded : Icons.star_border_rounded,
                  color: selected
                      ? Colors.amber.shade700
                      : Colors.grey.shade400,
                  size: 34,
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 8),
        Text(
          _ratingLabel(_draftRating),
          style: const TextStyle(
            color: AppColors.primaryBlue,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildReviewNotice({
    required IconData icon,
    required Color color,
    required String text,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: Colors.grey.shade800,
                height: 1.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewErrorCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Không tải được danh sách đánh giá.',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            _reviewError ?? '',
            style: TextStyle(color: Colors.grey.shade700, height: 1.5),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => _loadReviews(),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Thử lại'),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(
              Icons.reviews_outlined,
              size: 30,
              color: Colors.amber.shade700,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Chưa có đánh giá phù hợp với bộ lọc này',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Hãy trở thành người đầu tiên để lại nhận xét cho sản phẩm này.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade700, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewCard(ProductReviewModel review) {
    final hasContent = review.content.trim().isNotEmpty;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.primaryBlue.withOpacity(0.1),
                backgroundImage: review.reviewerAvatar.trim().isNotEmpty
                    ? NetworkImage(review.reviewerAvatar.trim())
                    : null,
                child: review.reviewerAvatar.trim().isNotEmpty
                    ? null
                    : Text(
                        _avatarLetter(review.displayName),
                        style: const TextStyle(
                          color: AppColors.primaryBlue,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            review.isMine
                                ? '${review.displayName} (bạn)'
                                : review.displayName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        Text(
                          _formatReviewDate(review.createdAt),
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        _buildStaticStars(review.rating.toDouble(), size: 17),
                        if (review.isPending) ...[
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.orange.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Đang đồng bộ',
                              style: TextStyle(
                                color: Colors.orange.shade800,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (hasContent) ...[
            const SizedBox(height: 14),
            Text(
              review.content.trim(),
              style: TextStyle(color: Colors.grey.shade800, height: 1.55),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStaticStars(double rating, {double size = 18}) {
    final safeRating = rating.isNaN ? 0.0 : rating;
    final fullStars = safeRating <= 0
        ? 0
        : safeRating >= 5
        ? 5
        : safeRating.round();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        return Icon(
          index < fullStars ? Icons.star_rounded : Icons.star_border_rounded,
          color: index < fullStars
              ? Colors.amber.shade700
              : Colors.grey.shade400,
          size: size,
        );
      }),
    );
  }

  Map<int, int> _buildRatingCounts(List<ProductReviewModel> reviews) {
    final counts = {for (int i = 1; i <= 5; i++) i: 0};
    for (final review in reviews) {
      final rating = review.rating < 1
          ? 1
          : review.rating > 5
          ? 5
          : review.rating;
      counts[rating] = (counts[rating] ?? 0) + 1;
    }
    return counts;
  }

  List<ProductReviewModel> get _filteredReviews {
    if (_selectedReviewFilter == 0) return _reviews;
    return _reviews
        .where((review) => review.rating == _selectedReviewFilter)
        .toList();
  }

  Color _barColorForStar(int star) {
    switch (star) {
      case 5:
        return const Color(0xFF0F9D58);
      case 4:
        return const Color(0xFF42A5F5);
      case 3:
        return const Color(0xFFF4B400);
      case 2:
        return const Color(0xFFFF8F00);
      default:
        return const Color(0xFFDB4437);
    }
  }

  String _ratingLabel(int rating) {
    switch (rating) {
      case 1:
        return 'Rất tệ';
      case 2:
        return 'Tạm ổn';
      case 3:
        return 'Khá ổn';
      case 4:
        return 'Tốt';
      default:
        return 'Rất hài lòng';
    }
  }

  String _formatReviewDate(DateTime? value) {
    if (value == null) return 'Vừa xong';
    final date = value.toLocal();
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 1) return 'Vừa xong';
    if (diff.inHours < 1) return '${diff.inMinutes} phút trước';
    if (diff.inDays < 1) return '${diff.inHours} giờ trước';
    if (diff.inDays < 7) return '${diff.inDays} ngày trước';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  String _avatarLetter(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return 'K';
    return trimmed.substring(0, 1).toUpperCase();
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 15,
                color: Colors.grey.shade800,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 15, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetaChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.textDark,
        ),
      ),
    );
  }

  Widget _buildBottomBar(ProductModel product) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            // 💬 Chat button
            Container(
              height: 56,
              width: 56,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.primaryBlue.withOpacity(0.3),
                  width: 1.5,
                ),
              ),
              child: IconButton(
                icon: const Icon(
                  Icons.chat_bubble_outline,
                  color: AppColors.primaryBlue,
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatScreen(product: product),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(width: 12),

            // ❤️ Favorite button
            Container(
              height: 56,
              width: 56,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.primaryBlue.withOpacity(0.3),
                  width: 1.5,
                ),
              ),
              child: IconButton(
                icon: Icon(
                  isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: isFavorite ? Colors.red : AppColors.primaryBlue,
                ),
                onPressed: _toggleFavorite,
              ),
            ),

            const SizedBox(width: 12),

            // 🛒 Add to cart
            Expanded(
              child: GestureDetector(
                onTap: _handleAddToCart,
                child: Container(
                  height: 56,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.primaryBlue, width: 2),
                    color: Colors.white,
                  ),
                  child: const Center(
                    child: Text(
                      "Thêm vào giỏ",
                      style: TextStyle(
                        color: AppColors.primaryBlue,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(width: 12),

            // ⚡ Buy now
            Expanded(
              child: GestureDetector(
                onTap: () {
                  final variant = _getSelectedVariant(product);

                  if (variant.id.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Sản phẩm chưa có phân loại hợp lệ'),
                      ),
                    );
                    return;
                  }

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => OrderConfirmationScreen.single(
                        product: product,
                        variant: variant,
                        quantity: quantity,
                      ),
                    ),
                  );
                },
                child: Container(
                  height: 56,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primaryBlue,
                        AppColors.primaryBlue.withOpacity(0.8),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryBlue.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Text(
                      "Mua ngay",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleAddToCart() async {
    final uid = _session.uid;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng đăng nhập để thêm vào giỏ hàng'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }
    final variant = _getSelectedVariant(_product);
    if (variant.id.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sản phẩm chưa có phân loại hợp lệ'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }
    await LocalCartService.instance.addToCart(
      uid: uid,
      variantId: variant.id,
      quantity: quantity,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Đã thêm vào giỏ hàng!'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _toggleFavorite() async {
    final uid = _session.uid;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng đăng nhập để yêu thích'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }
    await LocalFavoritesService.instance.toggleFavorite(
      uid: uid,
      productId: widget.product.id,
    );
    setState(() => isFavorite = !isFavorite);
  }

  ProductVariantModel _getSelectedVariant(ProductModel product) {
    final variants = product.variants;
    if (variants.isEmpty) return ProductVariantModel.empty;
    final selectedId = _selectedVariantId;
    if (selectedId == null) return variants.first;
    return variants.firstWhere(
      (v) => v.id == selectedId,
      orElse: () => variants.first,
    );
  }
}

class _RelatedCard extends StatelessWidget {
  final ProductModel product;
  const _RelatedCard({required this.product});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ProductDetailScreen(product: product),
        ),
      ),
      child: Container(
        width: 160,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 130,
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Colors.grey.shade100,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: ProductImage(src: product.image, fit: BoxFit.contain),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (product.isOnSale)
                    Text(
                      ModelUtils.formatVnd(product.oldPrice),
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 12,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  Text(
                    ModelUtils.formatVnd(product.price),
                    style: const TextStyle(
                      color: AppColors.primaryBlue,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
