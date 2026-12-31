import 'package:flight_core/preview_airports.dart';
import 'package:material_ui/material_ui.dart';

import '../data/seattle_airport_preview.dart';

class RegionAirportsDialog extends StatefulWidget {
  const RegionAirportsDialog({super.key});

  @override
  State<RegionAirportsDialog> createState() => _RegionAirportsDialogState();
}

class _RegionAirportsDialogState extends State<RegionAirportsDialog> {
  final TextEditingController _search = TextEditingController();
  bool _regionOpened = false;
  PreviewAirport? _airport;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final PreviewAirport? airport = _airport;
    return AlertDialog(
      title: Text(
        airport?.name ?? (_regionOpened ? 'Airport lookup' : 'Regions'),
      ),
      scrollable: true,
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (!_regionOpened) ...<Widget>[
              const Text(
                'One bundled preview region. Regional downloads are unavailable.',
              ),
              const SizedBox(height: 12),
              ListTile(
                key: const ValueKey<String>('regions.open-seattle'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.map_outlined),
                title: const Text(seattlePreviewRegion),
                subtitle: const Text('Open the offline airport sample'),
                onTap: () => setState(() => _regionOpened = true),
              ),
            ] else ...<Widget>[
              SelectionArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      seattlePreviewRegion,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const Text(
                      'Fictional airport data. Synthetic sample v1, no effective dates. Do not use for navigation.',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                key: const ValueKey<String>('regions.back'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  alignment: AlignmentDirectional.centerStart,
                ),
                onPressed: () => setState(() {
                  if (airport != null) {
                    _airport = null;
                  } else {
                    _regionOpened = false;
                    _search.clear();
                  }
                }),
                child: Text(
                  airport == null ? 'Back to regions' : 'Back to results',
                ),
              ),
              const SizedBox(height: 8),
              if (airport == null)
                ..._searchResults()
              else
                SelectionArea(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: _details(airport),
                  ),
                ),
            ],
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          key: const ValueKey<String>('regions.close'),
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }

  List<Widget> _searchResults() {
    final List<PreviewAirport> results = seattlePreviewAirports
        .where((PreviewAirport airport) => airport.matches(_search.text))
        .toList(growable: false);
    return <Widget>[
      TextField(
        key: const ValueKey<String>('regions.search'),
        controller: _search,
        decoration: const InputDecoration(labelText: 'Airport name or ID'),
        onChanged: (String _) => setState(() {}),
      ),
      const SizedBox(height: 8),
      for (final PreviewAirport airport in results)
        ListTile(
          key: ValueKey<String>('regions.airport-${airport.id}'),
          contentPadding: EdgeInsets.zero,
          title: Text(airport.name),
          subtitle: Text(airport.id),
          onTap: () => setState(() => _airport = airport),
        ),
      if (results.isEmpty)
        Semantics(
          liveRegion: true,
          child: const Text('No fictional airports match this search.'),
        ),
    ];
  }

  List<Widget> _details(PreviewAirport airport) {
    final PreviewRunway? runway = airport.runway;
    return <Widget>[
      Text('Fictional ID: ${airport.id}'),
      if (runway == null)
        const Text('Runway data: unavailable')
      else
        Text(
          'Runway ${runway.designators}: ${runway.lengthFeet} ft, ${runway.surface}',
        ),
      const Text('Frequencies: unavailable'),
      const Text('Fuel: unavailable'),
    ];
  }
}
