import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../models/blind_level.dart';
import '../models/tournament_controller.dart';

class TimerScreen extends StatelessWidget {
  const TimerScreen({
    super.key,
    required this.controller,
    required this.onOpenSettings,
  });

  final TournamentController controller;
  final VoidCallback onOpenSettings;

  Future<void> _confirmResetTournament(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restart tournament?'),
        content: const Text('The clock will return to level 1 and pause.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            autofocus: true,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Restart'),
          ),
        ],
      ),
    );
    if (ok == true) controller.resetTournament();
  }

  void _showHelp(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keyboard shortcuts'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (key, action) in _shortcutHelp)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 140,
                        child: Text(
                          key,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Text(action),
                    ],
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            autofocus: true,
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  static const _shortcutHelp = [
    ('Space / Enter', 'Start / pause'),
    ('→  or  N', 'Next level'),
    ('←  or  P', 'Previous level'),
    ('↑  or  +', 'Add 1 minute'),
    ('↓  or  −', 'Remove 1 minute'),
    ('R', 'Restart current level'),
    ('Shift + R', 'Restart tournament'),
    ('S', 'Edit blind structure'),
    ('H  or  ?', 'Show this help'),
  ];

  @override
  Widget build(BuildContext context) {
    void addMinute() => controller.adjustTime(const Duration(minutes: 1));
    void removeMinute() => controller.adjustTime(const Duration(minutes: -1));

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.space): controller.toggle,
        const SingleActivator(LogicalKeyboardKey.enter): controller.toggle,
        const SingleActivator(LogicalKeyboardKey.arrowRight):
            controller.nextLevelNow,
        const SingleActivator(LogicalKeyboardKey.keyN): controller.nextLevelNow,
        const SingleActivator(LogicalKeyboardKey.arrowLeft):
            controller.previousLevel,
        const SingleActivator(LogicalKeyboardKey.keyP):
            controller.previousLevel,
        const SingleActivator(LogicalKeyboardKey.arrowUp): addMinute,
        const SingleActivator(LogicalKeyboardKey.equal): addMinute,
        const SingleActivator(LogicalKeyboardKey.equal, shift: true): addMinute,
        const SingleActivator(LogicalKeyboardKey.numpadAdd): addMinute,
        const SingleActivator(LogicalKeyboardKey.arrowDown): removeMinute,
        const SingleActivator(LogicalKeyboardKey.minus): removeMinute,
        const SingleActivator(LogicalKeyboardKey.numpadSubtract): removeMinute,
        const SingleActivator(LogicalKeyboardKey.keyR): controller.resetLevel,
        SingleActivator(LogicalKeyboardKey.keyR, shift: true): () =>
            _confirmResetTournament(context),
        const SingleActivator(LogicalKeyboardKey.keyS): onOpenSettings,
        SingleActivator(LogicalKeyboardKey.keyH): () => _showHelp(context),
        SingleActivator(LogicalKeyboardKey.slash, shift: true): () =>
            _showHelp(context),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: SafeArea(
            child: ListenableBuilder(
              listenable: controller,
              builder: (context, _) => _TimerBody(
                controller: controller,
                onOpenSettings: onOpenSettings,
                onResetTournament: () => _confirmResetTournament(context),
                onHelp: () => _showHelp(context),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TimerBody extends StatelessWidget {
  const _TimerBody({
    required this.controller,
    required this.onOpenSettings,
    required this.onResetTournament,
    required this.onHelp,
  });

  final TournamentController controller;
  final VoidCallback onOpenSettings;
  final VoidCallback onResetTournament;
  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final level = controller.currentLevel;
    final remaining = controller.remaining;
    final total = level.duration;
    final progress = total.inMilliseconds == 0
        ? 0.0
        : 1 - remaining.inMilliseconds / total.inMilliseconds;
    final warning =
        !controller.isFinished &&
        remaining <= const Duration(minutes: 1) &&
        controller.nextLevel != null;
    final countdownColor = controller.isFinished
        ? theme.colorScheme.error
        : warning
        ? Colors.amberAccent
        : theme.colorScheme.onSurface;

    final String levelLabel;
    if (controller.isFinished) {
      levelLabel = 'FINAL LEVEL COMPLETE';
    } else if (level.isBreak) {
      levelLabel = 'BREAK';
    } else {
      levelLabel = 'LEVEL ${controller.playingLevelNumber}';
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Header: title + wall clock.
          Row(
            children: [
              Expanded(
                child: Text(
                  controller.title,
                  style: theme.textTheme.headlineMedium,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              _WallClock(controller: controller),
              const SizedBox(width: 8),
              ExcludeFocus(
                child: IconButton(
                  tooltip: 'Keyboard shortcuts (H)',
                  icon: const Icon(Icons.keyboard),
                  onPressed: onHelp,
                ),
              ),
              ExcludeFocus(
                child: IconButton(
                  tooltip: 'Edit blind structure (S)',
                  icon: const Icon(Icons.settings),
                  onPressed: onOpenSettings,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            flex: 3,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  levelLabel,
                  style: theme.textTheme.headlineLarge?.copyWith(
                    letterSpacing: 4,
                    color: level.isBreak
                        ? Colors.lightBlueAccent
                        : theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Expanded(
                  child: FittedBox(
                    child: Text(
                      formatCountdown(remaining),
                      key: const Key('countdown'),
                      style: TextStyle(
                        fontSize: 200,
                        fontWeight: FontWeight.bold,
                        color: countdownColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: LinearProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  controller.isRunning
                      ? 'RUNNING'
                      : controller.isFinished
                      ? 'FINISHED'
                      : 'PAUSED — press Space to start',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: controller.isRunning
                        ? Colors.greenAccent
                        : theme.colorScheme.error,
                    letterSpacing: 2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            flex: 2,
            child: level.isBreak
                ? _BreakPanel(next: controller.nextPlayingLevel)
                : _BlindsPanel(level: level),
          ),
          const SizedBox(height: 12),
          _InfoBar(controller: controller),
          const SizedBox(height: 8),
          _Controls(
            controller: controller,
            onResetTournament: onResetTournament,
          ),
        ],
      ),
    );
  }
}

class _BlindsPanel extends StatelessWidget {
  const _BlindsPanel({required this.level});

  final BlindLevel level;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ValueCard(
            label: 'SMALL BLIND',
            value: formatChips(level.smallBlind),
            valueKey: const Key('smallBlind'),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _ValueCard(
            label: 'BIG BLIND',
            value: formatChips(level.bigBlind),
            valueKey: const Key('bigBlind'),
          ),
        ),
        if (level.ante > 0) ...[
          const SizedBox(width: 16),
          Expanded(
            child: _ValueCard(label: 'ANTE', value: formatChips(level.ante)),
          ),
        ],
      ],
    );
  }
}

class _BreakPanel extends StatelessWidget {
  const _BreakPanel({required this.next});

  final BlindLevel? next;

  @override
  Widget build(BuildContext context) {
    final next = this.next;
    return _ValueCard(
      label: 'ON BREAK — BLINDS AFTER BREAK',
      value: next == null
          ? '—'
          : '${formatChips(next.smallBlind)} / ${formatChips(next.bigBlind)}'
                '${next.ante > 0 ? '  (ante ${formatChips(next.ante)})' : ''}',
    );
  }
}

class _ValueCard extends StatelessWidget {
  const _ValueCard({required this.label, required this.value, this.valueKey});

  final String label;
  final String value;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Text(
              label,
              style: theme.textTheme.titleLarge?.copyWith(
                letterSpacing: 3,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Expanded(
              child: FittedBox(
                child: Text(
                  value,
                  key: valueKey,
                  style: const TextStyle(
                    fontSize: 120,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoBar extends StatelessWidget {
  const _InfoBar({required this.controller});

  final TournamentController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final next = controller.nextLevel;
    final untilBreak = controller.timeUntilNextBreak;
    final style = theme.textTheme.titleLarge;

    final String nextText;
    if (next == null) {
      nextText = 'Next: final level';
    } else if (next.isBreak) {
      nextText = 'Next: ${next.durationMinutes} min break';
    } else {
      nextText =
          'Next: ${formatChips(next.smallBlind)} / ${formatChips(next.bigBlind)}'
          '${next.ante > 0 ? '  ante ${formatChips(next.ante)}' : ''}'
          '  (${next.durationMinutes} min)';
    }

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: 24,
      runSpacing: 4,
      children: [
        Text(nextText, style: style),
        if (untilBreak != null)
          Text('Next break in ${formatCountdown(untilBreak)}', style: style),
      ],
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.controller, required this.onResetTournament});

  final TournamentController controller;
  final VoidCallback onResetTournament;

  @override
  Widget build(BuildContext context) {
    Widget btn(String tip, IconData icon, VoidCallback? onPressed) =>
        IconButton(
          tooltip: tip,
          iconSize: 32,
          icon: Icon(icon),
          onPressed: onPressed,
        );

    // Buttons can't take focus so keyboard shortcuts (e.g. Space) always reach
    // the timer instead of activating a focused button.
    return ExcludeFocus(
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          btn(
            'Restart tournament (Shift+R)',
            Icons.history,
            onResetTournament,
          ),
          btn(
            'Previous level (←)',
            Icons.skip_previous,
            controller.previousLevel,
          ),
          btn(
            'Remove 1 minute (−)',
            Icons.remove,
            () => controller.adjustTime(const Duration(minutes: -1)),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size(160, 52),
              textStyle: const TextStyle(fontSize: 20),
            ),
            onPressed: controller.isFinished ? null : controller.toggle,
            icon: Icon(controller.isRunning ? Icons.pause : Icons.play_arrow),
            label: Text(controller.isRunning ? 'Pause' : 'Start'),
          ),
          btn(
            'Add 1 minute (+)',
            Icons.add,
            () => controller.adjustTime(const Duration(minutes: 1)),
          ),
          btn(
            'Next level (→)',
            Icons.skip_next,
            controller.nextLevel == null ? null : controller.nextLevelNow,
          ),
          btn('Restart level (R)', Icons.replay, controller.resetLevel),
        ],
      ),
    );
  }
}

/// Shows the current time of day, updating every second independently of
/// whether the tournament clock is running.
class _WallClock extends StatefulWidget {
  const _WallClock({required this.controller});

  final TournamentController controller;

  @override
  State<_WallClock> createState() => _WallClockState();
}

class _WallClockState extends State<_WallClock> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      const Duration(milliseconds: 250),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.schedule, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Text(
          formatClock(widget.controller.now),
          key: const Key('wallClock'),
          style: theme.textTheme.headlineMedium?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
