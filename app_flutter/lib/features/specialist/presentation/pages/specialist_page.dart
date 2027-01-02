import 'package:flutter/material.dart';

import '../../../../core/glass/liquid_glass.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/a11y/large_text.dart';
import '../../../../core/di/context_dependency.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/utils/labels.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../catalog/domain/catalog_repository.dart';
import '../../../catalog/domain/entities.dart';
import '../../../chat/domain/chat_repository.dart';
import '../../../../core/widgets/photo_viewer.dart';
import '../../domain/entities.dart';
import '../../domain/specialist_repository.dart';
import '../cubit/specialist_profile_cubit.dart';

/// Публичная анкета мастера: bio, услуги, портфолио, отзывы. Guest-доступ.
class SpecialistPage extends StatelessWidget {
  const SpecialistPage({super.key, required this.specialistId});

  final String specialistId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          SpecialistProfileCubit(getIt<SpecialistRepository>(), specialistId)
            ..load(),
      child: _SpecialistView(specialistId: specialistId),
    );
  }
}

class _SpecialistView extends StatefulWidget {
  const _SpecialistView({required this.specialistId});

  final String specialistId;

  @override
  State<_SpecialistView> createState() => _SpecialistViewState();
}

class _SpecialistViewState extends State<_SpecialistView> {
  /// Один future на экран: в build каждый rebuild слал бы новый запрос каталога.
  late final Future<List<Category>> _categories =
      getIt<CatalogRepository>().categories();

  bool _requireAuth(BuildContext context) {
    if (getIt<AuthCubit>().state.isAuthenticated) return true;
    context.push(
      '/auth?returnTo=${Uri.encodeComponent('/specialist/${widget.specialistId}')}',
    );
    return false;
  }

  /// Чат уже открывается: второй тап открыл бы его дважды.
  bool _openingChat = false;

  Future<void> _writeMessage(BuildContext context, String name) async {
    if (_openingChat || !_requireAuth(context)) return;
    setState(() => _openingChat = true);
    final l10n = context.l10n;
    try {
      final chatId = await dependencyOr<ChatRepository>(
        context,
        getIt<ChatRepository>(),
      ).openWithSpecialist(widget.specialistId);
      if (context.mounted) {
        context.push(
          '/chat/$chatId?title=${Uri.encodeComponent(name)}',
        );
      }
    } on Failure catch (failure) {
      if (context.mounted) {
        showAppSnackBar(context, failure.localized(l10n));
      }
    } finally {
      if (mounted) {
        setState(() => _openingChat = false);
      } else {
        _openingChat = false;
      }
    }
  }

