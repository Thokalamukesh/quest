import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import '../ai_assistant/wonderla_ai_sheet.dart';
import '../cms/cms_api.dart';
import '../cms/cms_screen.dart';
import '../park_map/models/park_discovery_item.dart';
import '../park_map/services/park_schedule_helper.dart';
import '../park_map/services/saved_places_store.dart';
import '../park_map/widgets/dining_menu_sheet.dart';
import '../park_map/widgets/park_filter_bar.dart';
import '../park_map/widgets/park_map_marker.dart';
import '../park_map/widgets/park_place_detail_sheet.dart';
import '../../shared/wonderla_palette.dart';
import 'configured_park_map_screen.dart';
import 'home_shortcut_catalog.dart';

part 'visitor_section_screen.dart';

const _navy = wonderlaNavy;
const _pale = wonderlaCream;
const _white = wonderlaWhite;

TextStyle _displayText({
  required Color color,
  required double fontSize,
  FontWeight fontWeight = FontWeight.w900,
  double? height,
  double? letterSpacing,
}) => TextStyle(
  fontFamily: wonderlaDisplayFontFamily,
  color: color,
  fontSize: fontSize,
  fontWeight: fontWeight,
  height: height,
  letterSpacing: letterSpacing,
);

TextStyle _uiText({
  required Color color,
  required double fontSize,
  FontWeight fontWeight = FontWeight.w800,
  double? height,
  double? letterSpacing,
}) => TextStyle(
  color: color,
  fontSize: fontSize,
  fontWeight: fontWeight,
  height: height,
  letterSpacing: letterSpacing,
);

/// Compares two CMS park config payloads and returns human-readable labels for
/// every section that changed so visitors can be notified live.
List<String> describeParkConfigChanges(
  Map<String, dynamic> previous,
  Map<String, dynamic> next,
) {
  const sections = <(String, String)>[
    ('liveWaitTimes', 'Wait times'),
    ('rides', 'Rides'),
    ('dining', 'Dining & directions'),
    ('parkMap', 'Park map'),
    ('events', 'Events'),
    ('waveRainDance', 'Wave pool'),
    ('rideGuidelines', 'Guidelines'),
    ('safetyHygiene', 'Safety'),
    ('maintenanceLog', 'Maintenance'),
  ];
  final changed = <String>[];
  for (final (key, label) in sections) {
    if (jsonEncode(previous[key]) != jsonEncode(next[key])) {
      changed.add(label);
    }
  }
  const overviewKeys = [
    'name',
    'location',
    'homeShortcuts',
    'homeCardLabels',
    'exploreParkMapImageUrl',
    'exploreRidesImageUrl',
    'exploreEventsImageUrl',
    'exploreDiningImageUrl',
    'exploreWaitTimesImageUrl',
    'exploreGuidelinesImageUrl',
    'exploreWaveImageUrl',
    'exploreSafetyImageUrl',
    'exploreMaintenanceImageUrl',
  ];
  if (changed.isEmpty &&
      overviewKeys.any((k) => jsonEncode(previous[k]) != jsonEncode(next[k]))) {
    changed.add('Park details');
  }
  return changed;
}

class VisitorHome extends StatefulWidget {
  const VisitorHome({super.key, this.initialPark});
  final Map<String, dynamic>? initialPark;
  @override
  State<VisitorHome> createState() => _VisitorHomeState();
}

class _VisitorHomeState extends State<VisitorHome> {
  static const _liveSyncInterval = Duration(seconds: 30);

  final _api = CmsApi();
  List<Map<String, dynamic>> _parks = [];
  Map<String, dynamic>? _park;
  bool _loading = true;
  String? _error;
  bool _syncingLive = false;
  Timer? _liveSyncTimer;
  final Map<String, Map<String, dynamic>> _parkCache = {};
  final Map<String, Future<Map<String, dynamic>>> _parkRequests = {};

  @override
  void initState() {
    super.initState();
    if (widget.initialPark case final park?) {
      _park = park;
      _parks = [park];
      _loading = false;
    } else {
      _loadInitial();
      _startLiveCmsSync();
    }
  }

  @override
  void dispose() {
    _liveSyncTimer?.cancel();
    super.dispose();
  }

  void _startLiveCmsSync() {
    if (!_api.isConfigured || widget.initialPark != null) return;
    _liveSyncTimer?.cancel();
    _liveSyncTimer = Timer.periodic(_liveSyncInterval, (_) {
      unawaited(_syncActiveParkFromCms());
    });
  }

