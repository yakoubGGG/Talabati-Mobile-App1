import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../core/theme/app_colors.dart';

class AssignDriverDialog extends StatefulWidget {
  final String orderId;

  const AssignDriverDialog({Key? key, required this.orderId}) : super(key: key);

  @override
  State<AssignDriverDialog> createState() => _AssignDriverDialogState();
}

class _AssignDriverDialogState extends State<AssignDriverDialog> {
  bool _isLoading = true;
  String? _restaurantName;
  List<Map<String, dynamic>> _drivers = [];

  @override
  void initState() {
    super.initState();
    _fetchDrivers();
  }

  Future<void> _fetchDrivers() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;

      // 1. Get current restaurant name from restaurants collection
      final restDoc = await FirebaseFirestore.instance.collection('restaurants').doc(uid).get();
      if (restDoc.exists) {
        _restaurantName = restDoc.data()?['name'] ?? '';
      }

      // 2. Find drivers linked to this restaurant name
      if (_restaurantName != null && _restaurantName!.isNotEmpty) {
        final driversQuery = await FirebaseFirestore.instance
            .collection('users')
            .where('role', isEqualTo: 'driver')
            .get();

        setState(() {
          final mappedDrivers = driversQuery.docs
              .map((doc) {
                final data = doc.data();
                data['id'] = doc.id;
                return data;
              })
              .where((data) {
                final rName = data['restaurantName']?.toString().trim() ?? '';
                final myName = _restaurantName?.trim() ?? '';
                // Fallback: if restaurant owner name is empty, show all drivers (for debugging)
                // Or if it matches exactly
                return myName.isEmpty || rName == myName;
              })
              .toList();

          // Deduplicate drivers by ID just in case
          final seenIds = <String>{};
          _drivers = mappedDrivers.where((d) => seenIds.add(d['id'])).toList();
        });
      }
    } catch (e) {
      debugPrint('Error fetching drivers: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _assignDriver(String driverId) async {
    try {
      await FirebaseFirestore.instance.collection('orders').doc(widget.orderId).update({
        'driverId': driverId,
        'status': 'on_the_way',
      });
      // Update the driver's status to busy
      await FirebaseFirestore.instance.collection('users').doc(driverId).update({
        'status': 'busy',
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تعيين المندوب بنجاح!'), backgroundColor: AppColors.success),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('حدث خطأ أثناء التعيين'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('تعيين مندوب توصيل', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
      content: SizedBox(
        width: double.maxFinite,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : _drivers.isEmpty
                ? Text('لا يوجد مناديب مسجلين باسم مطعمك ("$_restaurantName").\n\nتأكد أن المندوب قام بإنشاء حساب وكتابة اسم المطعم بشكل متطابق.')
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: _drivers.length,
                    itemBuilder: (context, index) {
                      final driver = _drivers[index];
                      final isBusy = driver['status'] == 'busy';

                      return ListTile(
                        leading: const CircleAvatar(backgroundColor: AppColors.primaryLight, child: Icon(Icons.delivery_dining, color: Colors.white)),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                driver['name'] ?? 'مندوب بدون اسم',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (isBusy)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(4)),
                                child: const Text('مشغول', style: TextStyle(fontSize: 10, color: Colors.red, fontWeight: FontWeight.bold)),
                              )
                            else
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(4)),
                                child: const Text('متوفر', style: TextStyle(fontSize: 10, color: Colors.green, fontWeight: FontWeight.bold)),
                              ),
                          ],
                        ),
                        subtitle: Text(driver['phone'] ?? ''),
                        trailing: ElevatedButton(
                          onPressed: isBusy ? null : () => _assignDriver(driver['id']),
                          style: ElevatedButton.styleFrom(backgroundColor: isBusy ? Colors.grey : AppColors.primary),
                          child: const Text('تعيين', style: TextStyle(color: Colors.white)),
                        ),
                      );
                    },
                  ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء', style: TextStyle(color: AppColors.textSecondaryLight)),
        ),
      ],
    );
  }
}
