import 'update_strings.dart';

const UpdateStrings englishUpdateStrings = UpdateStrings(
  availableTitle: 'A new SysPulse is available',
  notNow: 'Not now',
  whatsNew: "What's new",
  noInstaller: 'This release has no installer attached, so there is nothing '
      'for SysPulse to open. Use the release page on GitHub.',
  later: 'Later',
  skipVersion: 'Skip this version',
  download: 'Download',
  noNotes: 'No release notes were published for this version.',
  runningVersion: 'Running {version}',
  newVersion: 'New {version}',
  openReleasePage: 'Open the release page',
  browserBlocked:
      'Windows did not open a browser for the download. Try again, or use the release page on GitHub.',
  downloading: 'Downloading the update',
  downloadingDetail: '{percent}% · {done} of {total} · {speed}/s',
  cancelDownload: 'Cancel',
  checkingFile: 'Checking the file…',
  installing: 'Installing. SysPulse will close now.',
  failedDigest: 'The file that arrived is not the one this release published, so it was not run.',
  failedSize: 'The file that arrived is not the size this release says, so it was not run.',
  failedLaunch: 'Windows would not start the installer. You can download it from the release page instead.',
  downloadCancelled: 'Download cancelled.',
  downloadFailed: 'The download did not finish: {error}',
);
