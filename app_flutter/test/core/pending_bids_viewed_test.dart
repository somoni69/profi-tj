import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/features/orders/data/pending_bids_viewed.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late PendingBidsViewedQueue queue;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    queue = PendingBidsViewedQueue(prefs);
  });

  /// mark-стаб: запоминает вызовы, бросает Failure из [failures] по orderId.
  ({List<String> calls, Future<void> Function(String) mark}) stub(
    Map<String, Failure> failures,
  ) {
    final calls = <String>[];
    Future<void> mark(String orderId) async {
      calls.add(orderId);
      final failure = failures[orderId];
      if (failure != null) throw failure;
    }

    return (calls: calls, mark: mark);
  }

  test('enqueue сохраняет порядок и не дублирует', () async {
    await queue.enqueue('order-1');
    await queue.enqueue('order-2');
    await queue.enqueue('order-1');

    expect(queue.pending, ['order-1', 'order-2']);
  });

  test('flush успех: все доставлены, очередь пуста', () async {
    await queue.enqueue('order-1');
    await queue.enqueue('order-2');
    final s = stub({});

    await queue.flush(s.mark);

    expect(s.calls, ['order-1', 'order-2']);
    expect(queue.pending, isEmpty);
  });

  test('flush NotFound: мёртвая запись убрана, остальные доставлены', () async {
    await queue.enqueue('order-dead');
    await queue.enqueue('order-2');
    final s = stub({'order-dead': const NotFoundFailure()});

    await queue.flush(s.mark);

    expect(s.calls, ['order-dead', 'order-2']);
    expect(queue.pending, isEmpty);
  });

  test('flush Unauthorized: запись убрана (сессия мертва)', () async {
    await queue.enqueue('order-1');
    final s = stub({'order-1': const UnauthorizedFailure()});

    await queue.flush(s.mark);

    expect(queue.pending, isEmpty);
  });

  test('flush NetworkFailure: очередь цела, второй даже не пробуем', () async {
    await queue.enqueue('order-1');
    await queue.enqueue('order-2');
    final s = stub({'order-1': const NetworkFailure()});

    await queue.flush(s.mark);

    expect(s.calls, ['order-1']);
    expect(queue.pending, ['order-1', 'order-2']);
  });

  test('flush RateLimitFailure: запись остаётся, второй не пробуем', () async {
    await queue.enqueue('order-1');
    await queue.enqueue('order-2');
    final s = stub({'order-1': const RateLimitFailure()});

    await queue.flush(s.mark);

    expect(s.calls, ['order-1']);
    expect(queue.pending, ['order-1', 'order-2']);
  });

  test('flush ServerFailure: запись остаётся', () async {
    await queue.enqueue('order-1');
    final s = stub({'order-1': const ServerFailure(statusCode: 500)});

    await queue.flush(s.mark);

    expect(queue.pending, ['order-1']);
  });

  test(
    'flush не-Failure: завершается, очередь цела, второй не пробуем',
    () async {
      await queue.enqueue('order-1');
      await queue.enqueue('order-2');
      final calls = <String>[];

      await queue.flush((orderId) async {
        calls.add(orderId);
        throw StateError('boom');
      });

      expect(calls, ['order-1']);
      expect(queue.pending, ['order-1', 'order-2']);
    },
  );

  test('remove и clear', () async {
    await queue.enqueue('order-1');
    await queue.enqueue('order-2');

    await queue.remove('order-1');
    expect(queue.pending, ['order-2']);

    await queue.clear();
    expect(queue.pending, isEmpty);
  });
}
