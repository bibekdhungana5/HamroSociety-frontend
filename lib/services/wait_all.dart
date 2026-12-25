import 'dart:async';

/// Runs calls together. Unlike `.wait`, it throws the real error, so screens can show its message.
Future<R> _unwrap<R>(Future<R> all) async {
  try {
    return await all;
  } on ParallelWaitError catch (e) {
    final errors = switch (e.errors) {
      (AsyncError? a, AsyncError? b) => [a, b],
      (AsyncError? a, AsyncError? b, AsyncError? c) => [a, b, c],
      (AsyncError? a, AsyncError? b, AsyncError? c, AsyncError? d, AsyncError? f, AsyncError? g) => [a, b, c, d, f, g],
      _ => <AsyncError?>[],
    };
    final first = errors.whereType<AsyncError>().firstOrNull;
    if (first == null) rethrow;
    Error.throwWithStackTrace(first.error, first.stackTrace);
  }
}

extension WaitAll2<A, B> on (Future<A>, Future<B>) {
  Future<(A, B)> get waitAll => _unwrap(wait);
}

extension WaitAll3<A, B, C> on (Future<A>, Future<B>, Future<C>) {
  Future<(A, B, C)> get waitAll => _unwrap(wait);
}

extension WaitAll6<A, B, C, D, E, F>
    on (Future<A>, Future<B>, Future<C>, Future<D>, Future<E>, Future<F>) {
  Future<(A, B, C, D, E, F)> get waitAll => _unwrap(wait);
}
