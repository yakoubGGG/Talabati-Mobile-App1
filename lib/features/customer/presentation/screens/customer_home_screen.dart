import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../auth/data/auth_repository.dart';
import '../../../order/data/order_repository.dart';
import '../../../order/domain/order_model.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/glass_effect.dart';
import '../../../../core/providers/language_provider.dart';
import '../../../../core/providers/theme_provider.dart';
import '../../../restaurant/data/restaurant_repository.dart';
import '../../../restaurant/domain/restaurant_model.dart';
import '../widgets/restaurant_card.dart';
import '../widgets/offer_post_widget.dart';
import '../widgets/order_bottom_sheet.dart';
import 'customer_profile_screen.dart';
import 'restaurant_details_screen.dart';
import '../../../map/presentation/nearby_restaurants_screen.dart';
import 'order_history_screen.dart';
import 'notifications_screen.dart';
import '../../../../core/services/notification_service.dart';
import '../../../order/presentation/widgets/order_tracking_stepper.dart';
import '../../../map/presentation/order_tracking_screen.dart';

class CustomerHomeScreen extends ConsumerStatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  ConsumerState<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends ConsumerState<CustomerHomeScreen> {
  String _searchQuery = '';
  String _selectedCategory = '';
  Position? _currentPosition;
  bool _showOffers = true;

  @override
  void initState() {
    super.initState();
    _requestLocationPermission();
  }

