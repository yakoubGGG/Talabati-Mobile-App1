import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/glass_effect.dart';
import '../../../order/data/order_repository.dart';
import '../../../order/domain/order_model.dart';
import '../../../../core/providers/language_provider.dart';

class OrderHistoryScreen extends ConsumerStatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  ConsumerState<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends ConsumerState<OrderHistoryScreen> {
  void _showRatingDialog(BuildContext context, OrderModel order, bool isAr) {
    double _rating = 5.0;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(
              isAr ? 'تقييم الطلب' : 'Rate Order',
              style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isAr ? 'كيف كانت تجربتك؟' : 'How was your experience?',
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 24),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 4,
                  children: List.generate(5, (index) {
                    return IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      icon: Icon(
                        index < _rating ? Icons.star : Icons.star_border,
                        color: AppColors.accentRating,
                        size: 32,
                      ),
                      onPressed: () {
                        setState(() {
                          _rating = index + 1.0;
                        });
                      },
                    );
                  }),
                ),
                const SizedBox(height: 8),
                Text(
                  '${_rating.toInt()} / 5',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(isAr ? 'إلغاء' : 'Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(ctx);
                  try {
                    await ref.read(orderRepositoryProvider).submitOrderRating(
                          order.id,
                          order.restaurantId,
                          _rating,
                        );
                    if (mounted) {
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        SnackBar(content: Text(isAr ? 'تم إرسال التقييم بنجاح' : 'Rating submitted successfully')),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        SnackBar(content: Text('خطأ: $e')),
                      );
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(isAr ? 'إرسال التقييم' : 'Submit', style: const TextStyle(color: Colors.white)),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lang = ref.watch(languageProvider);
    final isAr = lang == 'ar';
    final ordersAsync = ref.watch(customerOrdersProvider);

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(isAr ? 'الطلبات السابقة' : 'Order History', style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        body: ordersAsync.when(
          data: (orders) {
            final historyOrders = orders.where((o) => o.status == OrderStatus.delivered || o.status == OrderStatus.cancelled).toList();

            if (historyOrders.isEmpty) {
              return Center(
                child: Text(
                  isAr ? 'لا يوجد طلبات سابقة' : 'No previous orders found',
                  style: TextStyle(color: isDark ? Colors.white54 : Colors.black54, fontSize: 16),
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: historyOrders.length,
              itemBuilder: (context, index) {
                final order = historyOrders[index];
                final isDelivered = order.status == OrderStatus.delivered;
                final statusColor = isDelivered ? AppColors.greenGlow : Colors.redAccent;
                final statusText = isDelivered 
                    ? (isAr ? 'تم التوصيل' : 'Delivered') 
                    : (isAr ? 'ملغي' : 'Cancelled');

                return Padding(
                  padding: const EdgeInsets.only(bottom: 16.0),
                  child: GlassEffect(
                    borderRadius: BorderRadius.circular(20),
                    opacity: isDark ? 0.05 : 0.8,
                    blur: 15,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'رقم الطلب: ${order.id.substring(order.id.length - 6)}',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: statusColor.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  statusText,
                                  style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '${order.createdAt.year}-${order.createdAt.month.toString().padLeft(2, '0')}-${order.createdAt.day.toString().padLeft(2, '0')}',
                            style: TextStyle(color: isDark ? Colors.white54 : Colors.black54, fontSize: 12),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'المبلغ: ${order.totalPrice} د.ج',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.primary),
                          ),
                          if (isDelivered) ...[
                            const SizedBox(height: 16),
                            if (!order.isRated)
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: () => _showRatingDialog(context, order, isAr),
                                  icon: const Icon(Icons.star_outline, color: AppColors.accentRating),
                                  label: Text(isAr ? 'قيّم الطلب' : 'Rate Order', style: const TextStyle(color: AppColors.primary)),
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(color: AppColors.primary),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                ),
                              )
                            else
                              Row(
                                children: [
                                  const Icon(Icons.star, color: AppColors.accentRating, size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                    isAr ? 'لقد قمت بتقييم الطلب بـ ${order.ratingGiven.toInt()}' : 'You rated this order ${order.ratingGiven.toInt()}',
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                          ],
                        ],
                      ),
                    ),
                  ).animate().fade(delay: Duration(milliseconds: 100 * index)).slideY(begin: 0.2, end: 0),
                );
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
          error: (err, stack) => Center(child: Text('Error: $err')),
        ),
      ),
    );
  }
}
