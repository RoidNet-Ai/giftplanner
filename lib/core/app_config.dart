/// Contact and store links, in one place.
class AppConfig {
  AppConfig._();

  static const String supportEmail = 'info@roidnet.com';
  static const String website = 'https://roidnet.com';
  static const String privacyUrl = 'https://roidnet.com/links/app-privacy.html';
  static const String termsUrl = 'https://roidnet.com/links/app-terms.html';

  // Syrian WhatsApp number, never shown as text in the UI.
  static const String _whatsappNumber = '963933025098';

  static String whatsappUrl({required bool arabic, required String appName}) {
    final message = arabic
        ? 'السلام عليكم، أنا قادم من تطبيق $appName وأرغب في الاستفسار عن خدمات تطوير التطبيقات المخصصة.'
        : 'Hello, I need help with the $appName app.';
    return 'https://wa.me/$_whatsappNumber?text=${Uri.encodeComponent(message)}';
  }

  static String get emailUrl =>
      'mailto:$supportEmail?subject=${Uri.encodeComponent('Gift Budget Planner support')}';
}
