import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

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
  FontWeight fontWeight = FontWeight.w700,
  double? height,
  double? letterSpacing,
}) => TextStyle(
  color: color,
  fontSize: fontSize,
  fontWeight: fontWeight,
  height: height,
  letterSpacing: letterSpacing,
);

/// Returns true when the visitor/admin opened an admin CMS URL directly
/// (e.g. `/admin`, `/cms`, `/qr-code/admin`, `/qr-code/cms`, or `?admin=1`).
bool isAdminRouteUri(Uri uri) {
  final adminQuery = (uri.queryParameters['admin'] ?? '').trim().toLowerCase();
  if (adminQuery == '1' || adminQuery == 'true') return true;

  final pathSegments = _normalizedRouteSegments(uri);
  if (pathSegments.isEmpty) return false;
  if (pathSegments.length == 1 &&
      (pathSegments.first == 'admin' || pathSegments.first == 'cms')) {
    return true;
  }
  final qrIndex = pathSegments.indexOf('qr-code');
  if (qrIndex >= 0 && qrIndex + 1 < pathSegments.length) {
    final next = pathSegments[qrIndex + 1];
    if (next == 'admin' || next == 'cms') return true;
  }
  return false;
}

/// Extracts the requested park slug from any supported QR code URL format:
/// - `/qr-code/<slug>` (and trailing slash)
/// - `/<slug>`
/// - `?park=<slug>`
/// - `/#/qr-code/<slug>` or `/#/<slug>`
String? parseParkSlugFromUri(Uri uri) {
  if (isAdminRouteUri(uri)) return null;

  final query = uri.queryParameters['park']?.trim().toLowerCase();
  if (query != null && query.isNotEmpty) return query;

  final segments = _normalizedRouteSegments(uri);
  if (segments.isEmpty) return null;

  final qrIndex = segments.indexOf('qr-code');
  if (qrIndex >= 0 && qrIndex + 1 < segments.length) {
    final slug = segments[qrIndex + 1];
    if (slug.isNotEmpty && slug != 'index.html' && slug != 'api') {
      return slug;
    }
  }
  if (segments.length == 1) {
    final slug = segments.first;
    if (slug.isNotEmpty &&
        slug != 'index.html' &&
        slug != 'qr-code' &&
        slug != 'api') {
      return slug;
    }
  }
  return null;
}

