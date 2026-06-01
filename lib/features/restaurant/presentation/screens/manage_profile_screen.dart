import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:dio/dio.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/glass_effect.dart';
import '../../data/restaurant_repository.dart';
import '../../domain/restaurant_model.dart';
import '../../../auth/data/auth_repository.dart';
import '../../../../core/providers/language_provider.dart';

final singleRestaurantProvider = FutureProvider.family<RestaurantModel?, String>((ref, userId) {
  return ref.watch(restaurantRepositoryProvider).getRestaurantById(userId);
});

class ManageProfileScreen extends ConsumerStatefulWidget {
  const ManageProfileScreen({super.key});

  @override
  ConsumerState<ManageProfileScreen> createState() => _ManageProfileScreenState();
}

class _ManageProfileScreenState extends ConsumerState<ManageProfileScreen> {
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  String? _currentImageUrl;
  File? _newImageFile;
  bool _isUploading = false;
  String? _errorMessage;
  RestaurantModel? _initialModel;
  bool _initialized = false;

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (pickedFile != null) {
      setState(() {
        _newImageFile = File(pickedFile.path);
      });
    }
  }

  Future<void> _saveProfile(RestaurantModel? original) async {
    if (_nameController.text.trim().isEmpty) {
      setState(() => _errorMessage = 'الرجاء إدخال اسم المطعم');
      return;
    }

    setState(() {
      _isUploading = true;
      _errorMessage = null;
    });

    try {
      String finalImageUrl = _currentImageUrl ?? '';

      if (_newImageFile != null) {
        final dio = Dio();
        final formData = FormData.fromMap({
          'file': await MultipartFile.fromFile(_newImageFile!.path),
          'upload_preset': 'flutter_upload',
        });

        final response = await dio.post(
          'https://api.cloudinary.com/v1_1/doctmxlxb/image/upload',
          data: formData,
        );

        if (response.statusCode == 200 || response.statusCode == 201) {
          finalImageUrl = response.data['secure_url'];
        } else {
          throw Exception('فشل في رفع الصورة');
        }
      }

      final updatedModel = RestaurantModel(
        id: original?.id ?? ref.read(authStateProvider).value!.uid,
        ownerId: original?.ownerId ?? ref.read(authStateProvider).value!.uid,
        name: _nameController.text.trim(),
        description: _descController.text.trim(),
        imageUrl: finalImageUrl,
        rating: original?.rating ?? 0.0,
        ratingCount: original?.ratingCount ?? 0,
        latitude: original?.latitude ?? 0.0,
        longitude: original?.longitude ?? 0.0,
      );

      await ref.read(restaurantRepositoryProvider).createOrUpdateRestaurant(updatedModel);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم الحفظ بنجاح!')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isUploading = false;
          _errorMessage = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user = ref.watch(authStateProvider).value;
    final lang = ref.watch(languageProvider);
    final isAr = lang == 'ar';

    if (user == null) {
      return Scaffold(body: Center(child: Text('غير مسجل')));
    }

    final restaurantAsync = ref.watch(singleRestaurantProvider(user.uid));

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(isAr ? 'تعديل بروفايل المطعم' : 'Edit Restaurant Profile', style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
        ),
        body: restaurantAsync.when(
          data: (restaurant) {
            if (!_initialized) {
              if (restaurant != null) {
                _initialModel = restaurant;
                _nameController.text = restaurant.name;
                _descController.text = restaurant.description;
                _currentImageUrl = restaurant.imageUrl;
              }
              _initialized = true;
            }

            return Stack(
              children: [
                Positioned(
                  top: 50,
                  right: -50,
                  child: Container(
                    width: 250,
                    height: 250,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [AppColors.orangeGlow, Colors.transparent],
                        stops: [0.1, 1.0],
                      ),
                    ),
                  ),
                ),
                SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: GestureDetector(
                          onTap: _isUploading ? null : _pickImage,
                          child: Container(
                            width: 150,
                            height: 150,
                            decoration: BoxDecoration(
                              color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05),
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.primary, width: 2),
                              image: _newImageFile != null
                                  ? DecorationImage(image: FileImage(_newImageFile!), fit: BoxFit.cover)
                                  : (_currentImageUrl != null && _currentImageUrl!.isNotEmpty
                                      ? DecorationImage(image: NetworkImage(_currentImageUrl!), fit: BoxFit.cover)
                                      : null),
                            ),
                            child: (_newImageFile == null && (_currentImageUrl == null || _currentImageUrl!.isEmpty))
                                ? const Center(child: Icon(Icons.camera_alt, size: 50, color: AppColors.primaryLight))
                                : null,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: Text(
                          isAr ? 'تغيير صورة المطعم' : 'Change Restaurant Image',
                          style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(height: 48),

                      GlassEffect(
                        borderRadius: BorderRadius.circular(20),
                        opacity: isDark ? 0.05 : 0.8,
                        blur: 15,
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(isAr ? 'اسم المطعم:' : 'Restaurant Name:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _nameController,
                                enabled: !_isUploading,
                                decoration: InputDecoration(
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(isAr ? 'وصف المطعم:' : 'Restaurant Description:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _descController,
                                enabled: !_isUploading,
                                maxLines: 3,
                                decoration: InputDecoration(
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                  contentPadding: const EdgeInsets.all(16),
                                ),
                              ),
                              const SizedBox(height: 24),
                              
                              if (_errorMessage != null)
                                Text(_errorMessage!, style: const TextStyle(color: Colors.red)),

                              const SizedBox(height: 16),
                              SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: ElevatedButton(
                                  onPressed: _isUploading ? null : () => _saveProfile(restaurant),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  ),
                                  child: _isUploading 
                                      ? const CircularProgressIndicator(color: Colors.white)
                                      : Text(isAr ? 'حفظ التغييرات' : 'Save Changes', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
          error: (err, stack) => Center(child: Text('Error: $err')),
        ),
      ),
    );
  }
}
