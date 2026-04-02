# Host App Flutter

This directory is a Flutter desktop subproject inside Remote Cinema.

Its role in the repository is:

```text
Remote Cinema host application
```

It is the intended replacement path for the older CLI-only host flow in `services/host-controller`.

## Scope

Current scope:

- pick a local video file
- configure room service URL and host user id
- create a room
- start and stop FFmpeg publishing
- show room identifiers, transport URLs, and runtime logs

## Relationship To The Main Repository

This project should be treated as an independent application workspace that lives inside the main Remote Cinema repository.

Repository relationship:

- parent repo responsibility:
  - product docs
  - room service
  - viewer web client
  - media-server deployment
- this subproject responsibility:
  - host UI
  - local file selection
  - starting and stopping FFmpeg
  - showing room and stream state to the host

## Local Development

From the repository root:

```powershell
Set-Location services/host-app-flutter
flutter pub get
flutter run -d windows
```

Typical prerequisites:

- Flutter with Windows desktop enabled
- Visual Studio C++ desktop workload
- local `ffmpeg` available in `PATH`

## Files That Belong In Git

Keep these in the repository:

- `lib/`
- `pubspec.yaml`
- `pubspec.lock`
- `windows/`
- `test/`
- `README.md`

Do not commit generated local artifacts:

- `.dart_tool/`
- `build/`
- `windows/flutter/ephemeral/`
- IDE-local files

## Notes

- This subproject is intentionally kept separate from the Node.js services.
- We intentionally avoid `flutter analyze` and `dart analyze` in this repository workflow unless explicitly requested.
