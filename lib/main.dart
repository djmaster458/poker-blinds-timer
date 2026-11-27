import 'package:material_ui/material_ui.dart';

import 'models/structure_storage.dart';
import 'models/tournament_controller.dart';
import 'screens/settings_screen.dart';
import 'screens/timer_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = StructureStorage();
  final structure = await storage.load();
  runApp(PokerTimerApp(storage: storage, initialStructure: structure));
}

class PokerTimerApp extends StatefulWidget {
  const PokerTimerApp({
    super.key,
    required this.storage,
    required this.initialStructure,
  });

  final StructureStorage storage;
  final TournamentStructure initialStructure;

  @override
  State<PokerTimerApp> createState() => _PokerTimerAppState();
}

class _PokerTimerAppState extends State<PokerTimerApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final TournamentController _controller = TournamentController(
    levels: widget.initialStructure.levels,
    title: widget.initialStructure.title,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openSettings() async {
    final result = await _navigatorKey.currentState!.push(
      MaterialPageRoute<TournamentStructure>(
        builder: (_) => SettingsScreen(
          initial: TournamentStructure(
            title: _controller.title,
            levels: _controller.levels,
          ),
        ),
      ),
    );
    if (result == null) return;
    _controller.updateStructure(levels: result.levels, title: result.title);
    await widget.storage.save(result);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'Poker Blinds Timer',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1B7F3B),
          brightness: Brightness.dark,
        ),
      ),
      home: TimerScreen(controller: _controller, onOpenSettings: _openSettings),
    );
  }
}
