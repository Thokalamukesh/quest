import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:maps_wonderla_flutter/features/cms/cms_api.dart';
import 'package:maps_wonderla_flutter/features/cms/cms_screen.dart';
import 'package:maps_wonderla_flutter/shared/wonderla_palette.dart';

class _FakeCmsApi extends CmsApi {
  _FakeCmsApi() : super(baseUrl: 'https://demo.wonderla.com');

  int saveParkCalls = 0;
  String? savedApiKey;
  String? savedGeminiKey;
  final List<Map<String, dynamic>> createdUsers = [];

  final List<Map<String, dynamic>> _parks = [
    {
      'slug': 'bengaluru',
      'name': 'Wonderla Bengaluru',
      'location': 'Mysore Road, Bengaluru',
      'active': true,
    },
    {
      'slug': 'kochi',
      'name': 'Wonderla Kochi',
      'location': 'Pallikkara, Kochi',
      'active': false,
    },
  ];

  final Map<String, Map<String, dynamic>> _parkConfigs = {
    'bengaluru': {
      'slug': 'bengaluru',
      'name': 'Wonderla Bengaluru',
      'location': 'Mysore Road, Bengaluru',
      'active': true,
      'logoUrl': '',
      'heroImageUrl': '',
      'heroVideoUrl': '',
      'rides': [
        {
          'title': 'Recoil',
          'description': 'Reverse looping coaster',
          'tags': ['High Thrill', 'Dry Ride'],
          'kioskBookingEnabled': true,
        },
        {
          'title': 'Flash Tower',
          'description': '40m vertical drop tower',
          'tags': ['Thrill'],
          'kioskBookingEnabled': false,
        },
      ],
      'events': [
        {
          'title': 'Laser Fountain Show',
          'time': '6:30 PM',
          'description': 'Musical fountain spectacle',
        },
      ],
      'dining': [
        {
          'name': 'Waves Restaurant',
          'cuisine': 'South Indian & Multi-cuisine',
          'description': 'Family dining near wave pool',
          'items': [
            {'name': 'Masala Dosa', 'price': '₹180', 'veg': true},
            {'name': 'Chicken Biryani', 'price': '₹320', 'veg': false},
          ],
        },
      ],
      'liveWaitTimes': [
        {'title': 'Recoil', 'time': 25, 'description': 'Fast track open'},
      ],
      'waveRainDance': [
        {
          'title': 'Wave Pool',
          'timeSlot': ['11:30 AM', '2:00 PM'],
          'rideDuration': 30,
        },
      ],
      'safetyHygiene': [
        {'title': 'Swimwear policy', 'description': 'Nylon or Lycra required'},
      ],
      'maintenanceLog': [
        {
          'ride': 'Recoil',
          'lastService': '15/11/2026',
          'checks': 'Daily harness & brake inspection',
        },
      ],
      'rideGuidelines': [
        {
          'title': 'Recoil Height Rule',
          'description': 'Riders must meet height requirement',
          'minHeight': '140 cm',
        },
      ],
      'parkMap': {
        'centerLat': 12.8343,
        'centerLng': 77.401,
        'img': '',
        'description': 'Illustrated map of Wonderla Bengaluru',
        'places': [
          {
            'name': 'Recoil Coaster',
            'category': 'Ride',
            'x': 45,
            'y': 35,
            'lat': 12.8348,
            'lng': 77.4014,
          },
          {
            'name': 'Wave Pool Deck',
            'category': 'Water ride',
            'x': 60,
            'y': 55,
          },
        ],
        'zones': [
          {'name': 'Thrill Zone', 'description': 'High-intensity dry rides'},
        ],
      },
    },
    'kochi': {
      'slug': 'kochi',
      'name': 'Wonderla Kochi',
      'location': 'Pallikkara, Kochi',
      'active': false,
      'rides': <Map<String, dynamic>>[],
      'events': <Map<String, dynamic>>[],
      'dining': <Map<String, dynamic>>[],
      'liveWaitTimes': <Map<String, dynamic>>[],
      'waveRainDance': <Map<String, dynamic>>[],
      'safetyHygiene': <Map<String, dynamic>>[],
      'maintenanceLog': <Map<String, dynamic>>[],
      'rideGuidelines': <Map<String, dynamic>>[],
      'parkMap': {
        'img': '',
        'description': '',
        'places': <Map<String, dynamic>>[],
        'zones': <Map<String, dynamic>>[],
      },
    },
  };

