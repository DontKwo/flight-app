import 'dart:math' as math;

typedef CruiseEstimate = ({
  double minutes,
  double tripUsGal,
  double reserveUsGal,
  double totalUsGal,
});

typedef DescentEstimate = ({double minutes, double distanceNm});
typedef WindComponents = ({double headwindKt, double crosswindFromRightKt});
typedef WindCorrection = ({double headingTrueDeg, double groundSpeedKt});

CruiseEstimate estimateCruise({
  required double distanceNm,
  required double groundSpeedKt,
  required double burnUsGalPerHour,
  required double reserveMinutes,
}) {
  _nonNegative(distanceNm, 'Distance');
  _positive(groundSpeedKt, 'Ground speed');
  _positive(burnUsGalPerHour, 'Fuel burn');
  _nonNegative(reserveMinutes, 'Reserve time');
  final double hours = distanceNm / groundSpeedKt;
  final double minutes = hours * 60;
  final double trip = hours * burnUsGalPerHour;
  final double reserve = reserveMinutes / 60 * burnUsGalPerHour;
  final double total = trip + reserve;
  _finite(minutes, 'Cruise time');
  _finite(total, 'Fuel estimate');
  return (
    minutes: minutes,
    tripUsGal: trip,
    reserveUsGal: reserve,
    totalUsGal: total,
  );
}

DescentEstimate estimateDescent({
  required double startFt,
  required double targetFt,
  required double descentFtPerMinute,
  required double groundSpeedKt,
}) {
  _finite(startFt, 'Starting altitude');
  _finite(targetFt, 'Target altitude');
  _positive(descentFtPerMinute, 'Descent rate');
  _positive(groundSpeedKt, 'Ground speed');
  if (startFt <= targetFt) {
    throw ArgumentError('Target altitude must be below starting altitude.');
  }
  final double minutes = (startFt - targetFt) / descentFtPerMinute;
  final double distance = minutes / 60 * groundSpeedKt;
  _finite(minutes, 'Descent time');
  _finite(distance, 'Descent distance');
  return (minutes: minutes, distanceNm: distance);
}

WindComponents resolveRunwayWind({
  required double runwayHeadingDeg,
  required double windFromDeg,
  required double windKt,
}) {
  _direction(runwayHeadingDeg, 'Runway heading');
  _direction(windFromDeg, 'Wind direction');
  _nonNegative(windKt, 'Wind speed');
  final double angle = (windFromDeg - runwayHeadingDeg) * math.pi / 180;
  return (
    headwindKt: windKt * math.cos(angle),
    crosswindFromRightKt: windKt * math.sin(angle),
  );
}

WindCorrection correctForWind({
  required double courseTrueDeg,
  required double trueAirspeedKt,
  required double windFromTrueDeg,
  required double windKt,
}) {
  _positive(trueAirspeedKt, 'True airspeed');
  final WindComponents wind = resolveRunwayWind(
    runwayHeadingDeg: courseTrueDeg,
    windFromDeg: windFromTrueDeg,
    windKt: windKt,
  );
  final double ratio = wind.crosswindFromRightKt / trueAirspeedKt;
  if (ratio.abs() > 1) {
    throw ArgumentError('This airspeed cannot hold the course in this wind.');
  }
  final double correction = math.asin(ratio);
  final double groundSpeed =
      trueAirspeedKt * math.sqrt(1 - ratio * ratio) - wind.headwindKt;
  if (groundSpeed <= 1e-9) {
    throw ArgumentError('This wind leaves no forward ground speed.');
  }
  _finite(groundSpeed, 'Ground speed');
  return (
    headingTrueDeg: (courseTrueDeg + correction * 180 / math.pi) % 360,
    groundSpeedKt: groundSpeed,
  );
}

void _finite(double value, String name) {
  if (!value.isFinite) throw ArgumentError('$name must be a finite number.');
}

void _positive(double value, String name) {
  _finite(value, name);
  if (value <= 0) throw ArgumentError('$name must be greater than zero.');
}

void _nonNegative(double value, String name) {
  _finite(value, name);
  if (value < 0) throw ArgumentError('$name must be zero or greater.');
}

void _direction(double value, String name) {
  _nonNegative(value, name);
  if (value > 360) throw ArgumentError('$name must be between 0 and 360°.');
}
