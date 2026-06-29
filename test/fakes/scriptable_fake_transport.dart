import 'fake_tcp_transport.dart';

/// Rule invoked when an outgoing command matches.
typedef ScriptRuleHandler = Object? Function(String command);

/// A [FakeTcpTransport] that auto-responds to written commands via rules.
///
/// Rules are checked in registration order. The first matching rule wins.
/// [Object] responses may be:
/// - `String` — single response line
/// - `Iterable<String>` — multiple response lines in order
/// - `ScriptRuleHandler` — dynamic handler (return value same as above)
/// - `null` — no automatic response
class ScriptableFakeTransport extends FakeTcpTransport {
  final List<_Rule> _rules = [];
  final Map<String, Object?> _exactRules = {};

  /// Registers an exact-match rule for [command].
  void when(String command, Object? response) {
    _exactRules[command] = response;
  }

  /// Registers a [pattern] rule evaluated after exact rules.
  void whenMatches(Pattern pattern, ScriptRuleHandler handler) {
    _rules.add(_PatternRule(pattern, handler));
  }

  /// Clears all registered rules.
  void clearRules() {
    _exactRules.clear();
    _rules.clear();
  }

  @override
  void writeLine(String line) {
    super.writeLine(line);
    final response = _resolve(line);
    if (response != null) {
      _emit(response, line);
    }
  }

  Object? _resolve(String command) {
    if (_exactRules.containsKey(command)) {
      return _exactRules[command];
    }
    for (final rule in _rules) {
      final match = rule.matches(command);
      if (match != null) {
        return rule.handle(command, match);
      }
    }
    return null;
  }

  void _emit(Object? response, String command) {
    if (response == null) return;

    if (response is ScriptRuleHandler) {
      _emit(response(command), command);
      return;
    }

    if (response is String) {
      simulateIncoming(response);
      return;
    }

    if (response is Iterable<String>) {
      for (final line in response) {
        simulateIncoming(line);
      }
    }
  }
}

abstract class _Rule {
  Object? matches(String command);
  Object? handle(String command, Object? match);
}

class _PatternRule implements _Rule {
  _PatternRule(this.pattern, this.handler);

  final Pattern pattern;
  final ScriptRuleHandler handler;

  @override
  Object? matches(String command) {
    if (pattern is RegExp) {
      return (pattern as RegExp).firstMatch(command);
    }
    return pattern.matchAsPrefix(command) != null ? true : null;
  }

  @override
  Object? handle(String command, Object? match) => handler(command);
}
