import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Зависимость из дерева виджетов, если её прокинули провайдером, иначе — из DI.
///
/// Страницы получают зависимости через `RepositoryProvider` (его прокидывает
/// роутер), но экран можно собрать и без роутера — в тестах и превью. Тогда
/// провайдера в дереве нет, и берём глобальный экземпляр из контейнера.
T dependencyOr<T extends Object>(BuildContext context, T fallback) {
  try {
    return context.read<T>();
  } on ProviderNotFoundException {
    return fallback;
  }
}
