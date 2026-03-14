import 'package:flutter/material.dart';

class BrandingConfig {
  /// The name of the Company building or managing the portal.
  static const String companyName = 'Abiss Associates';

  /// The name of the Client.
  static const String clientName = 'Kaduna State Government';

  /// The specific name of the Project.
  static const String projectName = 'Reaching Out Of School Children Project';

  /// Relative URLs for the logos.
  static const String companyLogoUrl = 'assets/logos/companylogo.png';
  static const String clientLogoUrl = 'assets/logos/clientlogo.png';
  static const String projectLogoUrl = 'assets/logos/projectlogo.png';

  /// The primary thematic color used throughout the app.
  static const MaterialColor primarySwatch = Colors.amber;

  /// The primary accent color for buttons and highlights.
  static const Color primaryColor = Colors.amber;

  /// The secondary accent color.
  static const Color secondaryColor = Colors.orangeAccent;

  /// The gradient used for the logo and primary buttons.
  static const List<Color> primaryGradient = [Color(0xFFFFB75E), Color(0xFFED8F03)];
  
  /// The gradient shadow color for primary buttons.
  static Color primaryGradientShadow = const Color(0xFFED8F03).withOpacity(0.4);
}
