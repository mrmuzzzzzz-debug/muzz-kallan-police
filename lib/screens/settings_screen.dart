import 'package:flutter/material.dart';
import '../core/constants/app_info.dart';
import '../core/theme/app_theme.dart';
import '../services/app_settings.dart';
import '../widgets/muzz_buttons.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  void _change(VoidCallback change) {
    setState(change);
    AppSettings.save();
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }

  Widget _switchRow(
      String title, String sub, bool value, ValueChanged<bool> onChanged) {
    return _card(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(sub,
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.muted)),
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }

  Widget _langChip(String label, String code) {
    final selected = AppSettings.language == code;
    return GestureDetector(
      onTap: () => _change(() => AppSettings.language = code),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.gold : AppColors.navy,
          borderRadius: BorderRadius.circular(14),
          border:
              Border.all(color: selected ? AppColors.gold : AppColors.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: selected ? AppColors.navy : AppColors.cream,
          ),
        ),
      ),
    );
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
                  const Text('Settings',
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 20),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _switchRow(
                        'Sound effects',
                        'Sounds will be added in a later update',
                        AppSettings.sound,
                        (v) => _change(() => AppSettings.sound = v),
                      ),
                      _switchRow(
                        'Music',
                        'Music will be added in a later update',
                        AppSettings.music,
                        (v) => _change(() => AppSettings.music = v),
                      ),
                      _switchRow(
                        'Animations',
                        'Card shuffle and the hand taking cards',
                        AppSettings.animations,
                        (v) => _change(() => AppSettings.animations = v),
                      ),
                      _card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Language',
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 4),
                            const Text('Used in the Rules screen',
                                style: TextStyle(
                                    fontSize: 13, color: AppColors.muted)),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                _langChip('English', 'en'),
                                _langChip('മലയാളം', 'ml'),
                              ],
                            ),
                          ],
                        ),
                      ),
                      _card(
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('About',
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w600)),
                            SizedBox(height: 8),
                            Text(AppInfo.gameTitle,
                                style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.gold)),
                            SizedBox(height: 4),
                            Text('by ${AppInfo.companyName}',
                                style: TextStyle(
                                    fontSize: 14, color: AppColors.muted)),
                            SizedBox(height: 4),
                            Text('Version 1.0.0',
                                style: TextStyle(
                                    fontSize: 13, color: AppColors.muted)),
                            SizedBox(height: 10),
                            Text(
                                'The traditional Indian paper game, '
                                'now on your phone.',
                                style: TextStyle(fontSize: 14, height: 1.4)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
