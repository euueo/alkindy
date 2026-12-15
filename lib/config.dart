class AppConfig {
  static const appName = 'Alkindy';
  static const schoolName = 'إعدادية الكندي للبنين';
  static const version = '1.0';
  static const maxLeaveDays = 7;

  // ---------- Firebase ----------
  static const apiKey = 'AIzaSyBbWdRpT3s31WGpS3jpcCaMe-bRCZqEZGs';
  static const dbUrl = 'https://space-36eae-default-rtdb.firebaseio.com';

  // ---------- EmailJS ----------
  static const emailJsServiceId = 'service_7hwhvnn';
  static const emailJsTemplateId = 'template_roz9lfd';
  static const emailJsPublicKey = 'VgC0YlW9zHl7oyEIV';

  static const devShowCode = false;

  static const authSecret = 'alkindy-change-this-secret-2026';

  static bool get mailConfigured => !emailJsServiceId.startsWith('YOUR_');
}
