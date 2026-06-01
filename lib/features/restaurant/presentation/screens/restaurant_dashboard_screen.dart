import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/glass_effect.dart';
import '../../../../core/providers/theme_provider.dart';
import '../../../../core/providers/language_provider.dart';
import '../../../order/data/order_repository.dart';
import 'manage_menu_screen.dart';
import 'manage_profile_screen.dart';
import '../widgets/order_management_card.dart';

class RestaurantDashboardScreen extends ConsumerStatefulWidget {
  const RestaurantDashboardScreen({super.key});

  @override
  ConsumerState<RestaurantDashboardScreen> createState() => _RestaurantDashboardScreenState();
}

class _RestaurantDashboardScreenState extends ConsumerState<RestaurantDashboardScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lang = ref.watch(languageProvider);
    final isAr = lang == 'ar';

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _currentIndex == 0
                ? (isAr ? 'إدارة الطلبات' : 'Orders Management')
                : (isAr ? 'المنيو والعروض' : 'Menu & Offers'),
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        drawer: _buildDrawer(context, ref, isDark, lang),
        body: Stack(
          children: [
            // Background Glow
            Positioned(
              top: 50,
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
              child: _currentIndex == 0 ? const _OrdersTab() : const ManageMenuScreen(),
            ),
          ],
        ),
        extendBody: true,
        bottomNavigationBar: GlassEffect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          opacity: isDark ? 0.05 : 0.8,
          blur: 20,
          child: BottomNavigationBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            currentIndex: _currentIndex,
            onTap: (index) => setState(() => _currentIndex = index),
            selectedItemColor: AppColors.primary,
            unselectedItemColor: isDark ? Colors.white54 : Colors.black54,
            items: [
              BottomNavigationBarItem(
                icon: const Icon(Icons.receipt_long),
                label: isAr ? 'الطلبات' : 'Orders',
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.restaurant_menu),
                label: isAr ? 'المنيو' : 'Menu',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrawer(BuildContext context, WidgetRef ref, bool isDark, String lang) {
    final isAr = lang == 'ar';
    return Drawer(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      child: Column(
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primary, AppColors.orangeGlow],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: SizedBox(
              width: double.infinity,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.restaurant, color: Colors.white, size: 48),
                  const SizedBox(height: 12),
                  Text(
                    isAr ? 'لوحة تحكم المطعم' : 'Restaurant Dashboard',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          ListTile(
            leading: Icon(Icons.person, color: isDark ? Colors.white70 : Colors.black87),
            title: Text(isAr ? 'الملف الشخصي' : 'Profile'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ManageProfileScreen()),
              );
            },
          ),
          ListTile(
            leading: Icon(
              isDark ? Icons.light_mode : Icons.dark_mode,
              color: isDark ? Colors.white70 : Colors.black87,
            ),
            title: Text(isAr ? 'تغيير المظهر' : 'Toggle Theme'),
            onTap: () {
              ref.read(themeProvider.notifier).state =
                  isDark ? ThemeMode.light : ThemeMode.dark;
            },
          ),
          ListTile(
            leading: Icon(Icons.language, color: isDark ? Colors.white70 : Colors.black87),
            title: Text(isAr ? 'تغيير اللغة (English)' : 'Change Language (عربي)'),
            onTap: () {
              ref.read(languageProvider.notifier).state = isAr ? 'en' : 'ar';
            },
          ),
          const Spacer(),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: AppColors.primary),
            title: Text(
              isAr ? 'تسجيل الخروج' : 'Logout',
              style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
            ),
            onTap: () async {
              await FirebaseAuth.instance.signOut();
            },
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _OrdersTab extends ConsumerWidget {
  const _OrdersTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Center(child: Text('Not logged in'));
    }

    final ordersAsync = ref.watch(restaurantOrdersProvider(user.uid));

    return ordersAsync.when(
      data: (orders) {
        if (orders.isEmpty) {
          return const Center(child: Text('لا توجد طلبات حالياً'));
        }
        return ListView.builder(
          padding: const EdgeInsets.only(left: 24, right: 24, top: 16, bottom: 100),
          itemCount: orders.length,
          itemBuilder: (context, index) {
            final order = orders[index];
            return OrderManagementCard(
              orderId: order.id,
              customerName: order.customerId,
              items: order.items.map((i) => i.toString()).toList(),
              total: order.totalPrice,
              status: order.status.name,
              notes: order.notes,
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
      error: (err, stack) => Center(child: Text('Error: $err')),
    );
  }
}
