enum MoonPhase { amavasya, purnima }

typedef PanchangaTime = ({int hour, int minute});
typedef PanchangaInterval = ({PanchangaTime start, PanchangaTime end});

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
  final PanchangaTime? sunrise;
  final PanchangaTime? sunset;
  final PanchangaInterval? rahuKala;
  final PanchangaInterval? yamaganda;
  final PanchangaInterval? gulika;
  final bool isSample;
}

abstract interface class PanchangaRepository {
  /// Looks up a civil calendar date. Missing values remain null.
  PanchangaDay forDate(DateTime date);

  bool hasSamplesInMonth(DateTime month);
}
