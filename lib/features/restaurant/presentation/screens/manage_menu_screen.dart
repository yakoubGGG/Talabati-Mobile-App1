import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:dio/dio.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/glass_effect.dart';
import '../../data/restaurant_repository.dart';
import '../../domain/menu_item_model.dart';
import '../../../auth/data/auth_repository.dart';

final menuItemsProvider = StreamProvider.family<List<MenuItemModel>, String>((ref, restaurantId) {
  return ref.watch(restaurantRepositoryProvider).getMenuItems(restaurantId);
});

class ManageMenuScreen extends ConsumerStatefulWidget {
  const ManageMenuScreen({super.key});

  @override
  ConsumerState<ManageMenuScreen> createState() => _ManageMenuScreenState();
}

class _ManageMenuScreenState extends ConsumerState<ManageMenuScreen> {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user = ref.watch(authStateProvider).value;
    
    if (user == null) return const Center(child: CircularProgressIndicator());

    final menuItemsAsync = ref.watch(menuItemsProvider(user.uid));

    return Scaffold(
      body: Stack(
        children: [
          // Background Glow
          Positioned(
            top: 200,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [AppColors.orangeGlow, Colors.transparent],
                  stops: [0.1, 1.0],
                ),
              ),
            ),
          ),
          
          menuItemsAsync.when(
            data: (items) {
              if (items.isEmpty) {
                return Center(
                  child: Text(
                    'لا توجد أصناف حالياً',
                    style: TextStyle(color: isDark ? Colors.white54 : Colors.black54, fontSize: 18),
                  ),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.all(16).copyWith(bottom: 100),
                itemCount: items.length, 
                itemBuilder: (context, index) {
                  final item = items[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: GlassEffect(
                      borderRadius: BorderRadius.circular(20),
                      opacity: isDark ? 0.05 : 0.3,
                      blur: 15,
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(12),
                        leading: Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: item.imageUrl.isNotEmpty 
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: Image.network(item.imageUrl, fit: BoxFit.cover),
                                )
                              : const Icon(Icons.fastfood, color: AppColors.primaryLight),
                        ),
                        title: Text(
                          item.name,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '${item.price} د.ج  •  ${item.category}',
                            style: TextStyle(color: AppColors.accentRating, fontWeight: FontWeight.bold),
                          ),
                        ),
                        trailing: Container(
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            icon: const Icon(Icons.edit, color: AppColors.primary),
                            onPressed: () {},
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(child: Text('Error: $err')),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          _showAddOfferModal(context, user.uid);
        },
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add_photo_alternate, color: Colors.white),
        label: const Text('أضف صنف جديد', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  void _showAddOfferModal(BuildContext context, String restaurantId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _AddItemBottomSheet(restaurantId: restaurantId);
      },
    );
  }
}

class _AddItemBottomSheet extends ConsumerStatefulWidget {
  final String restaurantId;
  const _AddItemBottomSheet({required this.restaurantId});

  @override
  ConsumerState<_AddItemBottomSheet> createState() => _AddItemBottomSheetState();
}

class _AddItemBottomSheetState extends ConsumerState<_AddItemBottomSheet> {
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  String _selectedCategory = 'بيتزا';
  final List<String> _categories = ['بيتزا', 'حلا', 'كيك', 'صحي', 'مشروبات', 'عام'];
  
  File? _imageFile;
  bool _isUploading = false;
  String? _errorMessage;

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (pickedFile != null) {
      setState(() {
        _imageFile = File(pickedFile.path);
      });
    }
  }

  Future<void> _saveItem() async {
    if (_nameController.text.isEmpty || _priceController.text.isEmpty) {
      setState(() {
        _errorMessage = 'يرجى إدخال الحقول المطلوبة (الاسم والسعر)';
      });
      return;
    }

    setState(() {
      _isUploading = true;
      _errorMessage = null;
    });

    try {
      String imageUrl = '';
      if (_imageFile != null) {
        // Upload to Cloudinary instead of Firebase Storage
        final dio = Dio();
        final formData = FormData.fromMap({
          'file': await MultipartFile.fromFile(_imageFile!.path),
          'upload_preset': 'flutter_upload',
        });

        final response = await dio.post(
          'https://api.cloudinary.com/v1_1/doctmxlxb/image/upload',
          data: formData,
        );

        if (response.statusCode == 200 || response.statusCode == 201) {
          imageUrl = response.data['secure_url'];
        } else {
          throw Exception('Failed to upload image. Status code: ${response.statusCode}');
        }
      }

      final newItem = MenuItemModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        restaurantId: widget.restaurantId,
        name: _nameController.text.trim(),
        price: double.tryParse(_priceController.text.trim()) ?? 0.0,
        imageUrl: imageUrl,
        category: _selectedCategory,
      );

      await ref.read(restaurantRepositoryProvider).addMenuItem(newItem);
      
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      setState(() {
        _errorMessage = "حدث خطأ أثناء الرفع: ${e.toString()}";
        _isUploading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GlassEffect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      opacity: isDark ? 0.2 : 0.8,
      blur: 25,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 24,
          right: 24,
          top: 32,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'إضافة صنف جديد (Add Item)',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 24),
              
              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
                ),

              // Image Upload Section
              GestureDetector(
                onTap: _isUploading ? null : _pickImage,
                child: Container(
                  height: 150,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 2, style: BorderStyle.solid),
                    borderRadius: BorderRadius.circular(20),
                    image: _imageFile != null
                        ? DecorationImage(image: FileImage(_imageFile!), fit: BoxFit.cover)
                        : null,
                  ),
                  child: _imageFile == null
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.cloud_upload_outlined, size: 40, color: AppColors.primaryLight),
                            const SizedBox(height: 12),
                            Text('اضغط لرفع صورة للأكلة', style: TextStyle(color: isDark ? Colors.white70 : Colors.black54)),
                          ],
                        )
                      : null,
                ),
              ),
              
              const SizedBox(height: 24),
              _buildTextField(context, 'اسم الأكلة (Item Name)', false, _nameController),
              const SizedBox(height: 16),
              _buildTextField(context, 'السعر (د.ج)', true, _priceController),
              const SizedBox(height: 16),
              
              // Category Dropdown
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedCategory,
                    dropdownColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                    style: TextStyle(color: isDark ? Colors.white : Colors.black, fontSize: 16),
                    icon: const Icon(Icons.arrow_drop_down, color: AppColors.primary),
                    items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                    onChanged: _isUploading ? null : (val) {
                      if (val != null) setState(() => _selectedCategory = val);
                    },
                  ),
                ),
              ),

              const SizedBox(height: 32),
              
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isUploading ? null : _saveItem,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _isUploading
                      ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('حفظ في المنيو', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(BuildContext context, String label, bool isNumber, TextEditingController controller) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(16),
      ),
      child: TextField(
        controller: controller,
        enabled: !_isUploading,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        style: TextStyle(color: isDark ? Colors.white : Colors.black),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
      ),
    );
  }
}
