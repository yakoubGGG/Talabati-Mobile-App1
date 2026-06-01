import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/glass_effect.dart';
import '../../../../core/providers/language_provider.dart';
import '../../../auth/data/auth_repository.dart';
import '../../../auth/domain/user_model.dart';

class CustomerProfileScreen extends ConsumerStatefulWidget {
  const CustomerProfileScreen({super.key});

  @override
  ConsumerState<CustomerProfileScreen> createState() => _CustomerProfileScreenState();
}

class _CustomerProfileScreenState extends ConsumerState<CustomerProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _addressController;
  
  bool _isLoading = true;
  bool _isSaving = false;
  UserModel? _user;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _phoneController = TextEditingController();
    _addressController = TextEditingController();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final firebaseUser = ref.read(authStateProvider).value;
    if (firebaseUser != null) {
      final user = await ref.read(authRepositoryProvider).getUserData(firebaseUser.uid);
      if (user != null) {
        setState(() {
          _user = user;
          _nameController.text = user.name;
          _phoneController.text = user.phone;
          _addressController.text = user.address;
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _isSaving = true);
    
    try {
      final firebaseUser = ref.read(authStateProvider).value;
      if (firebaseUser != null) {
        await ref.read(authRepositoryProvider).updateUserData(
          firebaseUser.uid,
          {
            'name': _nameController.text.trim(),
            'phone': _phoneController.text.trim(),
            'address': _addressController.text.trim(),
          },
        );
        
        if (mounted) {
          final lang = ref.read(languageProvider);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(lang == 'ar' ? 'تم حفظ التغييرات' : 'Profile updated successfully')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lang = ref.watch(languageProvider);
    final isAr = lang == 'ar';

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(isAr ? 'الملف الشخصي' : 'Profile', style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        body: _isLoading 
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Avatar placeholder
                      CircleAvatar(
                        radius: 50,
                        backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                        child: const Icon(Icons.person, size: 60, color: AppColors.primary),
                      ).animate().fade().scale(),
                      
                      const SizedBox(height: 16),
                      Text(
                        _user?.email ?? '',
                        style: TextStyle(color: isDark ? Colors.white54 : Colors.black54, fontSize: 16),
                      ),
                      
                      const SizedBox(height: 32),
                      
                      // Name
                      _buildTextField(
                        controller: _nameController,
                        label: isAr ? 'الاسم' : 'Name',
                        icon: Icons.person_outline,
                        isDark: isDark,
                      ).animate().fade(delay: 100.ms).slideY(),
                      
                      const SizedBox(height: 16),
                      
                      // Phone
                      _buildTextField(
                        controller: _phoneController,
                        label: isAr ? 'رقم الهاتف' : 'Phone Number',
                        icon: Icons.phone_outlined,
                        isDark: isDark,
                        keyboardType: TextInputType.phone,
                      ).animate().fade(delay: 200.ms).slideY(),
                      
                      const SizedBox(height: 16),
                      
                      // Address
                      _buildTextField(
                        controller: _addressController,
                        label: isAr ? 'عنوان التوصيل' : 'Delivery Address',
                        icon: Icons.location_on_outlined,
                        isDark: isDark,
                      ).animate().fade(delay: 300.ms).slideY(),
                      
                      const SizedBox(height: 32),
                      
                      // Save Button
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : _saveProfile,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          ),
                          child: _isSaving 
                              ? const CircularProgressIndicator(color: Colors.white)
                              : Text(
                                  isAr ? 'حفظ التغييرات' : 'Save Changes',
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                        ),
                      ).animate().fade(delay: 400.ms).slideY(),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required bool isDark,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return GlassEffect(
      borderRadius: BorderRadius.circular(20),
      opacity: isDark ? 0.05 : 0.8,
      blur: 15,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          style: TextStyle(color: isDark ? Colors.white : Colors.black),
          decoration: InputDecoration(
            labelText: label,
            labelStyle: TextStyle(color: isDark ? Colors.white54 : Colors.black54),
            prefixIcon: Icon(icon, color: AppColors.primary),
            border: InputBorder.none,
          ),
          validator: (value) => value == null || value.isEmpty ? 'مطلوب' : null,
        ),
      ),
    );
  }
}
