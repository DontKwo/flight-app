import 'package:flight_core/flight_calculator.dart';
import 'package:test/test.dart';

void main() {
  test('FAA cruise time example and separately specified reserve', () {
    final CruiseEstimate result = estimateCruise(
      distanceNm: 98,
      groundSpeedKt: 100,
      burnUsGalPerHour: 10,
      reserveMinutes: 45,
    );
    expect(result.minutes, closeTo(58.8, 1e-10));
    expect(result.tripUsGal, closeTo(9.8, 1e-10));
    expect(result.reserveUsGal, 7.5);
    expect(result.totalUsGal, closeTo(17.3, 1e-10));
  });

  test('loss of 6000 ft at 500 ft/min and 120 kt', () {
    final DescentEstimate result = estimateDescent(
      startFt: 8500,
      targetFt: 2500,
      descentFtPerMinute: 500,
      groundSpeedKt: 120,
    );
    expect(result.minutes, 12);
    expect(result.distanceNm, 24);
  });

  test('runway wind sides, headwind, tailwind, and direction wrap', () {
    final WindComponents right = resolveRunwayWind(
      runwayHeadingDeg: 360,
      windFromDeg: 30,
      windKt: 20,
    );
    expect(right.crosswindFromRightKt, closeTo(10, 1e-10));
    expect(right.headwindKt, closeTo(17.320508076, 1e-8));
    final WindComponents left = resolveRunwayWind(
      runwayHeadingDeg: 0,
      windFromDeg: 270,
      windKt: 15,
    );
    expect(left.crosswindFromRightKt, closeTo(-15, 1e-10));
    final WindComponents tail = resolveRunwayWind(
      runwayHeadingDeg: 90,
      windFromDeg: 270,
      windKt: 15,
    );
    expect(tail.headwindKt, closeTo(-15, 1e-10));
  });

  test('crosswind correction maintains the requested true course', () {
    final WindCorrection result = correctForWind(
      courseTrueDeg: 0,
      trueAirspeedKt: 100,
      windFromTrueDeg: 270,
      windKt: 50,
    );
    expect(result.headingTrueDeg, closeTo(330, 1e-10));
    expect(result.groundSpeedKt, closeTo(86.602540378, 1e-8));
  });

  test('impossible courses and invalid inputs fail explicitly', () {
    for (final double invalid in <double>[0, -1, double.nan, double.infinity]) {
      expect(
        () => estimateCruise(
          distanceNm: 98,
          groundSpeedKt: invalid,
          burnUsGalPerHour: 10,
          reserveMinutes: 45,
        ),
        throwsArgumentError,
      );
    }
    expect(
      () => estimateDescent(
        startFt: 2500,
        targetFt: 8500,
        descentFtPerMinute: 500,
        groundSpeedKt: 120,
      ),
      throwsArgumentError,
    );
    for (final double windFrom in <double>[0, 90]) {
      expect(
        () => correctForWind(
          courseTrueDeg: 0,
          trueAirspeedKt: 100,
          windFromTrueDeg: windFrom,
          windKt: 101,
        ),
        throwsArgumentError,
      );
    }
  });
}
