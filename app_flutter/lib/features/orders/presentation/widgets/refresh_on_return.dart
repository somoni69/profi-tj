import 'package:flutter/widgets.dart';

import '../../../../core/splash/service_splash.dart';

/// Зовёт [onReturn], когда экран снова становится видимым: вернулись на
/// вкладку или закрыли экран поверх неё.
///
/// Вкладки живут постоянно, и без этого отклик, отправленный из ленты, не
/// появлялся в «Моих откликах», а остаток откликов оставался прежним. Скрытые
/// вкладки и перекрытые маршруты Flutter отключает через [TickerMode]: по
/// нему и видно возвращение. Диалоги и шторки экран не перекрывают.
class RefreshOnReturn extends StatefulWidget {
  const RefreshOnReturn({
    super.key,
    required this.onReturn,
    required this.child,
  });

  final VoidCallback onReturn;
  final Widget child;

  static final ValueNotifier<int> _requests = ValueNotifier(0);

  /// Обновить экран, который уже перед глазами: на него пришли по уведомлению,
  /// и возвращения, по которому он обновился бы сам, не было.
  static void refreshVisible() => _requests.value++;

  @override
  State<RefreshOnReturn> createState() => _RefreshOnReturnState();
}

class _RefreshOnReturnState extends State<RefreshOnReturn> {
  bool? _visible;

  @override
  void initState() {
    super.initState();
    RefreshOnReturn._requests.addListener(_onRequest);
  }

  @override
  void dispose() {
    RefreshOnReturn._requests.removeListener(_onRequest);
    super.dispose();
  }

  void _onRequest() {
    if (_visible ?? false) widget.onReturn();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Открылась заставка — это не возвращение: экран под ней только что
    // загрузился, и лента уходила на сервер дважды за запуск.
    final visible =
        TickerMode.valuesOf(context).enabled || ServiceSplash.coversOf(context);
    final returned = _visible == false && visible;
    _visible = visible;
    if (!returned) return;
    // Обновление меняет состояние кубита — не посреди сборки кадра.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onReturn();
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
