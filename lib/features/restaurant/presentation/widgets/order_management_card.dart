import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/glass_effect.dart';
import '../../../map/presentation/customer_live_tracking_screen.dart';
import '../../../order/data/order_repository.dart';
import '../../../order/domain/order_model.dart';
import '../../../driver/presentation/widgets/assign_driver_dialog.dart';

class OrderManagementCard extends ConsumerWidget {
  final String orderId;
  final String customerName;
  final List<String> items;
  final double total;
  final String status;
  final String notes;

  const OrderManagementCard({
    super.key,
    required this.orderId,
    required this.customerName,
    required this.items,
    required this.total,
    required this.status,
    required this.notes,
  });

  Color _getStatusColor(String status) {
    switch (status) {
      case 'delivered': return Colors.green;
      case 'cancelled': return Colors.red;
      case 'preparing': return Colors.orange;
      case 'ready': return Colors.blue;
      default: return AppColors.primaryLight;
    }
  }

  String _getStatusArabic(String status) {
    switch (status) {
      case 'pending': return 'في الانتظار';
      case 'accepted': return 'مقبول';
      case 'preparing': return 'قيد التحضير';
      case 'ready': return 'جاهز';
      case 'on_the_way': return 'في الطريق';
      case 'delivered': return 'تم التوصيل';
      case 'cancelled': return 'مرفوض';
      default: return status;
    }
  }

  String _getNextActionText(String status) {
    switch (status) {
      case 'pending': return 'قبول وبدء التحضير';
      case 'preparing': return 'الطلب جاهز ✓';
      case 'ready': return 'تم التوصيل ✓';
      default: return 'تحديث الحالة';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isFinalStatus = status == 'delivered' || status == 'cancelled';
    final isPending = status == 'pending';

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: GlassEffect(
        borderRadius: BorderRadius.circular(24),
        opacity: isDark ? 0.05 : 0.4,
        blur: 15,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: User Info & Status
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: AppColors.primaryLight,
                    child: Icon(Icons.person, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(customerName, style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black, fontSize: 16)),
                        Text('Order #$orderId', style: TextStyle(color: isDark ? Colors.white54 : Colors.black54, fontSize: 12)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _getStatusColor(status).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _getStatusArabic(status),
                      style: TextStyle(
                        color: _getStatusColor(status),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  )
                ],
              ),
            ),
            
            // Body: Order items
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('العناصر المطلوبة:', style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
                  const SizedBox(height: 8),
                  ...items.map((item) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        const Icon(Icons.fastfood, size: 16, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Text(item, style: TextStyle(color: isDark ? Colors.white70 : Colors.black87)),
                      ],
                    ),
                  )),
                  if (notes.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.note_alt, color: Colors.amber, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'ملاحظة الزبون: $notes',
                              style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Cancelled reason display
                  if (status == 'cancelled') ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.cancel, color: Colors.redAccent, size: 20),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'تم رفض هذا الطلب.',
                              style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  Divider(height: 32, color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05)),
                  Text(
                    'الإجمالي: ${total.toStringAsFixed(2)} د.ج',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.accentPrice),
                  ),
                  const SizedBox(height: 16),

                  // Action buttons
                  if (!isFinalStatus) ...[
                    Row(
                      children: [
                        // View delivery location
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.push(context, MaterialPageRoute(builder: (context) => CustomerLiveTrackingScreen(orderId: orderId)));
                            },
                            icon: const Icon(Icons.location_on, size: 18),
                            label: const Text('موقع التوصيل', style: TextStyle(fontSize: 12)),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              side: const BorderSide(color: AppColors.primary),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Update status
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              OrderStatus current = OrderStatus.values.firstWhere((e) => e.name == status, orElse: () => OrderStatus.pending);
                              OrderStatus nextStatus = current;
                              if (current == OrderStatus.pending) nextStatus = OrderStatus.preparing;
                              else if (current == OrderStatus.preparing) nextStatus = OrderStatus.ready;
                              else if (current == OrderStatus.ready) nextStatus = OrderStatus.delivered;
                              
                              await ref.read(orderRepositoryProvider).updateOrderStatus(orderId, nextStatus);
                            },
                            icon: const Icon(Icons.arrow_forward, size: 18, color: Colors.white),
                            label: Text(
                              _getNextActionText(status),
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.white),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (status == 'ready') ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (context) => AssignDriverDialog(orderId: orderId),
                            );
                          },
                          icon: const Icon(Icons.delivery_dining, size: 18, color: Colors.white),
                          label: const Text('تعيين مندوب توصيل', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
                    // Reject button (only for pending)
                    if (isPending) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('رفض الطلب'),
                                content: const Text('هل أنت متأكد من رفض هذا الطلب؟ سيتم إشعار الزبون بذلك.'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx, false),
                                    child: const Text('إلغاء'),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx, true),
                                    style: TextButton.styleFrom(foregroundColor: Colors.red),
                                    child: const Text('نعم، رفض الطلب'),
                                  ),
                                ],
                              ),
                            );
                            if (confirm == true) {
                              await ref.read(orderRepositoryProvider).updateOrderStatus(orderId, OrderStatus.cancelled);
                            }
                          },
                          icon: const Icon(Icons.close, size: 18),
                          label: const Text('رفض الطلب', style: TextStyle(fontWeight: FontWeight.bold)),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                            side: const BorderSide(color: Colors.red),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
