import 'package:globalcache_tcp/src/common/common_api.dart';
import 'package:globalcache_tcp/src/connection/connection_mode.dart';
import 'package:globalcache_tcp/src/connection/gc_connection.dart';
import 'package:globalcache_tcp/src/connection/request_dispatcher.dart';
import 'package:globalcache_tcp/src/device/gc_module.dart';
import 'package:globalcache_tcp/src/discovery/discovered_device.dart';
import 'package:globalcache_tcp/src/hdmi/hdmi_api.dart';
import 'package:globalcache_tcp/src/ir/ir_api.dart';
import 'package:globalcache_tcp/src/protocol/product_family.dart';
import 'package:globalcache_tcp/src/relay/relay_api.dart';
import 'package:globalcache_tcp/src/sensor/sensor_api.dart';
import 'package:globalcache_tcp/src/serial/serial_api.dart';
import 'package:globalcache_tcp/src/transport/gc_transport.dart';

/// High-level façade over a Global Caché Unified TCP API session (Phase 11).
class GcDevice {
  GcDevice._({
    required this.host,
    required this.port,
    required ProductFamily? family,
    required GcConnection connection,
    required RequestDispatcher dispatcher,
  })  : _family = family,
        _connection = connection,
        _dispatcher = dispatcher;

  final String host;
  final int port;
  final ProductFamily? _family;
  final GcConnection _connection;
  final RequestDispatcher _dispatcher;

  List<GcModule>? _modules;
  CommonApi? _common;
  IrApi? _ir;
  SerialApi? _serial;
  RelayApi? _relay;
  SensorApi? _sensor;
  HdmiApi? _hdmi;

  /// Opens a persistent TCP session and resolves device capabilities.
  static Future<GcDevice> connect(
    String host, {
    int port = 4998,
    ConnectionMode mode = ConnectionMode.persistent,
    ProductFamily? family,
    GcTransport? transport,
  }) async {
    final resolvedTransport = transport ?? createTcpTransport();
    final connection = GcConnection(
      transport: resolvedTransport,
      host: host,
      port: port,
      mode: mode,
    );
    await connection.open();
    final dispatcher = RequestDispatcher(connection, family: family);
    dispatcher.start();

    final device = GcDevice._(
      host: host,
      port: port,
      family: family,
      connection: connection,
      dispatcher: dispatcher,
    );
    await device._resolveCapabilities();
    return device;
  }

  /// Connects to a device discovered via AMXB beacons.
  static Future<GcDevice> fromDiscovered(
    DiscoveredDevice discovered, {
    int port = 4998,
    ConnectionMode mode = ConnectionMode.persistent,
    GcTransport? transport,
  }) {
    return connect(
      discovered.ipAddress.address,
      port: port,
      mode: mode,
      family: discovered.productFamily,
      transport: transport,
    );
  }

  /// Enumerated modules from the last [getdevices] call.
  List<GcModule> get modules {
    final cached = _modules;
    if (cached == null) {
      throw StateError(
        'Device capabilities are not resolved yet. '
        'Use GcDevice.connect() or await resolveCapabilities().',
      );
    }
    return List.unmodifiable(cached);
  }

  /// Re-fetches module capabilities via [getdevices].
  Future<List<GcModule>> resolveCapabilities() => _resolveCapabilities();

  Future<List<GcModule>> _resolveCapabilities() async {
    final descriptors = await common.getDevices();
    _modules = descriptors.map(GcModule.new).toList();
    return modules;
  }

  /// Common commands (§4.3).
  CommonApi get common => _common ??= CommonApi(_dispatcher, family: _family);

  /// Infrared commands (§4.4.1).
  IrApi get ir {
    _requireModule((module) => module.isIr);
    return _ir ??= IrApi(_dispatcher, _connection, family: _family);
  }

  /// Serial commands (§4.4.2).
  SerialApi get serial {
    _requireModule((module) => module.isSerial);
    return _serial ??= SerialApi(_dispatcher, family: _family);
  }

  /// Relay commands (§4.4.3).
  RelayApi get relay {
    _requireModule((module) => module.isRelay);
    return _relay ??= RelayApi(_dispatcher);
  }

  /// Sensor commands (§4.4.4).
  SensorApi get sensor {
    _requireModule((module) => module.isSensor);
    return _sensor ??= SensorApi(_dispatcher);
  }

  /// HDMI / switch commands (§4.4.5).
  HdmiApi get hdmi {
    _requireModule((module) => module.isHdmi);
    return _hdmi ??= HdmiApi(_dispatcher);
  }

  void _requireModule(bool Function(GcModule module) predicate) {
    final cached = _modules;
    if (cached == null) {
      throw StateError(
        'Device capabilities are not resolved yet. '
        'Use GcDevice.connect() or await resolveCapabilities().',
      );
    }
    if (!cached.any(predicate)) {
      throw UnsupportedError(
        'This device has no module matching the requested API',
      );
    }
  }

  /// Releases the dispatcher, notification streams, and TCP connection.
  Future<void> dispose() async {
    _dispatcher.dispose();
    await _connection.close();
    _modules = null;
    _common = null;
    _ir = null;
    _serial = null;
    _relay = null;
    _sensor = null;
    _hdmi = null;
  }

  /// Alias for [dispose].
  Future<void> close() => dispose();
}

/// Convenience [connect] on a [DiscoveredDevice].
extension DiscoveredDeviceConnection on DiscoveredDevice {
  /// Opens a [GcDevice] session to this device's IP address.
  Future<GcDevice> connect({
    int port = 4998,
    ConnectionMode mode = ConnectionMode.persistent,
    GcTransport? transport,
  }) {
    return GcDevice.fromDiscovered(
      this,
      port: port,
      mode: mode,
      transport: transport,
    );
  }
}
