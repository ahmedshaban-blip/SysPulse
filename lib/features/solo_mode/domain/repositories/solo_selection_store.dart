import '../entities/solo_selection.dart';

/// What the user picked, kept between launches.
abstract class SoloSelectionStore {
  Future<SoloSelection> load();

  Future<void> save(SoloSelection selection);
}
