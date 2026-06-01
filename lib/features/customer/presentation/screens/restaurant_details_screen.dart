import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../restaurant/domain/restaurant_model.dart';
import '../../../../core/utils/glass_effect.dart';
import '../../../order/data/order_repository.dart';
import '../../../order/domain/order_model.dart';
import '../../../auth/data/auth_repository.dart';
import '../../../map/presentation/order_tracking_screen.dart';
import '../../../map/presentation/pick_delivery_location_screen.dart';

class RestaurantDetailsScreen extends ConsumerStatefulWidget {
  final RestaurantModel restaurant;

  const RestaurantDetailsScreen({super.key, required this.restaurant});

  @override
  ConsumerState<RestaurantDetailsScreen> createState() => _RestaurantDetailsScreenState();
}

class _RestaurantDetailsScreenState extends ConsumerState<RestaurantDetailsScreen> {
  int _quantity = 1;
  bool _isOrdering = false;
  final _notesController = TextEditingController();

  LatLng? _customLocation;

  Future<LatLng?> _getCurrentLocation() async {
    try {
      // 1. Check if location service is enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('خدمة الموقع معطلة. يرجى تفعيلها من الإعدادات.'),
              action: SnackBarAction(
                label: 'فتح الإعدادات',
                onPressed: () => Geolocator.openLocationSettings(),
              ),
            ),
          );
        }
        return null;
      }

      // 2. Check & request permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('تم رفض إذن الموقع. يرجى السماح للتطبيق بالوصول للموقع.')),
            );
          }
          return null;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('إذن الموقع مرفوض نهائياً. يرجى تفعيله من إعدادات التطبيق.'),
              action: SnackBarAction(
                label: 'فتح الإعدادات',
                onPressed: () => Geolocator.openAppSettings(),
              ),
            ),
          );
        }
        return null;
      }

      // 3. Get position with timeout
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );
      return LatLng(position.latitude, position.longitude);
    } catch (e) {
      debugPrint('Location error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في الحصول على الموقع: ${e.toString().split(":").last.trim()}')),
        );
      }
      return null;
    }
  }

  void _placeOrder() async {
    // Must have a delivery location
    if (_customLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى تحديد موقع التوصيل أولاً من الخريطة.')),
      );
      return;
    }

    setState(() => _isOrdering = true);
    try {
      final user = ref.read(authStateProvider).value;
      if (user == null) throw Exception('User not logged in');
      
      final orderId = 'ORD-${DateTime.now().millisecondsSinceEpoch}';
      final order = OrderModel(
        id: orderId,
        customerId: user.uid,
        restaurantId: widget.restaurant.ownerId, 
        items: ['${widget.restaurant.name} x$_quantity'],
        totalPrice: widget.restaurant.rating * 5.0 * _quantity, // mock pricing
        status: OrderStatus.pending,
        createdAt: DateTime.now(),
        notes: _notesController.text.trim(),
        customerLatitude: _customLocation!.latitude,
        customerLongitude: _customLocation!.longitude,
      );

      await ref.read(orderRepositoryProvider).createOrder(order);

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => OrderTrackingScreen(orderId: orderId)),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e')));
    } finally {
      if (mounted) setState(() => _isOrdering = false);
    }
  }

  void _showOrderBottomSheet(BuildContext context, bool isDark) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return GlassEffect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
              opacity: isDark ? 0.05 : 0.8,
              blur: 20,
              child: Container(
                decoration: BoxDecoration(
                  color: isDark ? Colors.black.withValues(alpha: 0.6) : Colors.white.withValues(alpha: 0.9),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
                ),
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
                  top: 24,
                  left: 24,
                  right: 24,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 40,
                        height: 5,
                        decoration: BoxDecoration(color: Colors.grey.withValues(alpha: 0.3), borderRadius: BorderRadius.circular(10)),
                      ),
                      const SizedBox(height: 20),
                      Text('إتمام الطلب من ${widget.restaurant.name}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 20),
                      
                      // Quantity Control
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            onPressed: () {
                              if (_quantity > 1) setModalState(() => _quantity--);
                            },
                            icon: const Icon(Icons.remove_circle_outline, size: 30, color: AppColors.primary),
                          ),
                          const SizedBox(width: 20),
                          Text('$_quantity', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                          const SizedBox(width: 20),
                          IconButton(
                            onPressed: () => setModalState(() => _quantity++),
                            icon: const Icon(Icons.add_circle_outline, size: 30, color: AppColors.primary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Notes Field
                      Container(
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: TextField(
                          controller: _notesController,
                          maxLines: 2,
                          style: TextStyle(color: isDark ? Colors.white : Colors.black),
                          decoration: InputDecoration(
                            hintText: 'ملاحظات للطلب (مثال: بدون بصل، زيادة كاتشب...)',
                            hintStyle: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight, fontSize: 12),
                            border: InputBorder.none,
                            prefixIcon: const Icon(Icons.note_alt_outlined, color: AppColors.primary),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Location Picker
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final loc = await _getCurrentLocation();
                                if (loc != null) {
                                  setModalState(() => _customLocation = loc);
                                }
                              },
                              icon: Icon(_customLocation != null ? Icons.check_circle : Icons.my_location, size: 18),
                              label: Text(_customLocation != null ? 'تم التحديد' : 'موقعي الحالي', style: const TextStyle(fontSize: 12)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _customLocation != null ? Colors.green : AppColors.primary,
                                side: BorderSide(color: _customLocation != null ? Colors.green : AppColors.primary),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final result = await Navigator.push<LatLng>(
                                  context,
                                  MaterialPageRoute(builder: (_) => const PickDeliveryLocationScreen()),
                                );
                                if (result != null) {
                                  setModalState(() => _customLocation = result);
                                }
                              },
                              icon: const Icon(Icons.map_outlined, size: 18),
                              label: const Text('الخريطة', style: TextStyle(fontSize: 12)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                side: const BorderSide(color: AppColors.primary),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      
                      // Order Now Button
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _isOrdering ? null : () {
                            Navigator.pop(ctx);
                            _placeOrder();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          ),
                          child: _isOrdering 
                              ? const CircularProgressIndicator(color: Colors.white)
                              : const Text('تأكيد الطلب', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
        );
      }
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: DefaultTabController(
        length: 2,
        child: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) {
            return [
              SliverAppBar(
                expandedHeight: 220,
                pinned: true,
                backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        widget.restaurant.imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (ctx, err, trace) => Container(color: AppColors.primaryLight),
                      ),
                      Container(color: Colors.black.withValues(alpha: 0.3)), // Dark overlay
                    ],
                  ),
                ),
                leading: _buildCircularButton(Icons.arrow_back, isDark, () => Navigator.pop(context)),
                actions: [
                  _buildCircularButton(Icons.more_vert, isDark, () {}),
                  const SizedBox(width: 8),
                ],
              ),
              SliverToBoxAdapter(
                child: _buildProfileHeader(isDark),
              ),
              SliverPersistentHeader(
                pinned: true,
                delegate: _SliverAppBarDelegate(
                  TabBar(
                    indicatorColor: AppColors.primary,
                    labelColor: AppColors.primary,
                    unselectedLabelColor: isDark ? Colors.white54 : Colors.black54,
                    tabs: const [
                      Tab(text: 'العروض'),
                      Tab(text: 'التقييمات'),
                    ],
                  ),
                ),
              ),
            ];
          },
          body: TabBarView(
            children: [
              _buildOffersGrid(isDark),
              _buildReviewsList(isDark),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 10, offset: const Offset(0, -5))],
        ),
        child: SafeArea(
          child: ElevatedButton.icon(
            onPressed: () => _showOrderBottomSheet(context, isDark),
            icon: const Icon(Icons.shopping_bag, color: Colors.white),
            label: const Text('اطلب الآن', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfileHeader(bool isDark) {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Profile Avatar
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.primary, width: 3),
                  boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 10)],
                ),
                child: CircleAvatar(
                  radius: 40,
                  backgroundImage: NetworkImage(widget.restaurant.imageUrl),
                  onBackgroundImageError: (_, __) => const Icon(Icons.restaurant),
                ),
              ),
            ],
          ).animate().fade().slideY(begin: 0.2),
          
          const SizedBox(height: 16),
          
          // Name and Bio
          Text(
            widget.restaurant.name,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ).animate().fade(delay: 100.ms),
          const SizedBox(height: 8),
          Text(
            widget.restaurant.description,
            style: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
          ).animate().fade(delay: 200.ms),
          
          const SizedBox(height: 20),
          
          // Stats Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildStatCol('الطلبات', '1.2k', isDark),
              _buildStatCol('المتابعين', '8.5k', isDark),
              _buildStatCol('التقييم', '${widget.restaurant.rating} ⭐', isDark),
            ],
          ).animate().fade(delay: 300.ms),
        ],
      ),
    );
  }

  Widget _buildStatCol(String label, String value, bool isDark) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 12, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight)),
      ],
    );
  }

  Widget _buildOffersGrid(bool isDark) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 0.8,
      ),
      itemCount: 6, // Mock items
      itemBuilder: (context, index) {
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.05),
            image: DecorationImage(
              image: NetworkImage(widget.restaurant.imageUrl),
              fit: BoxFit.cover,
              colorFilter: ColorFilter.mode(Colors.black.withValues(alpha: 0.3), BlendMode.darken),
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(8)),
                  child: const Text('خصم 20%', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
              ),
              const Positioned(
                bottom: 8,
                left: 8,
                right: 8,
                child: Text(
                  'وجبة عائلية مميزة',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ).animate().fade(delay: Duration(milliseconds: 100 * index)).scale();
      },
    );
  }

  Widget _buildReviewsList(bool isDark) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: 5,
      separatorBuilder: (context, index) => Divider(color: isDark ? Colors.white10 : Colors.black12),
      itemBuilder: (context, index) {
        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const CircleAvatar(backgroundColor: AppColors.primaryLight, child: Icon(Icons.person, color: Colors.white)),
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('محمد أحمد', style: TextStyle(fontWeight: FontWeight.bold)),
              Row(
                children: List.generate(5, (i) => Icon(Icons.star, size: 14, color: i < 4 ? AppColors.accentRating : Colors.grey)),
              ),
            ],
          ),
          subtitle: const Padding(
            padding: EdgeInsets.only(top: 8.0),
            child: Text('خدمة ممتازة وسريعة جداً. الأكل كان ساخناً ولذيذاً، سأقوم بالطلب مجدداً بالتأكيد.'),
          ),
        ).animate().fade(delay: Duration(milliseconds: 100 * index)).slideX();
      },
    );
  }

  Widget _buildCircularButton(IconData icon, bool isDark, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.3),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverAppBarDelegate(this._tabBar);

  final TabBar _tabBar;

  @override
  double get minExtent => _tabBar.preferredSize.height;
  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      color: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      child: _tabBar,
    );
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return false;
  }
}
