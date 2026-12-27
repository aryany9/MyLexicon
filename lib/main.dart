import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'core/providers/display_preferences_provider.dart';
import 'core/services/database_service.dart';
import 'core/theme/app_theme_registry.dart';
import 'core/providers/theme_preference_provider.dart';
import 'models/lexicon_entry.dart';
import 'models/lexicon_collection.dart';
import 'models/lexicon_type.dart';
import 'routes/app_router.dart';
import 'core/providers/tab_provider.dart';
import 'package:go_router/go_router.dart';
import 'package:mylexicon/l10n/app_localizations.dart';
import 'core/providers/locale_preference_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);
  
  // Initialize Hive
  await Hive.initFlutter();
  
  // Register TypeAdapters
  Hive.registerAdapter(LexiconTypeAdapter());
  Hive.registerAdapter(LexiconEntryAdapter());
  Hive.registerAdapter(LexiconCollectionAdapter());
  
  // Open Hive Boxes
  final entriesBox = await Hive.openBox<LexiconEntry>('lexicon_entries');
  final collectionsBox = await Hive.openBox<LexiconCollection>('lexicon_collections');
  
  // Instantiate DatabaseService
  final databaseService = DatabaseService(
    entriesBox: entriesBox,
    collectionsBox: collectionsBox,
  );

  runApp(
    ProviderScope(
      overrides: [
        databaseServiceProvider.overrideWithValue(databaseService),
      ],
      child: MyLexiconApp(),
    ),
  );
}

class MyLexiconApp extends ConsumerWidget {
  const MyLexiconApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final initialPath = ref.watch(defaultTabProvider);
    final router = useMemoizedRouter(initialPath);
    final themePref = ref.watch(appThemePreferenceProvider);
    final fontFamilyPref = ref.watch(fontFamilyPreferenceProvider);
    final textScalePref = ref.watch(textScalePreferenceProvider);
    final localePref = ref.watch(localePreferenceProvider);

    final lightTheme = AppThemeRegistry.getTheme(
      themePref.lightThemeName,
      isAmoled: false,
      fontFamily: fontFamilyPref.fontFamily,
    );
    final darkTheme = AppThemeRegistry.getTheme(
      themePref.darkThemeName,
      isAmoled: themePref.isAmoled,
      fontFamily: fontFamilyPref.fontFamily,
    );

    return MaterialApp.router(
      title: 'MyLexicon',
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: themePref.mode,
      routerConfig: router,
      locale: localePref == 'system' ? null : Locale(localePref),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        return MediaQuery(
          data: mediaQuery.copyWith(
            textScaler: TextScaler.linear(textScalePref.scaleFactor),
          ),
          child: child ?? SizedBox.shrink(),
        );
      },
    );
  }
}

GoRouter? _cachedRouter;
String? _cachedInitialPath;

GoRouter useMemoizedRouter(String initialPath) {
  if (_cachedRouter == null || _cachedInitialPath != initialPath) {
    _cachedInitialPath = initialPath;
    _cachedRouter = createAppRouter(initialLocation: initialPath);
  }
  return _cachedRouter!;
}