  Future<void> _requestLocationPermission() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    
    if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
      final pos = await Geolocator.getCurrentPosition();
      setState(() {
        _currentPosition = pos;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).value;
    
    // Listen to order updates and trigger local notification!
    if (user != null) {
      ref.listen<AsyncValue<List<OrderModel>>>(
        customerOrdersProvider,
        (previous, next) {
          if (previous?.value != null && next.value != null) {
            final prevValue = previous!.value!;
            for (var nextOrder in next.value!) {
              final prevOrder = prevValue.cast<OrderModel?>().firstWhere(
                (o) => o?.id == nextOrder.id,
                orElse: () => null,
              );
              // If status changed
              if (prevOrder != null && prevOrder.status != nextOrder.status) {
                String title = 'تحديث في الطلب 🔔';
                String body = 'تغيرت حالة طلبك.';
                if (nextOrder.status == OrderStatus.preparing) body = 'المطعم يقوم بتحضير طلبك الآن! 👨‍🍳';
                if (nextOrder.status == OrderStatus.ready) body = 'طلبك جاهز وفي انتظار التوصيل! ✅';
                if (nextOrder.status == OrderStatus.on_the_way) body = 'طلبك في الطريق إليك! 🛵';
                if (nextOrder.status == OrderStatus.delivered) body = 'تم توصيل طلبك بنجاح. صحتين! 🍔';
                if (nextOrder.status == OrderStatus.cancelled) {
                  title = 'تم رفض الطلب ❌';
                  body = 'عذراً، لم يتمكن المطعم من قبول طلبك. حاول مرة أخرى.';
                }
                
                NotificationService().showOrderUpdateNotification(title, body);
              }
            }
          }
        },
      );
    }

    final restaurantsAsync = ref.watch(restaurantsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lang = ref.watch(languageProvider);
    final isAr = lang == 'ar';

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        drawer: _buildDrawer(context, ref, isDark, lang),
        body: Stack(
          children: [
            // Background Glows
            Positioned(
              top: 100,
              left: -100,
              child: Container(
                width: 300,
                height: 300,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [AppColors.greenGlow, Colors.transparent],
                    stops: [0.1, 1.0],
                  ),
                ),
              ),
            ),
            
            SafeArea(
              child: Builder(
                builder: (innerContext) {
                  return CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      // Custom Top Bar 
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              // Menu Button
                              GestureDetector(
                                onTap: () => Scaffold.of(innerContext).openDrawer(),
                                child: Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(Icons.sort, color: isDark ? Colors.white : Colors.black),
                                ),
                              ),
                              // Logo Title
                              Row(
                                children: [
                                  Text(
                                    'طلباتي',
                                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(Icons.delivery_dining, color: AppColors.primary, size: 28),
                                ],
                              ),
                              // Notification Button
                              GestureDetector(
                                onTap: () {
                                  Navigator.push(context, MaterialPageRoute(builder: (context) => const NotificationsScreen()));
                                },
                                child: Stack(
                                  children: [
                                    Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(Icons.notifications_none, color: isDark ? Colors.white : Colors.black),
                                    ),
                                    Positioned(
                                      top: 12,
                                      right: 12,
                                      child: Container(
                                        width: 8,
                                        height: 8,
                                        decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                                      ),
                                    )
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      
                      // Search Bar
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 10.0),
                          child: Container(
                            height: 56,
                            decoration: BoxDecoration(
                              color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05)),
                            ),
                            child: Row(
                              children: [
                                const SizedBox(width: 16),
                                Icon(Icons.search, color: isDark ? Colors.white54 : Colors.black54),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: TextField(
                                    onChanged: (val) => setState(() => _searchQuery = val),
                                    style: TextStyle(color: isDark ? Colors.white : Colors.black),
                                    decoration: InputDecoration(
                                      hintText: tr('search_hint', lang),
                                      hintStyle: TextStyle(color: isDark ? Colors.white54 : Colors.black54),
                                      border: InputBorder.none,
                                    ),
                                  ),
                                ),
                                Container(width: 1, height: 24, color: isDark ? Colors.white24 : Colors.black26),
                                IconButton(
                                  icon: Icon(Icons.map, color: AppColors.primary),
                                  tooltip: 'عرض خريطة المطاعم',
                                  onPressed: () {
                                    Navigator.push(context, MaterialPageRoute(builder: (context) => const NearbyRestaurantsScreen()));
                                  },
                                ),
                              ],
                            ),
                          ).animate().fade().slideY(),
                        ),
                      ),

                      // Categories
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: 125,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            physics: const BouncingScrollPhysics(),
                            children: [
                              _buildCategoryCard(context, '🍔', tr('burger', lang), 'برجر', lang),
                              _buildCategoryCard(context, '🍕', tr('pizza', lang), 'بيتزا', lang),
                              _buildCategoryCard(context, '🍪', tr('sweets', lang), 'حلا', lang),
                              _buildCategoryCard(context, '🍰', tr('cake', lang), 'كيك', lang),
                              _buildCategoryCard(context, '🥗', tr('healthy', lang), 'صحي', lang),
                            ],
                          ).animate().fade().slideX(),
                        ),
                      ),

                      // Feed Toggle (Offers vs Restaurants)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                          child: Container(
                            decoration: BoxDecoration(
                              color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () => setState(() => _showOffers = true),
                                    child: AnimatedContainer(
                                      duration: 300.ms,
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                      decoration: BoxDecoration(
                                        color: _showOffers ? AppColors.primary : Colors.transparent,
                                        borderRadius: BorderRadius.circular(20),
                                        boxShadow: _showOffers ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 10)] : [],
                                      ),
                                      child: Center(
                                        child: Text(
                                          'أحدث العروض',
                                          style: TextStyle(
                                            color: _showOffers ? Colors.white : (isDark ? Colors.white54 : Colors.black54),
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () => setState(() => _showOffers = false),
                                    child: AnimatedContainer(
                                      duration: 300.ms,
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                      decoration: BoxDecoration(
                                        color: !_showOffers ? AppColors.primary : Colors.transparent,
                                        borderRadius: BorderRadius.circular(20),
                                        boxShadow: !_showOffers ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 10)] : [],
                                      ),
                                      child: Center(
                                        child: Text(
                                          'المطاعم القريبة',
                                          style: TextStyle(
                                            color: !_showOffers ? Colors.white : (isDark ? Colors.white54 : Colors.black54),
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ).animate().fade(),
                        ),
                      ),

                      // Data Display Block
                      if (_showOffers)
                        _buildOffersList(context, ref)
                      else
                        _buildRestaurantsGrid(context, ref, restaurantsAsync, isDark, lang),

                    ],
                  );
                }
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOffersList(BuildContext context, WidgetRef ref) {
    final offersAsync = ref.watch(allOffersProvider);
    final restaurantsAsync = ref.watch(restaurantsProvider);
    
    return offersAsync.when(
      data: (offers) {
        var filtered = offers.where((o) => 
          o.name.toLowerCase().contains(_searchQuery.toLowerCase()) &&
          (_selectedCategory.isEmpty || o.category == _selectedCategory)
        ).toList();

        if (filtered.isEmpty) {
          return SliverFillRemaining(
            child: Center(child: Text('لا توجد عروض حالياً', style: Theme.of(context).textTheme.titleMedium)),
          );
        }

        return SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final offer = filtered[index];
                
                // Find matching restaurant
                RestaurantModel? restaurant;
                if (restaurantsAsync.value != null) {
                  try {
                    restaurant = restaurantsAsync.value!.firstWhere((r) => r.id == offer.restaurantId);
                  } catch (e) {
                    // Not found
                  }
                }

                return OfferPostWidget(
                  offer: offer,
                  restaurant: restaurant,
                  onOrderTap: () {
                    if (restaurant != null) {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (ctx) => OrderBottomSheet(
                          restaurantId: restaurant!.ownerId,
                          itemName: offer.name,
                          itemPrice: offer.price,
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('المطعم غير متاح')));
                    }
                  },
                );
              },
              childCount: filtered.length,
            ),
          ),
        );
      },
      loading: () => const SliverFillRemaining(child: Center(child: CircularProgressIndicator())),
      error: (err, stack) => SliverFillRemaining(child: Center(child: Text('Error: $err'))),
    );
  }

  Widget _buildRestaurantsGrid(BuildContext context, WidgetRef ref, AsyncValue<List<RestaurantModel>> restaurantsAsync, bool isDark, String lang) {
    return restaurantsAsync.when(
      data: (restaurants) {
        var filtered = restaurants.where((r) {
          return r.name.toLowerCase().contains(_searchQuery.toLowerCase());
        }).toList();
        
        if (_currentPosition != null) {
          filtered.sort((a, b) {
            double distA = Geolocator.distanceBetween(_currentPosition!.latitude, _currentPosition!.longitude, a.latitude, a.longitude);
            double distB = Geolocator.distanceBetween(_currentPosition!.latitude, _currentPosition!.longitude, b.latitude, b.longitude);
            return distA.compareTo(distB);
          });
        }

        if (filtered.isEmpty) {
          return SliverFillRemaining(
            child: Center(
              child: Text(tr('no_products', lang), style: Theme.of(context).textTheme.titleMedium),
            ),
          );
        }
        
        return SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.65,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final rest = filtered[index];
                double? distKm;
                if (_currentPosition != null) {
                  final distMeters = Geolocator.distanceBetween(_currentPosition!.latitude, _currentPosition!.longitude, rest.latitude, rest.longitude);
                  distKm = distMeters / 1000.0;
                }
                
                return RestaurantCard(
                  restaurant: rest,
                  distanceKm: distKm,
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(builder: (context) => RestaurantDetailsScreen(restaurant: rest)));
                  },
                ).animate().fade(delay: (100 * index).ms).slideY();
              },
              childCount: filtered.length,
            ),
          ),
        );
      },
      loading: () => const SliverFillRemaining(child: Center(child: CircularProgressIndicator())),
      error: (err, stack) => SliverFillRemaining(child: Center(child: Text('Error: $err'))),
    );
  }

  Widget _buildDrawer(BuildContext context, WidgetRef ref, bool isDark, String lang) {
    return Drawer(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CircleAvatar(radius: 30, backgroundColor: AppColors.primary, child: Icon(Icons.person, size: 30, color: Colors.white)),
                const SizedBox(height: 10),
                Text(
                  tr('welcome', lang),
                  style: TextStyle(color: isDark ? Colors.white : Colors.black, fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.person_outline, color: AppColors.primary),
            title: Text(lang == 'ar' ? 'الملف الشخصي' : 'Profile'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (context) => const CustomerProfileScreen()));
            },
          ),
          const _DrawerOrderTracker(),
          ListTile(
            leading: const Icon(Icons.receipt_long, color: AppColors.primary),
            title: Text(tr('previous_orders', lang)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (context) => const OrderHistoryScreen()));
            },
          ),
          ListTile(
            leading: const Icon(Icons.language, color: AppColors.accentRating),
            title: Text(tr('change_language', lang)),
            onTap: () {
              ref.read(languageProvider.notifier).state = lang == 'ar' ? 'en' : 'ar';
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: Icon(isDark ? Icons.light_mode : Icons.dark_mode, color: AppColors.primary),
            title: Text(isDark ? 'الوضع النهاري' : 'الوضع الليلي'),
            onTap: () {
              ref.read(themeProvider.notifier).state = isDark ? ThemeMode.light : ThemeMode.dark;
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.logout, color: AppColors.accentPrice),
            title: Text(tr('logout', lang), style: const TextStyle(color: AppColors.accentPrice)),
            onTap: () async {
              Navigator.pop(context);
              await FirebaseAuth.instance.signOut();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryCard(BuildContext context, String emoji, String displayTitle, String categoryValue, String lang) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSelected = _selectedCategory == categoryValue;
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 16.0),
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedCategory = isSelected ? '' : categoryValue; // toggle category
          });
        },
        child: GlassEffect(
          borderRadius: BorderRadius.circular(20),
          opacity: isSelected ? 0.2 : (isDark ? 0.05 : 0.3),
          blur: 15,
          child: Container(
            width: 80,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: isSelected && isDark ? AppColors.primary.withValues(alpha: 0.1) : (isSelected && !isDark ? AppColors.primary.withValues(alpha: 0.2) : null),
              border: isSelected ? Border.all(color: AppColors.primary, width: 1.5) : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(emoji, style: const TextStyle(fontSize: 24)),
                const SizedBox(height: 6),
                Flexible(
                  child: Text(
                    displayTitle,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: isSelected ? AppColors.primary : (isDark ? Colors.white70 : Colors.black87),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DrawerOrderTracker extends ConsumerWidget {
  const _DrawerOrderTracker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(customerOrdersProvider);
    
    return ordersAsync.when(
      data: (orders) {
        final activeOrders = orders.where((o) => o.status != OrderStatus.delivered).toList();
        if (activeOrders.isEmpty) return const SizedBox.shrink();
        
        activeOrders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        final latestActive = activeOrders.first;

        return ListTile(
          leading: const Icon(Icons.location_on_outlined, color: AppColors.primary),
          title: const Text('تتبع الطلب الحالي'),
          onTap: () {
            Navigator.pop(context); // Close drawer
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => OrderTrackingScreen(orderId: latestActive.id),
              ),
            );
          },
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}
