import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../game_logic/game_config.dart';
import '../models/role.dart';
import '../services/app_settings.dart';
import '../widgets/muzz_buttons.dart';

class RulesScreen extends StatefulWidget {
  const RulesScreen({super.key});

  @override
  State<RulesScreen> createState() => _RulesScreenState();
}

class _RulesScreenState extends State<RulesScreen> {
  bool get _ml => AppSettings.language == 'ml';

  String _rn(Role r) => _ml ? r.malayalam : r.english;

  void _setLang(String code) {
    setState(() => AppSettings.language = code);
    AppSettings.save();
  }

  Widget _langChip(String label, String code) {
    final selected = AppSettings.language == code;
    return GestureDetector(
      onTap: () => _setLang(code),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.gold : AppColors.card,
          borderRadius: BorderRadius.circular(12),
          border:
              Border.all(color: selected ? AppColors.gold : AppColors.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: selected ? AppColors.navy : AppColors.cream,
          ),
        ),
      ),
    );
  }

  Widget _p(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(text, style: const TextStyle(fontSize: 14, height: 1.45)),
    );
  }

  Widget _section(String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.gold)),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }

  List<Widget> _roleLines() {
    return [
      for (int n = GameConfig.minPlayers; n <= GameConfig.maxPlayers; n++)
        _p(_ml
            ? '$n കളിക്കാർ: ${GameConfig.rolesFor(n).map(_rn).join(', ')}'
            : '$n players: ${GameConfig.rolesFor(n).map(_rn).join(', ')}'),
    ];
  }

  List<Widget> _pointLines() {
    const scored = [
      Role.raja,
      Role.manthri,
      Role.rani,
      Role.pattalam,
      Role.judge,
      Role.doctor,
      Role.praja,
    ];
    return [
      for (final r in scored) _p('${_rn(r)}: ${r.points}'),
      _p(_ml
          ? 'പോലീസ് കള്ളനെ പിടിച്ചാൽ: പോലീസിന് ${GameConfig.policeCatchPoints}, കള്ളന് 0.'
          : 'If the Police catches the Kallan: Police ${GameConfig.policeCatchPoints}, Kallan 0.'),
      _p(_ml
          ? 'പോലീസ് തെറ്റിച്ചാൽ: പോലീസിന് 0, കള്ളന് ${GameConfig.kallanEscapePoints}.'
          : 'If the Police is wrong: Police 0, Kallan ${GameConfig.kallanEscapePoints}.'),
      _p(_ml
          ? 'ബാക്കി റോളുകൾക്ക് എപ്പോഴും അവയുടെ സ്വന്തം പോയിൻ്റ് കിട്ടും.'
          : 'All other roles always get their own points.'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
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
                  Text(_ml ? 'നിയമങ്ങൾ' : 'Rules',
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  _langChip('EN', 'en'),
                  const SizedBox(width: 8),
                  _langChip('മല', 'ml'),
                ],
              ),
              const SizedBox(height: 20),
              Expanded(
                child: ListView(
                  children: [
                    _section(_ml ? 'കളിക്കാരും റൗണ്ടും' : 'Players and rounds', [
                      _p(_ml
                          ? 'ഈ ഗെയിം 3 മുതൽ 10 വരെ കളിക്കാർക്കുള്ളതാണ്. 5, 10 അല്ലെങ്കിൽ 15 റൗണ്ടുകൾ ഹോസ്റ്റ് തിരഞ്ഞെടുക്കും.'
                          : 'The game is for 3 to 10 players. The host chooses 5, 10 or 15 rounds.'),
                    ]),
                    _section(_ml ? 'റൂം ഉണ്ടാക്കലും ചേരലും' : 'Rooms', [
                      _p(_ml
                          ? 'ഓൺലൈൻ, LAN: ഒരാൾ റൂം ഉണ്ടാക്കി കളിക്കാരുടെ എണ്ണവും റൗണ്ടുകളും തിരഞ്ഞെടുത്ത് Room ID പങ്കുവയ്ക്കും. മറ്റുള്ളവർ ആ Room ID ഉപയോഗിച്ച് ചേരും. എല്ലാ സ്ഥാനങ്ങളും നിറഞ്ഞാൽ മാത്രമേ ഹോസ്റ്റിന് ഗെയിം തുടങ്ങാൻ പറ്റൂ. (ഓൺലൈനും LAN-ഉം പിന്നീടുള്ള അപ്ഡേറ്റുകളിൽ വരും.)'
                          : 'Online and LAN: one player creates a room, chooses the number of players and rounds, and shares the Room ID. Others join with the Room ID. The host can start only when every player slot is filled. (Online and LAN play arrive in later updates.)'),
                      _p(_ml
                          ? 'ഓഫ്‌ലൈൻ: നിങ്ങൾ AI കളിക്കാരോടൊപ്പം കളിക്കും.'
                          : 'Offline: you play with AI players.'),
                    ]),
                    _section(_ml ? 'പേപ്പർ കാർഡ് എടുക്കൽ' : 'Picking a paper', [
                      _p(_ml
                          ? 'പേപ്പർ കാർഡുകൾ മേശയിൽ വീണ് ഷഫിൾ ചെയ്യും. ഓരോ കളിക്കാരനും ഒരു കാർഡ് എടുക്കണം, ഓരോ കാർഡിലും ഒരു രഹസ്യ റോൾ ഉണ്ട്. നിങ്ങളുടെ റോൾ നിങ്ങൾക്ക് മാത്രമേ കാണാൻ പറ്റൂ.'
                          : 'Paper cards fall on the table and are shuffled. Each player picks one card, and each card hides a secret role. Only you can see your own role.'),
                    ]),
                    _section(_ml ? 'റോളുകൾ' : 'Roles', [
                      _p(_ml
                          ? 'ഓരോ റൗണ്ടിലും റോളുകൾ വീണ്ടും ക്രമരഹിതമായി കലർത്തും. റോളുകളുടെ എണ്ണം എപ്പോഴും കളിക്കാരുടെ എണ്ണത്തിന് തുല്യമാണ്:'
                          : 'Roles are mixed again at random every round. The number of roles always equals the number of players:'),
                      ..._roleLines(),
                    ]),
                    _section(_ml ? 'പോലീസിൻ്റെ ഊഹം' : 'Police guess', [
                      _p(_ml
                          ? 'എല്ലാവരും കാർഡ് എടുത്താൽ നിങ്ങളുടെ റോൾ 10 സെക്കൻഡ് കാണിക്കും. പിന്നെ പോലീസ് ആരാണെന്ന് എല്ലാവർക്കും കാണിക്കും. പോലീസ് കള്ളൻ ആരെന്ന് ഊഹിക്കും (സ്വയം തിരഞ്ഞെടുക്കാൻ പറ്റില്ല). അതിന് ശേഷം യഥാർത്ഥ കള്ളനെ വെളിപ്പെടുത്തും.'
                          : 'When everyone has picked, you see your role for 10 seconds. Then the Police is revealed to everyone. The Police chooses who the Kallan is (not himself). Then the real Kallan is revealed.'),
                    ]),
                    _section(_ml ? 'പോയിൻ്റ്' : 'Points', _pointLines()),
                    _section(_ml ? 'റൗണ്ടും വിജയിയും' : 'Rounds and winner', [
                      _p(_ml
                          ? 'ഓരോ റൗണ്ടിന് ശേഷവും സ്കോർബോർഡിൽ എല്ലാവരുടെയും റോളും പോയിൻ്റും ആകെ പോയിൻ്റും കാണിക്കും. എല്ലാ റൗണ്ടും കഴിഞ്ഞാൽ ഏറ്റവും കൂടുതൽ ആകെ പോയിൻ്റ് ഉള്ള കളിക്കാരൻ ജയിക്കും. ഒരേ പോയിൻ്റ് ഉള്ളവർക്ക് ഒരേ റാങ്ക് ആയിരിക്കും.'
                          : 'After each round a scoreboard shows every player\'s role, points and total. When all rounds are done, the player with the highest total wins. Players with the same total share the same rank.'),
                    ]),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
