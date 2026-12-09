import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities.dart';
import '../../domain/specialist_repository.dart';

class SpecialistProfileState extends Equatable {
  const SpecialistProfileState({
    this.loading = true,
    this.profile,
    this.error,
    this.reviews = const [],
    this.reviewsPage = 0,
    this.reviewsHasMore = false,
    this.loadingReviews = false,
    this.reviewsError,
  });

  final bool loading;
  final SpecialistProfile? profile;
  final Failure? error;

  /// Отзывы со страниц GET /reviews. Пока [reviewsPage] == 0, экран
  /// показывает встроенные в профиль (последние).
  final List<Review> reviews;
  final int reviewsPage;
  final bool reviewsHasMore;
  final bool loadingReviews;
  final Failure? reviewsError;

  List<Review> visibleReviews() {
    final embedded = profile?.reviews ?? const <Review>[];
    return reviewsPage == 0 ? embedded : reviews;
  }

  SpecialistProfileState copyWith({
    bool? loading,
    SpecialistProfile? profile,
    Failure? error,
    List<Review>? reviews,
    int? reviewsPage,
    bool? reviewsHasMore,
    bool? loadingReviews,
    Failure? reviewsError,
  }) =>
      SpecialistProfileState(
        loading: loading ?? this.loading,
        profile: profile ?? this.profile,
        error: error,
        reviews: reviews ?? this.reviews,
        reviewsPage: reviewsPage ?? this.reviewsPage,
        reviewsHasMore: reviewsHasMore ?? this.reviewsHasMore,
        loadingReviews: loadingReviews ?? this.loadingReviews,
        reviewsError: reviewsError,
      );

  @override
  List<Object?> get props => [
        loading,
        profile,
        error,
        reviews,
        reviewsPage,
        reviewsHasMore,
        loadingReviews,
        reviewsError,
      ];
}

class SpecialistProfileCubit extends Cubit<SpecialistProfileState> {
  SpecialistProfileCubit(this._repository, this.specialistId)
      : super(const SpecialistProfileState());

  final SpecialistRepository _repository;
  final String specialistId;

  Future<void> load() async {
    emit(state.copyWith(loading: true));
    try {
      final profile = await _repository.byId(specialistId);
      if (isClosed) return;
      emit(state.copyWith(
        loading: false,
        profile: profile,
        reviews: const [],
        reviewsPage: 0,
        reviewsHasMore: false,
        loadingReviews: false,
      ));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(loading: false, error: failure));
    }
  }

  /// Следующая страница отзывов. Первая подгрузка запрашивает page 1 и
  /// дополняет уже показанные в профиле, не затирая их.
  Future<void> loadMoreReviews() async {
    final profile = state.profile;
    if (profile == null || state.loadingReviews) return;
    if (state.reviewsPage > 0 && !state.reviewsHasMore) return;
    final nextPage = state.reviewsPage == 0 ? 1 : state.reviewsPage + 1;
    emit(state.copyWith(loadingReviews: true));
    try {
      final page = await _repository.reviews(specialistId, page: nextPage);
      if (isClosed) return;
      final current = state.visibleReviews();
      final seen = current.map((review) => review.id).toSet();
      emit(state.copyWith(
        loadingReviews: false,
        reviews: [
          ...current,
          for (final review in page.items)
            if (!seen.contains(review.id)) review,
        ],
        reviewsPage: page.currentPage,
        reviewsHasMore: page.hasMore,
      ));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(loadingReviews: false, reviewsError: failure));
    }
  }
}