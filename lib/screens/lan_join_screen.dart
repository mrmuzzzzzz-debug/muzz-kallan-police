import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/player_profile.dart';
import '../services/lan/lan_client.dart';
import '../services/lan/lan_network.dart';
import '../services/lan/lan_protocol.dart';
import '../services/profile_storage.dart';
import '../widgets/muzz_buttons.dart';
import 'lan_waiting_room_screen.dart';

class LanJoinScreen extends StatefulWidget {
  const LanJoinScreen({super.key});

  @override
  State<LanJoinScreen> createState() => _LanJoinScreenState();
}

class _LanJoinScreenState extends State<LanJoinScreen> {
  final TextEditingController _roomCtrl = TextEditingController();
  final TextEditingController _addrCtrl = TextEditingController();
  static final RegExp _ipPattern = RegExp(r'^\d{1,3}(\.\d{1,3}){3}$');

  PlayerProfile? _profile;
  bool _loading = true;
  bool _busy = false;
  String? _status;
  String? _error;

  @override
  void initState() {
    super.initState();
    ProfileStorage.load().then((p) {
      if (!mounted) return;
      setState(() {
        _profile = p;
        _loading = false;
      });
    });
  }

  @override
  void dispose() {
    _roomCtrl.dispose();
    _addrCtrl.dispose();
    super.dispose();
  }

  void _fail(String text) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _status = null;
      _error = text;
    });
  }

  Future<void> _join() async {
    final profile = _profile;
    if (profile == null) {
      _fail('Please create your profile first.');
      return;
    }
    final room = _roomCtrl.text.trim().toUpperCase();
    if (!LanProtocol.roomPattern.hasMatch(room)) {
      _fail('Enter a valid Room ID, for example KP1024.');
      return;
    }
    var address = _addrCtrl.text.trim();
    if (address.isNotEmpty && !_ipPattern.hasMatch(address)) {
      _fail('The host address should look like 192.168.1.5');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
      _status = address.isEmpty ? 'Searching for the room…' : 'Connecting…';
    });

    if (address.isEmpty) {
      final found = await LanNetwork.findHost(room);
      if (found == null) {
        _fail('Room not found on this network. Check the Room ID and make sure '
            'you are on the same Wi-Fi or hotspot. You can also type the '
            'host address shown on the host phone.');
        return;
      }
      address = found;
    }

    if (!mounted) return;
    setState(() => _status = 'Joining…');

    final client = LanClient(
      roomId: room,
      me: LanPlayer(
        id: LanProtocol.newPlayerId(),
        name: profile.name,
        colorIndex: profile.colorIndex,
      ),
      address: address,
      port: LanProtocol.wsPort,
    );
    final err = await client.join();
    if (err != null) {
      await client.leave();
      _fail(err);
      return;
    }
    if (!mounted) {
      await client.leave();
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => LanWaitingRoomScreen(connection: client),
      ),
    );
  }

  InputDecoration _decoration(String hint) {
    return InputDecoration(
      counterText: '',
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.muted),
      filled: true,
      fillColor: AppColors.card,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.gold),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        SquareIconButton(
                          icon: Icons.arrow_back_ios_new,
                          tooltip: 'Back',
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        const SizedBox(width: 14),
                        const Text('Join Room',
                            style: TextStyle(
                                fontSize: 20, fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Room ID',
                                style: TextStyle(
                                    fontSize: 13, color: AppColors.muted)),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _roomCtrl,
                              maxLength: 6,
                              textCapitalization:
                                  TextCapitalization.characters,
                              style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 2),
                              decoration: _decoration('KP1024'),
                            ),
                            const SizedBox(height: 24),
                            const Text(
                                'Host address (only if the room is not found automatically)',
                                style: TextStyle(
                                    fontSize: 13, color: AppColors.muted)),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _addrCtrl,
                              keyboardType: TextInputType.number,
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w600),
                              decoration: _decoration('192.168.1.5'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_status != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(_status!,
                            style: const TextStyle(color: AppColors.gold)),
                      ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(_error!,
                            style: const TextStyle(color: Color(0xFFE5484D))),
                      ),
                    Opacity(
                      opacity: _busy ? 0.5 : 1,
                      child: IgnorePointer(
                        ignoring: _busy,
                        child: GoldButton(label: 'JOIN', onPressed: _join),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
