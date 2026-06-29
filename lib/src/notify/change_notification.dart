/// Change notification helpers (Appendix C).
///
/// Re-exports [StateChange] parsing from the connection layer so relay,
/// sensor, and HDMI notify consumers share a single decode path.
library;

import 'package:globalcache_tcp/src/connection/request_dispatcher.dart'
    show StateChange;

export 'package:globalcache_tcp/src/connection/request_dispatcher.dart'
    show ModulePortKey, StateChange;

/// Whether [line] is a change-notification message (`state` or `statechange`).
bool isChangeNotificationLine(String line) =>
    StateChange.tryParse(line) != null;
