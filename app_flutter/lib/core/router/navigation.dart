import 'package:go_router/go_router.dart';

/// Уйти с текущего экрана на [target], не теряя путь «назад».
///
/// `go` заменяет весь стек, и системное «назад» закрывало приложение.
void leaveTo(GoRouter router, String target) {
  final matches = router.routerDelegate.currentConfiguration.matches;
  final below = matches.length > 1
      ? matches[matches.length - 2].matchedLocation
      : null;
  if (below == Uri.parse(target).path) {
    // Целевой экран уже под текущим (вход открыт с него) — просто вернуться.
    router.pop();
  } else if (target.startsWith('/home/')) {
    // Вкладки — корень приложения, «назад» отсюда закрывает его штатно.
    router.go(target);
  } else if (router.canPop()) {
    router.pushReplacement(target);
  } else {
    router.go('/home/main');
    router.push(target);
  }
}