  Future<void> _syncActiveParkFromCms() async {
    final current = _park;
    if (current == null || _syncingLive || !_api.isConfigured) return;
    final slug = current['slug']?.toString().trim() ?? '';
    if (slug.isEmpty) return;

    _syncingLive = true;
    try {
      final fresh = await _api.park(slug);
      if (!mounted || _park?['slug'] != slug) return;
      final changedSections = describeParkConfigChanges(current, fresh);
      _parkCache[slug] = fresh;
      if (changedSections.isNotEmpty) {
        setState(() => _park = fresh);
      }
    } catch (_) {
      // Silently keep current park view if background poll fails transiently.
    } finally {
      _syncingLive = false;
    }
  }

  String? _requestedSlug() {
    final query = Uri.base.queryParameters['park'];
    if (query != null && query.isNotEmpty) return query;
    final segments = Uri.base.pathSegments;
    final index = segments.indexOf('qr-code');
    if (index >= 0 && index + 1 < segments.length) return segments[index + 1];
    if (segments.length == 1 &&
        segments.first.isNotEmpty &&
        segments.first != 'index.html') {
      return segments.first;
    }
    return null;
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final slug = _requestedSlug();
      if (slug != null) {
        // Shared park links already identify the requested record. Fetching
        // the whole directory first adds an unnecessary network round trip.
        await _loadPark(slug);
      } else {
        _parks = (await _api.parks())
            .where((p) => p['active'] == true)
            .toList();
        for (final park in _parks) {
          final identity = '${park['name']} ${park['location']} ${park['slug']}'
              .toLowerCase();
          if (identity.contains('bengaluru') ||
              identity.contains('bangalore')) {
            unawaited(_prefetchPark(park['slug'] as String));
          }
        }
      }
    } catch (e) {
      _error = _friendlyError(e);
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _loadPark(String slug) async {
    final cached = _parkCache[slug];
    if (cached != null) {
      if (mounted) {
        setState(() {
          _park = cached;
          _loading = false;
          _error = null;
        });
      }
      unawaited(_syncActiveParkFromCms());
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _requestPark(slug);
      if (data['active'] == false) {
        throw const CmsApiException(
          'This park guide is not currently available.',
        );
      }
      _parkCache[slug] = data;
      if (mounted) setState(() => _park = data);
    } catch (e) {
      if (mounted) setState(() => _error = _friendlyError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _prefetchPark(String slug) async {
    try {
      await _requestPark(slug);
    } catch (_) {
      // Keep the directory usable if background preloading fails.
    }
  }

  Future<Map<String, dynamic>> _requestPark(String slug) {
    final cached = _parkCache[slug];
    if (cached != null) return Future.value(cached);
    final pending = _parkRequests[slug];
    if (pending != null) return pending;
    late final Future<Map<String, dynamic>> request;
    request = _api
        .park(slug)
        .then((data) {
          _parkCache[slug] = data;
          return data;
        })
        .whenComplete(() => _parkRequests.remove(slug));
    _parkRequests[slug] = request;
    return request;
  }

  String _friendlyError(Object error) {
    if (!_api.isConfigured) {
      return 'Set the park guide website URL to connect to park content.';
    }
    final message = error.toString().toLowerCase();
    if (message.contains('failed to fetch') ||
        message.contains('xmlhttprequest error') ||
        message.contains('clientexception') ||
        message.contains('connection refused') ||
        message.contains('network is unreachable')) {
      return 'Could not connect to the park content server at ${_api.baseUrl}. Start the CMS/API server at http://localhost:3000 and allow the local Flutter web origin in its CORS settings, or run Flutter with --dart-define=API_BASE_URL=<server-url>.';
    }
    return error.toString();
  }

  String _imageUrl(String? value) {
    if (value == null || value.isEmpty) return '';
    if (Uri.tryParse(value)?.hasScheme == true) return value;
    return '${_api.baseUrl}${value.startsWith('/') ? '' : '/'}$value';
  }

  void _openSection(HomeShortcutDefinition shortcut) {
    final cfg = _park;
    if (cfg == null) return;
    if (shortcut.keyName == 'parkMap') {
      _openParkMap(cfg);
      return;
    }
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 200),
        reverseTransitionDuration: const Duration(milliseconds: 160),
        pageBuilder: (_, _, _) => VisitorSectionScreen(
          title: shortcut.section,
          config: cfg,
          api: _api,
          initialTab: shortcut.initialTab,
        ),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
  }

  void _openParkMap(
    Map<String, dynamic> cfg, {
    String? focusPlaceName,
    bool autoStartDirections = false,
    String? directionsUrl,
    String? directionsNote,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ConfiguredParkMapScreen(
          config: cfg,
          baseUrl: _api.baseUrl,
          api: _api,
          initialFocusPlaceName: focusPlaceName,
          autoStartDirections: autoStartDirections,
          initialDirectionsUrl: directionsUrl,
          initialDirectionsNote: directionsNote,
        ),
      ),
    );
  }

  void _openAiAssistant(Map<String, dynamic> cfg) {
    showWonderlaAiAssistantSheet(
      context,
      parkConfig: cfg,
      baseUrl: _api.baseUrl,
      onOpenPlaceOnMap: (place) => _openParkMap(
        cfg,
        focusPlaceName: place.name,
        autoStartDirections: place.prefersDirections,
        directionsUrl: place.directionsUrl,
        directionsNote: place.directions,
      ),
    );
  }

  List<HomeShortcutDefinition> _configuredShortcuts(
    Map<String, dynamic> config,
  ) {
    final configured = config['homeShortcuts'];
    if (configured is List) {
      return configured
          .whereType<Map>()
          .where((setting) => setting['visible'] != false)
          .map(
            (setting) =>
                HomeShortcutCatalog.byKey(setting['key']?.toString() ?? ''),
          )
          .whereType<HomeShortcutDefinition>()
          .toList();
    }

    // Read the earlier visibility format until the CMS saves the ordered list.
    final legacyVisibility = config['homeCardVisibility'] as Map?;
    final keys = [...HomeShortcutCatalog.defaultKeys];
    for (final key in const ['liveWaitTimes', 'wavePool']) {
      if (legacyVisibility?[key] == true) keys.add(key);
    }
    return keys
        .where((key) {
          final specific = legacyVisibility == null
              ? null
              : legacyVisibility[key];
          final combined = legacyVisibility == null
              ? null
              : legacyVisibility['ridesEvents'];
          final value =
              specific ?? (key == 'rides' || key == 'events' ? combined : null);
          return value != false;
        })
        .map(HomeShortcutCatalog.byKey)
        .whereType<HomeShortcutDefinition>()
        .toList();
  }

  ({String title, bool titleCase, String imageUrl}) _resolveShortcutMeta(
    HomeShortcutDefinition shortcut,
    Map<String, dynamic> config,
  ) {
    final labels = config['homeCardLabels'] as Map?;
    final labelValue = labels == null ? null : labels[shortcut.keyName];
    final customTitle = labelValue?.toString().trim();
    final hasCustomTitle = customTitle != null && customTitle.isNotEmpty;
    return (
      title: hasCustomTitle ? customTitle : shortcut.label,
      titleCase: !hasCustomTitle,
      imageUrl: _imageUrl(
        shortcut.imageConfigKey == null
            ? null
            : config[shortcut.imageConfigKey!]?.toString(),
      ),
    );
  }

  ({
    List<Color> gradient,
    List<Color> richGradient,
    Color iconColor,
    String badge,
    String subtitle,
  })
  _cardTheme(String keyName) => switch (keyName) {
    'parkMap' => (
      gradient: const [Color(0xFFDBEAFE), Color(0xFFBFDBFE)],
      richGradient: const [Color(0xFF0F2D6B), Color(0xFF1D4ED8)],
      iconColor: const Color(0xFF1D4ED8),
      badge: 'MAP',
      subtitle: 'Live routes',
    ),
    'rides' => (
      gradient: const [Color(0xFFEDE9FE), Color(0xFFDDD6FE)],
      richGradient: const [Color(0xFF3B1D7A), Color(0xFF6D28D9)],
      iconColor: const Color(0xFF6D28D9),
      badge: 'THRILLS',
      subtitle: 'Rides & waits',
    ),
    'events' => (
      gradient: const [Color(0xFFFEF3C7), Color(0xFFFDE68A)],
      richGradient: const [Color(0xFF92400E), Color(0xFFD97706)],
      iconColor: const Color(0xFFB45309),
      badge: 'SHOWS',
      subtitle: 'Daily schedule',
    ),
    'diningMenu' => (
      gradient: const [Color(0xFFFFEDD5), Color(0xFFFED7AA)],
      richGradient: const [Color(0xFF9A3412), Color(0xFFEA580C)],
      iconColor: const Color(0xFFC2410C),
      badge: 'FOOD',
      subtitle: 'Menus & veg',
    ),
    'liveWaitTimes' => (
      gradient: const [Color(0xFFDCFCE7), Color(0xFFBBF7D0)],
      richGradient: const [Color(0xFF065F46), Color(0xFF059669)],
      iconColor: const Color(0xFF15803D),
      badge: 'QUEUES',
      subtitle: 'Wait times',
    ),
    'wavePool' => (
      gradient: const [Color(0xFFE0F2FE), Color(0xFFBAE6FD)],
      richGradient: const [Color(0xFF075985), Color(0xFF0284C7)],
      iconColor: const Color(0xFF0369A1),
      badge: 'WATER',
      subtitle: 'Wave sessions',
    ),
    'rideGuidelines' => (
      gradient: const [Color(0xFFE0E7FF), Color(0xFFC7D2FE)],
      richGradient: const [Color(0xFF1E3A8A), Color(0xFF3730A3)],
      iconColor: const Color(0xFF3730A3),
      badge: 'RULES',
      subtitle: 'Height info',
    ),
    'safetyHygiene' => (
      gradient: const [Color(0xFFCCFBF1), Color(0xFF99F6E4)],
      richGradient: const [Color(0xFF115E59), Color(0xFF0D9488)],
      iconColor: const Color(0xFF0F766E),
      badge: 'CARE',
      subtitle: 'Park safety',
    ),
    'maintenanceLog' => (
      gradient: const [Color(0xFFE2E8F0), Color(0xFFCBD5E1)],
      richGradient: const [Color(0xFF1E293B), Color(0xFF475569)],
      iconColor: const Color(0xFF334155),
      badge: 'STATUS',
      subtitle: 'Service log',
    ),
    _ => (
      gradient: const [Color(0xFFE8F0FE), Color(0xFFD6E4FF)],
      richGradient: const [wonderlaNavy, wonderlaCobalt],
      iconColor: wonderlaCobalt,
      badge: 'PARK',
      subtitle: '',
    ),
  };

  Widget _tileGrid(
    List<HomeShortcutDefinition> shortcuts,
    Map<String, dynamic> config, {
    required double availableWidth,
    required bool compact,
    required int delayOffset,
    bool expandToFill = false,
  }) {
    if (shortcuts.isEmpty) return const SizedBox.shrink();
    final gap = compact ? 10.0 : 12.0;

    // Tier 1: Spotlight primary pair (first 2 items, e.g. Park Map & Rides).
    final spotlightCount = shortcuts.length >= 2 ? 2 : shortcuts.length;
    final spotlight = shortcuts.sublist(0, spotlightCount);
    final rest = shortcuts.sublist(spotlightCount);

    // Tier 2: Vibrant square row (3 items on mobile, 4 on wide).
    final midCols = availableWidth < 310
        ? 2
        : availableWidth >= 680
        ? 4
        : 3;
    final midCount = rest.length <= midCols ? rest.length : midCols;
    final middle = rest.sublist(0, midCount);
    final dock = rest.sublist(midCount);

    Widget buildRow(
      List<HomeShortcutDefinition> items,
      Widget Function(HomeShortcutDefinition shortcut, int index) builder,
    ) {
      final row = Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) SizedBox(width: gap),
            Expanded(child: builder(items[i], i)),
          ],
        ],
      );
      return expandToFill ? row : IntrinsicHeight(child: row);
    }

    final spotlightRow = buildRow(spotlight, (shortcut, i) {
      final meta = _resolveShortcutMeta(shortcut, config);
      final theme = _cardTheme(shortcut.keyName);
      return _SpotlightTile(
        title: meta.title,
        titleCase: meta.titleCase,
        badge: theme.badge,
        subtitle: theme.subtitle,
        icon: shortcut.icon,
        imageUrl: meta.imageUrl,
        gradient: theme.richGradient,
        compact: compact,
        expandToFill: expandToFill,
        delay: (delayOffset + i) * 40,
        onTap: () => _openSection(shortcut),
      );
    });

    final middleRow = middle.isEmpty
        ? null
        : buildRow(middle, (shortcut, i) {
            final meta = _resolveShortcutMeta(shortcut, config);
            final theme = _cardTheme(shortcut.keyName);
            return ShortcutCard(
              title: meta.title,
              titleCase: meta.titleCase,
              icon: shortcut.icon,
              imageUrl: meta.imageUrl,
              accentGradient: theme.gradient,
              accentIconColor: theme.iconColor,
              expandMedia: expandToFill,
              delay: (delayOffset + spotlight.length + i) * 40,
              compact: compact,
              onTap: () => _openSection(shortcut),
            );
          });

    final dockRows = <Widget>[
      for (var r = 0; r < dock.length; r += 2)
        buildRow(dock.sublist(r, (r + 2).clamp(0, dock.length)), (shortcut, i) {
          final meta = _resolveShortcutMeta(shortcut, config);
          final theme = _cardTheme(shortcut.keyName);
          return ShortcutCard(
            title: meta.title,
            titleCase: meta.titleCase,
            icon: shortcut.icon,
            imageUrl: meta.imageUrl,
            accentGradient: theme.gradient,
            accentIconColor: theme.iconColor,
            horizontal: true,
            delay: (delayOffset + spotlight.length + middle.length + r + i) * 40,
            compact: compact,
            onTap: () => _openSection(shortcut),
          );
        }),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (expandToFill) Expanded(flex: 38, child: spotlightRow) else spotlightRow,
        if (middleRow != null) ...[
          SizedBox(height: gap),
          if (expandToFill) Expanded(flex: 36, child: middleRow) else middleRow,
        ],
        for (final dockRow in dockRows) ...[
          SizedBox(height: gap),
          if (expandToFill) Expanded(flex: 20, child: dockRow) else dockRow,
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final requestedSlug = _requestedSlug();
    if (_loading && requestedSlug != null) {
      return const Scaffold(
        backgroundColor: _pale,
        body: Center(child: CircularProgressIndicator(color: _navy)),
      );
    }
    if (_error != null && requestedSlug != null) {
      return Scaffold(
        backgroundColor: _pale,
        body: SafeArea(
          child: _LoadError(message: _error!, onRetry: _loadInitial),
        ),
      );
    }
    if (_park == null) return _directory();
    final cfg = _park!;
    final compactHome = MediaQuery.sizeOf(context).width < 390;
    return Scaffold(
      backgroundColor: _pale,
      floatingActionButton: WonderlaAiFab(
        onTap: () => _openAiAssistant(cfg),
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFEFF4FB), Color(0xFFF8FAFE)],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, viewport) {
              final parkShortName = (cfg['name']?.toString().trim() ?? '')
                  .replaceFirst(
                    RegExp(r'^wonderla\s+', caseSensitive: false),
                    '',
                  );
              final shortcuts = _configuredShortcuts(cfg);
              final horizontalPad = compactHome ? 14.0 : 22.0;
              final contentWidth =
                  (viewport.maxWidth - horizontalPad * 2).clamp(240.0, 1400.0);
              final hasNextActivity =
                  ParkScheduleHelper.nextActivity(cfg) != null;
              final hasQuickPills =
                  ParkScheduleHelper.shortestWait(cfg) != null ||
                  SavedPlacesStore.instance.savedCount(
                        cfg['slug']?.toString() ?? 'park',
                      ) >
                      0;
              final spotlightCount =
                  shortcuts.length >= 2 ? 2 : shortcuts.length;
              final restCount = (shortcuts.length - spotlightCount).clamp(0, 99);
              final midCols = contentWidth < 310
                  ? 2
                  : contentWidth >= 680
                  ? 4
                  : 3;
              final midCount = restCount <= midCols ? restCount : midCols;
              final dockCount = (restCount - midCount).clamp(0, 99);
              final dockRowsCount = (dockCount + 1) ~/ 2;
              final minRequiredHeight =
                  176.0 +
                  (hasNextActivity ? 84.0 : 0.0) +
                  (hasQuickPills ? 44.0 : 0.0) +
                  (spotlightCount > 0 ? 124.0 : 0.0) +
                  (midCount > 0 ? 128.0 : 0.0) +
                  (dockRowsCount * 74.0);
              final expandToFill =
                  viewport.maxHeight >= minRequiredHeight &&
                  shortcuts.length <= 9;

              final grid = _tileGrid(
                shortcuts,
                cfg,
                availableWidth: contentWidth,
                compact: viewport.maxWidth < 520,
                delayOffset: 0,
                expandToFill: expandToFill,
              );

              final content = Padding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPad,
                  12,
                  horizontalPad,
                  76,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Image.asset(
                          'assets/images/wonderla_logo.webp',
                          height: compactHome ? 40 : 48,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => Text(
                            'WONDERLA',
                            style: _displayText(
                              color: wonderlaNavy,
                              fontSize: 20,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (parkShortName.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: wonderlaBorder),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: const BoxDecoration(
                                    color: wonderlaSuccess,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  parkShortName,
                                  style: _uiText(
                                    color: wonderlaNavy,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    _liveHighlightsStrip(cfg),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Container(
                          width: 4,
                          height: 20,
                          decoration: BoxDecoration(
                            color: wonderlaGold,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Explore Wonderla',
                            style: _displayText(
                              color: _navy,
                              fontSize: compactHome ? 20 : 23,
                              letterSpacing: -.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (expandToFill) Expanded(child: grid) else grid,
                  ],
                ),
              );

              if (expandToFill) {
                return SizedBox(
                  width: viewport.maxWidth,
                  height: viewport.maxHeight,
                  child: content,
                );
              }
              return SingleChildScrollView(child: content);
            },
          ),
        ),
      ),
    );
  }

  Widget _liveHighlightsStrip(Map<String, dynamic> cfg) {
    final slug = cfg['slug']?.toString() ?? 'park';
    final nextActivity = ParkScheduleHelper.nextActivity(cfg);
    final shortestWait = ParkScheduleHelper.shortestWait(cfg);

    return ListenableBuilder(
      listenable: SavedPlacesStore.instance,
      builder: (context, _) {
        final savedCount = SavedPlacesStore.instance.savedCount(slug);
        if (nextActivity == null && shortestWait == null && savedCount == 0) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (nextActivity != null)
                Builder(
                  builder: (context) {
                    final rawActivityImage =
                        (nextActivity.imageUrl?.trim().isNotEmpty == true)
                        ? nextActivity.imageUrl
                        : nextActivity.isWaterActivity
                        ? cfg['exploreWaveImageUrl']?.toString()
                        : cfg['exploreEventsImageUrl']?.toString();
                    final activityImageUrl = _imageUrl(rawActivityImage);
                    Widget fallbackIcon() => Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: nextActivity.isWaterActivity
                            ? const Color(0xFFE0F2FE)
                            : const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        ParkScheduleHelper.iconFor(nextActivity),
                        color: nextActivity.isWaterActivity
                            ? const Color(0xFF0369A1)
                            : wonderlaNavy,
                        size: 24,
                      ),
                    );
                    return Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: wonderlaBorder),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x10102454),
                            blurRadius: 12,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () {
                            final shortcut = nextActivity.isWaterActivity
                                ? HomeShortcutCatalog.byKey('wavePool')
                                : HomeShortcutCatalog.byKey('events');
                            if (shortcut != null) _openSection(shortcut);
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 50,
                                  height: 50,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: wonderlaBorder,
                                      width: 1.2,
                                    ),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: activityImageUrl.isNotEmpty
                                      ? Image.network(
                                          activityImageUrl,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) =>
                                              fallbackIcon(),
                                        )
                                      : fallbackIcon(),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 3,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: wonderlaGold,
                                              borderRadius:
                                                  BorderRadius.circular(7),
                                            ),
                                            child: const Text(
                                              'UP NEXT',
                                              style: TextStyle(
                                                color: wonderlaNavy,
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: 0.5,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            '${nextActivity.timeLabel} · ${nextActivity.countdownLabel}',
                                            style: const TextStyle(
                                              color: wonderlaCobalt,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        nextActivity.title,
                                        style: _displayText(
                                          color: wonderlaNavy,
                                          fontSize: 16,
                                          letterSpacing: -0.2,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  width: 30,
                                  height: 30,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFEEF4FF),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.arrow_forward_rounded,
                                    color: wonderlaCobalt,
                                    size: 17,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              if (shortestWait != null || savedCount > 0) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (shortestWait != null)
                      _homeQuickPill(
                        icon: Icons.bolt_rounded,
                        iconColor: wonderlaSuccess,
                        textColor: wonderlaNavy,
                        backgroundColor: const Color(0xFFECFDF5),
                        borderColor: const Color(0xFFA7F3D0),
                        label:
                            'Shortest wait: ${shortestWait.title} · ${shortestWait.minutes}m',
                        onTap: () {
                          final shortcut = HomeShortcutCatalog.byKey(
                            'liveWaitTimes',
                          );
                          if (shortcut != null) _openSection(shortcut);
                        },
                      ),
                    if (savedCount > 0)
                      _homeQuickPill(
                        icon: Icons.favorite_rounded,
                        iconColor: wonderlaFlagRed,
                        textColor: wonderlaNavy,
                        backgroundColor: const Color(0xFFFFF1F2),
                        borderColor: const Color(0xFFFECDD3),
                        label: 'My Day · $savedCount saved',
                        onTap: () => _openParkMap(cfg),
                      ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _homeQuickPill({
    required IconData icon,
    required Color iconColor,
    required String label,
    required VoidCallback onTap,
    Color textColor = wonderlaNavy,
    Color backgroundColor = Colors.white,
    Color borderColor = wonderlaBorder,
  }) => Material(
    color: backgroundColor,
    borderRadius: BorderRadius.circular(18),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6.5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: iconColor),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  color: textColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _directory() => Scaffold(
    backgroundColor: _pale,
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 25),
                  child: Column(
                    children: [
                      Image.asset(
                        'assets/images/wonderla_logo.webp',
                        width: 220,
                        height: 85,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'YOUR DAY STARTS HERE',
                        style: TextStyle(
                          color: _navy,
                          letterSpacing: 2,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Choose your park',
                        style: TextStyle(
                          color: _navy,
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Open your park guide for rides, dining and more.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: wonderlaNavy, fontSize: 15),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList.separated(
                  itemCount: _parks.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    final p = _parks[i];
                    final slug = p['slug']?.toString() ?? '';
                    final thumbUrl = slug.isEmpty
                        ? ''
                        : _imageUrl('/wonderla/parks/$slug.png');
                    return Card(
                      color: _white,
                      elevation: 1,
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: const BorderSide(color: wonderlaBorder),
                      ),
                      child: InkWell(
                        onTap: () => _loadPark(slug),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(15),
                                child: SizedBox(
                                  width: 60,
                                  height: 60,
                                  child: thumbUrl.isNotEmpty
                                      ? Image.network(
                                          thumbUrl,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) =>
                                              _parkThumbFallback(),
                                        )
                                      : _parkThumbFallback(),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p['name']?.toString() ?? '',
                                      style: const TextStyle(
                                        color: _navy,
                                        fontSize: 16.5,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.location_on_outlined,
                                          size: 14,
                                          color: wonderlaCobalt,
                                        ),
                                        const SizedBox(width: 3),
                                        Expanded(
                                          child: Text(
                                            p['location']?.toString() ?? '',
                                            style: const TextStyle(
                                              color: wonderlaMuted,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: wonderlaCream,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.chevron_right_rounded,
                                  color: wonderlaNavy,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (_loading && _parks.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: CircularProgressIndicator(color: _navy),
                    ),
                  ),
                )
              else if (_error != null && _parks.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 20, 22, 8),
                    child: Column(
                      children: [
                        Text(
                          'We couldn’t load the park list. Check your connection and try again.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: _navy),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: _loadInitial,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Try again'),
                        ),
                      ],
                    ),
                  ),
                )
              else if (_parks.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No parks are published yet. Please check back soon.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _navy),
                    ),
                  ),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Align(
                    alignment: Alignment.center,
                    child: TextButton.icon(
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const CmsScreen()),
                        );
                        if (!mounted) return;
                        _parkCache.clear();
                        await _loadInitial();
                      },
                      icon: const Icon(Icons.admin_panel_settings_outlined),
                      label: const Text('Admin'),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _parkThumbFallback() => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [wonderlaNavy, wonderlaCobalt],
      ),
    ),
    alignment: Alignment.center,
    child: const Icon(Icons.attractions_rounded, color: wonderlaGold, size: 28),
  );
}

class _PressableCard extends StatefulWidget {
  const _PressableCard({required this.child});
  final Widget child;

  @override
  State<_PressableCard> createState() => _PressableCardState();
}

class _PressableCardState extends State<_PressableCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => setState(() => _pressed = true),
    onPointerUp: (_) => setState(() => _pressed = false),
    onPointerCancel: (_) => setState(() => _pressed = false),
    child: AnimatedScale(
      scale: _pressed ? 0.965 : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      child: widget.child,
    ),
  );
}

