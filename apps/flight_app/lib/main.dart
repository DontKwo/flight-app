import 'package:material_ui/material_ui.dart';

import 'calculator/calculator_page.dart';
import 'data/sectional_chart.dart';
import 'map/sectional_page.dart';
import 'platform/offline_status.dart';

void main() => runApp(FlightApp(now: DateTime.now));

class FlightApp extends StatefulWidget {
  const FlightApp({
    super.key,
    required this.now,
    this.loadChart = readSectionalChart,
  });

  final DateTime Function() now;
  final ChartLoader loadChart;

  @override
  State<FlightApp> createState() => _FlightAppState();
}

class _FlightAppState extends State<FlightApp> {
  bool _dark = true;
  late final Stream<String>? _offlineStatus = watchOfflineStatus();

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Flight App',
    debugShowCheckedModeBanner: false,
    theme: _theme(Brightness.light),
    darkTheme: _theme(Brightness.dark),
    themeMode: _dark ? ThemeMode.dark : ThemeMode.light,
    home: DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Flight App'),
          actions: <Widget>[
            IconButton(
              tooltip: _dark ? 'Light mode' : 'Dark mode',
              icon: Icon(
                _dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              ),
              onPressed: () => setState(() => _dark = !_dark),
            ),
          ],
          bottom: const TabBar(
            tabs: <Tab>[
              Tab(text: 'Map', icon: Icon(Icons.map_outlined)),
              Tab(text: 'Calculator', icon: Icon(Icons.calculate_outlined)),
            ],
          ),
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _SafetyBanner(offlineStatus: _offlineStatus),
            Expanded(
              child: TabBarView(
                physics: const NeverScrollableScrollPhysics(),
                children: <Widget>[
                  SectionalPage(loadChart: widget.loadChart, now: widget.now),
                  const CalculatorPage(),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  ThemeData _theme(Brightness brightness) {
    final bool dark = brightness == Brightness.dark;
    final ColorScheme colors = ColorScheme.fromSeed(
      seedColor: const Color(0xFF207493),
      brightness: brightness,
      surface: dark ? const Color(0xFF111B25) : const Color(0xFFF9FAFB),
    );
    return ThemeData(
      colorScheme: colors,
      brightness: brightness,
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(120, 48)),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
    );
  }
}

class _SafetyBanner extends StatelessWidget {
  const _SafetyBanner({required this.offlineStatus});

  final Stream<String>? offlineStatus;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colors.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Wrap(
          spacing: 24,
          runSpacing: 4,
          alignment: WrapAlignment.spaceBetween,
          children: <Widget>[
            Text(
              'Uncertified situational-awareness aid. Preview only. Do not use for navigation.',
              style: TextStyle(color: colors.onTertiaryContainer),
            ),
            if (offlineStatus != null)
              StreamBuilder<String>(
                stream: offlineStatus,
                builder: (BuildContext context, AsyncSnapshot<String> status) {
                  return Semantics(
                    liveRegion: true,
                    child: Text(switch (status.data) {
                      'ready' => 'Preview ready offline',
                      'unavailable' => 'Offline storage unavailable',
                      _ => 'Saving preview for offline use',
                    }, style: TextStyle(color: colors.onTertiaryContainer)),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
