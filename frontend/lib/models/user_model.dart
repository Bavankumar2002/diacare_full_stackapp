// =============================================================================
// DiaCare - User Data Model
// =============================================================================

class UserModel {
  final int id;
  final String name;
  final String email;
  final String phone;
  final bool isPremium;
  final String subscriptionPlan;
  final String? premiumUntil;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.isPremium = false,
    this.subscriptionPlan = 'free',
    this.premiumUntil,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final rawPremium = json['is_premium'];
    final isPrem = rawPremium == true ||
        rawPremium == 1 ||
        rawPremium?.toString() == '1' ||
        json['subscription_plan']?.toString() == 'premium';
    return UserModel(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      isPremium: isPrem,
      subscriptionPlan: json['subscription_plan']?.toString() ?? (isPrem ? 'premium' : 'free'),
      premiumUntil: json['premium_until']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'is_premium': isPremium,
      'subscription_plan': subscriptionPlan,
      'premium_until': premiumUntil,
    };
  }
}
