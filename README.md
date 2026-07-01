# Nothing Countdown VI

A premium, custom-built Android homescreen widget developed in **Flutter**, bringing the iconic **Nothing OS** dot-matrix aesthetic to a countdown experience. 

The widget tracks the progression of the current day, displaying a circular progress gauge that fills up as the day goes by, culminating at midnight. The central "VI" is a standout hero element in the custom NDot font, maintaining a minimalistic, futuristic vibe.

## ✨ Features

- **Nothing OS Design Language:** Uses the signature `NDot` typography, stark contrast colors, and minimalist dot-matrix patterns.
- **Dynamic Daily Progress:** The main radial gauge acts as a 24-hour progress ring that visually tracks how much of today has elapsed.
- **Material You Support:** Fully supports Android's dynamic color theming (`dynamic_color`), adapting the widget's accent colors to match your device wallpaper.
- **Configurable Themes:** Includes a companion configurator app that lets you preview the widget live, switch between Dark, Light, and Glassmorphic themes, or pick custom accent colors (Nothing Red, Pure White, Cyan Blue, Accent Yellow).
- **Native Integration:** Built with `home_widget` to seamlessly render Flutter widgets into Android native `AppWidgetProvider` layouts.
- **Expandable Layout:** Starts as a compact 2x2 widget, but can be resized seamlessly up to 7x7 cells while maintaining its perfect square ratio.

## 🛠️ Tech Stack

- **Framework:** [Flutter](https://flutter.dev/) & Dart
- **Key Packages:**
  - `home_widget`: Bridges the Flutter UI rendering to native Android Homescreen widgets.
  - `dynamic_color`: Pulls system wallpaper palettes to create harmonious Material 3 themes.
  - `flutter_launcher_icons`: Handles the generation of custom app icons.

## 🚀 Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (version 3.11.0 or higher)
- Android Studio / Android SDK (for building the APK and running on an emulator/device)

### Installation

1. **Clone the repository** (if applicable) or navigate to the project directory:
   ```bash
   cd widget
   ```

2. **Install dependencies:**
   ```bash
   flutter pub get
   ```

3. **Run the companion app:**
   ```bash
   flutter run
   ```

4. **Sync the Widget:**
   - Open the app on your device.
   - Configure your preferred theme.
   - Tap **"SYNC TO HOME SCREEN"**.
   - Go to your Android launcher's widget menu, find "Nothing Countdown VI", and drag it to your homescreen.

## 🎨 Design Details

- **Typography:** Features the custom `NDot` font family (NDot-47), mirroring the distinct Nothing brand identity.
- **Performance Optimized:** The widget UI is heavily optimized using pre-computed trigonometry lookup tables for the 60-tick gauge and `RepaintBoundary` wrappers to minimize expensive re-renders during the live preview tick.

## 📝 License
Developed as a custom pair-programming project. 

---
*Stay minimalistic.*
