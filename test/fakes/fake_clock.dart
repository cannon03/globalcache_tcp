import 'package:globalcache_tcp/src/discovery/clock.dart';

/// Controllable clock for unit tests.
class FakeClock implements Clock {
  FakeClock([DateTime? initial]) : _now = initial ?? DateTime(2020, 1, 1);

  DateTime _now;

  @override
  DateTime now() => _now;

  /// Advances the fake clock by [duration].
  void advance(Duration duration) {
    _now = _now.add(duration);
  }

  /// Sets the fake clock to an absolute [time].
  void set(DateTime time) {
    _now = time;
  }
}
