import 'dart:async';

import 'tcp_transport.dart';

/// Line-oriented TCP transport for the Unified TCP API on port 4998 (§2, §4.1).
abstract class GcTransport {
  bool get isConnected;

  /// Opens the TCP connection to [host]:[port].
  Future<void> connect(String host, {int port = 4998});

  /// Incoming complete lines (without trailing CR).
  Stream<String> get lines;

  /// Sends a single line, appending carriage return.
  void writeLine(String line);

  /// Closes the connection and releases resources.
  Future<void> close();
}

/// Creates a platform TCP transport backed by [dart:io].
GcTransport createTcpTransport() => TcpTransport();
