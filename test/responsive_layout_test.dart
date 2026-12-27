import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mylexicon/core/services/database_service.dart';
import 'package:mylexicon/core/utils/responsive_layout.dart';
import 'package:mylexicon/l10n/app_localizations.dart';
import 'package:mylexicon/models/lexicon_collection.dart';
import 'package:mylexicon/models/lexicon_entry.dart';
import 'package:mylexicon/models/lexicon_type.dart';
import 'package:mylexicon/routes/app_router.dart';
import 'package:mylexicon/widgets/fan_out_fab.dart';

int _responsiveTestCounter = 0;

void main() {
  late Directory tempDir;
  late Box<LexiconEntry> entriesBox;
  late Box<LexiconCollection> collectionsBox;
  late DatabaseService dbService;

  setUpAll(() {
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(LexiconTypeAdapter());
    }
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(LexiconEntryAdapter());
    }
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(LexiconCollectionAdapter());
    }
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    _responsiveTestCounter++;
    tempDir = await Directory.systemTemp.createTemp('responsive_layout_test');
    Hive.init(tempDir.path);
    entriesBox =
        await Hive.openBox<LexiconEntry>('entries_resp_$_responsiveTestCounter');
    collectionsBox = await Hive.openBox<LexiconCollection>(
      'cols_resp_$_responsiveTestCounter',
    );
    dbService = DatabaseService(
      entriesBox: entriesBox,
      collectionsBox: collectionsBox,
    );

    for (int i = 0; i < 4; i++) {
      await dbService.saveEntry(
        LexiconEntry(
          id: 'e$i',
          term: 'Term $i',
          definition: 'Definition for term $i.',
          type: LexiconType.values[i % LexiconType.values.length],
          tags: ['tag$i'],
          isFavorite: i == 0,
          createdAt: DateTime.now().subtract(Duration(minutes: i)),
        ),
      );
    }
  });

  tearDown(() async {
    await Hive.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('ResponsiveLayout breakpoints match Material 3 window classes', () {
    expect(ResponsiveLayout.sizeClassForWidth(360), WindowSizeClass.compact);
    expect(ResponsiveLayout.sizeClassForWidth(599), WindowSizeClass.compact);
    expect(ResponsiveLayout.sizeClassForWidth(600), WindowSizeClass.medium);
    expect(ResponsiveLayout.sizeClassForWidth(1023), WindowSizeClass.medium);
    expect(ResponsiveLayout.sizeClassForWidth(1024), WindowSizeClass.expanded);
    expect(ResponsiveLayout.sizeClassForWidth(1440), WindowSizeClass.expanded);
  });

  Widget buildApp() {
    final router = createAppRouter(initialLocation: '/');
    return ProviderScope(
      overrides: [
        databaseServiceProvider.overrideWithValue(dbService),
      ],
      child: MaterialApp.router(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
  }

  testWidgets('Phone viewport shows bottom NavigationBar', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byType(FanOutFab), findsOneWidget);
  });

  testWidgets('Tablet viewport shows compact NavigationRail with add button', (tester) async {
    tester.view.physicalSize = const Size(800, 1024);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
    expect(rail.extended, isFalse);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(FanOutFab), findsNothing);
    expect(find.byTooltip('Add New Entry'), findsOneWidget);
  });

  testWidgets('Desktop viewport shows extended NavigationRail with add menu', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
    expect(rail.extended, isTrue);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(FanOutFab), findsNothing);

    await tester.tap(find.text('Add New Entry'));
    await tester.pumpAndSettle();

    expect(find.text('Add Word'), findsOneWidget);
    expect(find.text('Add Phrase'), findsOneWidget);
    expect(find.text('Add Idiom'), findsOneWidget);
    expect(find.text('Add Quote'), findsOneWidget);
  });

  testWidgets('Short desktop viewport makes sidebar scrollable without visible scrollbar', (tester) async {
    tester.view.physicalSize = const Size(1200, 400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(SingleChildScrollView),
        matching: find.byType(NavigationRail),
      ),
      findsOneWidget,
    );
    expect(
      find.ancestor(
        of: find.byType(NavigationRail),
        matching: find.byType(Scrollbar),
      ),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });
}
