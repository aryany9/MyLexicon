import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mylexicon/core/providers/display_preferences_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Default density is ListDensity.detailed', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(listDensityProvider), ListDensity.detailed);
  });

  test('Setting density updates state and persists string to SharedPreferences', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(listDensityProvider.notifier);

    await notifier.setDensity(ListDensity.compact);
    expect(container.read(listDensityProvider), ListDensity.compact);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('list_density'), 'compact');

    await notifier.setDensity(ListDensity.comfortable);
    expect(container.read(listDensityProvider), ListDensity.comfortable);
    expect(prefs.getString('list_density'), 'comfortable');

    await notifier.setDensity(ListDensity.detailed);
    expect(container.read(listDensityProvider), ListDensity.detailed);
    expect(prefs.getString('list_density'), 'detailed');
  });

  test('Recreating notifier with pre-populated SharedPreferences restores saved density', () async {
    SharedPreferences.setMockInitialValues({'list_density': 'compact'});

    final container = ProviderContainer();
    addTearDown(container.dispose);
    // Trigger provider initialization and allow async _load() to run
    container.read(listDensityProvider);
    await Future<void>.delayed(Duration.zero);

    expect(container.read(listDensityProvider), ListDensity.compact);
  });

  test('ShowCardTagsNotifier defaults to true and persists toggles', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(showCardTagsProvider.notifier);
    expect(container.read(showCardTagsProvider), true);

    await notifier.set(false);
    expect(container.read(showCardTagsProvider), false);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('show_card_tags'), false);

    await notifier.toggle();
    expect(container.read(showCardTagsProvider), true);
    expect(prefs.getBool('show_card_tags'), true);
  });

  test('ShowTypeBadgesNotifier defaults to true and persists toggles', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(showTypeBadgesProvider.notifier);
    expect(container.read(showTypeBadgesProvider), true);

    await notifier.set(false);
    expect(container.read(showTypeBadgesProvider), false);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('show_type_badges'), false);

    await notifier.toggle();
    expect(container.read(showTypeBadgesProvider), true);
    expect(prefs.getBool('show_type_badges'), true);
  });

  test('FontFamilyNotifier defaults to system and persists changes', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(fontFamilyPreferenceProvider.notifier);
    expect(container.read(fontFamilyPreferenceProvider), AppFontFamily.system);

    await notifier.setFont(AppFontFamily.serif);
    expect(container.read(fontFamilyPreferenceProvider), AppFontFamily.serif);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('app_font_family'), 'serif');
  });

  test('TextScaleNotifier defaults to normal and persists changes', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(textScalePreferenceProvider.notifier);
    expect(container.read(textScalePreferenceProvider), AppTextScale.normal);

    await notifier.setScale(AppTextScale.large);
    expect(container.read(textScalePreferenceProvider), AppTextScale.large);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('app_text_scale'), 'large');
  });
}
