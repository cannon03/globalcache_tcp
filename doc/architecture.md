# Architecture

`globalcache_tcp` wraps the Global Caché Unified TCP API v1.1.2 in four layers:

```
┌─────────────────────────────────────────┐
│  GcDevice, BeaconListener (public API)  │
├─────────────────────────────────────────┤
│  CommonApi, IrApi, RelayApi, … (domain) │
├─────────────────────────────────────────┤
│  GcCommand, GcResponseLine, GcException │
├─────────────────────────────────────────┤
│  GcTransport, GcDatagramSocket (I/O)    │
└─────────────────────────────────────────┘
```

## Transport (§2, §4.1)

- **Command API** — line-oriented TCP on port **4998**, CR-terminated.
- **Serial bridge** — raw byte stream on port **4999** (not line-framed).
- **Discovery** — AMXB UDP multicast `239.255.250.250:9131`.

All network I/O is behind injectable interfaces (`GcTransport`, `GcDatagramSocket`) so unit tests run without hardware.

## Connection (§3)

`GcConnection` supports momentary and persistent modes. `RequestDispatcher` correlates request/response pairs and routes unsolicited lines (notify, IR learner, CEC RX) to subscribers.

## Protocol

`GcCommand` builds wire lines; `GcResponseLine` and `GcException` normalize family-specific error formats (§5). `ProductFamily` drives client-side capability checks before I/O.

## Domain modules

Each module class (IR, Serial, Relay, Sensor, HDMI) has a typed API class that uses `RequestDispatcher`. Golden tests mirror every literal transcript in the spec.

## Discovery

`BeaconListener` parses AMXB beacons, de-duplicates by UUID, and emits added/updated/lost events after a configurable stale timeout (default 90s).
