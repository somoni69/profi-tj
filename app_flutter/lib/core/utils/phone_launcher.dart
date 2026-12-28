import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/l10n.dart';
import '../widgets/common_widgets.dart';

/// Звонок по номеру через системный dialer (tel:).
Future<void> callPhone(BuildContext context, String phone) async {
  final uri = Uri(scheme: 'tel', path: phone);
  final bool ok;
  try {
    ok = await launchUrl(uri);
  } on PlatformException {
    // На планшете без телефона звонить нечем.
    if (context.mounted) showAppSnackBar(context, context.l10n.callFailed);
    return;
  }
  if (!ok && context.mounted) {
    showAppSnackBar(context, context.l10n.callFailed);
  }
}