import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/blind_level.dart';
import '../models/structure_storage.dart';

/// Editor for the tournament's blind structure. Pops with a
/// [TournamentStructure] when saved, or null when cancelled.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.initial});

  final TournamentStructure initial;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _EditableLevel {
  _EditableLevel(BlindLevel level)
    : id = _nextId++,
      isBreak = level.isBreak,
      smallBlind = TextEditingController(
        text: level.isBreak ? '' : '${level.smallBlind}',
      ),
      bigBlind = TextEditingController(
        text: level.isBreak ? '' : '${level.bigBlind}',
      ),
      ante = TextEditingController(
        text: level.isBreak || level.ante == 0 ? '' : '${level.ante}',
      ),
      minutes = TextEditingController(text: '${level.durationMinutes}'),
      bigBlindFollowsSmall =
          !level.isBreak && level.bigBlind == level.smallBlind * 2;

  static int _nextId = 0;

  final int id;
  final bool isBreak;
  final TextEditingController smallBlind;
  final TextEditingController bigBlind;
  final TextEditingController ante;
  final TextEditingController minutes;

  /// While true, editing the small blind keeps the big blind at 2x.
  bool bigBlindFollowsSmall;

  int? _parse(TextEditingController c, {bool allowEmpty = false}) {
    final t = c.text.trim().replaceAll(',', '');
    if (t.isEmpty) return allowEmpty ? 0 : null;
    return int.tryParse(t);
  }

  int? get sbValue => _parse(smallBlind);
  int? get bbValue => _parse(bigBlind);
  int? get anteValue => _parse(ante, allowEmpty: true);
  int? get minutesValue => _parse(minutes);

  String? get error {
    final m = minutesValue;
    if (m == null || m <= 0) return 'Minutes must be a positive number';
    if (isBreak) return null;
    final sb = sbValue, bb = bbValue, a = anteValue;
    if (sb == null || sb <= 0) return 'Small blind must be a positive number';
    if (bb == null || bb <= 0) return 'Big blind must be a positive number';
    if (bb < sb) return 'Big blind must be at least the small blind';
    if (a == null || a < 0) return 'Ante must be zero or a positive number';
    return null;
  }

  BlindLevel toLevel() => isBreak
      ? BlindLevel.breakLevel(durationMinutes: minutesValue!)
      : BlindLevel(
          smallBlind: sbValue!,
          bigBlind: bbValue!,
          ante: anteValue!,
          durationMinutes: minutesValue!,
        );

  void dispose() {
    smallBlind.dispose();
    bigBlind.dispose();
    ante.dispose();
    minutes.dispose();
  }
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _title;
  late List<_EditableLevel> _rows;
  bool _showErrors = false;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.initial.title);
    _rows = widget.initial.levels.map(_EditableLevel.new).toList();
  }

  @override
  void dispose() {
    _title.dispose();
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  void _replaceRows(List<BlindLevel> levels) {
    setState(() {
      for (final r in _rows) {
        r.dispose();
      }
      _rows = levels.map(_EditableLevel.new).toList();
      _showErrors = false;
    });
  }

  BlindLevel? get _lastPlayingLevel {
    for (final r in _rows.reversed) {
      if (!r.isBreak && r.error == null) return r.toLevel();
    }
    return null;
  }

  void _addLevel() {
    final last = _lastPlayingLevel;
    final sb = last == null ? 25 : niceRound(last.smallBlind * 1.5);
    final safeSb = last != null && sb <= last.smallBlind
        ? last.smallBlind * 2
        : sb;
    setState(() {
      _rows.add(
        _EditableLevel(
          BlindLevel(
            smallBlind: safeSb,
            bigBlind: safeSb * 2,
            ante: last != null && last.ante > 0 ? safeSb * 2 : 0,
            durationMinutes: last?.durationMinutes ?? 20,
          ),
        ),
      );
    });
  }

  void _addBreak() {
    setState(() {
      _rows.add(
        _EditableLevel(const BlindLevel.breakLevel(durationMinutes: 10)),
      );
    });
  }

  void _removeRow(_EditableLevel row) {
    setState(() => _rows.remove(row));
    row.dispose();
  }

  void _save() {
    final hasErrors = _rows.any((r) => r.error != null);
    if (_rows.where((r) => !r.isBreak).isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one blind level.')),
      );
      return;
    }
    if (hasErrors) {
      setState(() => _showErrors = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fix the highlighted levels first.')),
      );
      return;
    }
    final title = _title.text.trim();
    Navigator.of(context).pop(
      TournamentStructure(
        title: title.isEmpty ? 'Poker Tournament' : title,
        levels: _rows.map((r) => r.toLevel()).toList(),
      ),
    );
  }

  Future<void> _openGenerator() async {
    final levels = await showDialog<List<BlindLevel>>(
      context: context,
      builder: (context) => const _GeneratorDialog(),
    );
    if (levels != null && levels.isNotEmpty) _replaceRows(levels);
  }

  Future<void> _loadDefaults() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Load default structure?'),
        content: const Text('This replaces all levels in the editor.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Load'),
          ),
        ],
      ),
    );
    if (ok == true) _replaceRows(defaultLevels());
  }

  @override
  Widget build(BuildContext context) {
    var playingNumber = 0;
    final labels = [
      for (final r in _rows) r.isBreak ? 'Break' : 'Level ${++playingNumber}',
    ];

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyS, control: true): _save,
        const SingleActivator(LogicalKeyboardKey.keyS, meta: true): _save,
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.of(context).pop(),
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Blind Structure'),
          actions: [
            TextButton.icon(
              onPressed: _openGenerator,
              icon: const Icon(Icons.auto_fix_high),
              label: const Text('Generate…'),
            ),
            TextButton.icon(
              onPressed: _loadDefaults,
              icon: const Icon(Icons.restore),
              label: const Text('Defaults'),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save),
              label: const Text('Save (Ctrl+S)'),
            ),
            const SizedBox(width: 16),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: TextField(
                    controller: _title,
                    decoration: const InputDecoration(
                      labelText: 'Tournament name',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const _HeaderRow(),
                const Divider(height: 1),
                Expanded(
                  child: ReorderableListView.builder(
                    buildDefaultDragHandles: false,
                    padding: const EdgeInsets.only(bottom: 16),
                    itemCount: _rows.length,
                    onReorderItem: (oldIndex, newIndex) {
                      setState(() {
                        _rows.insert(newIndex, _rows.removeAt(oldIndex));
                      });
                    },
                    itemBuilder: (context, i) {
                      final row = _rows[i];
                      return _LevelRow(
                        key: ValueKey(row.id),
                        index: i,
                        label: labels[i],
                        row: row,
                        showError: _showErrors,
                        onChanged: () => setState(() {}),
                        onRemove: _rows.length > 1
                            ? () => _removeRow(row)
                            : null,
                      );
                    },
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _addLevel,
                        icon: const Icon(Icons.add),
                        label: const Text('Add level'),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed: _addBreak,
                        icon: const Icon(Icons.coffee),
                        label: const Text('Add break'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelLarge;
    return Padding(
      padding: const EdgeInsets.fromLTRB(52, 8, 60, 8),
      child: Row(
        children: [
          SizedBox(width: 90, child: Text('', style: style)),
          Expanded(child: Text('Small blind', style: style)),
          Expanded(child: Text('Big blind', style: style)),
          Expanded(child: Text('Ante', style: style)),
          Expanded(child: Text('Minutes', style: style)),
        ],
      ),
    );
  }
}

class _LevelRow extends StatelessWidget {
  const _LevelRow({
    super.key,
    required this.index,
    required this.label,
    required this.row,
    required this.showError,
    required this.onChanged,
    required this.onRemove,
  });

  final int index;
  final String label;
  final _EditableLevel row;
  final bool showError;
  final VoidCallback onChanged;
  final VoidCallback? onRemove;

  Widget _field(
    TextEditingController c, {
    String? hint,
    ValueChanged<String>? onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: TextField(
        controller: c,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
          isDense: true,
          hintText: hint,
          border: const OutlineInputBorder(),
        ),
        onChanged: onChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final error = showError ? row.error : null;
    return Container(
      color: row.isBreak
          ? theme.colorScheme.secondaryContainer.withValues(alpha: 0.3)
          : null,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ReorderableDragStartListener(
                index: index,
                child: const MouseRegion(
                  cursor: SystemMouseCursors.grab,
                  child: Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(Icons.drag_indicator),
                  ),
                ),
              ),
              SizedBox(
                width: 90,
                child: Text(
                  label,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (row.isBreak)
                const Expanded(
                  flex: 3,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4),
                    child: Text('— break —', textAlign: TextAlign.center),
                  ),
                )
              else ...[
                Expanded(
                  child: _field(
                    row.smallBlind,
                    onChanged: (v) {
                      final sb = int.tryParse(v);
                      if (row.bigBlindFollowsSmall && sb != null) {
                        row.bigBlind.text = '${sb * 2}';
                      }
                      onChanged();
                    },
                  ),
                ),
                Expanded(
                  child: _field(
                    row.bigBlind,
                    onChanged: (_) {
                      row.bigBlindFollowsSmall = false;
                      onChanged();
                    },
                  ),
                ),
                Expanded(
                  child: _field(
                    row.ante,
                    hint: 'none',
                    onChanged: (_) => onChanged(),
                  ),
                ),
              ],
              Expanded(
                child: _field(row.minutes, onChanged: (_) => onChanged()),
              ),
              IconButton(
                tooltip: 'Remove',
                icon: const Icon(Icons.delete_outline),
                onPressed: onRemove,
              ),
            ],
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(left: 138, top: 2),
              child: Text(
                error,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
        ],
      ),
    );
  }
}

class _GeneratorDialog extends StatefulWidget {
  const _GeneratorDialog();

  @override
  State<_GeneratorDialog> createState() => _GeneratorDialogState();
}

class _GeneratorDialogState extends State<_GeneratorDialog> {
  final _formKey = GlobalKey<FormState>();
  final _startSb = TextEditingController(text: '25');
  final _multiplier = TextEditingController(text: '1.5');
  final _count = TextEditingController(text: '15');
  final _minutes = TextEditingController(text: '20');
  final _breakEvery = TextEditingController(text: '4');
  final _breakMinutes = TextEditingController(text: '10');
  final _anteFrom = TextEditingController(text: '0');

  @override
  void dispose() {
    for (final c in [
      _startSb,
      _multiplier,
      _count,
      _minutes,
      _breakEvery,
      _breakMinutes,
      _anteFrom,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _intValidator(String? v, {int min = 1}) {
    final n = int.tryParse(v?.trim() ?? '');
    if (n == null || n < min) return 'Enter a whole number ≥ $min';
    return null;
  }

  void _generate() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      generateLevels(
        startingSmallBlind: int.parse(_startSb.text.trim()),
        multiplier: double.parse(_multiplier.text.trim()),
        levelCount: int.parse(_count.text.trim()),
        levelMinutes: int.parse(_minutes.text.trim()),
        breakEvery: int.parse(_breakEvery.text.trim()),
        breakMinutes: int.parse(_breakMinutes.text.trim()),
        anteFromLevel: int.parse(_anteFrom.text.trim()),
      ),
    );
  }

  Widget _field(
    TextEditingController c,
    String label, {
    String? helper,
    FormFieldValidator<String>? validator,
    bool decimal = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: TextFormField(
        controller: c,
        keyboardType: TextInputType.numberWithOptions(decimal: decimal),
        decoration: InputDecoration(
          labelText: label,
          helperText: helper,
          border: const OutlineInputBorder(),
        ),
        validator: validator ?? _intValidator,
        onFieldSubmitted: (_) => _generate(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Generate blind progression'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _field(_startSb, 'Starting small blind'),
                _field(
                  _multiplier,
                  'Increase per level (multiplier)',
                  helper: 'e.g. 1.5 = blinds grow ~50% each level',
                  decimal: true,
                  validator: (v) {
                    final d = double.tryParse(v?.trim() ?? '');
                    if (d == null || d <= 1 || d > 5) {
                      return 'Enter a number between 1 and 5 (exclusive of 1)';
                    }
                    return null;
                  },
                ),
                _field(_count, 'Number of levels'),
                _field(_minutes, 'Minutes per level'),
                _field(
                  _breakEvery,
                  'Break after every N levels',
                  helper: '0 = no breaks',
                  validator: (v) => _intValidator(v, min: 0),
                ),
                _field(_breakMinutes, 'Break length (minutes)'),
                _field(
                  _anteFrom,
                  'Big-blind ante starting at level',
                  helper: '0 = no antes',
                  validator: (v) => _intValidator(v, min: 0),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _generate, child: const Text('Generate')),
      ],
    );
  }
}
