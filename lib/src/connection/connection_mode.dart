/// TCP connection persistence mode (§3).
enum ConnectionMode {
  /// Connect, send one request, receive response, disconnect.
  momentary,

  /// Keep the socket open for multiple requests and streamed responses.
  persistent,
}