List<String> _normalizedRouteSegments(Uri uri) {
  final rawSegments = uri.pathSegments
      .map((s) => s.trim().toLowerCase())
      .where((s) => s.isNotEmpty)
      .toList();
  if (rawSegments.isNotEmpty &&
      !(rawSegments.length == 1 && rawSegments.first == 'index.html')) {
    return rawSegments;
  }
  final frag = uri.fragment.trim();
  if (frag.isEmpty) return rawSegments;
  final fragUri = Uri.tryParse(frag.startsWith('/') ? frag : '/$frag');
  if (fragUri == null) return rawSegments;
  return fragUri.pathSegments
      .map((s) => s.trim().toLowerCase())
      .where((s) => s.isNotEmpty)
      .toList();
}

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
    'openTime',
    'closeTime',
    'homeShortcuts',
    'homeCardLabels',
    'showShortestWait',
    'showUpNext',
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
    if (!kIsWeb) return null;
    return parseParkSlugFromUri(Uri.base);
  }

  bool _isAdminRoute() {
    if (!kIsWeb) return false;
    return isAdminRouteUri(Uri.base);
  }

  Future<void> _loadInitial() async {
    if (_isAdminRoute()) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final slug = _requestedSlug();
      if (slug != null) {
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
    } catch (_) {}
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

  void _openSectionByKey(String key) {
    final shortcut = HomeShortcutCatalog.byKey(key);
    if (shortcut != null) _openSection(shortcut);
  }

  void _openParkMap(
    Map<String, dynamic> cfg, {
    String? focusPlaceName,
    bool autoStartDirections = false,
    Map<String, dynamic>? focusPlace,
    String? directionsUrl,
    String? directionsNote,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ConfiguredParkMapScreen(
          config: cfg,
          baseUrl: _api.baseUrl,
          api: _api,
          initialFocusPlaceName: focusPlaceName,
          autoStartDirections: autoStartDirections,
          initialFocusPlace: focusPlace,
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

  Future<void> _openAdminCms() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const CmsScreen()),
    );
    if (!mounted) return;
    _parkCache.clear();
    final currentSlug = _park?['slug']?.toString();
    if (currentSlug != null && currentSlug.isNotEmpty) {
      await _loadPark(currentSlug);
    } else {
      await _loadInitial();
    }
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

  String _shortcutTitle(
    HomeShortcutDefinition shortcut,
    Map<String, dynamic> config,
  ) {
    final labels = config['homeCardLabels'] as Map?;
    final custom = labels?[shortcut.keyName]?.toString().trim();
    if (custom != null && custom.isNotEmpty) return custom;
    return shortcut.label
        .split(' ')
        .map(
          (w) => w == '&' || w.isEmpty
              ? w
              : '${w[0]}${w.substring(1).toLowerCase()}',
        )
        .join(' ');
  }

  String _shortcutSubtitle(String keyName, Map<String, dynamic> config) {
    switch (keyName) {
      case 'parkMap':
        final count =
            ((config['parkMap'] as Map?)?['places'] as List?)?.length ?? 0;
        return count > 0 ? '$count live GPS places' : 'Live GPS routes';
      case 'rides':
        final count = (config['rides'] as List?)?.length ?? 0;
        return count > 0 ? '$count thrills & queues' : 'Thrills & queues';
      case 'events':
        final count = (config['events'] as List?)?.length ?? 0;
        return count > 0 ? '$count shows today' : 'Shows & parades';
      case 'diningMenu':
        final count = (config['dining'] as List?)?.length ?? 0;
        return count > 0 ? '$count food outlets' : 'Food & menus';
      case 'liveWaitTimes':
        return 'Shortest queues now';
      case 'wavePool':
        return 'Wave & rain timings';
      case 'rideGuidelines':
        return 'Timings, height & swimwear';
      case 'safetyHygiene':
        return 'First aid & park standards';
      case 'maintenanceLog':
        return 'Daily verified safety checks';
      default:
        return '';
    }
  }

  String? _shortcutBadge(String keyName, Map<String, dynamic> config) {
    switch (keyName) {
      case 'rides':
        final n = (config['rides'] as List?)?.length ?? 0;
        return n > 0 ? '$n' : null;
      case 'diningMenu':
        final n = (config['dining'] as List?)?.length ?? 0;
        return n > 0 ? '$n' : null;
      case 'events':
        final n = (config['events'] as List?)?.length ?? 0;
        return n > 0 ? '$n' : null;
      case 'liveWaitTimes':
        final n = (config['liveWaitTimes'] as List?)?.length ?? 0;
        return n > 0 ? '$n' : null;
      case 'wavePool':
        final n = (config['waveRainDance'] as List?)?.length ?? 0;
        return n > 0 ? '$n' : null;
      default:
        return null;
    }
  }

  /// Official wonderla.com rich card color themes (zero plain white voids!)
  ({
    List<Color> gradient,
    Color titleColor,
    Color subtitleColor,
    Color iconBg,
    Color iconFg,
    Color badgeBg,
    Color badgeFg,
    Color watermarkColor,
  })
  _colorfulTileTheme(String keyName) => switch (keyName) {
    'rides' => (
      gradient: const [wonderlaCobalt, Color(0xFF2339A8)],
      titleColor: wonderlaWhite,
      subtitleColor: Color(0xFFE0E7FF),
      iconBg: wonderlaGold,
      iconFg: wonderlaCobalt,
      badgeBg: wonderlaGold,
      badgeFg: wonderlaCobalt,
      watermarkColor: Color(0x22FFFFFF),
    ),
    'diningMenu' => (
      gradient: const [wonderlaGold, wonderlaWarmGold],
      titleColor: wonderlaNavy,
      subtitleColor: Color(0xFF2B3C5E),
      iconBg: wonderlaCobalt,
      iconFg: wonderlaGold,
      badgeBg: wonderlaCobalt,
      badgeFg: wonderlaWhite,
      watermarkColor: Color(0x1E22304A),
    ),
    'events' => (
      gradient: const [wonderlaDeepNavy, wonderlaNavy],
      titleColor: wonderlaWhite,
      subtitleColor: Color(0xFFD6DFF5),
      iconBg: wonderlaGold,
      iconFg: wonderlaNavy,
      badgeBg: wonderlaCobalt,
      badgeFg: wonderlaWhite,
      watermarkColor: Color(0x1FFAD600),
    ),
    'wavePool' || 'liveWaitTimes' => (
      gradient: const [Color(0xFF4F66DF), wonderlaCobalt],
      titleColor: wonderlaWhite,
      subtitleColor: Color(0xFFE4EAFF),
      iconBg: wonderlaWhite,
      iconFg: wonderlaCobalt,
      badgeBg: wonderlaGold,
      badgeFg: wonderlaCobalt,
      watermarkColor: Color(0x22FFFFFF),
    ),
    'rideGuidelines' => (
      gradient: const [wonderlaNavy, wonderlaCobalt],
      titleColor: wonderlaWhite,
      subtitleColor: Color(0xFFDCE4FA),
      iconBg: wonderlaGold,
      iconFg: wonderlaCobalt,
      badgeBg: wonderlaGold,
      badgeFg: wonderlaCobalt,
      watermarkColor: Color(0x1EFFFFFF),
    ),
    'safetyHygiene' => (
      gradient: const [Color(0xFF1F386E), wonderlaCobalt],
      titleColor: wonderlaWhite,
      subtitleColor: Color(0xFFDCE4FA),
      iconBg: wonderlaGold,
      iconFg: wonderlaNavy,
      badgeBg: wonderlaGold,
      badgeFg: wonderlaNavy,
      watermarkColor: Color(0x1EFFFFFF),
    ),
    _ => (
      gradient: const [wonderlaDeepNavy, Color(0xFF2A428A)],
      titleColor: wonderlaWhite,
      subtitleColor: Color(0xFFDCE4FA),
      iconBg: wonderlaGold,
      iconFg: wonderlaCobalt,
      badgeBg: wonderlaGold,
      badgeFg: wonderlaCobalt,
      watermarkColor: Color(0x1EFFFFFF),
    ),
  };

  ({Color bg, Color border, Color stripe, Color iconBg, Color iconFg})
  _infoRowStyle(String keyName) => switch (keyName) {
    'rideGuidelines' => (
      bg: wonderlaBlueTint,
      border: wonderlaBlueBorder,
      stripe: wonderlaCobalt,
      iconBg: wonderlaCobalt,
      iconFg: wonderlaGold,
    ),
    'safetyHygiene' => (
      bg: wonderlaYellowTint,
      border: wonderlaGold,
      stripe: wonderlaNavy,
      iconBg: wonderlaNavy,
      iconFg: wonderlaGold,
    ),
    'maintenanceLog' => (
      bg: wonderlaBlueTint,
      border: wonderlaBlueBorder,
      stripe: wonderlaNavy,
      iconBg: wonderlaGold,
      iconFg: wonderlaCobalt,
    ),
    _ => (
      bg: wonderlaBlueTint,
      border: wonderlaBlueBorder,
      stripe: wonderlaCobalt,
      iconBg: wonderlaCobalt,
      iconFg: wonderlaWhite,
    ),
  };

  @override
  Widget build(BuildContext context) {
    if (_isAdminRoute()) {
      return CmsScreen(api: _api);
    }
    final requestedSlug = _requestedSlug();
    if (_loading && requestedSlug != null) {
      return const Scaffold(
        backgroundColor: wonderlaBlueTint,
        body: Center(child: CircularProgressIndicator(color: wonderlaCobalt)),
      );
    }
    if (_error != null && requestedSlug != null) {
      return Scaffold(
        backgroundColor: wonderlaBlueTint,
        body: SafeArea(
          child: _LoadError(message: _error!, onRetry: _loadInitial),
        ),
      );
    }
    if (_park == null) return _directory();

    final cfg = _park!;
    final width = MediaQuery.sizeOf(context).width;
    final isCompact = width < 390;

    final configured = _configuredShortcuts(cfg);
    final nonMapShortcuts = configured
        .where((s) => s.keyName != 'parkMap')
        .toList();
    final primaryKeys = const ['rides', 'diningMenu', 'events', 'wavePool'];
    final primaryGrid = <HomeShortcutDefinition>[];
    final infoList = <HomeShortcutDefinition>[];
    for (final s in nonMapShortcuts) {
      if (primaryKeys.contains(s.keyName) && primaryGrid.length < 4) {
        primaryGrid.add(s);
      } else {
        infoList.add(s);
      }
    }
    while (primaryGrid.length < 4 && infoList.isNotEmpty) {
      primaryGrid.add(infoList.removeAt(0));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFEDF1FA),
      appBar: _cleanWonderlaAppBar(cfg, isCompact),
      bottomNavigationBar: _cleanBottomNavBar(cfg),
      floatingActionButton: WonderlaAiFab(
        compact: isCompact,
        onTap: () => _openAiAssistant(cfg),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      body: RefreshIndicator(
        color: wonderlaCobalt,
        onRefresh: _syncActiveParkFromCms,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                isCompact ? 12 : 16,
                12,
                isCompact ? 12 : 16,
                88, // Clear space so bottom items scroll cleanly above Ask Chiku FAB
              ),
              children: [
                // 1. Compact #1 Priority Live Park Map Card
                _parkMapHeroCard(cfg, isCompact),

                // 2. Live Right Now: Up Next + Shortest Wait
                _liveNowSection(cfg),

                // 3. Vibrant Colorful 2x2 Explore Grid (zero dead white space!)
                if (primaryGrid.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _sectionLabel('Explore the Park'),
                  const SizedBox(height: 8),
                  _primaryActionGrid(primaryGrid, cfg, isCompact),
                ],

                // 4. Compact Color-Accented Park Information Rows
                if (infoList.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _sectionLabel('Park Information & Timings'),
                  const SizedBox(height: 8),
                  _compactInfoRows(infoList, cfg),
                ],

                // 5. Compact Park Footer (locked to scanned location)
                const SizedBox(height: 14),
                _simpleParkFooter(cfg),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // COMPACT CURVED WONDERLA HEADER (Logo + Active Park Status)
  // ===========================================================================
  String _parkHoursLabel(Map<String, dynamic> cfg) {
    final open = cfg['openTime']?.toString().trim() ?? '';
    final close = cfg['closeTime']?.toString().trim() ?? '';
    if (open.isNotEmpty && close.isNotEmpty) {
      return 'Open $open – $close';
    }
    if (open.isNotEmpty) return 'Opens $open';
    if (close.isNotEmpty) return 'Open till $close';
    return 'Open 11:00 AM – 6:00 PM';
  }

  PreferredSizeWidget _cleanWonderlaAppBar(
    Map<String, dynamic> cfg,
    bool isCompact,
  ) {
    final parkName = cfg['name']?.toString().trim() ?? 'Wonderla';
    final hoursLabel = _parkHoursLabel(cfg);
    return AppBar(
      backgroundColor: wonderlaWhite,
      surfaceTintColor: wonderlaWhite,
      elevation: 1.5,
      shadowColor: const Color(0x1A0C1D3F),
      toolbarHeight: 62,
      automaticallyImplyLeading: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(18)),
      ),
      title: Row(
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: isCompact ? 96 : 114,
              maxHeight: isCompact ? 32 : 36,
            ),
            child: Image.asset(
              'assets/images/wonderla_logo.webp',
              height: isCompact ? 32 : 36,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => Text(
                'WONDERLA',
                style: _displayText(color: wonderlaNavy, fontSize: 17),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  parkName,
                  style: _displayText(
                    color: wonderlaNavy,
                    fontSize: isCompact ? 14 : 15.5,
                    height: 1.12,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: wonderlaSuccess,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        hoursLabel,
                        style: const TextStyle(
                          color: wonderlaCobalt,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // COMPACT #1 PRIORITY HERO CARD: PARK MAP & LIVE WAYFINDING
  // ===========================================================================
  Widget _parkMapHeroCard(Map<String, dynamic> cfg, bool isCompact) {
    final placesCount =
        ((cfg['parkMap'] as Map?)?['places'] as List?)?.length ?? 0;
    final mapPreviewUrl = _imageUrl(
      (cfg['exploreParkMapImageUrl']?.toString().trim().isNotEmpty == true)
          ? cfg['exploreParkMapImageUrl']?.toString()
          : (cfg['parkMap'] as Map?)?['img']?.toString(),
    );

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [wonderlaDeepNavy, wonderlaNavy, wonderlaCobalt],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x280C1D3F),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const ValueKey('wonderla-home-map-card'),
          onTap: () => _openParkMap(cfg),
          child: Padding(
            padding: EdgeInsets.all(isCompact ? 13 : 15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: wonderlaGold,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              placesCount > 0
                                  ? 'LIVE GPS MAP · $placesCount PLACES'
                                  : 'LIVE GPS PARK MAP',
                              style: _displayText(
                                color: wonderlaCobalt,
                                fontSize: 10,
                                letterSpacing: 0.35,
                              ),
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            'Park Map',
                            style: _displayText(
                              color: wonderlaWhite,
                              fontSize: isCompact ? 21 : 24,
                              height: 1.05,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Live walking directions to rides, food & facilities',
                            style: TextStyle(
                              color: wonderlaWhite.withValues(alpha: .86),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(13),
                      child: Container(
                        width: isCompact ? 68 : 78,
                        height: isCompact ? 68 : 78,
                        decoration: BoxDecoration(
                          color: wonderlaCobalt.withValues(alpha: .5),
                          border: Border.all(
                            color: wonderlaGold,
                            width: 1.5,
                          ),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: mapPreviewUrl.isNotEmpty
                            ? Image.network(
                                mapPreviewUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const Icon(
                                  Icons.map_rounded,
                                  color: wonderlaGold,
                                  size: 32,
                                ),
                              )
                            : const Icon(
                                Icons.map_rounded,
                                color: wonderlaGold,
                                size: 32,
                              ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 11),
                FilledButton.icon(
                  key: const ValueKey('wonderla-open-map-btn'),
                  onPressed: () => _openParkMap(cfg),
                  style: FilledButton.styleFrom(
                    backgroundColor: wonderlaGold,
                    foregroundColor: wonderlaCobalt,
                    minimumSize: const Size(double.infinity, 42),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.directions_walk_rounded, size: 18),
                  label: Text(
                    'Open Live Park Map',
                    style: _displayText(color: wonderlaCobalt, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // COMPACT LIVE RIGHT NOW: UP NEXT + SHORTEST WAIT & MY DAY PILLS
  // ===========================================================================
  Widget _liveNowSection(Map<String, dynamic> cfg) {
    final slug = cfg['slug']?.toString() ?? 'park';
    final showUpNext = cfg['showUpNext'] == true;
    final showShortestWait = cfg['showShortestWait'] == true;
    final nextActivity = showUpNext ? ParkScheduleHelper.nextActivity(cfg) : null;
    final shortestWait =
        showShortestWait ? ParkScheduleHelper.shortestWait(cfg) : null;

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
              if (nextActivity != null) ...[
                _upNextCard(nextActivity, cfg),
                if (shortestWait != null || savedCount > 0)
                  const SizedBox(height: 8),
              ],
              if (shortestWait != null || savedCount > 0)
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (shortestWait != null)
                      _quickInfoPill(
                        icon: Icons.bolt_rounded,
                        iconColor: wonderlaGold,
                        bg: wonderlaNavy,
                        textColor: wonderlaWhite,
                        border: wonderlaCobalt,
                        label:
                            'Shortest wait: ${shortestWait.title} · ${shortestWait.minutes}m',
                        onTap: () => _openSectionByKey('liveWaitTimes'),
                      ),
                    if (savedCount > 0)
                      _quickInfoPill(
                        icon: Icons.favorite_rounded,
                        iconColor: wonderlaCobalt,
                        bg: wonderlaGold,
                        textColor: wonderlaNavy,
                        border: wonderlaGold,
                        label: 'My Day · $savedCount saved',
                        onTap: () => _openParkMap(cfg),
                      ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _upNextCard(
    UpcomingParkActivity nextActivity,
    Map<String, dynamic> cfg,
  ) {
    final rawImg = (nextActivity.imageUrl?.trim().isNotEmpty == true)
        ? nextActivity.imageUrl
        : nextActivity.isWaterActivity
        ? cfg['exploreWaveImageUrl']?.toString()
        : cfg['exploreEventsImageUrl']?.toString();
    final imageUrl = _imageUrl(rawImg);

    Widget fallbackIcon() => Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: wonderlaCobalt,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(
        ParkScheduleHelper.iconFor(nextActivity),
        color: wonderlaGold,
        size: 22,
      ),
    );

    return Material(
      color: wonderlaYellowTint,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openSectionByKey(
          nextActivity.isWaterActivity ? 'wavePool' : 'events',
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: wonderlaGold, width: 1.5),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: imageUrl.isNotEmpty
                      ? Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => fallbackIcon(),
                        )
                      : fallbackIcon(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 3,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: wonderlaCobalt,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'UP NEXT',
                            style: TextStyle(
                              color: wonderlaGold,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.3,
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
                        fontSize: 15.5,
                        height: 1.12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  color: wonderlaCobalt,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_forward_rounded,
                  color: wonderlaGold,
                  size: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _quickInfoPill({
    required IconData icon,
    required Color iconColor,
    required Color bg,
    required Color textColor,
    required Color border,
    required String label,
    required VoidCallback onTap,
  }) => Material(
    color: bg,
    borderRadius: BorderRadius.circular(999),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: iconColor),
            const SizedBox(width: 5),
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

  // ===========================================================================
  // VIBRANT COLORFUL 2x2 EXPLORE GRID (Zero empty white space!)
  // ===========================================================================
  Widget _sectionLabel(String text) => Text(
    text,
    style: _displayText(
      color: wonderlaNavy,
      fontSize: 16,
      letterSpacing: -0.25,
    ),
  );

  Widget _primaryActionGrid(
    List<HomeShortcutDefinition> items,
    Map<String, dynamic> cfg,
    bool isCompact,
  ) {
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 2) {
      final left = items[i];
      final right = i + 1 < items.length ? items[i + 1] : null;
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _colorfulExploreTile(left, cfg, isCompact)),
              if (right != null) ...[
                const SizedBox(width: 10),
                Expanded(child: _colorfulExploreTile(right, cfg, isCompact)),
              ],
            ],
          ),
        ),
      );
      if (i + 2 < items.length) rows.add(const SizedBox(height: 10));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
  }

  Widget _colorfulExploreTile(
    HomeShortcutDefinition shortcut,
    Map<String, dynamic> cfg,
    bool isCompact,
  ) {
    final title = _shortcutTitle(shortcut, cfg);
    final subtitle = _shortcutSubtitle(shortcut.keyName, cfg);
    final countBadge = _shortcutBadge(shortcut.keyName, cfg);
    final theme = _colorfulTileTheme(shortcut.keyName);
    final coverImg = _imageUrl(
      shortcut.imageConfigKey == null
          ? null
          : cfg[shortcut.imageConfigKey!]?.toString(),
    );

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: theme.gradient,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1E0C1D3F),
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _openSection(shortcut),
          child: Stack(
            children: [
              if (coverImg.isNotEmpty)
                Positioned.fill(
                  child: Opacity(
                    opacity: 0.24,
                    child: Image.network(
                      coverImg,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                ),
              // Decorative subtle corner icon fills space with rich Wonderla character
              Positioned(
                right: -10,
                bottom: -10,
                child: Icon(
                  shortcut.icon,
                  size: 66,
                  color: theme.watermarkColor,
                ),
              ),
              Padding(
                padding: EdgeInsets.all(isCompact ? 12 : 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: theme.iconBg,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            shortcut.icon,
                            color: theme.iconFg,
                            size: 20,
                          ),
                        ),
                        const Spacer(),
                        if (countBadge != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: theme.badgeBg,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              countBadge,
                              style: TextStyle(
                                color: theme.badgeFg,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          )
                        else
                          Icon(
                            Icons.arrow_forward_rounded,
                            color: theme.titleColor,
                            size: 18,
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: _displayText(
                            color: theme.titleColor,
                            fontSize: isCompact ? 15 : 16,
                            height: 1.12,
                          ),
                        ),
                        if (subtitle.isNotEmpty) ...[
                          const SizedBox(height: 2.5),
                          Text(
                            subtitle,
                            style: _uiText(
                              color: theme.subtitleColor,
                              fontSize: 11.5,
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
    );
  }

  // ===========================================================================
  // COMPACT COLOR-ACCENTED PARK INFORMATION TILES (Zero wasted space!)
  // ===========================================================================
  Widget _compactInfoRows(
    List<HomeShortcutDefinition> items,
    Map<String, dynamic> cfg,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          Builder(
            builder: (_) {
              final shortcut = items[i];
              final style = _infoRowStyle(shortcut.keyName);
              final title = _shortcutTitle(shortcut, cfg);
              final subtitle = _shortcutSubtitle(shortcut.keyName, cfg);
              return Material(
                color: style.bg,
                borderRadius: BorderRadius.circular(15),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => _openSection(shortcut),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: style.border, width: 1.2),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: style.iconBg,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            shortcut.icon,
                            color: style.iconFg,
                            size: 19,
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: _displayText(
                                  color: wonderlaNavy,
                                  fontSize: 14.5,
                                  height: 1.12,
                                ),
                              ),
                              if (subtitle.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  subtitle,
                                  style: const TextStyle(
                                    color: wonderlaMuted,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: style.stripe,
                          size: 21,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  // ===========================================================================
  // COMPACT PARK FOOTER (Locked to active park — no Switch Park, no Admin CMS)
  // ===========================================================================
  Widget _simpleParkFooter(Map<String, dynamic> cfg) {
    final location = cfg['location']?.toString().trim() ?? '';
    return Column(
      children: [
        if (location.isNotEmpty)
          Text(
            location,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: wonderlaMuted,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        const SizedBox(height: 3),
        const Text(
          'Have a Wonder-ful day!',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: wonderlaNavy,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // CLEAN NON-OVERLAPPING BOTTOM NAVIGATION BAR (Wonderla.com pill style!)
  // ===========================================================================
  Widget _cleanBottomNavBar(Map<String, dynamic> cfg) {
    return Container(
      decoration: const BoxDecoration(
        color: wonderlaWhite,
        border: Border(top: BorderSide(color: wonderlaBlueBorder)),
        boxShadow: [
          BoxShadow(
            color: Color(0x160C1D3F),
            blurRadius: 14,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 7, 12, 7),
          child: Center(
            heightFactor: 1.0,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SizedBox(
                height: 54,
                child: Row(
                  children: [
                    // Yellow Wonderla Map CTA Pill
                    Expanded(
                      flex: 11,
                      child: Material(
                        color: wonderlaGold,
                        borderRadius: BorderRadius.circular(13),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          key: const ValueKey('wonderla-dock-map'),
                          onTap: () => _openParkMap(cfg),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.map_rounded,
                                color: wonderlaCobalt,
                                size: 20,
                              ),
                              SizedBox(height: 1.5),
                              Text(
                                'Map',
                                style: TextStyle(
                                  color: wonderlaCobalt,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    // Royal Blue Quick Tabs: Rides | Dining | Events
                    Expanded(
                      flex: 30,
                      child: Container(
                        decoration: BoxDecoration(
                          color: wonderlaCobalt,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Row(
                          children: [
                            _navBarTab(
                              key: const ValueKey('wonderla-dock-rides'),
                              icon: LucideIcons.ferrisWheel,
                              label: 'Rides',
                              onTap: () => _openSectionByKey('rides'),
                            ),
                            Container(
                              width: 1,
                              height: 24,
                              color: wonderlaWhite.withValues(alpha: .18),
                            ),
                            _navBarTab(
                              key: const ValueKey('wonderla-dock-dining'),
                              icon: LucideIcons.utensils,
                              label: 'Dining',
                              onTap: () => _openSectionByKey('diningMenu'),
                            ),
                            Container(
                              width: 1,
                              height: 24,
                              color: wonderlaWhite.withValues(alpha: .18),
                            ),
                            _navBarTab(
                              key: const ValueKey('wonderla-dock-events'),
                              icon: Icons.celebration_rounded,
                              label: 'Events',
                              onTap: () => _openSectionByKey('events'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _navBarTab({
    Key? key,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) => Expanded(
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        key: key,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: wonderlaGold, size: 19),
            const SizedBox(height: 1.5),
            Text(
              label,
              style: const TextStyle(
                color: wonderlaWhite,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  // ===========================================================================
  // ROOT DIRECTORY (Internal/Admin preview when no park QR slug is opened)
  // ===========================================================================
  Widget _directory() => Scaffold(
    backgroundColor: const Color(0xFFEDF1FA),
    appBar: AppBar(
      backgroundColor: wonderlaWhite,
      surfaceTintColor: wonderlaWhite,
      elevation: 1.5,
      shadowColor: const Color(0x180C1D3F),
      toolbarHeight: 64,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(18)),
      ),
      title: Image.asset(
        'assets/images/wonderla_logo.webp',
        height: 36,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => Text(
          'WONDERLA',
          style: _displayText(color: wonderlaNavy, fontSize: 18),
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
          child: FilledButton.icon(
            onPressed: _openAdminCms,
            style: FilledButton.styleFrom(
              backgroundColor: wonderlaGold,
              foregroundColor: wonderlaCobalt,
              minimumSize: const Size(0, 38),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.admin_panel_settings_outlined, size: 16),
            label: Text(
              'ADMIN CMS',
              style: _displayText(color: wonderlaCobalt, fontSize: 11.5),
            ),
          ),
        ),
      ],
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
            children: [
              Text(
                'Choose your Wonderla park',
                textAlign: TextAlign.center,
                style: _displayText(
                  color: wonderlaNavy,
                  fontSize: 23,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Select a park to preview its live visitor QR guide.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: wonderlaMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
              if (_loading && _parks.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(28),
                  child: Center(
                    child: CircularProgressIndicator(color: wonderlaCobalt),
                  ),
                )
              else if (_error != null && _parks.isEmpty)
                _LoadError(message: _error!, onRetry: _loadInitial)
              else if (_parks.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No parks are published yet. Please check back soon.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: wonderlaNavy),
                  ),
                )
              else
                for (final p in _parks)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _directoryParkCard(p),
                  ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _directoryParkCard(Map<String, dynamic> p) {
    final slug = p['slug']?.toString() ?? '';
    final thumbUrl = slug.isEmpty ? '' : _imageUrl('/wonderla/parks/$slug.png');
    return Material(
      color: wonderlaWhite,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _loadPark(slug),
        child: Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: wonderlaBlueBorder),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: thumbUrl.isNotEmpty
                      ? Image.network(
                          thumbUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _parkThumbFallback(),
                        )
                      : _parkThumbFallback(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p['name']?.toString() ?? '',
                      style: _displayText(color: wonderlaNavy, fontSize: 15.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      p['location']?.toString() ?? '',
                      style: const TextStyle(
                        color: wonderlaMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(
                  color: wonderlaGold,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_forward_rounded,
                  color: wonderlaCobalt,
                  size: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _parkThumbFallback() => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [wonderlaNavy, wonderlaCobalt],
      ),
    ),
    alignment: Alignment.center,
    child: const Icon(Icons.attractions_rounded, color: wonderlaGold, size: 26),
  );
}
