import 'dart:convert';

import 'package:flutter/services.dart';

enum ChartAge { upcoming, effective, expired }

class SectionalChart {
  const SectionalChart({
    required this.title,
    required this.effectiveUtc,
    required this.expiresUtc,
    required this.south,
    required this.west,
    required this.north,
    required this.east,
  });

  final String title;
  final DateTime effectiveUtc;
  final DateTime expiresUtc;
  final double south;
  final double west;
  final double north;
  final double east;

  ChartAge ageAt(DateTime now) {
    if (now.isBefore(effectiveUtc)) return ChartAge.upcoming;
    if (!now.isBefore(expiresUtc)) return ChartAge.expired;
    return ChartAge.effective;
  }
}

Future<SectionalChart> readSectionalChart(AssetBundle bundle) async {
  final Map<String, dynamic> data =
      jsonDecode(await bundle.loadString('assets/charts/seattle.json'))
          as Map<String, dynamic>;
  return SectionalChart(
    title: data['title'] as String,
    effectiveUtc: DateTime.parse(data['effectiveUtc'] as String),
    expiresUtc: DateTime.parse(data['expiresUtc'] as String),
    south: (data['south'] as num).toDouble(),
    west: (data['west'] as num).toDouble(),
    north: (data['north'] as num).toDouble(),
    east: (data['east'] as num).toDouble(),
  );
}
