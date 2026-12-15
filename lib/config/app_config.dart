class AppConfig {
  static const String appName = 'Rootie';
  static const String storeName = 'House of Rooties';
  static const String groupPrefix = 'RTE';
  static const String deliveryArea = 'Bandar Lampung';
  static const String operatingHours = '07:00-21:00';
  static const String mascot = 'roti';
  static const String tagline = 'Home of sweet little things';
  static const String apiKey = 'moL@-2026';

  static String get categoryPrefix => '${groupPrefix.toLowerCase()}-';
  static String get skuPrefix => '$groupPrefix-';
}
