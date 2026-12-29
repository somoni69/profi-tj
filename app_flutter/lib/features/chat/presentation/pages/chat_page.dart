import 'dart:async';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/semantics.dart';

import '../../../../core/glass/liquid_glass.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/router/session_gate.dart';
import '../../../../core/utils/image_picker_service.dart';
import '../../../../core/utils/lost_photos.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../../core/utils/secure_screen.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../notifications/presentation/widgets/unread_selector.dart';
import '../../domain/chat_repository.dart';
import '../../domain/entities.dart';
import '../chat_dates.dart';
import '../chat_drafts.dart';
import '../cubit/chat_cubit.dart';
import '../widgets/photo_status_bar.dart';
import '../../../../core/widgets/photo_viewer.dart';

/// Экран чата: сообщения, ввод. Demo — локальное эхо.
class ChatPage extends StatelessWidget {
  const ChatPage({super.key, required this.chatId, this.title});

  final String chatId;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final userId = getIt<AuthCubit>().state.user?.id ?? '';
    final draft = ChatDrafts.current().of(chatId);
    return BlocProvider(
      create: (_) =>
          ChatCubit(getIt<ChatRepository>(), chatId, userId, draft: draft)
            ..load(),
      child: BlocListener<ChatCubit, ChatState>(
        // Чтение переписки отмечает её прочитанной на сервере.
        listenWhen: (previous, current) =>
            previous.loading && !current.loading && current.loadError == null,
        listener: (_, _) => unreadCounters()?.chatRead(chatId),
        // Из push имени собеседника нет, берём его из списка чатов.
        child: UnreadSelector<String?>(
          selector: (unread) => title ?? unread.chatTitles[chatId],
          builder: (_, title) => _ChatView(title: title, draft: draft),
        ),
      ),
    );
  }
}

class _ChatView extends StatefulWidget {
  const _ChatView({this.title, required this.draft});

  final String? title;
  final ChatDraft draft;

