/// What a Solo session does to the apps the user did not pick.
enum SoloMode {
  freeze,
  close;

  String get label {
    switch (this) {
      case SoloMode.freeze:
        return 'Freeze';
      case SoloMode.close:
        return 'Close';
    }
  }

  static SoloMode fromName(String? name) {
    for (final SoloMode mode in SoloMode.values) {
      if (mode.name == name) return mode;
    }
    return SoloMode.freeze;
  }
}
