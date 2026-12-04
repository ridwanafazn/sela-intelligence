import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'detail_screen.dart';
import 'editor_screen.dart';
import 'fixtures.dart';
import 'home_screen.dart';
import 'insight_screen.dart';
import 'splash.dart';
import 'tone.dart';

/// Checks large text on a device without changing the phone's settings:
/// --dart-define=TEXT_SCALE=1.3
const _textScale = String.fromEnvironment('TEXT_SCALE');

class PrototypeApp extends StatefulWidget {
  const PrototypeApp({super.key});

  @override
  State<PrototypeApp> createState() => _PrototypeAppState();
}

class _PrototypeAppState extends State<PrototypeApp> {
  /// Follows the phone until the sun/moon button overrides it for judging.
  ThemeMode _mode = ThemeMode.system;
  bool _splashDone = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SELA Coba',
      debugShowCheckedModeBanner: false,
      theme: toneTheme(Tone.day, Brightness.light),
      darkTheme: toneTheme(Tone.night, Brightness.dark),
      themeMode: _mode,
      builder: _textScale.isEmpty
          ? null
          : (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(double.parse(_textScale)),
              ),
              child: child!,
            ),
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 320),
        child: _splashDone
            ? _Shell(
                onToggleTheme: (isDark) => setState(
                  () => _mode = isDark ? ThemeMode.light : ThemeMode.dark,
                ),
              )
            : SplashIntro(onDone: () => setState(() => _splashDone = true)),
      ),
    );
  }
}

class _Shell extends StatefulWidget {
  const _Shell({required this.onToggleTheme});

  final ValueChanged<bool> onToggleTheme;

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  final _entries = sampleEntries();
  int _tab = 0;

  /// Opens a page for writing. Everything stays in memory.
  Future<Entry?> _write({Entry? entry, String? prompt}) async {
    final result = await Navigator.of(context).push<Entry>(
      MaterialPageRoute(
        builder: (_) => EditorScreen(entry: entry, prompt: prompt),
      ),
    );
    if (result == null || !mounted) return null;
    setState(() {
      if (!_entries.contains(result)) _entries.insert(0, result);
    });
    return result;
  }

  /// Opens a page for reading.
  Future<void> _read(Entry entry) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => DetailScreen(
          entry: entry,
          onEdit: () => _write(entry: entry),
          onOpenInsight: () {
            Navigator.of(context).pop();
            setState(() => _tab = 1);
          },
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final c = Tone.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: c.surface,
            systemNavigationBarIconBrightness: isDark
                ? Brightness.light
                : Brightness.dark,
          ),
      child: PopScope(
        canPop: _tab == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) setState(() => _tab = 0);
        },
        child: Scaffold(
          body: SafeArea(
            bottom: false,
            child: switch (_tab) {
              0 => HomeScreen(
                entries: _entries,
                onWrite: _write,
                onRead: _read,
                onOpenInsight: () => setState(() => _tab = 1),
                onToggleTheme: () => widget.onToggleTheme(isDark),
              ),
              1 => InsightScreen(
                entries: _entries,
                onWrite: _write,
                onRead: _read,
              ),
              _ => Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    'Layar ini belum digambar di contoh.',
                    textAlign: TextAlign.center,
                    style: c.text(14, color: c.muted),
                  ),
                ),
              ),
            },
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (index) => setState(() => _tab = index),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.menu_book_outlined),
                selectedIcon: Icon(Icons.menu_book_rounded),
                label: 'Jurnal',
              ),
              NavigationDestination(
                icon: Icon(Icons.timeline_rounded),
                label: 'Insight',
              ),
              NavigationDestination(
                icon: Icon(Icons.chat_bubble_outline_rounded),
                selectedIcon: Icon(Icons.chat_bubble_rounded),
                label: 'Companion',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline_rounded),
                selectedIcon: Icon(Icons.person_rounded),
                label: 'Profil',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
