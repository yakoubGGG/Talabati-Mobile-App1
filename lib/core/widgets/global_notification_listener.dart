import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/order/data/order_repository.dart';
import '../../features/order/domain/order_model.dart';
import '../../main.dart' show rootScaffoldMessengerKey;
import '../theme/app_colors.dart';

// ─── Helpers ──────────────────────────────────────────────────────────────────

import 'package:audioplayers/audioplayers.dart';

final AudioPlayer _audioPlayer = AudioPlayer();

void _playSound() async {
  try {
    await _audioPlayer.play(UrlSource('https://actions.google.com/sounds/v1/alarms/beep_short.ogg'));
  } catch (e) {
    // Ignore audio errors
  }
}

void _showNotificationSnackBar({
  required String title,
  required String message,
  required Color color,
}) {
  rootScaffoldMessengerKey.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 4),
            Text(message, style: const TextStyle(fontSize: 14)),
          ],
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: 'إخفاء',
          textColor: Colors.white,
          onPressed: () {
            rootScaffoldMessengerKey.currentState?.hideCurrentSnackBar();
          },
        ),
      ),
    );
}

// ─── Customer Notification Listener ───────────────────────────────────────────
/// Wraps the customer home screen and listens for order-status changes.
/// Shows an in-app snack-bar whenever an order's status changes.
class CustomerNotificationListener extends ConsumerStatefulWidget {
  final Widget child;
  const CustomerNotificationListener({super.key, required this.child});

  @override
  ConsumerState<CustomerNotificationListener> createState() =>
      _CustomerNotificationListenerState();
}

class _CustomerNotificationListenerState
    extends ConsumerState<CustomerNotificationListener> {
  final Map<String, OrderStatus> _knownStatuses = {};
  bool _isFirstLoad = true;

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<List<OrderModel>>>(
      customerOrdersProvider,
      (previous, next) {
        next.whenData((orders) {
          // On first data load, just snapshot current statuses silently
          if (_isFirstLoad) {
            for (final o in orders) {
              _knownStatuses[o.id] = o.status;
            }
            _isFirstLoad = false;
            return;
          }

          // Compare with known statuses and notify on change
          for (final order in orders) {
            final oldStatus = _knownStatuses[order.id];
            if (oldStatus != null && oldStatus != order.status) {
              _notifyStatusChange(order);
            }
            _knownStatuses[order.id] = order.status;
          }
        });
      },
    );

    return widget.child;
  }

  void _notifyStatusChange(OrderModel order) {
    String message;
    switch (order.status) {
      case OrderStatus.preparing:
        message = 'المطعم بدأ بتحضير طلبك! 🍳';
        break;
      case OrderStatus.ready:
        message = 'طلبك جاهز وفي الطريق إليك! 🛵';
        _playSound();
        break;
      case OrderStatus.delivered:
        message = 'تم توصيل الطلب بنجاح، بالعافية! ✅';
        _playSound();
        break;
      case OrderStatus.cancelled:
        message = 'عذراً، تم إلغاء طلبك ❌';
        break;
      default:
        message = 'تم تحديث حالة الطلب.';
    }

    _showNotificationSnackBar(
      title: 'تحديث الطلب #${order.id.length > 6 ? order.id.substring(0, 6) : order.id}',
      message: message,
      color: order.status == OrderStatus.cancelled
          ? Colors.red.shade700
          : AppColors.primary,
    );
  }
}

// ─── Restaurant Notification Listener ─────────────────────────────────────────
/// Wraps the restaurant dashboard and listens for brand-new pending orders.
/// Shows an in-app snack-bar when a new order arrives.
class RestaurantNotificationListener extends ConsumerStatefulWidget {
  final String restaurantId;
  final Widget child;

  const RestaurantNotificationListener({
    super.key,
    required this.restaurantId,
    required this.child,
  });

  @override
  ConsumerState<RestaurantNotificationListener> createState() =>
      _RestaurantNotificationListenerState();
}

class _RestaurantNotificationListenerState
    extends ConsumerState<RestaurantNotificationListener> {
  final Set<String> _knownOrderIds = {};
  bool _isFirstLoad = true;

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<List<OrderModel>>>(
      restaurantOrdersProvider(widget.restaurantId),
      (previous, next) {
        next.whenData((orders) {
          // On first load, snapshot existing order IDs silently
          if (_isFirstLoad) {
            for (final o in orders) {
              _knownOrderIds.add(o.id);
            }
            _isFirstLoad = false;
            return;
          }

          // Detect brand-new orders
          for (final order in orders) {
            if (!_knownOrderIds.contains(order.id)) {
              _knownOrderIds.add(order.id);
              _notifyNewOrder(order);
            }
          }
        });
      },
    );

    return widget.child;
  }

  void _notifyNewOrder(OrderModel order) {
    _showNotificationSnackBar(
      title: '🔥 طلب جديد وصل!',
      message:
          'طلب #${order.id.length > 6 ? order.id.substring(0, 6) : order.id} – المبلغ: ${order.totalPrice.toStringAsFixed(0)} د.ج',
      color: AppColors.primary,
    );
  }
}