  /// Заказ бесплатный: мастера откликнутся сами. Категорию подставляем, когда она одна.
  void _createOrder(BuildContext context, SpecialistCard card) {
    final categories = {for (final s in card.services) s.categoryId};
    context.push(
      categories.length == 1
          ? '/order/create?categoryId=${categories.single}'
          : '/order/create',
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).languageCode;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassAppBar(
        title: Text(l10n.specialistsTitle),
        actions: [
          IconButton(
            key: const Key('report_specialist_button'),
            tooltip: l10n.reportAction,
            icon: const Icon(Icons.flag_outlined),
            onPressed: () {
              // Жалоба доступна гостю: POST /reports public (AGENTS.md п.8).
              context.push('/report/user/${widget.specialistId}');
            },
          ),
        ],
      ),
      body: BlocListener<SpecialistProfileCubit, SpecialistProfileState>(
        listenWhen: (previous, current) =>
            current.reviewsError != null &&
            current.reviewsError != previous.reviewsError,
        listener: (context, state) {
          showAppSnackBar(context, state.reviewsError!.localized(l10n));
        },
        child: BlocBuilder<SpecialistProfileCubit, SpecialistProfileState>(
        builder: (context, state) {
          if (state.loading) {
            return const AppStateSwitcher(
              child: LoadingView(
                key: ValueKey('specialist-loading'),
                shape: SkeletonShape.details,
              ),
            );
          }
          if (state.error != null) {
            return AppStateSwitcher(
              child: ErrorView(
                key: const ValueKey('specialist-error'),
                failure: state.error!,
                onRetry: () => context.read<SpecialistProfileCubit>().load(),
              ),
            );
          }
          final profile = state.profile!;
          final card = profile.card;
          final scheme = Theme.of(context).colorScheme;
          // Смена состояния (спиннер → анкета) — плавным перекрёстным
          // затуханием, а не скачком.
          return AppStateSwitcher(
            child: CustomScrollView(
              key: const ValueKey('specialist-content'),
              slivers: [
                SliverPadding(
                  padding: LiquidGlassInsets.content(context),
                  sliver: SliverMainAxisGroup(
                    slivers: [
                      SliverList(
                        delegate: SliverChildListDelegate([
                Row(
                  children: [
                    AppAvatar(name: card.name, url: card.avatarUrl, radius: 32),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          WholeWordsText(
                            card.name,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          RatingRow(
                            rating: card.ratingAvg,
                            reviewsCount: card.reviewsCount,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Чип оставляет вокруг себя место под нажатие (48), а здесь он
                // не нажимается: между рядами зияла пустота.
                Theme(
                  data: Theme.of(context).copyWith(
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (card.isVerifiedPassport) const PassportBadge(),
                    LabelChip(
                      card.isAvailable
                          ? l10n.availableNow
                          : l10n.notAvailable,
                      // Значок доступности меняется плавно — индикация состояния.
                      avatar: AppStateSwitcher(
                        child: Icon(
                          card.isAvailable
                              ? Icons.check_circle
                              : Icons.pause_circle,
                          key: ValueKey(card.isAvailable),
                          size: 16,
                          color: card.isAvailable ? scheme.tertiary : null,
                        ),
                      ),
                    ),
                    LabelChip(l10n.experienceYears(card.experienceYears)),
                    LabelChip(l10n.completedOrders(card.completedOrdersCount)),
                  ],
                  ),
                ),
                if (card.bio.trim().isNotEmpty) ...[
                  SectionTitle(l10n.aboutSpecialist),
                  Text(card.bio),
                ],
                if (card.services.isNotEmpty) SectionTitle(l10n.servicesTitle),
                FutureBuilder<List<Category>>(
                  future: _categories,
                  builder: (context, snapshot) {
                    final flat = flattenCategories(snapshot.data ?? const []);
                    // Крупный шрифт или узкий экран: цена справа рвала
                    // название услуги.
                    final priceBelow =
                        context.largeText ||
                        MediaQuery.sizeOf(context).width < 360;
                    return Column(
                      children: [
                        for (final service in card.services)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: WholeWordsText(
                              flat
                                      .where((c) => c.id == service.categoryId)
                                      .firstOrNull
                                      ?.nameFor(locale) ??
                                  // Каталог ещё грузится или недоступен:
                                  // внутренний код услуги людям не показываем.
                                  '…',
                            ),
                            subtitle: Text(
                              priceBelow
                                  ? '${l10n.priceFrom(formatSomoni(service.priceFrom))}'
                                        ' ${priceUnitLabel(l10n, service.priceUnit)}'
                                  : priceUnitLabel(l10n, service.priceUnit),
                            ),
                            // Без своего стиля ListTile рисует цену мелкой
                            // серой подписью (11).
                            trailing: priceBelow
                                ? null
                                : Text(
                                    l10n.priceFrom(
                                      formatSomoni(service.priceFrom),
                                    ),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                          ),
                      ],
                    );
                  },
                ),
                if (profile.portfolio.isNotEmpty) ...[
                  SectionTitle(l10n.portfolioTitle),
                  GridView.count(
                    // Иначе сетка сама добавляет высоту шапки: над работами
                    // зияла пустота.
                    padding: EdgeInsets.zero,
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    children: [
                      for (final (index, photo) in profile.portfolio.indexed)
                        PhotoThumbnail(
                          key: Key('portfolio_photo_$index'),
                          sources: [for (final p in profile.portfolio) p.url],
                          index: index,
                          child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: AppNetworkImage(
                            url: photo.url,
                            logicalWidth: 110,
                          ),
                          ),
                        ),
                    ],
                  ),
                ],
                SectionTitle(l10n.reviewsTitle),
                if (state.visibleReviews().isEmpty)
                  Text(
                    l10n.noReviews,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                        ]),
                      ),
                      if (state.visibleReviews().isNotEmpty)
                        SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final review = state.visibleReviews()[index];
                              return Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.star,
                                            size: 16,
                                            color: scheme.secondary,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            '${review.rating}',
                                            semanticsLabel: l10n.ratingLabel(
                                              '${review.rating}',
                                            ),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(child: Text(
                                            review.clientName ?? '',
                                            textAlign: TextAlign.end,
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall,
                                          )),
                                        ],
                                      ),
                                      if (review.comment != null) ...[
                                        const SizedBox(height: 8),
                                        Text(review.comment!),
                                      ],
                                      const SizedBox(height: 8),
                                      Text(
                                        formatDate(review.createdAt, locale),
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                            childCount: state.visibleReviews().length,
                          ),
                        ),
                      SliverList(
                        delegate: SliverChildListDelegate([
                if (state.reviewsHasMore ||
                    (state.reviewsPage == 0 &&
                        card.reviewsCount > state.visibleReviews().length))
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      key: const Key('specialist_reviews_more'),
                      onPressed: state.loadingReviews
                          ? null
                          : () => context
                              .read<SpecialistProfileCubit>()
                              .loadMoreReviews(),
                      child: state.loadingReviews
                          ? const BusyIndicator(size: 18)
                          : Text(l10n.loadMore),
                    ),
                  ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  key: const Key('specialist_create_order_button'),
                  onPressed: () => _createOrder(context, card),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.createOrder),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const Key('write_message_button'),
                  onPressed: _openingChat
                      ? null
                      : () => _writeMessage(context, card.name),
                  icon: _openingChat
                      ? const BusyIndicator(size: 18)
                      : const Icon(Icons.chat_bubble_outline),
                  label: Text(l10n.writeMessage),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.specialistOrderHint,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 24 + LiquidGlassInsets.notice),
                        ]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
        ),
      ),
    );
  }
}
