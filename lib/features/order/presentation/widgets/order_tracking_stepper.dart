import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/order_model.dart';
import '../../../restaurant/domain/restaurant_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

final _restaurantInfoProvider = FutureProvider.family<RestaurantModel?, String>((ref, id) async {
  final doc = await FirebaseFirestore.instance.collection('restaurants').doc(id).get();
  if (doc.exists) return RestaurantModel.fromJson(doc.data()!);
  return null;
});

class OrderTrackingStepper extends ConsumerWidget {
  final OrderModel order;
  
  const OrderTrackingStepper({super.key, required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    int currentStep = _getStepIndex(order.status);
    final restAsync = ref.watch(_restaurantInfoProvider(order.restaurantId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(24.0),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF242424) : Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 20,
                offset: const Offset(0, 10),
              )
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'حالة الطلب (Order Status)',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              const SizedBox(height: 32),
              // Show rejected state
              if (order.status == OrderStatus.cancelled) ...[
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.cancel, color: Colors.red, size: 40),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'تم رفض الطلب',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'عذراً، لم يتمكن المطعم من قبول طلبك. يمكنك المحاولة مرة أخرى أو اختيار مطعم آخر.',
                              style: TextStyle(color: isDark ? Colors.white60 : Colors.black54, height: 1.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
              _buildTrackingStep(
                context: context,
                title: 'تم تأكيد الطلب',
                subtitle: 'تم استلام طلبك بنجاح من المطعم.',
                time: _formatDate(order.createdAt),
                icon: Icons.check,
                isActive: currentStep >= 0,
                isLast: false,
                isDark: isDark,
              ),
              _buildTrackingStep(
                context: context,
                title: 'قيد التحضير',
                subtitle: 'يقوم الشيف بتجهيز وجبتك اللذيذة.',
                time: '',
                icon: Icons.soup_kitchen,
                isActive: currentStep >= 1,
                isLast: false,
                isDark: isDark,
              ),
              _buildTrackingStep(
                context: context,
                title: 'في الطريق إليك',
                subtitle: 'المندوب في طريقه إليك. تتبع الإشعارات.',
                time: '',
                icon: Icons.delivery_dining,
                isActive: currentStep >= 2,
                isLast: false,
                isDark: isDark,
                customInfoBox: currentStep == 2
                    ? 'المندوب قريب جداً، يرجى الاستعداد لاستلام الطلب.'
                    : null,
              ),
              _buildTrackingStep(
                context: context,
                title: 'تم التوصيل',
                subtitle: 'نتمنى لك وجبة شهية!',
                time: '',
                icon: Icons.home,
                isActive: currentStep >= 3,
                isLast: true,
                isDark: isDark,
              ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Restaurant Info Card
        restAsync.when(
          data: (restaurant) {
            if (restaurant == null) return const SizedBox();
            return Container(
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF242424) : Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  )
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      image: DecorationImage(
                        image: NetworkImage(restaurant.imageUrl),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          restaurant.name,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.location_on, size: 16, color: Colors.grey[500]),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                restaurant.description,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[500],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => const SizedBox(),
        ),
      ],
    );
  }

  int _getStepIndex(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
      case OrderStatus.accepted:
        return 0;
      case OrderStatus.preparing:
        return 1;
      case OrderStatus.ready:
      case OrderStatus.on_the_way:
        return 2;
      case OrderStatus.delivered:
        return 3;
      case OrderStatus.cancelled:
        return -1;
    }
  }

  String _formatDate(DateTime date) {
    return DateFormat('hh:mm a').format(date);
  }

  Widget _buildTrackingStep({
    required BuildContext context,
    required String title,
    required String subtitle,
    required String time,
    required IconData icon,
    required bool isActive,
    required bool isLast,
    required bool isDark,
    String? customInfoBox,
  }) {
    final activeColor = const Color(0xFFC84C1C);
    final inactiveColor = isDark ? Colors.grey[800]! : Colors.grey[300]!;
    
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isActive ? activeColor : inactiveColor,
                  border: isActive 
                      ? Border.all(color: activeColor.withOpacity(0.3), width: 4)
                      : null,
                ),
                child: Icon(
                  icon,
                  color: isActive ? Colors.white : (isDark ? Colors.grey[600] : Colors.grey[500]),
                  size: 20,
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: isActive ? activeColor : inactiveColor,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isActive 
                            ? (isDark ? activeColor : activeColor)
                            : (isDark ? Colors.grey[600] : Colors.grey[400]),
                      ),
                    ),
                    if (time.isNotEmpty)
                      Text(
                        time,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[500],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: isActive 
                        ? (isDark ? Colors.white70 : Colors.black87)
                        : (isDark ? Colors.grey[700] : Colors.grey[500]),
                  ),
                ),
                if (customInfoBox != null && isActive) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF2C3330) : const Color(0xFFEEF2F0),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info, size: 20, color: isDark ? Colors.grey[400] : Colors.grey[600]),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            customInfoBox,
                            style: TextStyle(
                              fontSize: 13,
                              color: isDark ? Colors.grey[300] : Colors.grey[800],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 32),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
