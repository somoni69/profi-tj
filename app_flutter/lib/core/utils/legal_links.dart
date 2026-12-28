import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/l10n.dart';
import '../widgets/common_widgets.dart';

/// Сайт сервиса. Другой адрес: --dart-define=SITE_URL=https://...
const String siteUrl = String.fromEnvironment(
  'SITE_URL',
  defaultValue: 'https://profi-tj-web.vercel.app',
);

/// Политика конфиденциальности. Отдельной страницы условий на сайте нет.
Future<void> openPrivacyPolicy(BuildContext context) async {
  var opened = false;
  try {
    opened = await launchUrl(
      Uri.parse('$siteUrl/privacy'),
      mode: LaunchMode.externalApplication,
    );
  } on PlatformException {
    // Браузера нет: ниже скажем, что ссылка не открылась.
  }
  if (!opened && context.mounted) {
    showAppSnackBar(context, context.l10n.linkOpenFailed);
  }
}
