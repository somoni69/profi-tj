import 'package:flutter/material.dart';

/// Точка «есть непрочитанное». Графит, а не красный: красный в бренде занят
/// главным действием. Текст для скринридера даёт тот, кто точку ставит.
class UnreadDot extends StatelessWidget {
  const UnreadDot({super.key});

  static const double size = 9;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.onSurface,
      shape: BoxShape.circle,
    ),
  );
}
