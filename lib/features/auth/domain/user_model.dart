enum UserRole { customer, restaurantOwner, driver }

class UserModel {
  final String id;
  final String email;
  final String name;
  final String phone;
  final String address;
  final String fcmToken;
  final UserRole role;
  final String restaurantName;

  UserModel({
    required this.id,
    required this.email,
    required this.name,
    required this.phone,
    this.address = '',
    this.fcmToken = '',
    required this.role,
    this.restaurantName = '',
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      name: json['name'] as String? ?? 'User',
      phone: json['phone'] as String? ?? '',
      address: json['address'] as String? ?? '',
      fcmToken: json['fcmToken'] as String? ?? '',
      role: UserRole.values.firstWhere(
        (e) => e.name == json['role'],
        orElse: () => UserRole.customer,
      ),
      restaurantName: json['restaurantName'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'phone': phone,
      'address': address,
      'fcmToken': fcmToken,
      'role': role.name,
      'restaurantName': restaurantName,
    };
  }

  UserModel copyWith({
    String? id,
    String? email,
    String? name,
    String? phone,
    String? address,
    String? fcmToken,
    UserRole? role,
    String? restaurantName,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      fcmToken: fcmToken ?? this.fcmToken,
      role: role ?? this.role,
      restaurantName: restaurantName ?? this.restaurantName,
    );
  }
}