class _SpotlightTile extends StatelessWidget {
  const _SpotlightTile({
    required this.title,
    required this.titleCase,
    required this.badge,
    required this.subtitle,
    required this.icon,
    required this.imageUrl,
    required this.gradient,
    required this.compact,
    required this.delay,
    required this.onTap,
    this.expandToFill = false,
  });

  final String title;
  final bool titleCase;
  final String badge;
  final String subtitle;
  final IconData icon;
  final String imageUrl;
  final List<Color> gradient;
  final bool compact;
  final int delay;
  final VoidCallback? onTap;
  final bool expandToFill;

  String _titleCase(String value) => value
      .split(' ')
      .map(
        (word) => word == '&' || word.isEmpty
            ? word
            : '${word[0]}${word.substring(1).toLowerCase()}',
      )
      .join(' ');

  Widget _fallbackArt() => Stack(
    fit: StackFit.expand,
    children: [
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradient,
          ),
        ),
      ),
      Positioned(
        right: -14,
        top: -12,
        child: Icon(
          icon,
          size: 92,
          color: Colors.white.withValues(alpha: .12),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final displayTitle = titleCase ? _titleCase(title) : title;
    return _PressableCard(
      child: Container(
        constraints: expandToFill
            ? null
            : BoxConstraints(minHeight: compact ? 126 : 142),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [
              BoxShadow(
                color: Color(0x220A1B42),
                blurRadius: 16,
                offset: Offset(0, 7),
              ),
            ],
          ),
          child: Material(
            color: gradient.first,
            borderRadius: BorderRadius.circular(22),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Stack(
                children: [
                  Positioned.fill(child: _fallbackArt()),
                  if (imageUrl.isNotEmpty)
                    Positioned.fill(
                      child: Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _fallbackArt(),
                      ),
                    ),
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0.0, 0.45, 1.0],
                          colors: [
                            Color(0x1E071534),
                            Color(0x52071534),
                            Color(0xE6071534),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.all(compact ? 12 : 14),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3.5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: .20),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: .28),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(icon, color: wonderlaGold, size: 13),
                                  const SizedBox(width: 4),
                                  Text(
                                    badge,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 26,
                              height: 26,
                              decoration: const BoxDecoration(
                                color: wonderlaGold,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.arrow_forward_rounded,
                                color: wonderlaNavy,
                                size: 15,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              displayTitle,
                              style: _displayText(
                                color: Colors.white,
                                fontSize: compact ? 16.5 : 19,
                                height: 1.1,
                                letterSpacing: -0.2,
                              ),
                            ),
                            if (subtitle.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                subtitle,
                                style: _uiText(
                                  color: Colors.white.withValues(alpha: .86),
                                  fontSize: compact ? 11 : 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
  }
}

class ShortcutCard extends StatelessWidget {
  const ShortcutCard({
    super.key,
    required this.title,
    required this.titleCase,
    required this.icon,
    required this.imageUrl,
    required this.delay,
    required this.compact,
    required this.onTap,
    this.accentGradient = const [Color(0xFFE8F0FE), Color(0xFFD6E4FF)],
    this.accentIconColor = wonderlaCobalt,
    this.horizontal = false,
    this.expandMedia = false,
  });

  final String title;
  final bool titleCase;
  final String imageUrl;
  final IconData icon;
  final int delay;
  final bool compact;
  final VoidCallback? onTap;
  final List<Color> accentGradient;
  final Color accentIconColor;
  final bool horizontal;
  final bool expandMedia;

  String _titleCase(String value) => value
      .split(' ')
      .map(
        (word) => word == '&' || word.isEmpty
            ? word
            : '${word[0]}${word.substring(1).toLowerCase()}',
      )
      .join(' ');

  Widget _visualFallback({double iconSize = 26}) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: accentGradient,
      ),
    ),
    child: Center(
      child: Container(
        width: iconSize + 18,
        height: iconSize + 18,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .82),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: accentIconColor.withValues(alpha: .16),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Icon(icon, color: accentIconColor, size: iconSize),
      ),
    ),
  );

  Widget _mediaBox({required double iconSize}) {
    if (imageUrl.isEmpty) return _visualFallback(iconSize: iconSize);
    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => _visualFallback(iconSize: iconSize),
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayTitle = titleCase ? _titleCase(title) : title;
    return _PressableCard(
      child: Container(
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: wonderlaBorder),
            boxShadow: const [
              BoxShadow(
                color: Color(0x14102454),
                blurRadius: 14,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: horizontal
                  ? Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 9,
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: SizedBox(
                              width: 40,
                              height: 40,
                              child: _mediaBox(iconSize: 20),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              displayTitle,
                              style: _uiText(
                                color: _navy,
                                fontSize: compact ? 12.5 : 13.5,
                                height: 1.15,
                                letterSpacing: -0.1,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: wonderlaMuted,
                            size: compact ? 18 : 20,
                          ),
                        ],
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (expandMedia)
                          Expanded(
                            flex: 62,
                            child: _mediaBox(iconSize: compact ? 24 : 28),
                          )
                        else
                          SizedBox(
                            height: compact ? 62 : 74,
                            child: _mediaBox(iconSize: compact ? 24 : 28),
                          ),
                        Expanded(
                          flex: expandMedia ? 38 : 1,
                          child: Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: compact ? 6 : 10,
                                vertical: compact ? 6 : 8,
                              ),
                              child: Text(
                                displayTitle,
                                textAlign: TextAlign.center,
                                style: _uiText(
                                  color: _navy,
                                  fontSize: compact ? 12 : 13.5,
                                  height: 1.16,
                                  letterSpacing: -0.1,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      );
  }
}
