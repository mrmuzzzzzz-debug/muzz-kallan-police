import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'lan_protocol.dart';

class LanNetwork {
  static Future<List<String>> _candidates() async {
    final preferred = <String>[];
    final others = <String>[];
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      for (final i in interfaces) {
        final name = i.name.toLowerCase();
        if (name.contains('rmnet') ||
            name.contains('ccmni') ||
            name.contains('tun') ||
            name.contains('dummy')) {
          continue;
        }
        for (final a in i.addresses) {
          final isWifi = name.contains('wlan') ||
              name.startsWith('ap') ||
              name.contains('swlan') ||
              name.contains('eth');
          if (isWifi) {
            preferred.add(a.address);
          } else {
            others.add(a.address);
          }
        }
      }
    } catch (_) {}
    return [...preferred, ...others];
  }

  /// The address of this phone on the Wi-Fi / hotspot.
  static Future<String?> localIp() async {
    final list = await _candidates();
    return list.isEmpty ? null : list.first;
  }

  /// Looks for the room on the network. Returns the host address or null.
  static Future<String?> findHost(
    String roomId, {
    Duration timeout = const Duration(seconds: 5),
  }) async {
    RawDatagramSocket? sock;
    Timer? timer;
    try {
      final s = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      sock = s;
      s.broadcastEnabled = true;
      final found = Completer<String?>();

      s.listen((event) {
        if (event != RawSocketEvent.read) return;
        final d = s.receive();
        if (d == null) return;
        final text = utf8.decode(d.data, allowMalformed: true);
        if (text.startsWith('${LanProtocol.herePrefix}$roomId:') &&
            !found.isCompleted) {
          found.complete(d.address.address);
        }
      });

      final targets = <String>{'255.255.255.255'};
      for (final ip in await _candidates()) {
        final p = ip.split('.');
        if (p.length == 4) targets.add('${p[0]}.${p[1]}.${p[2]}.255');
      }
      final payload = utf8.encode('${LanProtocol.findPrefix}$roomId');

      void sendAll() {
        for (final t in targets) {
          try {
            s.send(payload, InternetAddress(t), LanProtocol.discoveryPort);
          } catch (_) {}
        }
      }

      sendAll();
      timer = Timer.periodic(const Duration(milliseconds: 600), (_) => sendAll());

      return await found.future.timeout(timeout, onTimeout: () => null);
    } catch (_) {
      return null;
    } finally {
      timer?.cancel();
      sock?.close();
    }
  }
}
