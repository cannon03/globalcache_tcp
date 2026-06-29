import 'package:globalcache_tcp/src/connection/connection_mode.dart';
import 'package:globalcache_tcp/src/connection/gc_connection.dart';
import 'package:globalcache_tcp/src/connection/request_dispatcher.dart';
import 'package:globalcache_tcp/src/protocol/product_family.dart';
import 'package:globalcache_tcp/src/transport/line_codec.dart';

import 'fakes/fake_tcp_transport.dart';

/// Carriage-return suffix per Unified TCP API §4.1.
const cr = '\r';

/// Appends [cr] to [line] for wire-format assertions.
String withCr(String line) => '$line$cr';

/// Shared [LineCodec] instance for tests.
const testCodec = LineCodec();

/// Builds a connected [GcConnection] over [transport].
Future<GcConnection> openConnection(
  FakeTcpTransport transport, {
  String host = '192.168.1.70',
  ConnectionMode mode = ConnectionMode.persistent,
}) async {
  final connection = GcConnection(
    transport: transport,
    host: host,
    mode: mode,
  );
  await connection.open();
  return connection;
}

/// Builds a started [RequestDispatcher] over [connection].
RequestDispatcher openDispatcher(
  GcConnection connection, {
  ProductFamily? family,
}) {
  final dispatcher = RequestDispatcher(connection, family: family);
  dispatcher.start();
  return dispatcher;
}

/// Golden transcript: one request line and expected response line(s).
class GoldenTranscript {
  const GoldenTranscript({
    required this.request,
    required this.responses,
    this.description,
  });

  final String request;
  final List<String> responses;
  final String? description;
}

/// Asserts [serialize()] matches [expected] for command builders.
void expectCommand(String actual, String expected) {
  if (actual != expected) {
    throw TestFailure('Expected command "$expected", got "$actual"');
  }
}

/// Lightweight test failure without importing flutter.
class TestFailure implements Exception {
  TestFailure(this.message);
  final String message;

  @override
  String toString() => message;
}
