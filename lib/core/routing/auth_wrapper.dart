import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/domain/user_model.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/customer/presentation/screens/customer_home_screen.dart';
import '../../features/restaurant/presentation/screens/restaurant_dashboard_screen.dart';
import '../../features/restaurant/presentation/screens/restaurant_profile_screen.dart';
import '../../features/restaurant/data/restaurant_repository.dart';
import '../widgets/global_notification_listener.dart';
import '../../features/driver/presentation/screens/driver_dashboard_screen.dart'; // Driver Module Integration
class AuthWrapper extends ConsumerWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);

    return authState.when(
      data: (user) {
        if (user == null) {
          return const LoginScreen();
        }

        return FutureBuilder<List<dynamic>>(
          future: Future.wait([
            ref.read(authRepositoryProvider).getUserData(user.uid),
            ref.read(restaurantRepositoryProvider).getRestaurantById(user.uid),
          ]),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }

            if (snapshot.hasError) {
              return Scaffold(body: Center(child: Text('Error: ${snapshot.error}')));
            }

            final userModel = snapshot.data![0] as UserModel?;
            final restaurantModel = snapshot.data![1];

            // If no user data in Firestore, treat as customer (default)
            if (userModel == null) {
              return const CustomerNotificationListener(
                child: CustomerHomeScreen(),
              );
            }

            if (userModel.role == UserRole.restaurantOwner) {
              if (restaurantModel == null) {
                return const RestaurantProfileScreen();
              }
              // Wrap with restaurant notification listener (detects new incoming orders)
              return RestaurantNotificationListener(
                restaurantId: user.uid,
                child: const RestaurantDashboardScreen(),
              );
            } else if (userModel.role == UserRole.driver) {
              return const DriverDashboardScreen();
            } else {
              // Wrap with customer notification listener (detects order-status changes)
              return const CustomerNotificationListener(
                child: CustomerHomeScreen(),
              );
            }
          },
        );
      },
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (err, stack) => Scaffold(body: Center(child: Text('Error: $err'))),
    );
  }
}
