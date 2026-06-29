import 'package:meta/meta.dart';

import 'package:globalcache_tcp/src/protocol/module_port.dart';
import 'package:globalcache_tcp/src/protocol/response_parser.dart';

/// Configuration lock setting (§4.3 `get_NET` / `set_NET`).
enum ConfigLock {
  unlocked('UNLOCKED'),
  locked('LOCKED');

  const ConfigLock(this.wireValue);
  final String wireValue;

  static ConfigLock parse(String value) => switch (value) {
        'UNLOCKED' => ConfigLock.unlocked,
        'LOCKED' => ConfigLock.locked,
        _ => throw FormatException('Unknown config lock: $value'),
      };
}

/// IP address assignment mode (§4.3).
enum IpConfigMode {
  static_('STATIC'),
  dhcp('DHCP');

  const IpConfigMode(this.wireValue);
  final String wireValue;

  static IpConfigMode parse(String value) => switch (value) {
        'STATIC' => IpConfigMode.static_,
        'DHCP' => IpConfigMode.dhcp,
        _ => throw FormatException('Unknown IP config mode: $value'),
      };
}

/// Network configuration from `NET` response (§4.3).
@immutable
class NetworkConfig {
  const NetworkConfig({
    required this.address,
    required this.configLock,
    required this.ipConfig,
    required this.ipAddress,
    required this.subnet,
    required this.gateway,
    required this.raw,
  });

  final ModulePort address;
  final ConfigLock configLock;
  final IpConfigMode ipConfig;
  final String ipAddress;
  final String subnet;
  final String gateway;
  final String raw;

  /// Parses `NET,<module>:<port>,<cfglock>,<IPconfig>,<IPaddr>,<subnet>,<gateway>`.
  static NetworkConfig parse(String line) {
    final parsed = GcResponseLine.parse(line);
    if (parsed.name != 'NET' ||
        parsed.address == null ||
        parsed.params.length < 5) {
      throw FormatException('Invalid NET response: $line');
    }
    return NetworkConfig(
      address: parsed.address!,
      configLock: ConfigLock.parse(parsed.params[0]),
      ipConfig: IpConfigMode.parse(parsed.params[1]),
      ipAddress: parsed.params[2],
      subnet: parsed.params[3],
      gateway: parsed.params[4],
      raw: line,
    );
  }

  List<Object> toCommandParams() => [
        configLock.wireValue,
        ipConfig.wireValue,
        ipAddress,
        subnet,
        gateway,
      ];

  @override
  String toString() =>
      'NetworkConfig($address, ${configLock.wireValue}, ${ipConfig.wireValue}, $ipAddress)';
}
