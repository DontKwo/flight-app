import 'package:flight_core/flight_calculator.dart';
import 'package:material_ui/material_ui.dart';

enum Calculation {
  cruise(
    'Time and fuel',
    'How long will it take, and how much fuel will I use?',
  ),
  runwayWind(
    'Runway wind',
    'How much of the wind is blowing across the runway?',
  ),
  windCorrection(
    'Wind correction',
    'What heading should I fly to stay on course?',
  ),
  descent('Descent', 'How far out should I start descending?');

  const Calculation(this.label, this.question);

  final String label;
  final String question;

  List<({String label, String unit})> get inputs => switch (this) {
    cruise => const [
      (label: 'How far are you flying?', unit: 'nautical miles'),
      (label: 'How fast will you travel over the ground?', unit: 'knots'),
      (label: 'How much fuel do you burn each hour?', unit: 'US gal/hr'),
      (label: 'How many minutes of reserve fuel do you want?', unit: 'minutes'),
    ],
    runwayWind => const [
      (label: 'What is the runway heading?', unit: 'degrees'),
      (label: 'What direction is the wind coming from?', unit: 'degrees'),
      (label: 'How fast is the wind blowing?', unit: 'knots'),
    ],
    windCorrection => const [
      (label: 'What course do you want to follow?', unit: 'degrees true'),
      (label: 'What is your true airspeed?', unit: 'knots'),
      (label: 'What direction is the wind coming from?', unit: 'degrees true'),
      (label: 'How fast is the wind blowing?', unit: 'knots'),
    ],
    descent => const [
      (label: 'What altitude are you starting at?', unit: 'feet MSL'),
      (label: 'What altitude do you want to reach?', unit: 'feet MSL'),
      (label: 'How fast do you plan to descend?', unit: 'feet per minute'),
      (label: 'How fast will you travel over the ground?', unit: 'knots'),
    ],
  };

  String get guidance => switch (this) {
    cruise =>
      'Use your expected cruise fuel burn. Add taxi, climb and other fuel needs separately, and check the applicable reserve rules.',
    runwayWind =>
      'Use the same direction reference for the runway and the wind, either both true or both magnetic. Repeat with the gust speed if reported.',
    windCorrection =>
      'Use true directions for both the course and the wind. This assumes steady wind and airspeed.',
    descent =>
      'Use a steady descent rate and ground speed. Check terrain, weather and any altitude restrictions separately.',
  };

  List<String> solve(List<double> values) {
    switch (this) {
      case cruise:
        final CruiseEstimate result = estimateCruise(
          distanceNm: values[0],
          groundSpeedKt: values[1],
          burnUsGalPerHour: values[2],
          reserveMinutes: values[3],
        );
        return <String>[
          'Cruise time: ${_duration(result.minutes)}.',
          'Cruise fuel: ${_number(result.tripUsGal)} US gallons.',
          'Fuel for your chosen reserve: ${_number(result.reserveUsGal)} US gallons.',
          'Cruise plus reserve: ${_number(result.totalUsGal)} US gallons.',
        ];
      case runwayWind:
        final WindComponents result = resolveRunwayWind(
          runwayHeadingDeg: values[0],
          windFromDeg: values[1],
          windKt: values[2],
        );
        final double crosswind = result.crosswindFromRightKt;
        final double headwind = result.headwindKt;
        return <String>[
          if (crosswind.abs() < 0.05)
            'Crosswind: 0 knots.'
          else
            'Crosswind: ${_number(crosswind.abs())} knots from the ${crosswind > 0 ? 'right' : 'left'}.',
          if (headwind.abs() < 0.05)
            'Headwind or tailwind: 0 knots.'
          else
            '${headwind > 0 ? 'Headwind' : 'Tailwind'}: ${_number(headwind.abs())} knots.',
        ];
      case windCorrection:
        final WindCorrection result = correctForWind(
          courseTrueDeg: values[0],
          trueAirspeedKt: values[1],
          windFromTrueDeg: values[2],
          windKt: values[3],
        );
        return <String>[
          'Fly a true heading of ${_number((result.headingTrueDeg * 10).round() % 3600 / 10)}°.',
          'Estimated ground speed: ${_number(result.groundSpeedKt)} knots.',
        ];
      case descent:
        final DescentEstimate result = estimateDescent(
          startFt: values[0],
          targetFt: values[1],
          descentFtPerMinute: values[2],
          groundSpeedKt: values[3],
        );
        return <String>[
          'Start about ${_number(result.distanceNm)} nautical miles before your target.',
          'Time descending: ${_duration(result.minutes)}.',
        ];
    }
  }
}

