# globalcache_tcp

Dart client for the [Global Caché Unified TCP API](reference/api-gc-unifiedtcp.md) v1.1.2.

Supports **GC-100**, **iTach**, **Flex**, and **Global Connect** devices:

| Surface | Port | Protocol |
|---------|------|----------|
| Command API | 4998 | CR-terminated text commands |
| Serial bridge | 4999 | Raw byte stream |
| AMXB discovery | 9131 UDP | Multicast `239.255.250.250` |

## Quick start

```dart
import 'package:globalcache_tcp/globalcache_tcp.dart';

final device = await GcDevice.connect('192.168.1.70');
print(await device.common.getVersion());
await device.close();
```

Discover devices on the LAN:

```dart
final listener = BeaconListener();
await listener.start();
listener.events.listen((e) => print('${e.type}: ${e.device.model}'));
```

## Compatibility (summary)

| Feature | GC-100 | iTach | Flex | Global Connect |
|---------|--------|-------|------|----------------|
| `getversion` / `getdevices` | yes | yes | yes | yes |
| `blink` | yes | — | — | — |
| `set_NET` | yes | — | — | — |
| IR `sendir` | yes | yes | yes | yes |
| Configurable relays | — | — | FLC-RS | — |
| HDMI / CEC | — | — | — | yes |

See the [spec](reference/api-gc-unifiedtcp.md) for full per-command matrices.

## Development

```bash
make check   # format, analyze, test
dart test    # offline — no hardware required
```

Hardware examples live under `example/` (require a device on your network).

## Architecture

Layering: transport → protocol → domain APIs → `GcDevice` façade.  
Details: [doc/architecture.md](doc/architecture.md).
