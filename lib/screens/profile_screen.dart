import 'package:flutter/material.dart';
import '../core/constants/shirt_colors.dart';
import '../core/theme/app_theme.dart';
import '../models/player_profile.dart';
import '../services/profile_storage.dart';
import '../widgets/muzz_buttons.dart';
import '../widgets/player_shirt_icon.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final TextEditingController _nameController = TextEditingController();
  int _selected = 1;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadExisting();
  }

  Future<void> _loadExisting() async {
    final existing = await ProfileStorage.load();
    if (!mounted) return;
    setState(() {
      if (existing != null) {
        _nameController.text = existing.name;
        _selected = existing.colorIndex;
      }
      _loading = false;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Please enter your name')));
      return;
    }
    final profile = PlayerProfile(name: name, colorIndex: _selected);
    await ProfileStorage.save(profile);
    if (!mounted) return;
    Navigator.of(context).pop(profile);
  }

  @override
  Widget build(BuildContext context) {
    final shirt = ShirtColors.all[_selected];
    return Scaffold(
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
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
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Profile',
                                style: TextStyle(
                                    fontSize: 20, fontWeight: FontWeight.w700)),
                            Text('Your player card',
                                style: TextStyle(
                                    fontSize: 13, color: AppColors.muted)),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Center(
                      child: Column(
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            width: 120,
                            height: 120,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.card,
                              shape: BoxShape.circle,
                              border:
                                  Border.all(color: AppColors.gold, width: 2),
                            ),
                            child: PlayerShirtIcon(color: shirt.color, size: 72),
                          ),
                          const SizedBox(height: 8),
                          Text('${shirt.name} shirt',
                              style: const TextStyle(
                                  fontSize: 13, color: AppColors.muted)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text('Player name',
                        style: TextStyle(fontSize: 13, color: AppColors.muted)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _nameController,
                      maxLength: 12,
                      textCapitalization: TextCapitalization.words,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600),
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: 'Enter your name',
                        hintStyle: const TextStyle(color: AppColors.muted),
                        filled: true,
                        fillColor: AppColors.card,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 16),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: AppColors.gold),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text('Shirt colour',
                        style: TextStyle(fontSize: 13, color: AppColors.muted)),
                    const SizedBox(height: 12),
                    Center(
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          for (int i = 0; i < ShirtColors.all.length; i++)
                            _Swatch(
                              color: ShirtColors.all[i],
                              selected: i == _selected,
                              onTap: () => setState(() => _selected = i),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    GoldButton(label: 'SAVE PROFILE', onPressed: _save),
                  ],
                ),
              ),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  final ShirtColor color;
  final bool selected;
  final VoidCallback onTap;
  const _Swatch(
      {required this.color, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${color.name} shirt',
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.card,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? AppColors.gold : AppColors.border,
              width: selected ? 3 : 1,
            ),
          ),
          child: PlayerShirtIcon(color: color.color, size: 26),
        ),
      ),
    );
  }
}