String _number(double value) => value.toStringAsFixed(1);

String _duration(double minutes) {
  if (minutes >= 1e12) return '${_number(minutes)} minutes';
  final int roundedMinutes = minutes.round();
  if (roundedMinutes < 60) return '${_number(minutes)} minutes';
  return '${roundedMinutes ~/ 60} hr ${roundedMinutes % 60} min';
}

class CalculatorPage extends StatefulWidget {
  const CalculatorPage({super.key});

  @override
  State<CalculatorPage> createState() => _CalculatorPageState();
}

class _CalculatorPageState extends State<CalculatorPage>
    with AutomaticKeepAliveClientMixin<CalculatorPage> {
  Calculation _calculation = Calculation.cruise;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final TextTheme text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: <Widget>[
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text('Flight calculator', style: text.headlineMedium),
                const SizedBox(height: 16),
                DropdownButtonFormField<Calculation>(
                  initialValue: _calculation,
                  decoration: const InputDecoration(
                    labelText: 'What do you want to work out?',
                  ),
                  items: <DropdownMenuItem<Calculation>>[
                    for (final Calculation option in Calculation.values)
                      DropdownMenuItem<Calculation>(
                        value: option,
                        child: Text(option.label),
                      ),
                  ],
                  onChanged: (Calculation? next) {
                    if (next != null) setState(() => _calculation = next);
                  },
                ),
                const SizedBox(height: 24),
                _CalculationForm(
                  key: ValueKey<Calculation>(_calculation),
                  calculation: _calculation,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CalculationForm extends StatefulWidget {
  const _CalculationForm({super.key, required this.calculation});

  final Calculation calculation;

  @override
  State<_CalculationForm> createState() => _CalculationFormState();
}

class _CalculationFormState extends State<_CalculationForm> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late final List<TextEditingController> _controllers;
  List<String>? _results;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controllers = <TextEditingController>[
      for (int index = 0; index < widget.calculation.inputs.length; index++)
        TextEditingController(),
    ];
  }

  @override
  void dispose() {
    for (final TextEditingController controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  double? _parse(String? text) => double.tryParse((text ?? '').trim());

  void _calculate() {
    if (!(_form.currentState?.validate() ?? false)) return;
    try {
      final List<String> answer = widget.calculation.solve(<double>[
        for (final TextEditingController controller in _controllers)
          _parse(controller.text)!,
      ]);
      setState(() {
        _error = null;
        _results = answer;
      });
    } on ArgumentError catch (error) {
      setState(() {
        _results = null;
        _error = error.message.toString();
      });
    }
  }

  void _clearAnswer(String _) {
    if (_results == null && _error == null) return;
    setState(() {
      _results = null;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final Calculation calculation = widget.calculation;
    final ThemeData theme = Theme.of(context);
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(calculation.question, style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(calculation.guidance),
          const SizedBox(height: 20),
          for (final (int index, (:String label, :String unit))
              in calculation.inputs.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(label, style: theme.textTheme.labelLarge),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _controllers[index],
                    decoration: InputDecoration(labelText: unit),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    textInputAction: index == _controllers.length - 1
                        ? TextInputAction.done
                        : TextInputAction.next,
                    onChanged: _clearAnswer,
                    onFieldSubmitted: index == _controllers.length - 1
                        ? (String _) => _calculate()
                        : null,
                    validator: (String? value) =>
                        (_parse(value)?.isFinite ?? false)
                        ? null
                        : 'Enter a number in $unit.',
                  ),
                ],
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
              onPressed: _calculate,
              child: const Text('Calculate'),
            ),
          ),
          if (_error case final String message)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  message,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            ),
          if (_results case final List<String> answers)
            Semantics(
              liveRegion: true,
              child: Padding(
                padding: const EdgeInsets.only(top: 20, bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Estimate', style: theme.textTheme.titleLarge),
                    const SizedBox(height: 8),
                    for (final String answer in answers) SelectableText(answer),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
