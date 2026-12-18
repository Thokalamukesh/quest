part of 'visitor_home.dart';

class VisitorSectionScreen extends StatefulWidget {
  const VisitorSectionScreen({
    super.key,
    required this.title,
    required this.config,
    required this.api,
    this.initialTab,
  });
  final String title;
  final Map<String, dynamic> config;
  final CmsApi api;
  final String? initialTab;
  @override
  State<VisitorSectionScreen> createState() => _VisitorSectionScreenState();
}

class _VisitorSectionScreenState extends State<VisitorSectionScreen> {
  late Map<String, dynamic> _config;
  late List<ParkDiscoveryItem> _rideItems;
  late Map<ParkDiscoveryCategory, int> _rideCategoryCounts;
  late List<ParkDiscoveryCategory> _rideAvailableCategories;

  final _rideSearchController = TextEditingController();
  final _diningSearchController = TextEditingController();
  final Set<ParkDiscoveryCategory> _selectedRideCategories = {};

  bool _savedRidesOnly = false;
  bool _vegDiningOnly = false;
  bool _waitSortAscending = true;
  bool _loading = false;
  String? _error;
  late String _rideTab;

  String get _parkSlug => _config['slug']?.toString().trim() ?? 'park';

  @override
  void initState() {
    super.initState();
    _config = Map<String, dynamic>.from(widget.config);
    _rideTab = widget.initialTab ?? 'Rides';
    SavedPlacesStore.instance.addListener(_onSavedChanged);
    _rebuildRideCache();
  }

