import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/glass_effect.dart';
import '../../../order/data/order_repository.dart';
import '../../../order/domain/order_model.dart';
import '../../../auth/data/auth_repository.dart';
import '../../../map/presentation/order_tracking_screen.dart';
import '../../../map/presentation/pick_delivery_location_screen.dart';

class OrderBottomSheet extends ConsumerStatefulWidget {
  final String restaurantId;
  final String itemName;
  final double itemPrice;

  const OrderBottomSheet({
    super.key,
    required this.restaurantId,
    required this.itemName,
    required this.itemPrice,
  });

  @override
  ConsumerState<OrderBottomSheet> createState() => _OrderBottomSheetState();
}

class _OrderBottomSheetState extends ConsumerState<OrderBottomSheet> {
  int _quantity = 1;
  bool _isOrdering = false;
  final _notesController = TextEditingController();
  LatLng? _customLocation;

  Future<LatLng?> _getCurrentLocation() async {
    try {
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

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );
      return LatLng(position.latitude, position.longitude);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في الحصول على الموقع: ${e.toString().split(":").last.trim()}')),
        );
      }
      return null;
    }
  }

  void _placeOrder() async {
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
        restaurantId: widget.restaurantId,
        items: ['${widget.itemName} x$_quantity'],
        totalPrice: widget.itemPrice * _quantity,
        status: OrderStatus.pending,
        createdAt: DateTime.now(),
        notes: _notesController.text.trim(),
        customerLatitude: _customLocation!.latitude,
        customerLongitude: _customLocation!.longitude,
      );

      await ref.read(orderRepositoryProvider).createOrder(order);

      if (!mounted) return;
      Navigator.pop(context); // Close the bottom sheet
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => OrderTrackingScreen(orderId: orderId)),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e')));
    } finally {
      if (mounted) setState(() => _isOrdering = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GlassEffect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      opacity: isDark ? 0.05 : 0.8,
      blur: 20,
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? Colors.black.withOpacity(0.6) : Colors.white.withOpacity(0.9),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        ),
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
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
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'إتمام الطلب: ${widget.itemName}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                'المجموع: ${widget.itemPrice * _quantity} د.ج',
                style: const TextStyle(fontSize: 16, color: AppColors.primary, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: () {
                      if (_quantity > 1) setState(() => _quantity--);
                    },
                    icon: const Icon(Icons.remove_circle_outline, size: 30, color: AppColors.primary),
                  ),
                  const SizedBox(width: 20),
                  Text('$_quantity', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(width: 20),
                  IconButton(
                    onPressed: () => setState(() => _quantity++),
                    icon: const Icon(Icons.add_circle_outline, size: 30, color: AppColors.primary),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              Container(
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.03),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: TextField(
                  controller: _notesController,
                  maxLines: 2,
                  style: TextStyle(color: isDark ? Colors.white : Colors.black),
                  decoration: InputDecoration(
                    hintText: 'ملاحظات للطلب (مثال: بدون بصل، زيادة كاتشب...)',
                    hintStyle: TextStyle(
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                      fontSize: 12,
                    ),
                    border: InputBorder.none,
                    prefixIcon: const Icon(Icons.note_alt_outlined, color: AppColors.primary),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final loc = await _getCurrentLocation();
                        if (loc != null) {
                          setState(() => _customLocation = loc);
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
                          setState(() => _customLocation = result);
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
              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _isOrdering ? null : _placeOrder,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _isOrdering
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('تأكيد الطلب الآن', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
