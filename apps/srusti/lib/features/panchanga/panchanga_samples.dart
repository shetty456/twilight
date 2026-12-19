import '../../l10n/generated/app_localizations.dart';

enum MoonPhase { amavasya, purnima }

class PanchangaDay {
  const PanchangaDay({
    this.observances = const [],
    this.samvatsara,
    this.masa,
    this.paksha,
    this.tithi,
    this.nakshatra,
    this.yoga,
    this.karana,
    this.moonPhase,
    this.sunrise,
    this.sunset,
    this.rahuKala,
    this.yamaganda,
    this.gulika,
    this.isSample = false,
  });

  final List<String> observances;
  final String? samvatsara;
  final String? masa;
  final String? paksha;
  final String? tithi;
  final String? nakshatra;
  final String? yoga;
  final String? karana;
  final MoonPhase? moonPhase;
  final String? sunrise;
  final String? sunset;
  final String? rahuKala;
  final String? yamaganda;
  final String? gulika;
  final bool isSample;
}

final class PanchangaSamples {
  PanchangaSamples(this._strings);

  final AppLocalizations _strings;

  late final _tithis = [
    _strings.sampleTithiTritiya,
    _strings.sampleTithiPanchami,
    _strings.sampleTithiAshtami,
    _strings.sampleTithiDashami,
    _strings.sampleTithiDvadashi,
  ];

  late final _nakshatras = [
    _strings.sampleNakshatraAshwini,
    _strings.sampleNakshatraRohini,
    _strings.sampleNakshatraMagha,
    _strings.sampleNakshatraHasta,
    _strings.sampleNakshatraSwati,
    _strings.sampleNakshatraRevati,
  ];

  bool hasSamplesInMonth(DateTime month) =>
      month.year == 2026 || month.year == 2027;

  PanchangaDay forDate(DateTime date) {
    if (!hasSamplesInMonth(date)) return const PanchangaDay();

    // Illustrative labels only. These sequences are unrelated to lunar dates.
    final day = date.day;
    final phase = switch (day) {
      9 => MoonPhase.amavasya,
      23 => MoonPhase.purnima,
      _ => null,
    };
    final observance = _fixedObservance(date);
    return PanchangaDay(
      observances: [if (observance != null) observance],
      tithi: switch (phase) {
        MoonPhase.amavasya => _strings.amavasya,
        MoonPhase.purnima => _strings.purnima,
        null => _tithis[(day - 1) % _tithis.length],
      },
      nakshatra: _nakshatras[(day - 1) % _nakshatras.length],
      moonPhase: phase,
      isSample: true,
    );
  }

  /// Selected fixed-date observances. See the source notes in the app README.
  String? _fixedObservance(DateTime date) => switch ((date.month, date.day)) {
    (1, 26) => _strings.republicDay,
    (8, 15) => _strings.independenceDay,
    (10, 2) => _strings.gandhiJayanti,
    (11, 1) => _strings.kannadaRajyotsava,
    (12, 25) => _strings.christmas,
    _ => null,
  };
}
