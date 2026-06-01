import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/data/auth_repository.dart';
import '../../../order/data/order_repository.dart';
import '../../../order/domain/order_model.dart';
import '../../../map/presentation/order_tracking_screen.dart';
import '../../../order/presentation/widgets/order_tracking_stepper.dart';
import 'package:intl/intl.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  String _getStatusText(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending: return 'تم استلام طلبك وهو قيد الانتظار.';
      case OrderStatus.accepted: return 'تم قبول طلبك وجاري تحضيره.';
      case OrderStatus.preparing: return 'المطعم يقوم بتحضير وجبتك الآن.';
      case OrderStatus.ready: return 'طلبك جاهز وفي انتظار المندوب.';
      case OrderStatus.on_the_way: return 'المندوب في طريقه إليك، تتبع الخريطة.';
      case OrderStatus.delivered: return 'تم توصيل طلبك بنجاح. صحتين!';
      case OrderStatus.cancelled: return 'تم إلغاء الطلب.';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('الإشعارات')),
        body: const Center(child: Text('الرجاء تسجيل الدخول')),
      );
    }

    final ordersAsync = ref.watch(customerOrdersProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('الإشعارات وتتبع الطلب', style: TextStyle(fontWeight: FontWeight.bold)),
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          bottom: TabBar(
            labelColor: AppColors.primary,
            unselectedLabelColor: isDark ? Colors.white54 : Colors.black54,
            indicatorColor: AppColors.primary,
            tabs: const [
              Tab(text: 'الإشعارات'),
              Tab(text: 'التتبع المباشر'),
            ],
          ),
        ),
        body: ordersAsync.when(
          data: (orders) {
            orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            final activeOrders = orders.where((o) => o.status != OrderStatus.delivered && o.status != OrderStatus.cancelled).toList();

            return TabBarView(
              children: [
                _buildNotificationsTab(context, orders, isDark),
                _buildTrackingTab(activeOrders),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Center(child: Text('خطأ: $err')),
        ),
      ),
    );
  }

  Widget _buildNotificationsTab(BuildContext context, List<OrderModel> orders, bool isDark) {
    if (orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.notifications_off_outlined, size: 80, color: AppColors.primary.withValues(alpha: 0.5)),
            const SizedBox(height: 16),
            const Text('لا توجد إشعارات حالياً', style: TextStyle(fontSize: 18, color: Colors.grey)),
          ],
        ),
      ).animate().fade();
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      itemBuilder: (context, index) {
        final order = orders[index];
        final isActive = order.status != OrderStatus.delivered && order.status != OrderStatus.cancelled;
        final formattedDate = DateFormat('yyyy-MM-dd HH:mm').format(order.createdAt);
        final shortId = order.id.length >= 5 ? order.id.substring(0, 5) : order.id;

        return Card(
          elevation: 2,
          shadowColor: AppColors.primary.withValues(alpha: 0.1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isActive ? AppColors.primary.withValues(alpha: 0.1) : (isDark ? Colors.grey[800] : Colors.grey[200]),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isActive ? Icons.local_shipping : Icons.check_circle_outline,
                color: isActive ? AppColors.primary : Colors.grey,
              ),
            ),
            title: Text(
              'تحديث على طلب #$shortId',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(_getStatusText(order.status)),
                const SizedBox(height: 8),
                Text(
                  formattedDate,
                  style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : Colors.black54),
                ),
              ],
            ),
            trailing: isActive
                ? IconButton(
                    icon: const Icon(Icons.arrow_forward_ios, size: 16, color: AppColors.primary),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => OrderTrackingScreen(orderId: order.id),
                        ),
                      );
                    },
                  )
                : null,
            onTap: isActive
                ? () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => OrderTrackingScreen(orderId: order.id),
                      ),
                    );
                  }
                : null,
          ),
        ).animate().slideX(delay: Duration(milliseconds: 50 * index)).fadeIn();
      },
    );
  }

  Widget _buildTrackingTab(List<OrderModel> activeOrders) {
    if (activeOrders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.location_off_outlined, size: 80, color: AppColors.primary.withValues(alpha: 0.5)),
            const SizedBox(height: 16),
            const Text('لا توجد طلبات نشطة لتتبعها', style: TextStyle(fontSize: 18, color: Colors.grey)),
          ],
        ),
      ).animate().fade();
    }

    if (activeOrders.length == 1) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: OrderTrackingStepper(order: activeOrders.first),
      );
    }

    return _MultipleOrdersTracker(activeOrders: activeOrders);
  }
}

class _MultipleOrdersTracker extends StatefulWidget {
  final List<OrderModel> activeOrders;
  const _MultipleOrdersTracker({required this.activeOrders});

  @override
  State<_MultipleOrdersTracker> createState() => _MultipleOrdersTrackerState();
}

class _MultipleOrdersTrackerState extends State<_MultipleOrdersTracker> {
  late OrderModel selectedOrder;

  @override
  void initState() {
    super.initState();
    selectedOrder = widget.activeOrders.first;
  }

  @override
  void didUpdateWidget(covariant _MultipleOrdersTracker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.activeOrders.any((o) => o.id == selectedOrder.id)) {
      selectedOrder = widget.activeOrders.first;
    } else {
      selectedOrder = widget.activeOrders.firstWhere((o) => o.id == selectedOrder.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(16),
          child: Row(
            children: widget.activeOrders.map((order) {
              final isSelected = order.id == selectedOrder.id;
              final shortId = order.id.length >= 5 ? order.id.substring(0, 5) : order.id;
              return Padding(
                padding: const EdgeInsets.only(left: 8.0),
                child: ChoiceChip(
                  label: Text('طلب #$shortId'),
                  selected: isSelected,
                  onSelected: (bool selected) {
                    if (selected) {
                      setState(() {
                        selectedOrder = order;
                      });
                    }
                  },
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(color: isSelected ? Colors.white : null),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: OrderTrackingStepper(order: selectedOrder),
          ).animate().fadeIn(),
        ),
      ],
    );
  }
}
