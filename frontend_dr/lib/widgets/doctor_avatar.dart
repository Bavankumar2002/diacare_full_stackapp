import 'package:flutter/material.dart';
import '../core/api_service.dart';
import '../core/constants.dart';

class DoctorAvatarWidget extends StatelessWidget {
  final String name;
  final String profilePhoto;
  final double radius;
  final Color? backgroundColor;
  final Color? textColor;

  const DoctorAvatarWidget({
    super.key,
    required this.name,
    required this.profilePhoto,
    this.radius = 28,
    this.backgroundColor,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final cleanPhoto = profilePhoto.trim();
    final cleanBase = DoctorApiService().baseUrl.replaceAll(RegExp(r'/+$'), '');
    final photoUrl = cleanPhoto.isNotEmpty ? '$cleanBase/$cleanPhoto' : null;
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'D';

    return CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor ?? DoctorConstants.primaryTealLight,
      child: photoUrl != null
          ? ClipOval(
              child: Image.network(
                photoUrl,
                width: radius * 2,
                height: radius * 2,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Text(
                  initial,
                  style: TextStyle(
                    fontSize: radius * 0.82,
                    fontWeight: FontWeight.bold,
                    color: textColor ?? DoctorConstants.primaryTealDark,
                  ),
                ),
              ),
            )
          : Text(
              initial,
              style: TextStyle(
                fontSize: radius * 0.82,
                fontWeight: FontWeight.bold,
                color: textColor ?? DoctorConstants.primaryTealDark,
              ),
            ),
    );
  }
}
