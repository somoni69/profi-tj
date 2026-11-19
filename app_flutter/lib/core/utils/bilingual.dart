/// Сущности с двуязычными именами (name_ru / name_tg из API).
mixin BilingualNames {
  String get nameRu;
  String get nameTg;

  String nameFor(String locale) => locale == 'tg' ? nameTg : nameRu;
}