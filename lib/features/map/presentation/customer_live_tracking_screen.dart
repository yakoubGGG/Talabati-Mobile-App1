import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/services/routing_service.dart';
import 'order_tracking_screen.dart';

class CustomerLiveTrackingScreen extends ConsumerStatefulWidget {
  final String orderId;

  const CustomerLiveTrackingScreen({super.key, required this.orderId});

  @override
  ConsumerState<CustomerLiveTrackingScreen> createState() => _CustomerLiveTrackingScreenState();
}

class _CustomerLiveTrackingScreenState extends ConsumerState<CustomerLiveTrackingScreen> {
  List<LatLng> routePoints = [];
  Position? currentPosition;
  bool isLoadingRoute = true;
  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    // We fetch the route once the order data is available in the build method.
  }

  Future<void> _fetchLocationAndRoute(double destLat, double destLng) async {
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
    
    final start = LatLng(position.latitude, position.longitude);
    final end = LatLng(destLat, destLng);
    
    final points = await RoutingService.getRoute(start, end);
    
    if (mounted) {
      setState(() {
        currentPosition = position;
        routePoints = points;
        isLoadingRoute = false;
      });
      
      if (routePoints.isNotEmpty) {
        final bounds = LatLngBounds.fromPoints([start, end]);
        _mapController.fitCamera(CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(50)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final orderAsync = ref.watch(singleOrderProvider(widget.orderId));
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text('موقع التوصيل', style: TextStyle(color: isDark ? Colors.white : Colors.black, fontWeight: FontWeight.bold)),
      ),
      body: orderAsync.when(
        data: (order) {
          if (order == null) return const Center(child: Text('الطلب غير موجود'));

          if (order.customerLatitude == 0.0 && order.customerLongitude == 0.0) {
            return const Center(child: Text('لم يتم تحديد موقع التوصيل بعد.'));
          }

          final deliveryPos = LatLng(order.customerLatitude, order.customerLongitude);

          // Trigger route fetching once
          if (isLoadingRoute && currentPosition == null) {
            _fetchLocationAndRoute(order.customerLatitude, order.customerLongitude);
          }

          return Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: deliveryPos,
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
                        point: deliveryPos,
                        width: 80,
                        height: 80,
                        child: const Column(
                          children: [
                            Icon(Icons.location_pin, color: AppColors.primary, size: 45),
                            Text('موقع التوصيل', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10, backgroundColor: Colors.white70)),
                          ],
                        ),
                      ),
                      // Current Location
                      if (currentPosition != null)
                        Marker(
                          point: LatLng(currentPosition!.latitude, currentPosition!.longitude),
                          width: 80,
                          height: 80,
                          child: const Column(
                            children: [
                              Icon(Icons.restaurant, color: Colors.blue, size: 45),
                              Text('موقعك', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10, backgroundColor: Colors.white70)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              if (isLoadingRoute)
                const Center(
                  child: Card(
                    child: Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 16),
                          Text('جاري رسم مسار التوصيل...'),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('حدث خطأ: $err')),
      ),
    );
  }
}
