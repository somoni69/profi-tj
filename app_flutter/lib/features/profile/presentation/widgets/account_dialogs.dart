import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/glass/liquid_glass.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/session_gate.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';

/// Диалог смены имени. Закрывается, только когда сервер сохранил имя.
Future<void> showEditNameDialog(BuildContext context, String current) =>
    showGlassDialog<void>(
      context: context,
      builder: (_) => _EditNameDialog(initial: current),
    );

/// Удаление аккаунта. `true` — аккаунт удалён.
Future<bool> showDeleteAccountDialog(BuildContext context) async =>
    await showGlassDialog<bool>(
      context: context,
      // Случайный тап мимо не должен прятать идущее удаление.
      barrierDismissible: false,
      builder: (_) => const _DeleteAccountDialog(),
    ) ??
    false;

class _BusyIndicator extends StatelessWidget {
  const _BusyIndicator();

  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 20,
    height: 20,
    child: CircularProgressIndicator(strokeWidth: 2),
  );
}

/// Диалог владеет контроллером: dispose — после анимации закрытия.
class _EditNameDialog extends StatefulWidget {
  const _EditNameDialog({required this.initial});

  final String initial;

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  late final _controller = TextEditingController(text: widget.initial);
  bool _saving = false;
  String? _error;

  /// Сессия закончилась: из окна можно войти, имя останется в поле.
  bool _needsLogin = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    final name = _controller.text.trim();
    // Те же правила, что на сервере: номер в имени обходил бы платный контакт.
    if (name.length < 2 || RegExp(r'(\d\D*){5,}').hasMatch(name)) {
      setState(() => _error = l10n.nameInvalid);
      return;
    }
    if (name == widget.initial) {
      navigator.pop();
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
      _needsLogin = false;
    });
    final failure = await getIt<AuthCubit>().updateName(name);
    if (!mounted) return;
    if (failure == null) {
      // Окно могли закрыть, пока имя сохранялось: снимаем только его.
      if (ModalRoute.of(context)?.isCurrent ?? true) navigator.pop();
      return;
    }
    setState(() {
      _saving = false;
      _error = failure.localized(l10n);
      _needsLogin = isSessionFailure(failure);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      insetPadding: EdgeInsets.zero,
      scrollable: true,
      title: Text(l10n.editName),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const Key('edit_name_field'),
            controller: _controller,
            autofocus: true,
            maxLength: 120,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: l10n.nameLabel,
              errorText: _error,
              errorMaxLines: 4,
            ),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _submit(),
          ),
          if (_needsLogin)
            RetryAfterLogin(
              onLogin: () => setState(() {
                _needsLogin = false;
                _error = null;
              }),
              child: const ModalLogin(),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('edit_name_save'),
          onPressed: _saving ? null : _submit,
          child: _saving ? const _BusyIndicator() : Text(l10n.save),
        ),
      ],
    );
  }
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  bool _deleting = false;
  Failure? _error;

  Future<void> _delete() async {
    if (_deleting) return;
    final navigator = Navigator.of(context);
    setState(() {
      _deleting = true;
      _error = null;
    });
    final failure = await getIt<AuthCubit>().deleteAccount();
    if (!mounted) return;
    if (failure == null) {
      navigator.pop(true);
      return;
    }
    setState(() {
      _deleting = false;
      _error = failure;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final error = _error;
    return PopScope(
      canPop: !_deleting,
      child: AlertDialog(
        insetPadding: EdgeInsets.zero,
        scrollable: true,
        title: Text(l10n.deleteAccount),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.deleteAccountConfirm),
            if (error != null) ...[
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(
                  error.localized(l10n),
                  style: TextStyle(color: scheme.error),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: _deleting
                ? null
                : () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          OutlinedButton(
            key: const Key('confirm_delete_account'),
            style: OutlinedButton.styleFrom(
              foregroundColor: scheme.error,
              side: BorderSide(color: scheme.error),
            ),
            onPressed: _deleting ? null : _delete,
            child: _deleting
                ? const _BusyIndicator()
                : Text(error == null ? l10n.delete : l10n.retry),
          ),
        ],
      ),
    );
  }
}
