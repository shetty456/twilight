import '../../../l10n/generated/app_localizations.dart';

enum SampleMoonPhase { amavasya, purnima }

typedef SamplePanchanga = ({
  String tithi,
  String nakshatra,
  SampleMoonPhase? moonPhase,
});

SamplePanchanga samplePanchanga(AppLocalizations strings, int day) {
  // Illustrative labels only. These sequences are unrelated to lunar dates.
  final tithis = [
    strings.sampleTithiTritiya,
    strings.sampleTithiPanchami,
    strings.sampleTithiAshtami,
    strings.sampleTithiDashami,
    strings.sampleTithiDvadashi,
  ];
  final nakshatras = [
    strings.sampleNakshatraAshwini,
    strings.sampleNakshatraRohini,
    strings.sampleNakshatraMagha,
    strings.sampleNakshatraHasta,
    strings.sampleNakshatraSwati,
    strings.sampleNakshatraRevati,
  ];
  final phase = switch (day) {
    9 => SampleMoonPhase.amavasya,
    23 => SampleMoonPhase.purnima,
    _ => null,
  };
  return (
    tithi: switch (phase) {
      SampleMoonPhase.amavasya => strings.amavasya,
      SampleMoonPhase.purnima => strings.purnima,
      null => tithis[(day - 1) % tithis.length],
    },
    nakshatra: nakshatras[(day - 1) % nakshatras.length],
    moonPhase: phase,
  );
}

/// Selected fixed-date observances for the two years covered by the prototype.
/// See the source notes in the app README.
String? fixedObservance(AppLocalizations strings, DateTime date) {
  if (date.year != 2026 && date.year != 2027) return null;
  return switch ((date.month, date.day)) {
    (1, 26) => strings.republicDay,
    (8, 15) => strings.independenceDay,
    (10, 2) => strings.gandhiJayanti,
    (11, 1) => strings.kannadaRajyotsava,
    (12, 25) => strings.christmas,
    _ => null,
  };
}
