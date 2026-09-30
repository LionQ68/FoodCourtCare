import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/vendor/domain/models/vendor.dart';
import '../../features/vendor/presentation/providers/vendor_provider.dart';
import '../../features/menu/presentation/providers/menu_provider.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/orders/domain/models/order_model.dart';
import '../../features/orders/presentation/providers/orders_provider.dart';
import '../../features/orders/presentation/widgets/order_review_sheet.dart';
import '../../core/cache/cache_service.dart';
import '../../widgets/menu_card.dart';
import '../../theme/app_theme.dart';
import '../../features/profile/presentation/providers/favorite_vendor_provider.dart';

class VendorDetailPage extends ConsumerWidget {
  final int id;
  final int? reviewOrderId;

  const VendorDetailPage({super.key, required this.id, this.reviewOrderId});

  Future<void> _refresh(WidgetRef ref) async {
    // Clear stale Hive cache for this vendor's menus before re-fetching
    final cache = ref.read(cacheServiceProvider);
    await cache.delete('menus_vendor_${id}_page_1');
    // Invalidate both providers to force fresh API calls
    ref.invalidate(vendorDetailProvider(id));
    ref.invalidate(vendorMenuItemsProvider(id));
    ref.invalidate(vendorReviewsProvider(id));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vendorAsync = ref.watch(vendorDetailProvider(id));
    final menusAsync = ref.watch(vendorMenuItemsProvider(id));
    final reviewsAsync = ref.watch(vendorReviewsProvider(id));
    final currentUser = ref.watch(authProvider);
    final currentRole = currentUser?.role.toLowerCase();
    final showCustomerReviewAction =
        currentRole != 'vendor' && currentRole != 'admin';
    final ordersState = ref.watch(ordersProvider);
    final historyOrders =
        ordersState.historyOrders.value ?? const <OrderModel>[];
    final reviewOrder = _findReviewOrder(historyOrders);
    final hasExistingReview =
        reviewOrder?.review != null ||
        (currentUser != null &&
            (reviewsAsync.value?.reviews.any(
                  (review) => review.userId == currentUser.id,
                ) ??
                false));

    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: vendorAsync.when(
        data: (vendor) {
          final reviewSummary = reviewsAsync.value;
          final displayedRating = reviewSummary?.average ?? vendor.rating;
          final displayedReviewCount =
              reviewSummary?.count ?? vendor.reviewsCount;
          return RefreshIndicator(
            color: AppTheme.primaryColor,
            onRefresh: () => _refresh(ref),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              slivers: [
                // 1. App Bar Header
                SliverAppBar(
                  expandedHeight: 220,
                  pinned: true,
                  backgroundColor: AppTheme.primaryColor,
                  leading: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: CircleAvatar(
                      backgroundColor: Colors.black38,
                      child: IconButton(
                        icon: const Icon(
                          Icons.arrow_back_ios_new,
                          color: Colors.white,
                          size: 16,
                        ),
                        onPressed: () => context.pop(),
                      ),
                    ),
                  ),
                  actions: [
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: CircleAvatar(
                        backgroundColor: Colors.black38,
                        child: IconButton(
                          tooltip: 'ถูกใจร้าน',
                          icon: Icon(
                            ref
                                    .watch(favoriteVendorsProvider)
                                    .contains(vendor.id.toString())
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color:
                                ref
                                        .watch(favoriteVendorsProvider)
                                        .contains(vendor.id.toString())
                                    ? Colors.redAccent
                                    : Colors.white,
                            size: 20,
                          ),
                          onPressed: () => _toggleFavorite(
                            context,
                            ref,
                            vendor.id.toString(),
                            currentUser != null,
                          ),
                        ),
                      ),
                    ),
                  ],
                  flexibleSpace: FlexibleSpaceBar(
                    background: Stack(
                      fit: StackFit.expand,
                      children: [
                        _buildLogoImage(vendor.logo, vendor.name),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black38,
                                Colors.transparent,
                                Colors.black54,
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // 2. Vendor Header Details
                SliverList(
                  delegate: SliverChildListDelegate([
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Text(
                                  vendor.name,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.textDarkGray,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              _buildFavoriteButton(
                                context,
                                ref,
                                vendor.id.toString(),
                                currentUser != null,
                              ),
                              const SizedBox(width: 8),
                              _buildStatusChip(vendor.isOpen),
                            ],
                          ),
                          const SizedBox(height: 8),

                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _buildRatingStars(displayedRating, 18),
                              Text(
                                displayedRating > 0
                                    ? displayedRating.toStringAsFixed(1)
                                    : 'ยังไม่มีคะแนน',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textDarkGray,
                                ),
                              ),
                              if (displayedReviewCount > 0) ...[
                                Text(
                                  '($displayedReviewCount รีวิว)',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textMediumGray,
                                  ),
                                ),
                              ],
                              const Icon(
                                Icons.location_on_outlined,
                                color: AppTheme.textMediumGray,
                                size: 18,
                              ),
                              Text(
                                vendor.location ?? 'โซนอาหารฟู้ดคอร์ต',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.textMediumGray,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          Row(
                            children: [
                              const Icon(
                                Icons.access_time,
                                color: AppTheme.textMediumGray,
                                size: 18,
                              ),
                              const SizedBox(width: 6),
                              const Text(
                                'ทุกวัน 08:00 - 20:00 น.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.textMediumGray,
                                ),
                              ),
                              if (vendor.phone != null &&
                                  vendor.phone!.isNotEmpty) ...[
                                const SizedBox(width: 20),
                                const Icon(
                                  Icons.phone_outlined,
                                  color: AppTheme.textMediumGray,
                                  size: 18,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  vendor.phone!,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppTheme.textMediumGray,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 16),

                          if (vendor.description != null &&
                              vendor.description!.isNotEmpty) ...[
                            const Text(
                              'เกี่ยวกับร้านค้า',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textDarkGray,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              vendor.description!,
                              style: const TextStyle(
                                color: AppTheme.textDarkGray,
                                fontSize: 13,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],

                          const Divider(),
                          const SizedBox(height: 10),

                          const Text(
                            'รายการเมนูอาหาร',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textDarkGray,
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                  ]),
                ),

                // 3. Menu List Grid/List
                menusAsync.when(
                  loading: () => const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ),
                  ),
                  error: (error, stackTrace) => SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 32,
                      ),
                      child: Center(
                        child: Column(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              color: Colors.redAccent,
                              size: 42,
                            ),
                            const SizedBox(height: 12),
                            const Text('โหลดรายการเมนูไม่สำเร็จ'),
                            TextButton(
                              onPressed: () =>
                                  ref.invalidate(vendorMenuItemsProvider(id)),
                              child: const Text('ลองใหม่'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  data: (vendorMenus) => vendorMenus.isEmpty
                      ? SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 40.0),
                            child: Center(
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.restaurant_menu_rounded,
                                    size: 48,
                                    color: Colors.grey[300],
                                  ),
                                  const SizedBox(height: 12),
                                  const Text(
                                    'ไม่พบรายการเมนูของร้านค้านี้',
                                    style: TextStyle(
                                      color: Colors.grey,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate((
                              context,
                              index,
                            ) {
                              final item = vendorMenus[index];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12.0),
                                child: MenuCard(
                                  key: ValueKey(
                                    'vendor_detail_menu_${item.id}',
                                  ),
                                  item: item,
                                  layout: MenuCardLayout.vertical,
                                  onTap: () => context.push('/menu/${item.id}'),
                                ),
                              );
                            }, childCount: vendorMenus.length),
                          ),
                        ),
                ),
                SliverToBoxAdapter(
                  child: _buildReviewsSection(
                    context,
                    ref,
                    reviewsAsync,
                    reviewOrder: reviewOrder,
                    historyOrders: historyOrders,
                    currentUserId: currentUser?.id,
                    hasExistingReview: hasExistingReview,
                    isOrderHistoryLoading: ordersState.historyOrders.isLoading,
                    isSignedIn: currentUser != null,
                    showReviewAction: showCustomerReviewAction,
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 32)),
              ],
            ),
          );
        },
        loading: () => const Scaffold(
          body: Center(
            child: CircularProgressIndicator(color: AppTheme.primaryColor),
          ),
        ),
        error: (err, stack) => Scaffold(
          appBar: AppBar(
            elevation: 0,
            backgroundColor: Colors.transparent,
            leading: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new,
                color: AppTheme.textDarkGray,
              ),
              onPressed: () => context.pop(),
            ),
          ),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 64,
                    color: Colors.redAccent,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'โหลดข้อมูลร้านค้าล้มเหลว: ${err.toString().replaceAll("Exception: ", "")}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppTheme.textDarkGray,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () {
                      ref.invalidate(vendorDetailProvider(id));
                      ref.invalidate(vendorMenuItemsProvider(id));
                      ref.invalidate(vendorReviewsProvider(id));
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'ลองใหม่',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogoImage(String? logo, String name) {
    if (logo != null && logo.isNotEmpty) {
      if (logo.startsWith('http://') || logo.startsWith('https://')) {
        return Semantics(
          label: 'โลโก้ร้านค้า $name',
          image: true,
          child: CachedNetworkImage(
            imageUrl: logo,
            fit: BoxFit.cover,
            memCacheHeight: 400,
            placeholder: (context, url) => Container(
              color: Colors.grey[100],
              child: const Center(
                child: CircularProgressIndicator(color: AppTheme.primaryColor),
              ),
            ),
            errorWidget: (context, url, error) => _buildFallback(name),
          ),
        );
      }
      return Semantics(
        label: 'โลโก้ร้านค้า $name',
        image: true,
        child: Image.asset(
          logo,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _buildFallback(name),
        ),
      );
    }
    return _buildFallback(name);
  }

  Widget _buildFallback(String name) {
    final String fallbackAsset = name.contains('ก๋วยเตี๋ยว')
        ? 'assets/images/iced_tea.jpg'
        : 'assets/images/fried_chicken.jpg';
    return Semantics(
      label: 'โลโก้ร้านค้า $name',
      image: true,
      child: Image.asset(fallbackAsset, fit: BoxFit.cover),
    );
  }

  Widget _buildStatusChip(bool isOpen) {
    return Semantics(
      label: isOpen ? 'ร้านค้าเปิดทำการ' : 'ร้านค้าปิดทำการ',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isOpen
              ? Colors.green.withValues(alpha: 0.1)
              : Colors.red.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isOpen
                ? Colors.green.withValues(alpha: 0.3)
                : Colors.red.withValues(alpha: 0.3),
          ),
        ),
        child: Text(
          isOpen ? 'เปิดทำการ' : 'ปิดทำการ',
          style: TextStyle(
            color: isOpen ? Colors.green : Colors.red,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildReviewsSection(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<VendorReviews> reviewsAsync, {
    required OrderModel? reviewOrder,
    required List<OrderModel> historyOrders,
    required int? currentUserId,
    required bool hasExistingReview,
    required bool isOrderHistoryLoading,
    required bool isSignedIn,
    required bool showReviewAction,
  }) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'คะแนนและรีวิว',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDarkGray,
                  ),
                ),
              ),
              if (showReviewAction && !hasExistingReview)
                OutlinedButton.icon(
                  onPressed: isOrderHistoryLoading
                      ? null
                      : () => _openReview(
                          context,
                          reviewOrder: reviewOrder,
                          isSignedIn: isSignedIn,
                        ),
                  icon: isOrderHistoryLoading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.rate_review_outlined, size: 18),
                  label: const Text('รีวิวร้านค้า'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.primaryColor,
                    side: const BorderSide(color: AppTheme.primaryColor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          reviewsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: CircularProgressIndicator(color: AppTheme.primaryColor),
              ),
            ),
            error: (error, stackTrace) => Center(
              child: Column(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: Colors.redAccent,
                  ),
                  const SizedBox(height: 6),
                  const Text('โหลดรีวิวไม่สำเร็จ'),
                  TextButton(
                    onPressed: () => ref.invalidate(vendorReviewsProvider(id)),
                    child: const Text('ลองใหม่'),
                  ),
                ],
              ),
            ),
            data: (reviews) {
              if (reviews.count == 0) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.rate_review_outlined,
                          color: Colors.grey.shade400,
                          size: 36,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'ยังไม่มีรีวิวสำหรับร้านนี้',
                          style: TextStyle(color: AppTheme.textMediumGray),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 92,
                        child: Column(
                          children: [
                            Text(
                              reviews.average.toStringAsFixed(1),
                              style: const TextStyle(
                                fontSize: 34,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textDarkGray,
                              ),
                            ),
                            _buildRatingStars(reviews.average, 17),
                            const SizedBox(height: 4),
                            Text(
                              '${reviews.count} รีวิว',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textMediumGray,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          children: [
                            for (var rating = 5; rating >= 1; rating--)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 2,
                                ),
                                child: Row(
                                  children: [
                                    Text(
                                      '$rating',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppTheme.textMediumGray,
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Expanded(
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: LinearProgressIndicator(
                                          minHeight: 7,
                                          value: reviews.count == 0
                                              ? 0
                                              : (reviews.breakdown[rating] ??
                                                        0) /
                                                    reviews.count,
                                          backgroundColor: Colors.grey.shade200,
                                          color: Colors.amber,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    SizedBox(
                                      width: 22,
                                      child: Text(
                                        '${reviews.breakdown[rating] ?? 0}',
                                        textAlign: TextAlign.right,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppTheme.textMediumGray,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (reviews.reviews.isNotEmpty) ...[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Divider(height: 1),
                    ),
                    for (var index = 0; index < reviews.reviews.length; index++)
                      _buildReviewItem(
                        context,
                        ref,
                        reviews.reviews[index],
                        historyOrders: historyOrders,
                        fallbackReviewOrder: reviewOrder,
                        isOwner:
                            currentUserId != null &&
                            reviews.reviews[index].userId == currentUserId,
                        showDivider: index < reviews.reviews.length - 1,
                      ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildReviewItem(
    BuildContext context,
    WidgetRef ref,
    VendorReview review, {
    required List<OrderModel> historyOrders,
    required OrderModel? fallbackReviewOrder,
    required bool isOwner,
    required bool showDivider,
  }) {
    final comment = review.comment?.trim() ?? '';
    final vendorReply = review.vendorReply?.trim() ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.12),
              child: Text(
                review.userName.isEmpty
                    ? 'ล'
                    : review.userName.characters.first,
                style: const TextStyle(
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    review.userName,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textDarkGray,
                    ),
                  ),
                  const SizedBox(height: 2),
                  _buildRatingStars(review.rating, 15),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _formatReviewDate(review.createdAt),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textMediumGray,
                      ),
                    ),
                    if (review.isEdited)
                      const Text(
                        'แก้ไขแล้ว',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppTheme.textMediumGray,
                        ),
                      ),
                  ],
                ),
                if (isOwner) ...[
                  const SizedBox(width: 4),
                  PopupMenuButton<String>(
                    tooltip: 'จัดการรีวิว',
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.more_vert_rounded, size: 22),
                    onSelected: (action) async {
                      if (action == 'edit') {
                        await _editOwnReview(
                          context,
                          review,
                          historyOrders,
                          fallbackReviewOrder,
                        );
                      } else if (action == 'delete') {
                        await _deleteOwnReview(
                          context,
                          ref,
                          review,
                          historyOrders,
                          fallbackReviewOrder,
                        );
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit_outlined, size: 20),
                            SizedBox(width: 10),
                            Text('แก้ไข'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              size: 20,
                              color: Colors.redAccent,
                            ),
                            SizedBox(width: 10),
                            Text(
                              'ลบ',
                              style: TextStyle(color: Colors.redAccent),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ],
        ),
        if (comment.isNotEmpty) ...[
          const SizedBox(height: 9),
          Text(
            comment,
            style: const TextStyle(
              fontSize: 13,
              height: 1.45,
              color: AppTheme.textDarkGray,
            ),
          ),
        ],
        if (vendorReply.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppTheme.primaryColor.withValues(alpha: 0.16),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.storefront_rounded,
                      size: 16,
                      color: AppTheme.primaryColor,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'คำตอบจากร้านค้า',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  vendorReply,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: AppTheme.textDarkGray,
                  ),
                ),
              ],
            ),
          ),
        ],
        if (showDivider)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1),
          ),
      ],
    );
  }

  Widget _buildRatingStars(num rating, double size) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final position = index + 1;
        final icon = rating >= position
            ? Icons.star_rounded
            : rating >= position - 0.5
            ? Icons.star_half_rounded
            : Icons.star_border_rounded;
        return Icon(icon, size: size, color: Colors.amber);
      }),
    );
  }

  OrderModel? _findReviewOrder(List<OrderModel> orders) {
    final eligible =
        orders
            .where(
              (order) =>
                  order.status.toLowerCase() == 'completed' &&
                  order.vendor?.id == id,
            )
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (eligible.isEmpty) return null;

    for (final order in eligible) {
      if (order.review != null) return order;
    }

    if (reviewOrderId != null) {
      for (final order in eligible) {
        if (order.id == reviewOrderId) return order;
      }
    }
    return eligible.first;
  }

  OrderModel? _findOrderForReview(
    VendorReview review,
    List<OrderModel> orders,
    OrderModel? fallback,
  ) {
    for (final order in orders) {
      if (order.id == review.orderId || order.review?.id == review.id) {
        return order;
      }
    }
    if (fallback?.review?.id == review.id) return fallback;
    return null;
  }

  Future<void> _editOwnReview(
    BuildContext context,
    VendorReview review,
    List<OrderModel> orders,
    OrderModel? fallback,
  ) async {
    final order = _findOrderForReview(review, orders, fallback);
    if (order == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ไม่พบออเดอร์ที่ใช้แก้ไขรีวิวนี้')),
      );
      return;
    }
    await showOrderReviewSheet(context, order);
  }

  Future<void> _deleteOwnReview(
    BuildContext context,
    WidgetRef ref,
    VendorReview review,
    List<OrderModel> orders,
    OrderModel? fallback,
  ) async {
    final order = _findOrderForReview(review, orders, fallback);
    final orderId = order?.id ?? review.orderId;
    if (orderId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('ไม่พบออเดอร์ของรีวิวนี้')));
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('ลบรีวิวร้านค้า'),
        content: const Text('ต้องการลบคะแนนและความคิดเห็นนี้ใช่หรือไม่?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('ยกเลิก'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'ลบรีวิว',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final success = await ref
        .read(ordersProvider.notifier)
        .deleteReview(orderId: orderId, reviewId: review.id);
    if (!context.mounted) return;
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ref.read(ordersProvider).errorMessage ?? 'ไม่สามารถลบรีวิวได้',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    ref.invalidate(vendorDetailProvider(id));
    ref.invalidate(vendorReviewsProvider(id));
    ref.invalidate(popularVendorsProvider);
    ref.invalidate(allVendorsProvider);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('ลบรีวิวร้านค้าแล้ว')));
  }

  Future<void> _openReview(
    BuildContext context, {
    required OrderModel? reviewOrder,
    required bool isSignedIn,
  }) async {
    if (!isSignedIn) {
      context.push('/login');
      return;
    }
    if (reviewOrder == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('สามารถรีวิวได้หลังจากรับอาหารจากร้านนี้สำเร็จแล้ว'),
        ),
      );
      return;
    }
    await showOrderReviewSheet(context, reviewOrder);
  }

  Future<void> _toggleFavorite(
    BuildContext context,
    WidgetRef ref,
    String vendorId,
    bool isLoggedIn,
  ) async {
    if (!isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('กรุณาเข้าสู่ระบบเพื่อบันทึกร้านโปรด'),
          action: SnackBarAction(
            label: 'เข้าสู่ระบบ',
            textColor: Colors.white,
            onPressed: () => context.push('/login'),
          ),
          backgroundColor: AppTheme.primaryColor,
        ),
      );
      return;
    }

    try {
      await ref
          .read(favoriteVendorsProvider.notifier)
          .toggleFavoriteVendor(vendorId);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('เกิดข้อผิดพลาดในการบันทึกร้านโปรด'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Widget _buildFavoriteButton(
    BuildContext context,
    WidgetRef ref,
    String vendorId,
    bool isLoggedIn,
  ) {
    final isFav = ref.watch(favoriteVendorsProvider).contains(vendorId);

    return Tooltip(
      message: isFav ? 'ยกเลิกถูกใจร้าน' : 'ถูกใจร้านนี้',
      child: InkWell(
        onTap: () => _toggleFavorite(context, ref, vendorId, isLoggedIn),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: isFav ? const Color(0xFFFEE2E2) : const Color(0xFFF3F4F6),
            shape: BoxShape.circle,
          ),
          child: Icon(
            isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            color: isFav ? Colors.redAccent : AppTheme.textMediumGray,
            size: 20,
          ),
        ),
      ),
    );
  }

  String _formatReviewDate(String value) {
    final date = DateTime.tryParse(value)?.toLocal();
    if (date == null) return '';
    return '${date.day}/${date.month}/${date.year + 543}';
  }
}