  @override
  State<_ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<_ChatView> with WidgetsBindingObserver {
  /// Черновик этой переписки: из него поле берёт набранное раньше.
  late final ChatDraft _draft = widget.draft;
  late final TextEditingController _controller;
  final _scrollController = ScrollController();

  /// id сообщений, которые уже показаны: история при перезагрузке не анимируется.
  final Set<String> _seenIds = {};

  /// id сообщений, которые сейчас «прилетают» (мы отправили их только что).
  final Set<String> _enteringIds = {};

  /// Пользователь нажал «Отправить» — ждём эхо сервера.
  bool _awaitingSent = false;
  String _pendingText = '';

  /// Текст, который вернулся в поле после сбоя. Если он всё-таки дошёл
  /// (потерялся только ответ), поле надо очистить, иначе его отправят снова.
  String? _unsentText;

  /// Высота панели ввода: три строки крупным шрифтом выше запаса по умолчанию
  /// и закрывали последнее сообщение.
  final _inputKey = GlobalKey();
  double _inputHeight = 0;

  /// Пока первая страница не прижата к низу, скролл вверх не догружает историю:
  /// список стартует с offset 0, и ложный «верх» запросил бы старые страницы.
  bool _readyForOlder = false;

  /// Запрос старой страницы уже ушёл — повтор с того же края не шлём.
  bool _olderInFlight = false;

  /// maxScrollExtent до вставки старых сообщений: после вставки возвращаем
  /// видимые пузыри на место, иначе список прыгает к началу истории.
  double? _anchorExtent;

  int _knownCount = 0;

  /// Сокетов у чата нет: без опроса ответ собеседника появлялся только после
  /// сворачивания приложения. 6 запросов в минуту — далеко от лимита API (60).
  static const _pollInterval = Duration(seconds: 10);

  /// Переписка затихла: опрашиваем реже, экран могли просто оставить открытым.
  static const _idlePollInterval = Duration(seconds: 30);
  static const _idleAfter = 12;
  int _quietPolls = 0;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _draft.restored);
    WidgetsBinding.instance.addObserver(this);
    _scrollController.addListener(_onScroll);
    SecureScreen.set(true);
    _startPolling();
    _measureInput();
    _notice;
    // Сообщение с прошлого экрана легло бы поверх поля ввода.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ScaffoldMessenger.of(context).hideCurrentSnackBar();
    });
    _draft.open = true;
    if (_draft.inFlight != null) {
      // Сообщение с прошлого раза ещё в пути: не дойдёт — вернём его в поле.
      _awaitingSent = true;
      _pendingText = _draft.text?.body ?? '';
    } else {
      _unsentText = _draft.text?.body;
      _draft.textInField = true;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SecureScreen.set(false);
    _poll?.cancel();
    _draft.typed = _controller.text;
    _draft.open = false;
    _reportLater();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  late final LateNotice _notice = LateNotice.of(context);

  /// Ушли, пока сообщение в пути. Не дойдёт — скажем: оно ждёт в переписке.
  void _reportLater() {
    final notice = _notice;
    final draft = _draft;
    draft.inFlight?.then((_) {
      // Переписку открыли снова: там об этом скажет сам экран.
      if (draft.open || draft.text == null && draft.photo == null) return;
      notice.failed((l10n) => l10n.send, const NetworkFailure());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    if (state != AppLifecycleState.resumed) {
      // В фоне не опрашиваем: батарея и трафик.
      _poll?.cancel();
      return;
    }
    context.read<ChatCubit>().refresh();
    _startPolling();
  }

  /// Клавиатура сжимает список снизу. Если читали конец переписки, остаёмся в
  /// конце: иначе сообщение, на которое отвечают, уходит под клавиатуру.
  @override
  void didChangeMetrics() {
    if (!mounted || !_readyForOlder || _olderInFlight) return;
    // Раскладка ещё прежняя — _nearBottom отвечает про состояние «до».
    if (_scrollController.hasClients && _nearBottom) _jumpToBottom();
  }

  void _startPolling() {
    _quietPolls = 0;
    _schedulePoll();
  }

  void _schedulePoll() {
    _poll?.cancel();
    _poll = Timer(
      _quietPolls < _idleAfter ? _pollInterval : _idlePollInterval,
      () {
        if (!mounted) return;
        _quietPolls++;
        // Без сессии спрашивать нечего: ждём, пока человек войдёт.
        if (!SessionGate.expiredOf(context)) {
          context.read<ChatCubit>().refresh();
        }
        _schedulePoll();
      },
    );
  }

  void _measureInput() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final height = _inputKey.currentContext?.size?.height ?? 0;
      if (height == _inputHeight) return;
      final stick = _readyForOlder && !_olderInFlight && _nearBottom;
      setState(() => _inputHeight = height);
      if (stick) _jumpToBottom();
    });
  }

  void _onScroll() {
    if (!_readyForOlder || _olderInFlight) return;
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels > 72) return;
    final cubit = context.read<ChatCubit>();
    if (!cubit.state.hasOlder ||
        cubit.state.loading ||
        cubit.state.loadingOlder) {
      return;
    }
    _olderInFlight = true;
    _anchorExtent = _scrollController.position.maxScrollExtent;
    cubit.loadOlder();
  }

  bool get _nearBottom {
    if (!_scrollController.hasClients) return true;
    final position = _scrollController.position;
    return position.maxScrollExtent - position.pixels < 96;
  }

  /// Переписка прижата к последнему сообщению.
  bool _stuckToBottom = false;

  /// Список ленивый и высоту непостроенных сообщений только прикидывает: один
  /// прыжок «в самый низ» не доезжал, и последнее сообщение оставалось под полем
  /// ввода. Поэтому, пока переписка прижата к низу, догоняем его при каждом
  /// уточнении высоты — и когда догрузилось фото тоже.
  bool _onListMetrics(Notification notification) {
    if (!_scrollController.hasClients) return false;
    switch (notification) {
      case UserScrollNotification(direction: ScrollDirection.idle):
        _stuckToBottom = _toBottom < 1;
      case UserScrollNotification():
        _stuckToBottom = false;
      case ScrollMetricsNotification() || ScrollEndNotification()
          when _stuckToBottom &&
              !_olderInFlight &&
              _toBottom >= 1 &&
              !_scrollController.position.isScrollingNotifier.value:
        _jumpToBottom();
    }
    return false;
  }

  double get _toBottom {
    final position = _scrollController.position;
    return position.maxScrollExtent - position.pixels;
  }

  void _jumpToBottom() {
    _stuckToBottom = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      _readyForOlder = true;
    });
  }

  void _animateToBottom() {
    _stuckToBottom = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final end = _scrollController.position.maxScrollExtent;
      if (AppMotion.disabled(context)) {
        _scrollController.jumpTo(end);
        return;
      }
      _scrollController.animateTo(
        end,
        duration: AppMotion.standard,
        curve: AppMotion.enter,
      );
    });
  }

  void _restoreAfterOlder() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_scrollController.hasClients && _anchorExtent != null) {
        final delta =
            _scrollController.position.maxScrollExtent - _anchorExtent!;
        if (delta > 0) {
          final target = _scrollController.position.pixels + delta;
          _scrollController.jumpTo(
            target.clamp(0, _scrollController.position.maxScrollExtent),
          );
        }
      }
      _anchorExtent = null;
      _olderInFlight = false;
    });
  }

  void _send() {
    final cubit = context.read<ChatCubit>();
    if (cubit.state.sending) return;
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    // Эхо сервера появится в списке — именно его и покажем с анимацией.
    _awaitingSent = true;
    _pendingText = text;
    _startPolling();
    cubit.send(text);
    _controller.clear();
  }

  /// Фото из галереи: уже сжато сервисом пикера (≤300 КБ). Набранный текст
  /// уходит подписью к фото; без текста — просто фото. При сбое отправки фото
  /// с подписью остаётся в полосе над полем: повтор — одним нажатием.
  Future<void> _sendPhoto() async {
    final cubit = context.read<ChatCubit>();
    if (cubit.state.sending) return;
    final String? path;
    try {
      path = await getIt<LostPhotos>().track(
        PhotoTarget.chat,
        () => getIt<ImagePickerService>().pick(ImageSource.gallery),
        owner: getIt<AuthCubit>().state.user?.id,
        data: {'id': cubit.chatId, 'title': ?widget.title},
      );
    } on Failure catch (failure) {
      if (mounted) _showError(failure);
      return;
    }
    if (path == null || !mounted) return;
    final text = _controller.text.trim();
    // Пока открывался выбор фото, могло уйти другое сообщение: тогда фото
    // ждёт — текст в поле остаётся, пользователь отправит его следом.
    if (cubit.state.sending) return;
    // Эхо сервера появится в списке — именно его и покажем с анимацией.
    _awaitingSent = true;
    _pendingText = '';
    _startPolling();
    cubit.send(text, attachmentPath: path);
    _controller.clear();
  }

  void _retryPhoto() {
    final cubit = context.read<ChatCubit>();
    _awaitingSent = true;
    _pendingText = '';
    _photoCaption = cubit.state.failedPhoto?.body ?? '';
    cubit.retryPhoto();
  }

  /// Подпись к фото, которое отправляют повторно. Самого снимка может уже не
  /// быть: тогда подпись возвращается в поле.
  String _photoCaption = '';

  /// Ошибку показываем над полем ввода: снекбар поверх него на несколько секунд
  /// закрывал и поле, и кнопки. Высоту берём после кадра — вместе с ошибкой
  /// может появиться полоса неотправленного фото.
  void _showError(Failure failure) {
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (!mounted) return;
        showAppSnackBar(
          context,
          failure.localized(context.l10n),
          bottomInset: _inputKey.currentContext?.size?.height ?? 0,
        );
      })
      ..ensureVisualUpdate();
  }

  /// Вернуть неотправленный текст в поле. Набранное, пока он уходил, не
  /// теряем: ставим следом.
  void _restoreText() {
    if (_pendingText.isEmpty) return;
    _draft.textInField = true;
    final typed = _controller.text;
    final text = typed.trim().isEmpty ? _pendingText : '$_pendingText\n$typed';
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    _pendingText = '';
  }

  /// Сообщение, которое считали неотправленным, нашлось в переписке.
  void _dropDeliveredText(ChatState state) {
    final unsent = _unsentText;
    _unsentText = state.failedText?.body;
    if (unsent == null || state.failedText != null || state.sending) return;
    if (_controller.text.trim() == unsent) _controller.clear();
  }

  /// Отмечаем новые сообщения: с движением появляется то, что пришло в конец
  /// открытой переписки, — своё и собеседника. Первая загрузка и догрузка
  /// истории вверх показываются как есть.
  void _trackNewMessage(BuildContext context, ChatState state) {
    final messages = state.messages;
    final lastSeen = messages.lastIndexWhere((m) => _seenIds.contains(m.id));
    final fresh = messages
        .skip(lastSeen + 1)
        .map((m) => (m.id, m.senderId))
        .toList();
    _seenIds.addAll(messages.map((m) => m.id));
    if (fresh.isEmpty) return;
    final me = context.read<ChatCubit>().currentUserId;
    final sent = _awaitingSent && fresh.any((m) => m.$2 == me);
    if (sent) _awaitingSent = false;
    // Знакомых сообщений нет — это открытие чата, а не ответ. Исключение —
    // первое сообщение, отправленное в пустой чат.
    if (lastSeen < 0 && !sent) return;
    if (!mounted) return;
    setState(() {
      _enteringIds.addAll(fresh.map((m) => m.$1));
    });
  }

  /// Появление закончилось — снимаем обёртку, чтобы анимация не повторялась.
  void _finishEnter(String id) {
    if (!mounted || !_enteringIds.contains(id)) return;
    setState(() {
      _enteringIds.remove(id);
    });
  }

  /// Список сообщений. Вынесен отдельным методом: переключатель состояния
  /// не должен тянуть за собой глубокую вложенность разметки.
  Widget _messagesList(
    BuildContext context,
    ChatState state,
    ChatCubit cubit,
    String locale,
  ) {
    final olderHeader = state.loadingOlder;
    return ListView.builder(
      key: const ValueKey('chat-content'),
      controller: _scrollController,
      // Нижний запас — чтобы последнее сообщение не пряталось за стеклом ввода.
      padding: EdgeInsets.fromLTRB(16, 16, 16, math.max(96, _inputHeight + 16)),
      itemCount: state.messages.length + (olderHeader ? 1 : 0),
      itemBuilder: (context, index) {
        if (olderHeader && index == 0) {
          return const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Center(
              child: BusyIndicator(size: 18),
            ),
          );
        }
        final position = olderHeader ? index - 1 : index;
        final messages = state.messages;
        final message = messages[position];
        final previous = position == 0 ? null : messages[position - 1];
        final next = position + 1 == messages.length
            ? null
            : messages[position + 1];
        final bubble = _bubble(
          context,
          message,
          mine: message.senderId == cubit.currentUserId,
          // «Хвостик» — у последнего сообщения подряд.
          tail: next == null || !_joined(message, next),
        );
        // Новое сообщение вырастает из своего угла: своё — справа снизу, ответ
        // собеседника — слева.
        final shown = _enteringIds.contains(message.id)
            ? _MessageEnter(
                key: ValueKey('enter_${message.id}'),
                mine: message.senderId == cubit.currentUserId,
                onEnd: () => _finishEnter(message.id),
                child: bubble,
              )
            : bubble;
        if (previous == null ||
            !sameChatDay(previous.createdAt, message.createdAt)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.only(
                  top: previous == null ? 0 : 24,
                  bottom: 12,
                ),
                child: Semantics(
                  container: true,
                  header: true,
                  // Center, а не текст во всю ширину: контраст меряется по
                  // рамке текста, и на широком экране в ней был один фон.
                  child: Center(
                    child: Text(
                      chatDay(message.createdAt, context.l10n, locale),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
              shown,
            ],
          );
        }
        return Padding(
          padding: EdgeInsets.only(top: _joined(previous, message) ? 4 : 12),
          child: shown,
        );
      },
    );
  }

  /// Сообщения одного человека подряд стоят плотнее и читаются одной репликой.
  static bool _joined(ChatMessage a, ChatMessage b) =>
      a.senderId == b.senderId &&
      sameChatDay(a.createdAt, b.createdAt) &&
      b.createdAt.difference(a.createdAt).inMinutes < 5;

  static const double _photoWidth = 200;

  Widget _bubble(
    BuildContext context,
    ChatMessage message, {
    required bool mine,
    required bool tail,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final attachmentUrl = message.attachmentUrl;
    final hasPhoto = attachmentUrl != null && attachmentUrl.isNotEmpty;
    final body = Text(
      message.body,
      style: TextStyle(color: mine ? scheme.onPrimary : scheme.onSurface),
    );
    final time = Text(
      chatTime(message.createdAt),
      textAlign: TextAlign.end,
      style: theme.textTheme.labelSmall?.copyWith(
        fontWeight: FontWeight.w500,
        // Цвет сразу смешан с пузырём: полупрозрачный текст не проверить на
        // контраст.
        color: mine
            ? Color.alphaBlend(
                scheme.onPrimary.withValues(alpha: 0.85),
                scheme.primary,
              )
            : scheme.onSurfaceVariant,
      ),
    );
    Widget photoStub(Widget child) => Container(
      width: _photoWidth,
      height: 140,
      color: scheme.surfaceContainerHighest,
      child: Center(child: child),
    );
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      // Чьё сообщение, видно по стороне и цвету — TalkBack говорит это.
      child: Semantics(
        container: true,
        label: mine ? context.l10n.chatMine : widget.title,
        child: Container(
          padding: hasPhoto
              ? const EdgeInsets.all(4)
              : const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.75,
          ),
          decoration: BoxDecoration(
            // Как у карточек: серый пузырь сливался с серым фоном экрана.
            color: mine ? scheme.primary : scheme.surfaceContainerLowest,
            border: mine ? null : Border.all(color: scheme.outlineVariant),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(!mine && tail ? 4 : 16),
              bottomRight: Radius.circular(mine && tail ? 4 : 16),
            ),
          ),
          child: hasPhoto
              ? SizedBox(
                  width: _photoWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        button: true,
                        image: true,
                        label: context.l10n.photoMessage,
                        child: GestureDetector(
                          onTap: () =>
                              PhotoViewer.open(context, [attachmentUrl]),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            // Длинный скриншот не занимает весь экран: целиком
                            // он открывается по нажатию.
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 280),
                              child: CachedNetworkImage(
                                imageUrl: attachmentUrl,
                                width: _photoWidth,
                                fit: BoxFit.cover,
                                // Под ширину показа: на экране 2x это 400 px, а
                                // не 480, на треть меньше памяти на снимок.
                                memCacheWidth: math.min(
                                  480,
                                  (_photoWidth *
                                          MediaQuery.devicePixelRatioOf(
                                            context,
                                          ))
                                      .ceil(),
                                ),
                                placeholder: (context, url) =>
                                    photoStub(const BusyIndicator(size: 18)),
                                errorWidget: (context, url, error) => photoStub(
                                  Icon(
                                    Icons.broken_image_outlined,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (message.body.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                          child: body,
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
                        child: time,
                      ),
                    ],
                  ),
                )
              // Короткое сообщение и время — в одной строке, длинное — время
              // под текстом справа.
              : Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: 8,
                  runSpacing: 4,
                  children: [if (message.body.isNotEmpty) body, time],
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).languageCode;
    final cubit = context.read<ChatCubit>();
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassAppBar(title: Text(widget.title ?? l10n.chatsTitle)),
      body: Stack(
        children: [
          Positioned.fill(
            // Builder: высоту шапки в padding добавляет Scaffold, снаружи его
            // первые сообщения оказывались под шапкой.
            child: Builder(
              builder: (context) => Column(
                children: [
                  // Отступ под стеклянную шапку: сообщения уходят ровно под её
                  // край, а не обрываются чуть ниже.
                  SizedBox(height: LiquidGlassInsets.top(context)),
                  Expanded(
                    child: NotificationListener<Notification>(
                    onNotification: _onListMetrics,
                    child: MediaQuery.removePadding(
                      context: context,
                      removeTop: true,
                      child: BlocConsumer<ChatCubit, ChatState>(
                        listener: (context, state) {
                          final grew = state.messages.length > _knownCount;
                          final finishedOlder =
                              _olderInFlight && !state.loadingOlder;
                          _knownCount = state.messages.length;
                          if (state.error != null) {
                            if (state.error is PhotoLostFailure) {
                              _pendingText = _photoCaption;
                            }
                            // Отправка не удалась — возвращаем набранный текст.
                            if (_awaitingSent) _restoreText();
                            _awaitingSent = false;
                            _showError(state.error!);
                          }
                          _dropDeliveredText(state);
                          // Собеседник пишет — снова опрашиваем часто.
                          if (grew) _quietPolls = 0;
                          if (finishedOlder) {
                            _restoreAfterOlder();
                          } else if (!state.loading && state.error == null) {
                            if (!_readyForOlder) {
                              _jumpToBottom();
                            } else if (grew && _nearBottom) {
                              _animateToBottom();
                            }
                          }
                          _trackNewMessage(context, state);
                        },
                        builder: (context, state) {
                          // Смена состояния (спиннер → переписка) — плавным затуханием.
                          // Пустой чат и ошибка стоят над полем ввода: с
                          // клавиатурой оно закрывало текст и «Повторить».
                          return Padding(
                            padding: EdgeInsets.only(
                              bottom: state.messages.isEmpty ? _inputHeight : 0,
                            ),
                            child: AppStateSwitcher(
                              child: state.loading
                                  ? const LoadingView(
                                      key: ValueKey('chat-loading'),
                                      shape: SkeletonShape.messages,
                                    )
                                  : state.messages.isEmpty &&
                                        state.loadError != null
                                  ? ErrorView(
                                      key: const ValueKey('chat-error'),
                                      failure: state.loadError!,
                                      onRetry: cubit.load,
                                    )
                                  : state.messages.isEmpty
                                  ? EmptyView(
                                      key: const ValueKey('chat-empty'),
                                      message: l10n.chatEmpty,
                                      icon: Icons.chat_bubble_outline,
                                    )
                                  : _messagesList(context, state, cubit, locale),
                            ),
                          );
                        },
                      ),
                    ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Стеклянная панель ввода поверх переписки.
          Positioned(
            left: 16,
            right: 16,
            bottom: 0,
            child: NotificationListener<SizeChangedLayoutNotification>(
              onNotification: (_) {
                _measureInput();
                return true;
              },
              child: SizeChangedLayoutNotifier(
                child: SafeArea(
                  key: _inputKey,
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        BlocBuilder<ChatCubit, ChatState>(
                          buildWhen: (previous, current) =>
                              previous.sending != current.sending ||
                              previous.sendingPhoto != current.sendingPhoto ||
                              previous.failedPhoto != current.failedPhoto,
                          builder: (context, state) => PhotoStatusBar(
                            state: state,
                            onRetry: _retryPhoto,
                            onDiscard: cubit.discardPhoto,
                          ),
                        ),
                        // Пока сообщение уходит, кнопки заблокированы: повторный тап
                        // не должен выглядеть как принятый.
                        BlocSelector<ChatCubit, ChatState, bool>(
                          selector: (state) => state.sending,
                          builder: (context, sending) => Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: LiquidGlassSurface(
                                  // Заливка сплошная и рисует её сама капсула:
                                  // фон поля стоял в ней серым прямоугольником.
                                  // Blur под сплошной заливкой не нужен.
                                  sigma: 0,
                                  tint: LiquidGlassTokens.fill(
                                    Theme.of(context).colorScheme,
                                    solid: true,
                                  ),
                                  borderRadius: BorderRadius.circular(28),
                                  padding: const EdgeInsets.fromLTRB(
                                    12,
                                    4,
                                    4,
                                    4,
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Expanded(
                                        child: Semantics(
                                          container: true,
                                          sortKey: const OrdinalSortKey(0),
                                          child: TextField(
                                            key: const Key('chat_input_field'),
                                            controller: _controller,
                                            maxLength: 2000,
                                            maxLines: 3,
                                            minLines: 1,
                                            decoration: InputDecoration(
                                              hintText: l10n.messageHint,
                                              hintMaxLines: 1,
                                              counterText: '',
                                              filled: false,
                                              // Рамку рисует стекло вокруг:
                                              // вторая внутри съедала ширину.
                                              contentPadding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 12,
                                                  ),
                                              border: InputBorder.none,
                                              enabledBorder: InputBorder.none,
                                              focusedBorder: InputBorder.none,
                                            ),
                                            onSubmitted: (_) => _send(),
                                          ),
                                        ),
                                      ),
                                      // Скрепка внутри капсулы: полю остаётся
                                      // место, а красная кнопка в ряду одна.
                                      // Порядок для TalkBack: поле, фото,
                                      // отправка.
                                      Semantics(
                                        container: true,
                                        sortKey: const OrdinalSortKey(1),
                                        child: IconButton(
                                          key: const Key('chat_attach_button'),
                                          tooltip: l10n.attachPhoto,
                                          icon: const Icon(Icons.attach_file),
                                          onPressed: sending
                                              ? null
                                              : _sendPhoto,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Semantics(
                                sortKey: const OrdinalSortKey(2),
                                child: LiquidGlassFab(
                                key: const Key('chat_send_button'),
                                onPressed: _send,
                                icon: Icons.send,
                                semanticLabel: l10n.send,
                                enabled: !sending,
                              ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Появление нового сообщения: прозрачность, сдвиг снизу и рост из угла.
///
/// Цель — подтвердить действие пользователя («сообщение ушло») и показать, чей
/// это ответ. Одноразовая: по окончании анимации родитель убирает
/// обёртку, поэтому при прокрутке история не переигрывается.
class _MessageEnter extends StatefulWidget {
  const _MessageEnter({
    super.key,
    required this.child,
    required this.mine,
    required this.onEnd,
  });

  final Widget child;
  final bool mine;
  final VoidCallback onEnd;

  @override
  State<_MessageEnter> createState() => _MessageEnterState();
}

class _MessageEnterState extends State<_MessageEnter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.standard,
  );

  /// Анимация появления уже запущена — повторно не переигрываем.
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener(_handleStatus);
  }

  void _handleStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    // Отложенно: onEnd зовёт setState у родителя, во время build это нельзя.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onEnd();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Системное «уменьшение движения» — показываем сразу.
    if (AppMotion.disabled(context)) {
      _controller.value = 1;
      return;
    }
    // Запускаем один раз: смена темы или локали не должна переигрывать
    // появление сообщения.
    if (_started) return;
    _started = true;
    _controller.forward();
  }

  @override
  void dispose() {
    _controller
      ..removeStatusListener(_handleStatus)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = AppMotion.enter.transform(_controller.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, AppMotion.blockOffsetPx * (1 - t)),
            child: Transform.scale(
              scale: 0.92 + 0.08 * t,
              alignment: widget.mine
                  ? Alignment.bottomRight
                  : Alignment.bottomLeft,
              child: child,
            ),
          ),
        );
      },
    );
  }
}
