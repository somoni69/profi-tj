import 'package:go_router/go_router.dart';

/// Уйти с текущего экрана на [target], не теряя путь «назад».
///
/// `go` заменяет весь стек, и системное «назад» закрывало приложение.
///
/// Стек правим списком маршрутов, а не через `router.pop()`: pop идёт через
/// Navigator, а тот до следующего кадра держит прежние записи. После входа
/// GoRouter успевал их пересоздать, pop убирал уже несуществующую запись, и
/// вместо черновика заказа снова открывался экран телефона.
void leaveTo(GoRouter router, String target) {
  final current = router.routerDelegate.currentConfiguration;
  var rest = _withoutTop(current);
  // Двойное нажатие открывает вход дважды: второй экран тоже лишний.
  while (rest.isNotEmpty && rest.matches.last.matchedLocation == '/auth') {
    rest = _withoutTop(rest);
  }

  if (target.startsWith('/home/')) {
    // Вкладки — корень приложения, «назад» отсюда закрывает его штатно.
    router.go(target);
  } else if (rest.isEmpty) {
    router.go('/home/main');
    router.push(target);
  } else {
    router.restore(rest);
    // Целевой экран уже под текущим (вход открыт с него) — он и остаётся.
    if (rest.matches.last.matchedLocation != Uri.parse(target).path) {
      router.push(target);
    }
  }

  // Экраны убраны не через pop, поэтому future их push завершаем сами.
  for (final match in current.matches.whereType<ImperativeRouteMatch>()) {
    if (!rest.matches.contains(match) && !match.completer.isCompleted) {
      match.complete();
    }
  }
}

/// Адрес верхнего экрана вместе с параметрами.
String currentLocation(GoRouter router) {
  final configuration = router.routerDelegate.currentConfiguration;
  final top = configuration.matches.last;
  return top is ImperativeRouteMatch
      ? top.matches.uri.toString()
      : configuration.uri.toString();
}

RouteMatchList _withoutTop(RouteMatchList list) =>
    list.remove(list.matches.last);
