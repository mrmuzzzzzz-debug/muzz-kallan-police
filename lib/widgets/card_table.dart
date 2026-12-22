import 'dart:math';
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../services/app_settings.dart';

/// One "player took a card" event.
class PickEvent {
  final int card;
  final String name;
  final Color color;
  const PickEvent({
    required this.card,
    required this.name,
    required this.color,
  });
}

class PaperCard extends StatelessWidget {
  final bool highlight;
  const PaperCard({super.key, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0.5, 0.5],
          colors: [Color(0xFFF3EAD3), Color(0xFFD9CBA3)],
        ),
        borderRadius: BorderRadius.circular(8),
        border: highlight ? Border.all(color: AppColors.gold, width: 3) : null,
        boxShadow: const [
          BoxShadow(
              color: Color(0x59000000), blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
    );
  }
}

class CardTable extends StatefulWidget {
  final int count;
  final List<PickEvent> picks;
  final int? myCard;
  final ValueChanged<int> onPick;
  final VoidCallback? onReady;
  final double height;

  const CardTable({
    super.key,
    required this.count,
    required this.picks,
    required this.myCard,
    required this.onPick,
    this.onReady,
    this.height = 380,
  });

  @override
  State<CardTable> createState() => _CardTableState();
}

class _CardTableState extends State<CardTable> {
  static const double _card = 64;

  final Random _rnd = Random();
  late List<int> _slotOf;
  late List<double> _angle;
  late List<Offset> _jitter;
  late List<bool> _fell;

  Size _size = Size.zero;
  bool _started = false;
  bool _ready = false;
  int _slideMs = 700;

  final Set<int> _gone = {};
  int _handled = 0;
  bool _running = false;

  bool _handVisible = false;
  int _handMs = 0;
  Offset _handPos = Offset.zero;

  @override
  void initState() {
    super.initState();
    _slotOf = List<int>.generate(widget.count, (i) => i)..shuffle(_rnd);
    _angle = List.generate(widget.count, (_) => (_rnd.nextDouble() - 0.5) * 0.7);
    _jitter = List.generate(
      widget.count,
      (_) => Offset((_rnd.nextDouble() - 0.5) * 14,
          (_rnd.nextDouble() - 0.5) * 14),
    );
    _fell = List.filled(widget.count, false);
  }

  @override
  void didUpdateWidget(CardTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    _drain();
  }

  // ---------- Positions ----------

  Offset _slotPos(int slot) {
    final cols = widget.count <= 6 ? 3 : 4;
    final rows = (widget.count / cols).ceil();
    final cw = _size.width / cols;
    final ch = _size.height / rows;
    final col = slot % cols;
    final row = slot ~/ cols;
    final j = _jitter[slot];
    return Offset(
      (col + 0.5) * cw - _card / 2 + j.dx,
      (row + 0.5) * ch - _card / 2 + j.dy,
    );
  }

  Offset _cardCenter(int card) {
    final p = _slotPos(_slotOf[card]);
    return Offset(p.dx + _card / 2, p.dy + _card / 2);
  }

  // ---------- Intro: fall, then shuffle ----------

  Future<void> _intro() async {
    if (!AppSettings.animations) {
      setState(() {
        _slideMs = 0;
        for (int i = 0; i < widget.count; i++) {
          _fell[i] = true;
        }
        _ready = true;
      });
      widget.onReady?.call();
      return;
    }
    for (int i = 0; i < widget.count; i++) {
      await Future.delayed(const Duration(milliseconds: 120));
      if (!mounted) return;
      setState(() => _fell[i] = true);
    }
    await Future.delayed(const Duration(milliseconds: 800));
    for (int s = 0; s < 3; s++) {
      if (!mounted) return;
      setState(() {
        _slideMs = 500;
        _slotOf = List<int>.generate(widget.count, (i) => i)..shuffle(_rnd);
        _angle = List.generate(
            widget.count, (_) => (_rnd.nextDouble() - 0.5) * 0.7);
      });
      await Future.delayed(const Duration(milliseconds: 650));
    }
    if (!mounted) return;
    setState(() => _ready = true);
    widget.onReady?.call();
  }

  // ---------- Hand taking a card ----------

  Future<void> _drain() async {
    if (_running) return;
    _running = true;
    while (mounted && _handled < widget.picks.length) {
      final ev = widget.picks[_handled];
      _handled++;
      await _playTake(ev.card);
    }
    _running = false;
  }

  Future<void> _playTake(int card) async {
    if (!mounted) return;
    if (!AppSettings.animations) {
      setState(() => _gone.add(card));
      return;
    }
    final target = _cardCenter(card);
    final startX = _size.width + 30;
    final y = target.dy - 28;

    setState(() {
      _handVisible = true;
      _handMs = 0;
      _handPos = Offset(startX, y);
    });
    await Future.delayed(const Duration(milliseconds: 40));
    if (!mounted) return;
    setState(() {
      _handMs = 400;
      _handPos = Offset(target.dx - 8, y);
    });
    await Future.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    setState(() {
      _gone.add(card);
      _handPos = Offset(startX, y);
    });
    await Future.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    setState(() => _handVisible = false);
  }

  // ---------- Build ----------

  Widget _buildCard(int i) {
    final pos = _slotPos(_slotOf[i]);
    final fell = _fell[i];
    final gone = _gone.contains(i);
    return AnimatedPositioned(
      key: ValueKey('card$i'),
      duration: Duration(milliseconds: _slideMs),
      curve: fell ? Curves.easeInOutCubic : Curves.easeIn,
      left: pos.dx,
      top: fell ? pos.dy : -140,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 300),
        opacity: (!fell || gone) ? 0 : 1,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 300),
          scale: gone ? 0.6 : 1,
          child: AnimatedRotation(
            turns: _angle[i] / (2 * pi),
            duration: Duration(milliseconds: _slideMs),
            child: GestureDetector(
              onTap: () {
                if (_ready && !gone && widget.myCard == null) {
                  widget.onPick(i);
                }
              },
              child: PaperCard(highlight: widget.myCard == i),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: widget.height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF101C3F),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          _size = Size(c.maxWidth, c.maxHeight);
          if (!_started) {
            _started = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _intro();
            });
          }
          return Stack(
            clipBehavior: Clip.none,
            children: [
              for (int i = 0; i < widget.count; i++) _buildCard(i),
              if (_handVisible)
                AnimatedPositioned(
                  duration: Duration(milliseconds: _handMs),
                  curve: Curves.easeInOut,
                  left: _handPos.dx,
                  top: _handPos.dy,
                  child: IgnorePointer(
                    child: Transform.rotate(
                      angle: -pi / 2,
                      child: const Icon(Icons.back_hand,
                          size: 56, color: AppColors.cream),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
