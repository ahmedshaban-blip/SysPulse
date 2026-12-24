/// What a registry write actually returned, so the page can say why Windows
/// refused instead of guessing. `errorCode` is the Win32 code from
/// `RegOpenKeyEx`/`RegSetValueEx`.
class RegistryWriteOutcome {
  const RegistryWriteOutcome.ok()
      : errorCode = 0,
        keyOpened = true;

  const RegistryWriteOutcome.failed(this.errorCode, {this.keyOpened = true});

  final int errorCode;

  /// False when the key itself could not be opened with write access, which is
  /// what a protected key does before any value is touched.
  final bool keyOpened;

  bool get ok => errorCode == 0;

  String describe() => 'error $errorCode (${registryErrorText(errorCode)})';
}

/// The Win32 codes these keys actually return, named. Anything else keeps its
/// number, which is the honest answer.
String registryErrorText(int code) => switch (code) {
      2 => 'the key does not exist',
      5 => 'access denied',
      32 => 'sharing violation',
      87 => 'invalid parameter',
      1168 => 'element not found',
      1314 => 'a required privilege is not held',
      _ => 'unrecognised Windows error',
    };