  void _onSavedChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    SavedPlacesStore.instance.removeListener(_onSavedChanged);
    _rideSearchController.dispose();
    _diningSearchController.dispose();
    super.dispose();
  }

  void _rebuildRideCache() {
    final rides = _list('rides');
    _rideItems = rides
        .map(
          (ride) => ParkDiscoveryCatalog.fromRideEntry(
            ride,
            config: _config,
            baseUrl: widget.api.baseUrl,
          ),
        )
        .toList(growable: false);
    final counts = <ParkDiscoveryCategory, int>{};
    for (final item in _rideItems) {
      counts[item.category] = (counts[item.category] ?? 0) + 1;
    }
    _rideCategoryCounts = counts;
    _rideAvailableCategories = ParkDiscoveryCategory.values
        .where(counts.containsKey)
        .toList(growable: false);
  }

  Future<void> _refresh() async {
    final slug = (_config['slug'] ?? widget.config['slug'])?.toString().trim() ?? '';
    if (slug.isEmpty) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      _config = await widget.api.park(slug);
      _rebuildRideCache();
    } catch (e) {
      _error = e.toString();
    }
    if (mounted) setState(() => _loading = false);
  }

  void _openParkMap({
    String? focusPlaceName,
    bool autoStartDirections = false,
    Map<String, dynamic>? focusPlace,
    String? directionsUrl,
    String? directionsNote,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ConfiguredParkMapScreen(
          config: _config,
          baseUrl: widget.api.baseUrl,
          api: widget.api,
          initialFocusPlaceName: focusPlaceName,
          autoStartDirections: autoStartDirections,
          initialFocusPlace: focusPlace,
          initialDirectionsUrl: directionsUrl,
          initialDirectionsNote: directionsNote,
        ),
      ),
    );
  }

  void _openRideSheet(ParkDiscoveryItem item) {
    showParkPlaceDetailSheet(
      context,
      item: item,
      parkSlug: _parkSlug,
      onLocateOnMap: () => _openParkMap(
        focusPlaceName: item.name,
        autoStartDirections: true,
        focusPlace: item.rawRide,
        directionsUrl: item.directionsUrl,
        directionsNote: item.directionsNote,
      ),
    );
  }

  String _url(String? value) {
    if (value == null || value.isEmpty) return '';
    if (Uri.tryParse(value)?.hasScheme == true) return value;
    return '${widget.api.baseUrl}${value.startsWith('/') ? '' : '/'}$value';
  }

  List<Map<String, dynamic>> _list(String key) =>
      List<Map<String, dynamic>>.from(
        (_config[key] as List? ?? const [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e)),
      );
  @override
  Widget build(BuildContext context) {
    final showMapCta = [
      'RIDES & WATER ACTIVITIES',
      'DINING & MENU',
      'EVENTS',
    ].contains(widget.title);

    final actions = <Widget>[
      if (showMapCta)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: FilledButton.icon(
            onPressed: _openParkMap,
            style: FilledButton.styleFrom(
              backgroundColor: wonderlaGold,
              foregroundColor: wonderlaCobalt,
              elevation: 0,
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.map_rounded, size: 16),
            label: const Text(
              'MAP',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900),
            ),
          ),
        ),
      if (widget.api.baseUrl.isNotEmpty)
        IconButton(
          tooltip: 'Refresh',
          onPressed: _loading ? null : _refresh,
          icon: const Icon(Icons.refresh_rounded, color: wonderlaCobalt),
        ),
      const SizedBox(width: 6),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFEDF1FA),
      appBar: AppBar(
        backgroundColor: wonderlaWhite,
        foregroundColor: wonderlaNavy,
        surfaceTintColor: wonderlaWhite,
        elevation: 2,
        shadowColor: const Color(0x1F0C1D3F),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(18)),
        ),
        toolbarHeight: 62,
        title: Text(
          widget.title,
          softWrap: true,
          overflow: TextOverflow.visible,
          style: _displayText(
            color: wonderlaNavy,
            fontSize: 17,
            height: 1.15,
            letterSpacing: -0.3,
          ),
        ),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: wonderlaCobalt,
          ),
        ),
        actions: actions,
      ),
      body: RefreshIndicator(
        color: wonderlaCobalt,
        onRefresh: _refresh,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
              children: [
                if (_error != null) _notice(_error!, error: true),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: LinearProgressIndicator(color: wonderlaCobalt),
                  ),
                ..._content(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _content() => switch (widget.title) {
    'RIDES & WATER ACTIVITIES' => _ridesEvents(),
    'EVENTS' => _events(),
    'DINING & MENU' => _dining(),
    'RIDE GUIDELINES' => _guidelines(),
    'SAFETY & HYGIENE' => _safety(),
    'MAINTENANCE LOG' => _maintenance(),
    _ => [const SizedBox.shrink()],
  };

  List<Widget> _ridesEvents() {
    final tabLabels = ['Rides', 'Water activities', 'Live wait time'];
    final tabs = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final tab in tabLabels)
          ChoiceChip(
            label: Text(tab),
            selected: _rideTab == tab,
            showCheckmark: false,
            selectedColor: wonderlaCobalt,
            backgroundColor: wonderlaWhite,
            side: BorderSide(
              color: _rideTab == tab ? wonderlaGold : wonderlaBlueBorder,
              width: _rideTab == tab ? 1.5 : 1,
            ),
            labelStyle: TextStyle(
              color: _rideTab == tab ? wonderlaWhite : wonderlaNavy,
              fontWeight: FontWeight.w800,
            ),
            onSelected: (_) => setState(() => _rideTab = tab),
          ),
      ],
    );

    final query = _rideSearchController.text.trim().toLowerCase();
    final savedCount = SavedPlacesStore.instance.savedCount(_parkSlug);
    final hasFilter =
        _selectedRideCategories.isNotEmpty ||
        _savedRidesOnly ||
        query.isNotEmpty;
    final filteredRides = _rideItems
        .where((item) {
          if (_savedRidesOnly &&
              !SavedPlacesStore.instance.isSaved(_parkSlug, item.name)) {
            return false;
          }
          if (_selectedRideCategories.isNotEmpty &&
              !_selectedRideCategories.contains(item.category)) {
            return false;
          }
          if (query.isNotEmpty && !item.searchIndex.contains(query)) {
            return false;
          }
          return true;
        })
        .toList(growable: false);

    return [
      tabs,
      const SizedBox(height: 14),
      if (_rideTab == 'Live wait time') ..._waitTimes(),
      if (_rideTab == 'Water activities') ..._wave(),
      if (_rideTab == 'Rides' && _rideItems.isEmpty) _empty('Rides'),
      if (_rideTab == 'Rides' && _rideItems.isNotEmpty) ...[
        ParkFloatingSearchHeader(
          controller: _rideSearchController,
          hintText: 'Search rides, thrill level, themes…',
          onChanged: (_) => setState(() {}),
          onClear: () {
            _rideSearchController.clear();
            setState(() {});
          },
        ),
        if (_rideAvailableCategories.length > 1 ||
            hasFilter ||
            savedCount > 0) ...[
          const SizedBox(height: 10),
          ParkCategoryFilterBar(
            availableCategories: _rideAvailableCategories,
            categoryCounts: _rideCategoryCounts,
            selectedCategories: _selectedRideCategories,
            totalCount: _rideItems.length,
            savedOnly: _savedRidesOnly,
            savedCount: savedCount,
            onToggleSavedOnly: () =>
                setState(() => _savedRidesOnly = !_savedRidesOnly),
            padding: EdgeInsets.zero,
            onSelectAll: () => setState(() {
              _selectedRideCategories.clear();
              _savedRidesOnly = false;
            }),
            onToggleCategory: (category) => setState(() {
              if (!_selectedRideCategories.add(category)) {
                _selectedRideCategories.remove(category);
              }
            }),
            hasAnyActiveFilter: hasFilter,
            onClearAll: () {
              _rideSearchController.clear();
              setState(() {
                _selectedRideCategories.clear();
                _savedRidesOnly = false;
              });
            },
          ),
        ],
        const SizedBox(height: 14),
        if (filteredRides.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 28),
            child: Column(
              children: [
                const Icon(
                  Icons.filter_alt_off_rounded,
                  color: wonderlaMuted,
                  size: 36,
                ),
                const SizedBox(height: 8),
                const Text(
                  'No rides match your current search or filters.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: wonderlaNavy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () {
                    _rideSearchController.clear();
                    setState(() {
                      _selectedRideCategories.clear();
                      _savedRidesOnly = false;
                    });
                  },
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text('Clear all filters'),
                ),
              ],
            ),
          )
        else
          for (final item in filteredRides) _rideDiscoveryCard(item),
      ],
    ];
  }

  Widget _rideDiscoveryCard(ParkDiscoveryItem item) {
    final saved = SavedPlacesStore.instance.isSaved(_parkSlug, item.name);
    final completed = SavedPlacesStore.instance.isCompleted(
      _parkSlug,
      item.name,
    );
    return Card(
      color: wonderlaWhite,
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: wonderlaBlueBorder),
      ),
      child: InkWell(
        onTap: () => _openRideSheet(item),
        child: Padding(
          padding: const EdgeInsets.all(11),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _thumb(
                item.rawRide?['img']?.toString(),
                size: 94,
                fallbackIcon: item.icon,
                tint: item.category.tintColor,
                iconColor: item.category.color,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: item.category.tintColor,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      item.icon,
                                      size: 13,
                                      color: item.category.color,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      item.category.shortLabel,
                                      style: TextStyle(
                                        color: item.category.color,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (item.waitTimeMinutes != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: wonderlaWaitTimeColor(
                                      item.waitTimeMinutes!,
                                    ),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    '${item.waitTimeMinutes} min wait',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: saved
                              ? 'Remove from My Day'
                              : 'Save to My Day',
                          constraints: const BoxConstraints.tightFor(
                            width: 32,
                            height: 32,
                          ),
                          padding: EdgeInsets.zero,
                          onPressed: () => SavedPlacesStore.instance
                              .toggleSaved(_parkSlug, item.name),
                          icon: Icon(
                            saved
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: 19,
                            color: saved ? wonderlaFlagRed : wonderlaMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            item.name.toUpperCase(),
                            style: const TextStyle(
                              color: _navy,
                              fontWeight: FontWeight.w900,
                              fontSize: 17.5,
                              height: 1.12,
                            ),
                          ),
                        ),
                        if (completed) ...[
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.check_circle_rounded,
                            color: wonderlaSuccess,
                            size: 17,
                          ),
                        ],
                      ],
                    ),
                    if (item.description.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        item.description,
                        style: const TextStyle(
                          color: wonderlaNavy,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          height: 1.35,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    _tags(item.tags),
                    if (item.kioskBookingEnabled) const _BookingCallout(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _events() => [
    if (_list('events').isEmpty) _empty('Events'),
    for (final item in _list('events')) _mediaCard(item, event: true),
  ];

  bool _isPureVegOutlet(Map<String, dynamic> outlet) {
    final items = outlet['items'];
    if (items is List) {
      final menuMaps = items.whereType<Map>().toList();
      if (menuMaps.isNotEmpty) {
        return menuMaps.every((it) => it['veg'] == true);
      }
    }
    final cuisine = (outlet['cuisine']?.toString() ?? '').toLowerCase();
    final tags = (outlet['tags'] is List)
        ? (outlet['tags'] as List).join(' ').toLowerCase()
        : '';
    final combined = '$cuisine $tags';
    if (RegExp(r'\bnon[\s-]*veg').hasMatch(combined)) {
      return false;
    }
    return combined.contains('pure veg') ||
        RegExp(r'\bvegetarian\b').hasMatch(combined);
  }

  List<Widget> _dining() {
    final outlets = _list('dining');
    final query = _diningSearchController.text.trim().toLowerCase();
    final filteredOutlets = outlets
        .where((outlet) {
          if (_vegDiningOnly && !_isPureVegOutlet(outlet)) return false;
          if (query.isNotEmpty) {
            final dishNames = outlet['items'] is List
                ? (outlet['items'] as List)
                      .whereType<Map>()
                      .map((it) => it['name']?.toString() ?? '')
                      .join(' ')
                : '';
            final haystack = [
              outlet['name'],
              outlet['cuisine'],
              outlet['description'],
              dishNames,
              if (outlet['tags'] is List) (outlet['tags'] as List).join(' '),
            ].whereType<Object>().join(' ').toLowerCase();
            if (!haystack.contains(query)) return false;
          }
          return true;
        })
        .toList(growable: false);

    return [
      Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [wonderlaGold, wonderlaWarmGold],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: wonderlaCobalt.withValues(alpha: .18)),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: wonderlaCobalt,
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(Icons.restaurant_rounded, color: wonderlaGold, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'A GOOD DAY NEEDS GOOD FOOD',
                    style: TextStyle(
                      color: wonderlaNavy,
                      fontWeight: FontWeight.w900,
                      letterSpacing: .3,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${outlets.length} ${outlets.length == 1 ? 'place' : 'places'} to eat around the park',
                    style: const TextStyle(
                      color: wonderlaCobalt,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      if (outlets.isNotEmpty) ...[
        ParkFloatingSearchHeader(
          controller: _diningSearchController,
          hintText: 'Search restaurants, cuisines, snacks…',
          onChanged: (_) => setState(() {}),
          onClear: () {
            _diningSearchController.clear();
            setState(() {});
          },
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: Text('All dining (${outlets.length})'),
              selected: !_vegDiningOnly,
              showCheckmark: false,
              selectedColor: wonderlaCobalt,
              backgroundColor: wonderlaWhite,
              side: BorderSide(
                color: !_vegDiningOnly ? wonderlaGold : wonderlaBlueBorder,
                width: !_vegDiningOnly ? 1.5 : 1,
              ),
              labelStyle: TextStyle(
                color: !_vegDiningOnly ? wonderlaWhite : wonderlaNavy,
                fontWeight: FontWeight.w800,
                fontSize: 12.5,
              ),
              onSelected: (_) => setState(() => _vegDiningOnly = false),
            ),
            ChoiceChip(
              avatar: Icon(
                Icons.eco_rounded,
                size: 16,
                color: _vegDiningOnly ? Colors.white : wonderlaSuccess,
              ),
              label: const Text('Pure Veg'),
              selected: _vegDiningOnly,
              showCheckmark: false,
              selectedColor: wonderlaSuccess,
              backgroundColor: Colors.white,
              labelStyle: TextStyle(
                color: _vegDiningOnly ? Colors.white : wonderlaNavy,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
              onSelected: (_) =>
                  setState(() => _vegDiningOnly = !_vegDiningOnly),
            ),
          ],
        ),
        const SizedBox(height: 14),
      ],
      if (outlets.isEmpty)
        _empty('Dining options')
      else if (filteredOutlets.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 28),
          child: Column(
            children: [
              const Icon(
                Icons.restaurant_menu_rounded,
                color: wonderlaMuted,
                size: 36,
              ),
              const SizedBox(height: 8),
              const Text(
                'No restaurants match your filter.',
                style: TextStyle(
                  color: wonderlaNavy,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () {
                  _diningSearchController.clear();
                  setState(() => _vegDiningOnly = false);
                },
                icon: const Icon(Icons.close_rounded, size: 18),
                label: const Text('Clear filters'),
              ),
            ],
          ),
        )
      else
        for (final outlet in filteredOutlets) _simpleDiningCard(outlet),
    ];
  }

  Widget _simpleDiningCard(Map<String, dynamic> outlet) {
    final name = outlet['name']?.toString().trim() ?? 'Dining';
    final cuisine = outlet['cuisine']?.toString().trim() ?? '';
    final description = outlet['description']?.toString().trim() ?? '';
    final imgUrl = outlet['img']?.toString().trim() ?? '';
    final dishCount = (outlet['items'] as List?)?.length ?? 0;
    final pureVeg = _isPureVegOutlet(outlet);

    return Card(
      color: wonderlaWhite,
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      elevation: 0.8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: wonderlaBlueBorder),
      ),
      child: InkWell(
        onTap: () => _diningDetail(outlet),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (imgUrl.isNotEmpty)
              Stack(
                children: [
                  SizedBox(
                    height: 132,
                    width: double.infinity,
                    child: Image.network(
                      _url(imgUrl),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                  if (cuisine.isNotEmpty)
                    Positioned(
                      left: 12,
                      bottom: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: wonderlaGold,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          cuisine,
                          style: const TextStyle(
                            color: wonderlaNavy,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (imgUrl.isEmpty) ...[
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: wonderlaYellowTint,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: wonderlaGold),
                          ),
                          child: const Icon(
                            Icons.restaurant_rounded,
                            color: wonderlaCobalt,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  name,
                                  style: const TextStyle(
                                    color: _navy,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 16.5,
                                    height: 1.15,
                                  ),
                                ),
                                if (pureVeg)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFECF9F2),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: wonderlaSuccess.withValues(
                                          alpha: 0.4,
                                        ),
                                      ),
                                    ),
                                    child: const Text(
                                      'Veg',
                                      style: TextStyle(
                                        color: wonderlaSuccess,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            if (cuisine.isNotEmpty || dishCount > 0) ...[
                              const SizedBox(height: 3),
                              Text(
                                [
                                  if (cuisine.isNotEmpty) cuisine,
                                  if (dishCount > 0)
                                    '$dishCount ${dishCount == 1 ? 'dish' : 'dishes'}',
                                ].join(' · '),
                                style: const TextStyle(
                                  color: wonderlaCobalt,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      description,
                      style: const TextStyle(
                        color: wonderlaMuted,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  const Divider(height: 1, color: wonderlaBorder),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () => _diningDetail(outlet),
                          style: FilledButton.styleFrom(
                            backgroundColor: wonderlaBlueTint,
                            foregroundColor: wonderlaCobalt,
                            minimumSize: const Size(0, 38),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(
                            Icons.restaurant_menu_rounded,
                            size: 16,
                          ),
                          label: const Text(
                            'View Menu',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () => _openParkMap(
                          focusPlaceName: name,
                          autoStartDirections: true,
                          focusPlace: outlet,
                          directionsUrl: outlet['directionsUrl']?.toString(),
                          directionsNote: outlet['directions']?.toString(),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: wonderlaNavy,
                          side: const BorderSide(color: wonderlaBlueBorder),
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(
                          Icons.directions_rounded,
                          size: 16,
                          color: wonderlaCobalt,
                        ),
                        label: const Text(
                          'Map',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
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
      ),
    );
  }

  Future<void> _diningDetail(Map<String, dynamic> outlet) =>
      showWonderlaDiningMenuSheet(
        context,
        outlet: outlet,
        resolveUrl: _url,
        onLocateOnMap: () => _openParkMap(
          focusPlaceName: outlet['name']?.toString(),
          autoStartDirections: true,
          focusPlace: outlet,
          directionsUrl: outlet['directionsUrl']?.toString(),
          directionsNote: outlet['directions']?.toString(),
        ),
      );

  List<Widget> _waitTimes() {
    final items = _list('liveWaitTimes')
      ..sort((a, b) {
        final am = num.tryParse('${a['time']}') ?? 0;
        final bm = num.tryParse('${b['time']}') ?? 0;
        return _waitSortAscending ? am.compareTo(bm) : bm.compareTo(am);
      });
    return [
      Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Current ride queues',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Pull down to refresh the latest wait times.',
                  style: TextStyle(color: wonderlaMuted, fontSize: 12.5),
                ),
              ],
            ),
          ),
          if (items.length > 1)
            ActionChip(
              avatar: Icon(
                _waitSortAscending
                    ? Icons.arrow_upward_rounded
                    : Icons.arrow_downward_rounded,
                size: 16,
                color: wonderlaCobalt,
              ),
              label: Text(
                _waitSortAscending ? 'Shortest' : 'Longest',
                style: const TextStyle(
                  color: wonderlaNavy,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
              backgroundColor: Colors.white,
              onPressed: () =>
                  setState(() => _waitSortAscending = !_waitSortAscending),
            ),
        ],
      ),
      const SizedBox(height: 12),
      if (items.isEmpty) _empty('Live wait times'),
      for (final item in items) _waitTimeCard(item),
    ];
  }

  Widget _waitTimeCard(Map<String, dynamic> item) {
    final minutes = (num.tryParse('${item['time']}') ?? 0).round();
    final title = item['title']?.toString() ?? '';
    final badgeColor = wonderlaWaitTimeColor(minutes);

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: wonderlaBorder),
      ),
      child: InkWell(
        onTap: () {
          final discovery = ParkDiscoveryCatalog.fromRideEntry(
            item,
            config: _config,
            baseUrl: widget.api.baseUrl,
          );
          _openRideSheet(discovery);
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _thumb(item['img']?.toString(), size: 70),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: _navy,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item['description']?.toString() ?? '',
                      style: const TextStyle(
                        color: wonderlaMuted,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      '$minutes min',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    wonderlaWaitTimeCrowdLabel(minutes),
                    style: TextStyle(
                      color: badgeColor,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _guidelines() {
    final items = _list('rideGuidelines');
    return [
      if (items.isEmpty) _empty('Ride guidelines'),
      for (final item in items)
        _textCard(
          item['title']?.toString() ?? '',
          item['description']?.toString() ?? '',
          icon: Icons.straighten_rounded,
          trailing: item['minHeight']?.toString(),
        ),
    ];
  }

  List<Widget> _wave() {
    final sessions = _list('waveRainDance');
    return [
      if (sessions.isEmpty) _empty('Water activities'),
      for (final item in sessions) _waveActivityCard(item),
    ];
  }

  Widget _waveActivityCard(Map<String, dynamic> item) {
    final title = item['title']?.toString() ?? '';
    final duration = item['rideDuration'] ?? 0;
    final slots = (item['timeSlot'] as List? ?? const [])
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList(growable: false);
    final nextIndex = ParkScheduleHelper.nextSlotIndex(slots);

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: wonderlaBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _wideImage(
            item['img']?.toString(),
            fallbackIcon: Icons.waves_rounded,
            fallbackColors: const [wonderlaDeepNavy, wonderlaCobalt],
            badgeText: '$duration min session',
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              color: _navy,
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Duration: $duration minutes per session',
                            style: const TextStyle(
                              color: wonderlaMuted,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                      ),
                      onPressed: () => _openParkMap(
                        focusPlaceName: title,
                        autoStartDirections: true,
                      ),
                      icon: const Icon(Icons.map_outlined, size: 15),
                      label: const Text(
                        'Map',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                if (slots.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'DAILY SESSIONS',
                    style: TextStyle(
                      color: wonderlaMuted,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var i = 0; i < slots.length; i++)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: i == nextIndex
                                ? wonderlaCobalt
                                : wonderlaCream,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: i == nextIndex
                                  ? wonderlaCobalt
                                  : wonderlaBorder,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (i == nextIndex) ...[
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: const BoxDecoration(
                                    color: wonderlaGold,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                              ],
                              Text(
                                i == nextIndex
                                    ? '${slots[i]} · Next'
                                    : slots[i],
                                style: TextStyle(
                                  color: i == nextIndex
                                      ? Colors.white
                                      : wonderlaNavy,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _safety() {
    final items = _list('safetyHygiene');
    return [
      if (items.isEmpty) _empty('Safety & hygiene'),
      for (final item in items)
        _textCard(
          item['title']?.toString() ?? '',
          item['description']?.toString() ?? '',
          icon: Icons.shield_outlined,
          imagePath: item['img']?.toString(),
        ),
    ];
  }
  List<Widget> _maintenance() {
    final entries = _list('maintenanceLog');
    if (entries.isEmpty) return [_empty('Maintenance log')];
    return [
      Row(
        children: [
          const Expanded(
            child: Text(
              'Service records',
              style: TextStyle(
                color: _navy,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          Chip(
            label: Text(
              '${entries.length} ${entries.length == 1 ? 'record' : 'records'}',
            ),
            backgroundColor: Colors.white,
          ),
        ],
      ),
      const SizedBox(height: 10),
      for (final item in entries) _maintenanceRow(item),
    ];
  }

  Widget _maintenanceRow(Map<String, dynamic> item) {
    final ride = item['ride']?.toString() ?? '';
    final service = item['lastService']?.toString() ?? '';
    final checks = item['checks']?.toString() ?? '';
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: wonderlaBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: wonderlaBlueTint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.build_outlined, color: wonderlaCobalt),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    ride.isEmpty ? 'Park equipment' : ride,
                    style: const TextStyle(
                      color: _navy,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Wrap(
              spacing: 22,
              runSpacing: 12,
              children: [
                _maintenanceInfo(
                  Icons.event_available_outlined,
                  'Last service',
                  service,
                ),
                _maintenanceInfo(
                  Icons.checklist_rounded,
                  'Work completed',
                  checks,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _maintenanceInfo(IconData icon, String label, String value) =>
      SizedBox(
        width: 220,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 17, color: wonderlaNavy),
            const SizedBox(width: 7),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: wonderlaNavy,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    value.isEmpty ? 'Not recorded' : value,
                    style: const TextStyle(
                      color: _navy,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _mediaCard(
    Map<String, dynamic> item, {
    bool event = false,
    IconData? fallbackIcon,
    Color? tint,
    Color? iconColor,
  }) => Card(
    color: wonderlaWhite,
    margin: const EdgeInsets.only(bottom: 10),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: const BorderSide(color: wonderlaBlueBorder),
    ),
    child: Padding(
      padding: const EdgeInsets.all(11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _thumb(
            item['img']?.toString(),
            size: 86,
            fallbackIcon:
                fallbackIcon ??
                (event
                    ? Icons.celebration_rounded
                    : Icons.local_activity_outlined),
            tint: tint ?? (event ? wonderlaYellowTint : wonderlaBlueTint),
            iconColor: iconColor ?? wonderlaCobalt,
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (event &&
                    (item['time']?.toString().trim().isNotEmpty ?? false))
                  Container(
                    margin: const EdgeInsets.only(bottom: 7),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4.5,
                    ),
                    decoration: BoxDecoration(
                      color: wonderlaGold,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          size: 13,
                          color: wonderlaNavy,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          item['time'].toString().trim(),
                          style: const TextStyle(
                            color: wonderlaNavy,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                Text(
                  (item['title'] ?? item['name'] ?? '')
                      .toString()
                      .toUpperCase(),
                  style: const TextStyle(
                    color: _navy,
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  item['description']?.toString() ?? '',
                  style: const TextStyle(
                    color: wonderlaMuted,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 8),
                _tags(item['tags']),
                if (item['kioskBookingEnabled'] == true)
                  const _BookingCallout(),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _textCard(
    String title,
    String description, {
    required IconData icon,
    String? trailing,
    String? imagePath,
  }) => Card(
    color: wonderlaWhite,
    margin: const EdgeInsets.only(bottom: 10),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: const BorderSide(color: wonderlaBlueBorder),
    ),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _thumb(
            imagePath,
            size: 54,
            fallbackIcon: icon,
            tint: wonderlaBlueTint,
            iconColor: wonderlaCobalt,
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: _navy,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    if (trailing != null && trailing.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: wonderlaGold,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          trailing,
                          style: const TextStyle(
                            color: wonderlaNavy,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  description,
                  style: const TextStyle(
                    color: wonderlaMuted,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _thumb(
    String? path, {
    double size = 100,
    IconData fallbackIcon = Icons.local_activity_outlined,
    Color tint = wonderlaBlueTint,
    Color iconColor = wonderlaCobalt,
  }) {
    Widget fallback() => Container(
      color: tint,
      alignment: Alignment.center,
      child: Icon(
        fallbackIcon,
        color: iconColor,
        size: (size * 0.44).clamp(22.0, 34.0),
      ),
    );
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(16),
      ),
      child: path == null || path.isEmpty
          ? fallback()
          : Image.network(
              _url(path),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback(),
            ),
    );
  }

  Widget _wideImage(
    String? path, {
    IconData fallbackIcon = Icons.waves_rounded,
    List<Color> fallbackColors = const [wonderlaNavy, wonderlaCobalt],
    String? badgeText,
  }) {
    Widget fallbackBanner() => Container(
      height: 124,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: fallbackColors,
        ),
      ),
      child: Stack(
        children: [
          Center(
            child: Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .16),
                shape: BoxShape.circle,
                border: Border.all(
                  color: wonderlaGold.withValues(alpha: .7),
                  width: 1.8,
                ),
              ),
              child: Icon(fallbackIcon, color: Colors.white, size: 30),
            ),
          ),
          if (badgeText != null && badgeText.isNotEmpty)
            Positioned(
              left: 14,
              bottom: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4.5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .94),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  badgeText,
                  style: const TextStyle(
                    color: wonderlaNavy,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    if (path == null || path.isEmpty) return fallbackBanner();
    return Stack(
      children: [
        Image.network(
          _url(path),
          height: 180,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallbackBanner(),
        ),
        if (badgeText != null && badgeText.isNotEmpty)
          Positioned(
            left: 14,
            bottom: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
              decoration: BoxDecoration(
                color: wonderlaNavy.withValues(alpha: .88),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                badgeText,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
      ],
    );
  }
  Widget _tags(dynamic raw) {
    final tags = raw is List
        ? raw.map((e) => e.toString()).toList()
        : <String>[];
    if (tags.isEmpty) return const SizedBox(height: 4);
    return Wrap(
      spacing: 6,
      runSpacing: 5,
      children: [
        for (final tag in tags)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: _navy,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              tag,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }

  Widget _empty(String title) => Padding(
    padding: const EdgeInsets.all(26),
    child: Column(
      children: [
        const Icon(Icons.inbox_outlined, color: _navy, size: 34),
        const SizedBox(height: 8),
        Text(
          '$title will be available soon.',
          style: const TextStyle(color: wonderlaNavy),
        ),
      ],
    ),
  );
  Widget _notice(String message, {bool error = false}) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: error ? wonderlaWhite : wonderlaWhite,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      message,
      style: TextStyle(color: error ? wonderlaNavy : wonderlaNavy),
    ),
  );
}

class _BookingCallout extends StatelessWidget {
  const _BookingCallout();
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: wonderlaYellowTint,
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: wonderlaGold, width: 1.4),
    ),
    child: const Row(
      children: [
        Icon(Icons.confirmation_number_outlined, color: wonderlaCobalt),
        SizedBox(width: 10),
        Expanded(
          child: Text(
            'Book a ride slot at park kiosks',
            style: TextStyle(color: wonderlaNavy, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    ),
  );
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: wonderlaWhite,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: wonderlaBlueBorder),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: wonderlaBlueTint,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.cloud_off_outlined,
                color: wonderlaCobalt,
                size: 30,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Park guide could not load',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: wonderlaNavy,
                fontWeight: FontWeight.w900,
                fontSize: 20,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: wonderlaMuted, height: 1.4),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                backgroundColor: wonderlaGold,
                foregroundColor: wonderlaCobalt,
              ),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    ),
  );
}
