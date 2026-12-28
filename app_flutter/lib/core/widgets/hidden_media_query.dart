import 'package:flutter/widgets.dart';

import '../splash/service_splash.dart';

/// Не пускает перемены [MediaQuery] к экрану, которого не видно.
///
/// Вкладки и экраны под открытым живут в памяти, и каждый кадр выезда
/// клавиатуры перестраивал их все. Видимость — по [TickerMode]: его выключают
/// и скрытой вкладке, и перекрытому маршруту. Вернулись — экран сразу получает
/// текущие размеры, шрифт и отступы.
class HiddenMediaQuery extends StatefulWidget {
  const HiddenMediaQuery({super.key, required this.child});

  final Widget child;

  @override
  State<HiddenMediaQuery> createState() => _HiddenMediaQueryState();
}

class _HiddenMediaQueryState extends State<HiddenMediaQuery> {
  late MediaQueryData _shown;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final data = MediaQuery.of(context);
    // Экран под заставкой готовится к показу: ему нужны настоящие отступы.
    if (!_started ||
        TickerMode.valuesOf(context).enabled ||
        ServiceSplash.coversOf(context)) {
      _shown = data;
    }
    _started = true;
  }

  @override
  Widget build(BuildContext context) =>
      MediaQuery(data: _shown, child: widget.child);
}
