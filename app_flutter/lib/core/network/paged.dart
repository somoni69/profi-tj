/// Страница коллекции контракта `{data, links, meta}` (api-contract.md
/// §Пагинация). Клиентский слой обязан сохранять meta — иначе списки
/// навсегда ограничены первой страницей (аудит H8).
class Page<T> {
  const Page({
    required this.items,
    this.hasMore = false,
    this.currentPage = 1,
  });

  final List<T> items;
  final bool hasMore;
  final int currentPage;
}

Page<T> pageFrom<T>(List<T> items, Map<String, dynamic>? meta) {
  final current = (meta?['current_page'] as num?)?.toInt() ?? 1;
  final last = (meta?['last_page'] as num?)?.toInt() ?? 1;
  return Page(items: items, hasMore: current < last, currentPage: current);
}