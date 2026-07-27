import 'package:flutter/material.dart';

class AppConstants {
  // App Information
  static const String appName = 'Mawoho Nurse';
  static const String appVersion = '1.0.0';
  static const String appDescription =
      'Workplace Vitals - Healthcare at your workplace';

  // Firebase Collections
  static const String collectionNurses = 'nurses';
  static const String collectionPatients = 'patients';
  static const String collectionVitals = 'vitals';
  static const String collectionNotifications = 'notifications';

  // Shared Preferences Keys
  static const String prefUserUid = 'user_uid';
  static const String prefUserEmail = 'user_email';
  static const String prefRememberMe = 'remember_me';
  static const String prefThemeMode = 'theme_mode';

  // Date Formats
  static const String dateFormat = 'yyyy-MM-dd';
  static const String dateTimeFormat = 'yyyy-MM-dd HH:mm:ss';
  static const String timeFormat = 'HH:mm';
  static const String displayDateFormat = 'MMM dd, yyyy';
  static const String displayDateTimeFormat = 'MMM dd, yyyy - hh:mm a';

  // Vital Ranges (Simplified reference)
  static const Map<String, Map<String, dynamic>> vitalRanges = {
    'temperature': {
      'min': 36.1,
      'max': 37.2,
      'unit': '°C',
      'normalMessage': 'Normal temperature range',
      'abnormalMessage': 'Temperature outside normal range',
    },
    'bloodSugar': {
      'min': 70,
      'max': 140,
      'unit': 'mg/dL',
      'normalMessage': 'Normal blood sugar range',
      'abnormalMessage': 'Blood sugar outside normal range',
    },
    'heartRate': {
      'min': 60,
      'max': 100,
      'unit': 'bpm',
      'normalMessage': 'Normal heart rate',
      'abnormalMessage': 'Heart rate outside normal range',
    },
    'oxygenSaturation': {
      'min': 95,
      'max': 100,
      'unit': '%',
      'normalMessage': 'Normal oxygen level',
      'abnormalMessage': 'Low oxygen level - requires attention',
    },
  };

  // App Colors
  static const Color primaryColor = Color(0xFF1E88E5);
  static const Color secondaryColor = Color(0xFF0D47A1);
  static const Color accentColor = Color(0xFF00ACC1);
  static const Color successColor = Color(0xFF4CAF50);
  static const Color warningColor = Color(0xFFFF9800);
  static const Color dangerColor = Color(0xFFF44336);
  static const Color infoColor = Color(0xFF2196F3);
  static const Color darkColor = Color(0xFF263238);
  static const Color lightColor = Color(0xFFF5F5F5);

  // Gradient Colors
  static const List<Color> primaryGradient = [
    Color(0xFF1E88E5),
    Color(0xFF0D47A1),
  ];

  static const List<Color> successGradient = [
    Color(0xFF4CAF50),
    Color(0xFF2E7D32),
  ];

  static const List<Color> warningGradient = [
    Color(0xFFFF9800),
    Color(0xFFE65100),
  ];

  // Spacing
  static const double spacingXS = 4.0;
  static const double spacingS = 8.0;
  static const double spacingM = 16.0;
  static const double spacingL = 24.0;
  static const double spacingXL = 32.0;
  static const double spacingXXL = 48.0;

  // Border Radius
  static const double radiusXS = 4.0;
  static const double radiusS = 8.0;
  static const double radiusM = 12.0;
  static const double radiusL = 16.0;
  static const double radiusXL = 24.0;
  static const double radiusXXL = 32.0;

  // Font Sizes
  static const double fontSizeXS = 10.0;
  static const double fontSizeS = 12.0;
  static const double fontSizeM = 14.0;
  static const double fontSizeL = 16.0;
  static const double fontSizeXL = 18.0;
  static const double fontSizeXXL = 20.0;
  static const double fontSizeH1 = 32.0;
  static const double fontSizeH2 = 28.0;
  static const double fontSizeH3 = 24.0;
  static const double fontSizeH4 = 20.0;

  // Animation Durations
  static const Duration animationFast = Duration(milliseconds: 200);
  static const Duration animationNormal = Duration(milliseconds: 400);
  static const Duration animationSlow = Duration(milliseconds: 600);
  static const Duration animationVerySlow = Duration(milliseconds: 800);

  // API Endpoints (if needed in future)
  static const String baseUrl = 'https://api.mawoho-nurse.com';
  static const String apiVersion = 'v1';

  // Error Messages
  static const String errorNetwork =
      'Network connection failed. Please check your internet connection.';
  static const String errorServer = 'Server error. Please try again later.';
  static const String errorAuth = 'Authentication failed. Please login again.';
  static const String errorInvalidData = 'Invalid data provided.';
  static const String errorNotFound = 'Data not found.';
  static const String errorPermission =
      'You don\'t have permission to perform this action.';

  // Success Messages
  static const String successLogin = 'Login successful!';
  static const String successRegister =
      'Registration successful! Please verify your email.';
  static const String successLogout = 'Logged out successfully.';
  static const String successSave = 'Data saved successfully.';
  static const String successUpdate = 'Data updated successfully.';
  static const String successDelete = 'Data deleted successfully.';

  // Validation Messages
  static const String validationRequired = 'This field is required';
  static const String validationEmail = 'Please enter a valid email address';
  static const String validationPhone = 'Please enter a valid phone number';
  static const String validationPasswordLength =
      'Password must be at least 6 characters';
  static const String validationPasswordMatch = 'Passwords do not match';
  static const String validationNumber = 'Please enter a valid number';
  static const String validationMinValue = 'Value must be greater than';
  static const String validationMaxValue = 'Value must be less than';
}

// Helper extension for context
extension ContextExtension on BuildContext {
  double get screenHeight => MediaQuery.of(this).size.height;
  double get screenWidth => MediaQuery.of(this).size.width;

  bool get isSmallScreen => screenWidth < 600;
  bool get isMediumScreen => screenWidth >= 600 && screenWidth < 1200;
  bool get isLargeScreen => screenWidth >= 1200;

  ThemeData get theme => Theme.of(this);
  TextTheme get textTheme => theme.textTheme;
  ColorScheme get colorScheme => theme.colorScheme;
}

// Helper extension for string
extension StringExtension on String {
  bool get isValidEmail {
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    return emailRegex.hasMatch(this);
  }

  bool get isValidPhone {
    final phoneRegex = RegExp(r'^\+?[0-9]{10,15}$');
    return phoneRegex.hasMatch(this);
  }

  bool get isValidPassword => length >= 6;

  String get capitalize {
    if (isEmpty) return this;
    return this[0].toUpperCase() + substring(1);
  }

  String get titleCase {
    if (isEmpty) return this;
    return split(' ').map((word) => word.capitalize).join(' ');
  }
}

// Helper extension for datetime
extension DateTimeExtension on DateTime {
  String formatDate() {
    return '$year-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
  }

  String formatDateTime() {
    return '${formatDate()} ${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }

  String get timeAgo {
    final difference = DateTime.now().difference(this);

    if (difference.inDays > 365) {
      return '${(difference.inDays / 365).floor()} year${(difference.inDays / 365).floor() > 1 ? 's' : ''} ago';
    }
    if (difference.inDays > 30) {
      return '${(difference.inDays / 30).floor()} month${(difference.inDays / 30).floor() > 1 ? 's' : ''} ago';
    }
    if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays > 1 ? 's' : ''} ago';
    }
    if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours > 1 ? 's' : ''} ago';
    }
    if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute${difference.inMinutes > 1 ? 's' : ''} ago';
    }
    return 'just now';
  }
}
