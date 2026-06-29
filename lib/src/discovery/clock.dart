/// Injectable time source for discovery stale detection.
abstract class Clock {
  DateTime now();
}

/// Wall-clock implementation of [Clock].
class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}
