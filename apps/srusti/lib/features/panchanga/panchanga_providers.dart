import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/generated/app_localizations.dart';
import 'data/sample_panchanga_repository.dart';
import 'domain/panchanga_repository.dart';

final panchangaRepositoryProvider = Provider.autoDispose
    .family<PanchangaRepository, AppLocalizations>(
      (ref, strings) => SamplePanchangaRepository(strings),
    );