  final List<Map<String, dynamic>> _users = [
    {'username': 'superadmin', 'role': 'superadmin'},
    {
      'username': 'blr_editor',
      'role': 'park',
      'parkSlug': 'bengaluru',
      'permissions': ['Rides', 'Live wait times'],
    },
  ];

  @override
  Future<Map<String, dynamic>> session() async => {'authenticated': false};

  @override
  Future<List<Map<String, dynamic>>> parks() async =>
      _parks.map((p) => Map<String, dynamic>.from(p)).toList();

  @override
  Future<Map<String, dynamic>> park(String slug) async =>
      Map<String, dynamic>.from(_parkConfigs[slug]!);

  @override
  Future<Map<String, dynamic>> savePark(
    String slug,
    Map<String, dynamic> config,
  ) async {
    saveParkCalls++;
    _parkConfigs[slug] = Map<String, dynamic>.from(config);
    return Map<String, dynamic>.from(config);
  }

  @override
  Future<Map<String, dynamic>> mapSettings() async => {
    'apiKey': savedApiKey ?? '',
  };

  @override
  Future<void> saveMapSettings(String apiKey) async {
    savedApiKey = apiKey;
  }

  @override
  Future<Map<String, dynamic>> aiSettings() async => {
    'ok': true,
    'configured': (savedGeminiKey ?? '').isNotEmpty,
    'source': (savedGeminiKey ?? '').isNotEmpty ? 'cms' : 'none',
    'maskedKey': (savedGeminiKey ?? '').isNotEmpty ? 'AIza••••test' : '',
    'model': 'gemini-2.5-flash',
  };

  @override
  Future<Map<String, dynamic>> saveAiSettings(String apiKey) async {
    savedGeminiKey = apiKey.trim();
    return aiSettings();
  }

  @override
  Future<Map<String, dynamic>> testAiSettings() async => {
    'ok': true,
    'model': 'gemini-2.5-flash',
    'reply': 'Hi from live Chiku AI!',
  };

  @override
  Future<List<Map<String, dynamic>>> users() async =>
      _users.map((u) => Map<String, dynamic>.from(u)).toList();

  @override
  Future<void> createUser(Map<String, dynamic> user) async {
    createdUsers.add(user);
    _users.add(Map<String, dynamic>.from(user));
  }

  @override
  Future<Map<String, dynamic>> siteUrl() async => {
    'origin': 'https://quest-backend.vercel.app',
  };
}

Widget _wrapApp(Widget child) =>
    MaterialApp(theme: buildWonderlaTheme(), home: child);

