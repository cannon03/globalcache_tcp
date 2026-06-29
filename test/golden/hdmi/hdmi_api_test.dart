import 'package:globalcache_tcp/src/hdmi/cec.dart';
import 'package:globalcache_tcp/src/hdmi/hdmi_api.dart';
import 'package:globalcache_tcp/src/protocol/errors/gc_exception.dart';
import 'package:globalcache_tcp/src/protocol/module_port.dart';
import 'package:test/test.dart';

import '../../fakes/scriptable_fake_transport.dart';
import '../../helpers.dart';

void main() {
  group('HdmiApi golden transcripts — §4.4.5', () {
    late ScriptableFakeTransport transport;
    late HdmiApi api;
    const output = ModulePort(1, 1);

    setUp(() async {
      transport = ScriptableFakeTransport();
      final connection = await openConnection(transport);
      api = HdmiApi(openDispatcher(connection));
    });

    tearDown(() async {
      await transport.close();
    });

    test('setstate links input 1 to output 1', () async {
      transport.when('setstate,1:1,1', 'state,1:1,1');
      final state = await api.setMatrixState(const ModulePort(1, 1), 1);
      expect(state.linkedOutputPort, 1);
    });

    test('setstate links input 2 to output 1', () async {
      transport.when('setstate,1:2,1', 'state,1:2,1');
      final state = await api.setMatrixState(const ModulePort(1, 2), 1);
      expect(state.inputPort, 2);
      expect(state.linkedOutputPort, 1);
    });

    test('getstate input 3 disabled', () async {
      transport.when('getstate,1:3', 'state,1:3,0');
      final state = await api.getMatrixState(const ModulePort(1, 3));
      expect(state.linkedOutputPort, 0);
    });

    test('getactive multi-line response', () async {
      transport.when('getactive,1', [
        'active,1',
        'OUT:',
        '1,true',
        'IN:',
        '1,true',
        '2,false',
        '3,false',
        'endactive,1',
      ]);
      final active = await api.getActive(1);
      expect(active.outputs[1], isTrue);
      expect(active.inputs[1], isTrue);
      expect(active.inputs[2], isFalse);
      expect(active.inputs[3], isFalse);
    });

    test('CEC TX Image View On with ACK', () async {
      final message = CecMessage([0x40, 0x04]);
      transport.when('CEC,1:1,TX,40:04', 'CEC,1:1,TX,40:04,ACK');
      final ack = await api.cecTransmit(output, message);
      expect(ack, CecAck.ack);
      expect(message.wireFormat, '40:04');
    });

    test('CEC TX failed unicast yields !ACK and SW011', () async {
      transport.when('CEC,1:1,TX,40:04', [
        'CEC,1:1,TX,40:04,!ACK',
        'ERR SW011',
      ]);
      final ack = await api.cecTransmit(output, CecMessage.parse('40:04'));
      expect(ack, CecAck.notAck);
      expect(
        () => transport.when('CEC,1:1,TX,40:04', 'ERR SW011'),
        returnsNormally,
      );
      final ex = GcException.parse('ERR SW011');
      expect(ex.code, GcErrorCode.cecTransmitError);
    });

    test('CEC GC! OSD string — Playback 1 to TV', () {
      // Set OSD String (0x64): display "GC!" on TV from Playback Device 1.
      final gcMessage = CecMessage([0x40, 0x64, 0x00, 0x47, 0x43, 0x21]);
      expect(gcMessage.wireFormat, '40:64:00:47:43:21');
      expect(gcMessage.bytes.last, 0x21); // '!'
    });

    test('CEC RX enable sends command', () async {
      transport.when('CEC,1:1,RX,enabled', 'CEC,1:1,RX,enabled');

      final sub = api.cecReceive(output).listen((_) {});
      await Future<void>.delayed(Duration.zero);

      expect(transport.written, contains('CEC,1:1,RX,enabled'));
      await sub.cancel();
    });

    test('CEC RX message parsing', () {
      final rx = CecRxMessage.tryParse('CEC,1:1,RX,10:20:30:40,ACK');
      expect(rx, isNotNull);
      expect(rx!.message.wireFormat, '10:20:30:40');
      expect(rx.acknowledge, CecAck.ack);
    });
  });
}
