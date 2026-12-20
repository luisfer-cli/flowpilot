import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flowpilot/features/settings/settings_service.dart';

void main() {
  test('persists accent color and compact preference', () async {
    SharedPreferences.setMockInitialValues({});
    final service = SettingsService();

    await service.setAppSettings(
      const AppSettings(
        themeMode: ThemeMode.dark,
        accentColor: AppAccentColor.violet,
        compactMode: true,
      ),
    );

    final settings = await service.getAppSettings();
    expect(settings.themeMode, ThemeMode.dark);
    expect(settings.accentColor, AppAccentColor.violet);
    expect(settings.compactMode, isTrue);
  });
}
