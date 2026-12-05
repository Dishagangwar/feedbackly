import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

sealed class RedirectEvent {
  const RedirectEvent();
}

class RedirectStarted extends RedirectEvent {
  const RedirectStarted();
}

class RedirectNow extends RedirectEvent {
  const RedirectNow();
}

class _Ticked extends RedirectEvent {
  const _Ticked();
}

/// Countdown on the thank-you screen. The state is the seconds left.
class RedirectBloc extends Bloc<RedirectEvent, int> {
  RedirectBloc({this.seconds = 5}) : super(seconds) {
    on<RedirectStarted>((event, emit) {
      _timer?.cancel();
      _timer = Timer.periodic(
        const Duration(seconds: 1),
        (_) => add(const _Ticked()),
      );
      emit(seconds);
    });
    on<_Ticked>((event, emit) {
      if (state > 0) emit(state - 1);
      if (state == 0) _timer?.cancel();
    });
    on<RedirectNow>((event, emit) {
      _timer?.cancel();
      emit(0);
    });
  }

  final int seconds;
  Timer? _timer;

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
