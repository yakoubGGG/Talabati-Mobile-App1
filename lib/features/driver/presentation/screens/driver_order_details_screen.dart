import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/driver_order_model.dart';
import '../../data/driver_repository.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../core/services/routing_service.dart';

class DriverOrderDetailsScreen extends ConsumerStatefulWidget {
  final DriverOrderModel order;

  const DriverOrderDetailsScreen({Key? key, required this.order}) : super(key: key);

  @override
  ConsumerState<DriverOrderDetailsScreen> createState() => _DriverOrderDetailsScreenState();
}

class _DriverOrderDetailsScreenState extends ConsumerState<DriverOrderDetailsScreen> {
  List<LatLng> routePoints = [];
  Position? currentPosition;
  bool isLoadingRoute = true;
  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    _fetchLocationAndRoute();
  }

  Future<void> _fetchLocationAndRoute() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) setState(() => isLoadingRoute = false);
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        if (mounted) setState(() => isLoadingRoute = false);
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      if (mounted) setState(() => isLoadingRoute = false);
      return;
    }

    Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
    
    if (widget.order.customerLatitude != 0.0 && widget.order.customerLongitude != 0.0) {
      final start = LatLng(position.latitude, position.longitude);
      final end = LatLng(widget.order.customerLatitude, widget.order.customerLongitude);
      
      final points = await RoutingService.getRoute(start, end);
      if (mounted) {
        setState(() {
          currentPosition = position;
          routePoints = points;
          isLoadingRoute = false;
        });
        
        // Fit bounds to show both driver and customer
        if (routePoints.isNotEmpty) {
          final bounds = LatLngBounds.fromPoints([start, end]);
          _mapController.fitCamera(CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(50)));
        }
      }
    } else {
      if (mounted) {
        setState(() {
          currentPosition = position;
          isLoadingRoute = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'تفاصيل التوصيل',
          style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
        ),
        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        elevation: 0,
        iconTheme: IconThemeData(color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Map 
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? Colors.grey[900] : Colors.grey[200],
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight, width: 2),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: (widget.order.customerLatitude == 0.0 && widget.order.customerLongitude == 0.0)
                  ? Center(
                      child: Text(
                        'لم يتم تحديد موقع التوصيل بعد.',
                        style: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                      ),
                    )
                  : FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: LatLng(widget.order.customerLatitude, widget.order.customerLongitude),
                        initialZoom: 14.0,
                      ),
                      children: [
                        TileLayer(
                          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.talabati.talabati',
                        ),
                        if (routePoints.isNotEmpty)
                          PolylineLayer(
                            polylines: [
                              Polyline(
                                points: routePoints,
                                color: AppColors.primary,
                                strokeWidth: 5.0,
                              ),
                            ],
                          ),
                        MarkerLayer(
                          markers: [
                            // Customer Location
                            Marker(
                              point: LatLng(widget.order.customerLatitude, widget.order.customerLongitude),
                              width: 80,
                              height: 80,
                              child: const Column(
                                children: [
                                  Icon(Icons.location_pin, color: AppColors.primary, size: 45),
                                  Text(
                                    'موقع الزبون',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 10,
                                      backgroundColor: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Driver Location
                            if (currentPosition != null)
                              Marker(
                                point: LatLng(currentPosition!.latitude, currentPosition!.longitude),
                                width: 80,
                                height: 80,
                                child: const Column(
                                  children: [
                                    Icon(Icons.delivery_dining, color: Colors.blue, size: 45),
                                    Text(
                                      'أنت هنا',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 10,
                                        backgroundColor: Colors.white70,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
              ),
            ),
          ),
          
          // Order Summary & Action
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(isDark ? 0.3 : 0.12),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                )
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'رقم الطلب',
                      style: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight, fontSize: 16),
                    ),
                    Text(
                      '#${widget.order.id.substring(0, 8).toUpperCase()}',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'المبلغ المطلوب تحصيله',
                      style: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight, fontSize: 16),
                    ),
                    Text(
                      '${widget.order.totalPrice.toStringAsFixed(2)} د.ج',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () async {
                    try {
                      await ref.read(driverRepositoryProvider).markOrderAsDelivered(widget.order.id);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('تم توصيل الطلب بنجاح!'),
                            backgroundColor: AppColors.success,
                          ),
                        );
                        Navigator.pop(context);
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('حدث خطأ أثناء التحديث'),
                            backgroundColor: AppColors.error,
                          ),
                        );
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success, // Big Green button
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 4,
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle_outline, color: Colors.white, size: 28),
                      SizedBox(width: 12),
                      Text(
                        'تم التوصيل',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
