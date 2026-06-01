import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/providers/language_provider.dart';
import '../../../../core/providers/theme_provider.dart';
import '../../../../core/services/notification_service.dart';
import '../../data/driver_repository.dart';
import '../../domain/driver_order_model.dart';
import '../widgets/driver_order_card.dart';

class DriverDashboardScreen extends ConsumerStatefulWidget {
  const DriverDashboardScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<DriverDashboardScreen> createState() => _DriverDashboardScreenState();
}

class _DriverDashboardScreenState extends ConsumerState<DriverDashboardScreen> {
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lang = ref.watch(languageProvider);
    final isAr = lang == 'ar';

    // Listen to order updates and trigger local notification!
    if (user != null) {
      ref.listen<AsyncValue<List<DriverOrderModel>>>(
        assignedOrdersProvider,
        (previous, next) {
          if (previous?.value != null && next.value != null) {
            final prevValue = previous!.value!;
            for (var nextOrder in next.value!) {
              // If it's a completely new order that wasn't in previous list
              final isNew = !prevValue.any((o) => o.id == nextOrder.id);
              
              if (isNew) {
                NotificationService().showOrderUpdateNotification(
                  'طلب جديد! 🛵', 
                  'لقد قام المطعم بتعيين طلب جديد لك.'
                );
              }
            }
          }
        },
      );
    }

    final assignedOrdersAsyncValue = ref.watch(assignedOrdersProvider);

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        drawer: _buildDrawer(context, ref, isDark, lang),
        body: Stack(
          children: [
            // Background Glows (matching customer screen)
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
                  return Column(
                    children: [
                      // Custom Top Bar 
                      Padding(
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
                                  'لوحة المندوب',
                                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(Icons.delivery_dining, color: AppColors.primary, size: 28),
                              ],
                            ),
                            const SizedBox(width: 48), // Balance spacing
                          ],
                        ),
                      ),
                      
                      Expanded(
                        child: assignedOrdersAsyncValue.when(
                          data: (orders) {
                            if (orders.isEmpty) {
                              return _buildEmptyState(isDark);
                            }
                            return RefreshIndicator(
                              onRefresh: () async {
                                return Future.delayed(const Duration(seconds: 1));
                              },
                              color: AppColors.primary,
                              child: ListView.builder(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.all(16),
                                itemCount: orders.length,
                                itemBuilder: (context, index) {
                                  return DriverOrderCard(order: orders[index]).animate().fade().slideY();
                                },
                              ),
                            );
                          },
                          loading: () => const Center(
                            child: CircularProgressIndicator(color: AppColors.primary),
                          ),
                          error: (error, stack) => Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.error_outline, size: 60, color: AppColors.error),
                                const SizedBox(height: 16),
                                const Text(
                                  'حدث خطأ في تحميل الطلبات',
                                  style: TextStyle(fontSize: 18),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  error.toString(),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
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

  Widget _buildEmptyState(bool isDark) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.7,
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.inbox_outlined,
              size: 100,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            ),
            const SizedBox(height: 24),
            Text(
              'لا توجد طلبات موكلة إليك حالياً',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'سيتم تنبيهك فور قيام المطعم\nبتعيين طلب جديد لك',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
              ),
            ),
          ],
        ),
      ),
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
                const CircleAvatar(radius: 30, backgroundColor: AppColors.primary, child: Icon(Icons.delivery_dining, size: 30, color: Colors.white)),
                const SizedBox(height: 10),
                Text(
                  'مرحباً بك!',
                  style: TextStyle(color: isDark ? Colors.white : Colors.black, fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.language, color: AppColors.accentRating),
            title: Text(lang == 'ar' ? 'تغيير اللغة' : 'Change Language'),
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
            leading: const Icon(Icons.logout, color: AppColors.error),
            title: const Text('تسجيل الخروج', style: TextStyle(color: AppColors.error)),
            onTap: () async {
              Navigator.pop(context);
              await FirebaseAuth.instance.signOut();
            },
          ),
        ],
      ),
    );
  }
}
