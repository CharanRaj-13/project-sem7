# Pentester's Mobile Toolkit

![Flutter](https://img.shields.io/badge/-Flutter-blue?logo=flutter&logoColor=white)

## Description

The Pentester's Mobile Toolkit for Android is a resource-optimized mobile application designed for active network reconnaissance and security assessment. It provides a comprehensive suite of utilities including a Port Scanner, DNS Lookup, and SSL/TLS Analyzer. The application uses a modern, distributed architecture consisting of a Flutter frontend and a Python/FastAPI backend. This separation ensures a power-efficient execution strategy by offloading computationally intensive tasks (like complex network scans) to the cloud backend. For security, the system maintains credential isolation by using the backend as a secure proxy and lightweight cryptographic operations.


## Tech Stack

- Flutter
- Python


## 📦 Key Dependencies

```
  firebase_core: ^2.31.0
  firebase_auth: ^4.17.0
  google_sign_in: ^6.2.1
  cloud_firestore: ^4.14.0
  device_info_plus: ^10.1.1
  battery_plus: ^5.0.1
  system_info_plus: ^0.0.6
  system_info: ^1.0.1
  animated_flip_counter: ^0.2.4
  storage_info: ^1.0.0
  path_provider: ^2.1.2
  permission_handler: ^11.3.0
  flutter_storage_info: ^0.0.6
  shared_preferences: ^2.2.2
  animated_text_kit: ^4.2.2
  shimmer: ^2.0.0
  blur: ^3.1.0
  package_info_plus: ^8.3.0
  provider: ^6.1.1
  network_tools: ^3.0.1
  network_info_plus: ^5.0.1
  sqflite: ^2.3.2
  http: ^1.2.1
  url_launcher: ^6.2.5
  file_picker: ^8.0.0
  path: ^1.9.0
  connectivity_plus: ^4.0.0
  webview_flutter: ^4.4.2
```

## 📁 Project Structure

```
.
├── analysis_options.yaml
├── devtools_options.yaml
├── firebase.json
├── lib
│   ├── backend
│   │   ├── main.py
│   │   └── modules
│   │       ├── dns_tools.py
│   │       ├── http_request_builder.py
│   │       ├── network_scanner.py
│   │       ├── ping_api.py
│   │       ├── ping_tool.py
│   │       ├── port_scanner.py
│   │       ├── ssl_analyzer_api.py
│   │       ├── subdomain_finder.py
│   │       ├── traceroute_api.py
│   │       ├── whois_tool.py
│   │       └── wordlists
│   │           └── subdomains.txt
│   ├── firebase_options.dart
│   ├── main.dart
│   ├── screens
│   │   ├── auth_check_screen.dart
│   │   ├── dashboard_screen.dart
│   │   ├── login_screen.dart
│   │   ├── nickname_setup_screen.dart
│   │   ├── settings_screen.dart
│   │   ├── signup_screen.dart
│   │   ├── splash_screen.dart
│   │   ├── tools_page.dart
│   │   └── virusTotal_APIKEY_setup.dart
│   ├── services
│   │   ├── api_service.dart
│   │   ├── auth_service.dart
│   │   └── theme_provider.dart
│   ├── tools
│   │   ├── dns_tools_screen.dart
│   │   ├── http_request_builder.dart
│   │   ├── network_scanner_screen.dart
│   │   ├── ping_service_screen.dart
│   │   ├── port_scanner_screen.dart
│   │   ├── speedTest_screen1.dart
│   │   ├── ssl_analyzer_screen.dart
│   │   ├── subdomain_finder_screen.dart
│   │   ├── tools.dart
│   │   ├── traceroute_screen.dart
│   │   ├── virusTotal_tool_screen.dart
│   │   └── whois_screen.dart
│   └── utils
│       └── constants.dart
├── linux
│   ├── CMakeLists.txt
│   ├── flutter
│   │   └── CMakeLists.txt
│   └── runner
│       ├── CMakeLists.txt
│       ├── main.cc
│       ├── my_application.cc
│       └── my_application.h
├── macos
│   ├── Flutter
│   │   ├── Flutter-Debug.xcconfig
│   │   └── Flutter-Release.xcconfig
│   ├── Runner
│   │   ├── AppDelegate.swift
│   │   ├── Assets.xcassets
│   │   │   └── AppIcon.appiconset
│   │   │       ├── Contents.json
│   │   │       ├── app_icon_1024.png
│   │   │       ├── app_icon_128.png
│   │   │       ├── app_icon_16.png
│   │   │       ├── app_icon_256.png
│   │   │       ├── app_icon_32.png
│   │   │       ├── app_icon_512.png
│   │   │       └── app_icon_64.png
│   │   ├── Base.lproj
│   │   │   └── MainMenu.xib
│   │   ├── Configs
│   │   │   ├── AppInfo.xcconfig
│   │   │   ├── Debug.xcconfig
│   │   │   ├── Release.xcconfig
│   │   │   └── Warnings.xcconfig
│   │   ├── DebugProfile.entitlements
│   │   ├── Info.plist
│   │   ├── MainFlutterWindow.swift
│   │   └── Release.entitlements
│   ├── Runner.xcodeproj
│   │   ├── project.pbxproj
│   │   ├── project.xcworkspace
│   │   │   └── xcshareddata
│   │   │       └── IDEWorkspaceChecks.plist
│   │   └── xcshareddata
│   │       └── xcschemes
│   │           └── Runner.xcscheme
│   ├── Runner.xcworkspace
│   │   ├── contents.xcworkspacedata
│   │   └── xcshareddata
│   │       └── IDEWorkspaceChecks.plist
│   └── RunnerTests
│       └── RunnerTests.swift
├── pubspec.yaml
├── test
│   └── widget_test.dart
├── web
│   ├── favicon.png
│   ├── icons
│   │   ├── Icon-192.png
│   │   ├── Icon-512.png
│   │   ├── Icon-maskable-192.png
│   │   └── Icon-maskable-512.png
│   ├── index.html
│   └── manifest.json
└── windows
    ├── CMakeLists.txt
    ├── flutter
    │   └── CMakeLists.txt
    └── runner
        ├── CMakeLists.txt
        ├── Runner.rc
        ├── flutter_window.cpp
        ├── flutter_window.h
        ├── main.cpp
        ├── resource.h
        ├── resources
        │   └── app_icon.ico
        ├── runner.exe.manifest
        ├── utils.cpp
        ├── utils.h
        ├── win32_window.cpp
        └── win32_window.h
```

## 🛠️ Development Setup

### Flutter Setup
1. Install [Flutter SDK](https://flutter.dev/docs/get-started/install)
2. Run: `flutter pub get`
3. Start the app: `flutter run`

