import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../data/sectional_chart.dart';
import 'region_airports_dialog.dart';

typedef ChartLoader = Future<SectionalChart> Function(AssetBundle bundle);

class SectionalPage extends StatefulWidget {
  const SectionalPage({super.key, required this.loadChart, required this.now});

  final ChartLoader loadChart;
  final DateTime Function() now;

  @override
  State<SectionalPage> createState() => _SectionalPageState();
}

class _SectionalPageState extends State<SectionalPage>
    with AutomaticKeepAliveClientMixin<SectionalPage> {
  Future<SectionalChart>? _chart;

  @override
  bool get wantKeepAlive => true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _chart ??= widget.loadChart(DefaultAssetBundle.of(context));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        FutureBuilder<SectionalChart>(
          future: _chart,
          builder:
              (BuildContext context, AsyncSnapshot<SectionalChart> snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Sectional chart unavailable.'),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: 'Loading sectional chart',
                    ),
                  );
                }
                return _ChartView(
                  sectional: snapshot.requireData,
                  now: widget.now,
                );
              },
        ),
        PositionedDirectional(
          top: 12,
          start: 12,
          child: FilledButton.tonalIcon(
            style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (BuildContext context) => const RegionAirportsDialog(),
            ),
            icon: const Icon(Icons.place_outlined),
            label: const Text('Regions & airports'),
          ),
        ),
      ],
    );
  }
}

class _ChartView extends StatefulWidget {
  const _ChartView({required this.sectional, required this.now});

  final SectionalChart sectional;
  final DateTime Function() now;

  @override
  State<_ChartView> createState() => _ChartViewState();
}

class _ChartViewState extends State<_ChartView> {
  final MapController _controller = MapController();
  Timer? _cycleTimer;
  bool _ready = false;
  bool _imageFailed = false;
  static const LatLng _center = LatLng(47.565, -122.33);

  @override
  void initState() {
    super.initState();
    _scheduleCycleBoundary();
  }

  void _scheduleCycleBoundary() {
    final DateTime now = widget.now();
    final SectionalChart chart = widget.sectional;
    final DateTime boundary = now.isBefore(chart.effectiveUtc)
        ? chart.effectiveUtc
        : chart.expiresUtc;
    if (!now.isBefore(boundary)) return;
    final Duration remaining = boundary.difference(now);
    const Duration recheckAfter = Duration(hours: 12);
    _cycleTimer = Timer(
      remaining < recheckAfter ? remaining : recheckAfter,
      () {
        setState(() {});
        _scheduleCycleBoundary();
      },
    );
  }

  void _zoom(double amount) {
    if (!_ready) return;
    final MapCamera camera = _controller.camera;
    _controller.move(camera.center, (camera.zoom + amount).clamp(8.0, 14.0));
  }

  void _reset() {
    if (_ready) _controller.move(_center, 10);
  }

  void _reportMissingImage() {
    if (_imageFailed) return;
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (mounted && !_imageFailed) setState(() => _imageFailed = true);
    });
  }

  @override
  void dispose() {
    _cycleTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final SectionalChart chart = widget.sectional;
    final LatLngBounds bounds = LatLngBounds(
      LatLng(chart.south, chart.west),
      LatLng(chart.north, chart.east),
    );
    final Widget map = Stack(
      fit: StackFit.expand,
      children: <Widget>[
        ColoredBox(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
        ),
        Semantics(
          label:
              'Seattle sectional chart preview. Pan or zoom to inspect the chart.',
          child: FlutterMap(
            mapController: _controller,
            options: MapOptions(
              backgroundColor: Colors.transparent,
              initialCenter: _center,
              initialZoom: 10,
              minZoom: 8,
              maxZoom: 14,
              cameraConstraint: CameraConstraint.containCenter(bounds: bounds),
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
              onMapReady: () => _ready = true,
            ),
            children: <Widget>[
              OverlayImageLayer(
                overlayImages: <BaseOverlayImage>[
                  _PreviewOverlay(bounds: bounds, onError: _reportMissingImage),
                ],
              ),
            ],
          ),
        ),
        if (_imageFailed)
          const Center(child: Text('Sectional chart image unavailable.')),
        Positioned(
          right: 12,
          bottom: 12,
          child: Material(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            child: Column(
              children: <Widget>[
                IconButton(
                  tooltip: 'Zoom in',
                  onPressed: () => _zoom(1),
                  icon: const Icon(Icons.add),
                ),
                IconButton(
                  tooltip: 'Zoom out',
                  onPressed: () => _zoom(-1),
                  icon: const Icon(Icons.remove),
                ),
                IconButton(
                  tooltip: 'Reset map view',
                  onPressed: _reset,
                  icon: const Icon(Icons.filter_center_focus),
                ),
              ],
            ),
          ),
        ),
      ],
    );
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final Widget status = _ChartStatus(
          chart: chart,
          now: widget.now(),
          imageFailed: _imageFailed,
        );
        if (constraints.maxWidth >= 850) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(child: map),
              const VerticalDivider(width: 1),
              SizedBox(width: 290, child: status),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(child: map),
            const Divider(height: 1),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: constraints.maxHeight * 0.38,
              ),
              child: status,
            ),
          ],
        );
      },
    );
  }
}

class _PreviewOverlay extends OverlayImage {
  const _PreviewOverlay({required super.bounds, required this.onError})
    : super(imageProvider: const AssetImage('assets/charts/seattle.png'));

  final VoidCallback onError;

  @override
  Widget build(BuildContext context) => layout(
    context,
    child: Image(
      image: imageProvider,
      fit: BoxFit.fill,
      errorBuilder:
          (BuildContext context, Object error, StackTrace? stackTrace) {
            onError();
            return const SizedBox.shrink();
          },
    ),
  );
}

class _ChartStatus extends StatelessWidget {
  const _ChartStatus({
    required this.chart,
    required this.now,
    required this.imageFailed,
  });

  final SectionalChart chart;
  final DateTime now;
  final bool imageFailed;

  String _utc(DateTime date) {
    final String iso = date.toUtc().toIso8601String();
    return '${iso.substring(0, 10)} ${iso.substring(11, 16)} UTC';
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ChartAge age = chart.ageAt(now);
    final String status = imageFailed
        ? 'Chart unavailable'
        : switch (age) {
            ChartAge.upcoming => 'Chart not yet effective',
            ChartAge.effective => 'Current chart cycle',
            ChartAge.expired => 'Expired chart',
          };
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(chart.title, style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Central Puget Sound preview',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          Semantics(
            liveRegion: true,
            child: Text(
              status,
              style: theme.textTheme.titleMedium?.copyWith(
                color: !imageFailed && age == ChartAge.effective
                    ? theme.colorScheme.onSurface
                    : theme.colorScheme.error,
              ),
            ),
          ),
          Text('Effective ${_utc(chart.effectiveUtc)}'),
          Text('Expires ${_utc(chart.expiresUtc)}'),
          const SizedBox(height: 16),
          const Text(
            'GPS, weather, TFRs, NOTAMs and traffic are unavailable in this preview.',
          ),
        ],
      ),
    );
  }
}