void main() {
  testWidgets('CMS login screen collapses server URL and validates inputs', (
    tester,
  ) async {
    final api = _FakeCmsApi();
    await tester.pumpWidget(_wrapApp(CmsScreen(api: api)));
    await tester.pumpAndSettle();

    expect(find.text('PARK OPERATIONS CMS'), findsOneWidget);
    expect(find.text('Server: demo.wonderla.com'), findsOneWidget);
    expect(find.text('Backend website URL'), findsNothing);

    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    expect(find.text('Backend website URL'), findsOneWidget);

    await tester.ensureVisible(find.text('Sign in to CMS'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in to CMS'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your username.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
  });

  testWidgets(
    'CMS dashboard shows overview KPIs, tracks unsaved changes, and filters collections',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final api = _FakeCmsApi();
      await tester.pumpWidget(
        _wrapApp(
          CmsScreen(
            api: api,
            initialUser: const {'username': 'superadmin', 'role': 'superadmin'},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Overview hero + KPI grid + collapsible explore images
      expect(find.text('Wonderla Bengaluru'), findsWidgets);
      expect(find.text('1/2'), findsOneWidget);
      expect(find.text('Pins GPS walking ready'), findsOneWidget);
      expect(find.text('0 / 9 set'), findsOneWidget);
      expect(find.text('Saved'), findsOneWidget);

      // Edit park display name -> Unsaved changes badge appears
      await tester.enterText(
        find.byKey(const ValueKey('bengaluru_park_name')),
        'Wonderla Bengaluru Updated',
      );
      await tester.pumpAndSettle();
      expect(find.text('Unsaved changes'), findsOneWidget);

      // Save changes clears dirty state
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(api.saveParkCalls, 1);
      expect(find.text('Saved'), findsOneWidget);

      // Navigate to Rides and test instant search filtering + Kiosk badge
      await tester.tap(find.text('Rides').first);
      await tester.pumpAndSettle();
      expect(find.text('Recoil'), findsOneWidget);
      expect(find.text('Flash Tower'), findsOneWidget);
      expect(find.text('Kiosk booking'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'Recoil');
      await tester.pumpAndSettle();
      expect(find.text('Reverse looping coaster'), findsOneWidget);
      expect(find.text('Flash Tower'), findsNothing);
      expect(find.text('1 of 2'), findsOneWidget);
    },
  );

  testWidgets(
    'CMS API key Save button and Users Create button reactively enable on input',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final api = _FakeCmsApi();
      await tester.pumpWidget(
        _wrapApp(
          CmsScreen(
            api: api,
            initialUser: const {'username': 'superadmin', 'role': 'superadmin'},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Test Google Maps API key card button reactivity fix
      final mapsNav = find.text('Google Maps settings');
      await tester.scrollUntilVisible(
        mapsNav,
        140,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(mapsNav.first);
      await tester.pumpAndSettle();
      await tester.tap(mapsNav.first);
      await tester.pumpAndSettle();
      expect(find.text('Not configured'), findsOneWidget);

      final saveKeyButtonFinder = find.widgetWithText(
        FilledButton,
        'Save API key',
      );
      expect(
        tester.widget<FilledButton>(saveKeyButtonFinder).onPressed,
        isNull,
      );

      await tester.enterText(find.byType(TextField).first, 'AIzaSyTestKey123');
      await tester.pumpAndSettle();
      expect(
        tester.widget<FilledButton>(saveKeyButtonFinder).onPressed,
        isNotNull,
      );

      await tester.tap(saveKeyButtonFinder);
      await tester.pumpAndSettle();
      expect(api.savedApiKey, 'AIzaSyTestKey123');
      expect(find.text('Configured'), findsOneWidget);

      // Test Users manager Create user button reactivity fix
      final usersNav = find.text('Users');
      await tester.scrollUntilVisible(
        usersNav,
        140,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(usersNav.first);
      await tester.pumpAndSettle();
      await tester.tap(usersNav.first);
      await tester.pumpAndSettle();
      expect(find.text('blr_editor'), findsOneWidget);

      final createUserBtnFinder = find.widgetWithText(
        FilledButton,
        'Create user',
      );
      expect(
        tester.widget<FilledButton>(createUserBtnFinder).onPressed,
        isNull,
      );

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'kochi_ops');
      await tester.enterText(fields.at(1), 'secret99');
      await tester.pumpAndSettle();
      expect(
        tester.widget<FilledButton>(createUserBtnFinder).onPressed,
        isNotNull,
      );

      await tester.ensureVisible(createUserBtnFinder);
      await tester.pumpAndSettle();
      await tester.tap(createUserBtnFinder);
      await tester.pumpAndSettle();
      expect(api.createdUsers.length, 1);
      expect(find.text('kochi_ops'), findsOneWidget);
    },
  );

  testWidgets(
    'CMS map place category chips, inline QR studio, and mobile viewport render cleanly',
    (tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final api = _FakeCmsApi();
      await tester.pumpWidget(
        _wrapApp(
          CmsScreen(
            api: api,
            initialUser: const {'username': 'superadmin', 'role': 'superadmin'},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Overview renders cleanly on 375px phone width
      expect(find.text('Wonderla Bengaluru'), findsWidgets);

      // Scroll horizontal mobile section picker to Park map & places
      final mapChip = find.text('Park map & places · 2');
      await tester.scrollUntilVisible(
        mapChip,
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(mapChip);
      await tester.pumpAndSettle();
      await tester.tap(mapChip);
      await tester.pumpAndSettle();

      expect(find.text('1 / 2 GPS walking ready'), findsOneWidget);
      await tester.ensureVisible(find.text('Add place'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add place'));
      await tester.pumpAndSettle();

      // Quick category chip fills category input
      final waterRideChip = find.widgetWithText(ChoiceChip, 'Water ride');
      expect(waterRideChip, findsOneWidget);
      await tester.ensureVisible(waterRideChip);
      await tester.pumpAndSettle();
      await tester.tap(waterRideChip);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(waterRideChip).selected, isTrue);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Scroll to Site URL & QR codes and check inline QR preview
      final qrChip = find.text('Site URL & QR codes');
      await tester.scrollUntilVisible(
        qrChip,
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(qrChip);
      await tester.pumpAndSettle();
      await tester.tap(qrChip);
      await tester.pumpAndSettle();

      expect(find.byType(QrImageView), findsOneWidget);
      expect(find.text('Download PNG'), findsOneWidget);
      expect(find.text('Copy link'), findsOneWidget);
    },
  );

  testWidgets(
    'CMS Event editor uses text keyboard for time while Wait Times parses numeric minutes',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final api = _FakeCmsApi();
      await tester.pumpWidget(
        _wrapApp(
          CmsScreen(
            api: api,
            initialUser: const {'username': 'superadmin', 'role': 'superadmin'},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open Events and check Time field keyboardType is NOT numeric
      await tester.tap(find.text('Events').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add event'));
      await tester.pumpAndSettle();

      final eventTimeField = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Time'),
      );
      expect(
        eventTimeField.keyboardType,
        isNot(const TextInputType.numberWithOptions(decimal: true)),
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Event name'),
        'Night Parade',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Time'),
        '07:45 PM',
      );
      await tester.tap(find.text('Save item'));
      await tester.pumpAndSettle();
      expect(find.text('Night Parade'), findsOneWidget);
      expect(find.text('07:45 PM'), findsOneWidget);

      // Open Live wait times and verify numeric keyboard + unit extraction ("15 min" -> 15)
      await tester.tap(find.text('Live wait times').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add wait time'));
      await tester.pumpAndSettle();

      final waitField = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Wait time in minutes'),
      );
      expect(
        waitField.keyboardType,
        const TextInputType.numberWithOptions(decimal: true),
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Ride name'),
        'Flash Tower',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Wait time in minutes'),
        '15 min',
      );
      await tester.tap(find.text('Save item'));
      await tester.pumpAndSettle();
      expect(find.text('15 min wait'), findsOneWidget);

      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      final savedWaits =
          api._parkConfigs['bengaluru']!['liveWaitTimes'] as List;
      final flashWait = savedWaits.cast<Map>().firstWhere(
        (w) => w['title'] == 'Flash Tower',
      );
      expect(flashWait['time'], 15);
    },
  );

  testWidgets(
    'CMS Quick Add, one-tap wait stepper, duplicate item, and smart GPS auto-fill work',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Verify official wonderla.com palette constants
      expect(wonderlaCobalt, const Color(0xFF334DCF));
      expect(wonderlaNavy, const Color(0xFF22304A));
      expect(wonderlaGold, const Color(0xFFFAD600));

      final api = _FakeCmsApi();
      await tester.pumpWidget(
        _wrapApp(
          CmsScreen(
            api: api,
            initialUser: const {'username': 'superadmin', 'role': 'superadmin'},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Quick-Add "New map pin" jumps straight into Park map & places + Add dialog
      await tester.tap(
        find.byKey(const ValueKey('cms-quick-add-Park map & places')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Add map place'), findsOneWidget);

      // 2. Smart GPS Quick-Fill extracts lat/lng from a Google Maps URL
      await tester.enterText(
        find.byKey(const ValueKey('cms-gps-quick-paste')),
        'https://www.google.com/maps/@12.742650,80.173820,18z',
      );
      await tester.tap(find.byKey(const ValueKey('cms-gps-fill-btn')));
      await tester.pumpAndSettle();
      expect(find.text('GPS ready'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Place name'),
        'Tanjora',
      );
      await tester.tap(find.text('Save item'));
      await tester.pumpAndSettle();
      expect(find.text('Tanjora'), findsOneWidget);
      expect(find.text('2 / 3 GPS walking ready'), findsOneWidget);

      // 3. One-tap +5m / -5m Live Wait-Time stepper & Duplicate item
      await tester.tap(find.text('Live wait times').first);
      await tester.pumpAndSettle();
      expect(find.text('25 min wait'), findsOneWidget);

      await tester.tap(find.text('+5m').first);
      await tester.pumpAndSettle();
      expect(find.text('30 min wait'), findsOneWidget);

      await tester.tap(find.text('-5m').first);
      await tester.pumpAndSettle();
      expect(find.text('25 min wait'), findsOneWidget);

      await tester.tap(find.byTooltip('Duplicate').first);
      await tester.pumpAndSettle();
      expect(find.text('Recoil (Copy)'), findsOneWidget);
      expect(find.text('Unsaved changes'), findsOneWidget);
    },
  );

  testWidgets(
    'CMS Shortest wait and Up Next toggles default OFF and persist when turned ON',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final api = _FakeCmsApi();
      await tester.pumpWidget(
        _wrapApp(
          CmsScreen(
            api: api,
            initialUser: const {'username': 'superadmin', 'role': 'superadmin'},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Live wait times section has Shortest wait toggle defaulting OFF
      await tester.tap(find.text('Live wait times').first);
      await tester.pumpAndSettle();
      final waitToggleFinder = find.byKey(
        const ValueKey('cms-waittimes-toggle-shortest-wait'),
      );
      expect(waitToggleFinder, findsOneWidget);
      expect(tester.widget<SwitchListTile>(waitToggleFinder).value, isFalse);

      await tester.tap(waitToggleFinder);
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(waitToggleFinder).value, isTrue);
      expect(find.text('Unsaved changes'), findsOneWidget);

      // 2. Home cards section stays synced and lets admin toggle UP NEXT too
      final homeCardsNav = find.text('Home cards');
      await tester.scrollUntilVisible(
        homeCardsNav,
        140,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(homeCardsNav.first);
      await tester.pumpAndSettle();
      await tester.tap(homeCardsNav.first);
      await tester.pumpAndSettle();

      final shortestToggleFinder = find.byKey(
        const ValueKey('cms-toggle-shortest-wait'),
      );
      final upNextToggleFinder = find.byKey(
        const ValueKey('cms-toggle-up-next'),
      );
      expect(
        tester.widget<SwitchListTile>(shortestToggleFinder).value,
        isTrue,
      );
      expect(tester.widget<SwitchListTile>(upNextToggleFinder).value, isFalse);

      await tester.tap(upNextToggleFinder);
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(upNextToggleFinder).value, isTrue);

      // 3. Save changes persists both booleans
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(api._parkConfigs['bengaluru']!['showShortestWait'], isTrue);
      expect(api._parkConfigs['bengaluru']!['showUpNext'], isTrue);
    },
  );

  testWidgets(
    'CMS renders without RenderFlex overflow at narrow mobile widths with 1.5 DPR and edits Opening/Closing hours',
    (tester) async {
      // Reproduce narrow Chrome/mobile width (400 logical px @ 1.5 DPR -> 168px AppBar title)
      tester.view.physicalSize = const Size(600, 1200);
      tester.view.devicePixelRatio = 1.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final api = _FakeCmsApi();
      await tester.pumpWidget(
        _wrapApp(
          CmsScreen(
            api: api,
            initialUser: const {'username': 'superadmin', 'role': 'superadmin'},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Edit Opening & Closing time directly in Park overview
      final openField = find.byKey(const ValueKey('cms-open-time-field'));
      final closeField = find.byKey(const ValueKey('cms-close-time-field'));
      await tester.ensureVisible(openField);
      await tester.pumpAndSettle();
      await tester.enterText(openField, '10:30 AM');
      await tester.enterText(closeField, '7:30 PM');
      await tester.pumpAndSettle();
      expect(find.text('Open 10:30 AM – 7:30 PM'), findsWidgets);

      // Tap quick preset chip -> updates both times & preview
      final weekendPreset = find.byKey(
        const ValueKey('cms-hours-preset-11:00 AM-7:00 PM'),
      );
      await tester.ensureVisible(weekendPreset);
      await tester.pumpAndSettle();
      await tester.tap(weekendPreset);
      await tester.pumpAndSettle();
      expect(find.text('Open 11:00 AM – 7:00 PM'), findsWidgets);

      // Save from compact Save button -> persists openTime & closeTime
      await tester.tap(find.text('Save').first);
      await tester.pumpAndSettle();
      expect(api._parkConfigs['bengaluru']!['openTime'], '11:00 AM');
      expect(api._parkConfigs['bengaluru']!['closeTime'], '7:00 PM');

      // Visit Live wait times & Rides at narrow width -> zero overflow
      final waitChip = find.text('Live wait times · 1');
      await tester.scrollUntilVisible(
        waitChip,
        140,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(waitChip);
      await tester.pumpAndSettle();
      await tester.tap(waitChip);
      await tester.pumpAndSettle();
      expect(find.text('25 min wait'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CMS Chiku AI settings saves and tests Gemini API key cleanly',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final api = _FakeCmsApi();
      await tester.pumpWidget(
        _wrapApp(
          CmsScreen(
            api: api,
            initialUser: const {'username': 'superadmin', 'role': 'superadmin'},
          ),
        ),
      );
      await tester.pumpAndSettle();

      final aiNav = find.text('Chiku AI settings');
      await tester.scrollUntilVisible(
        aiNav,
        140,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(aiNav.first);
      await tester.pumpAndSettle();
      await tester.tap(aiNav.first);
      await tester.pumpAndSettle();

      expect(find.text('Fallback Mode'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('cms-gemini-key-field')),
        'AIzaSyGeminiLiveTestKey123',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('cms-gemini-save-btn')));
      await tester.pumpAndSettle();

      expect(api.savedGeminiKey, 'AIzaSyGeminiLiveTestKey123');
      expect(find.text('Gemini Live'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('cms-gemini-test-btn')));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Hi from live Chiku AI!'),
        findsOneWidget,
      );
    },
  );
}
