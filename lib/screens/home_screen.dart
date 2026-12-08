import 'package:campus_buddy/data/mock_data.dart';
import 'package:campus_buddy/models/campus_event.dart';
import 'package:campus_buddy/models/event_category.dart';
import 'package:campus_buddy/routes.dart';
import 'package:campus_buddy/services/permission_service.dart';
import 'package:campus_buddy/services/platform_services.dart';
import 'package:campus_buddy/state/campus_data_controller.dart';
import 'package:campus_buddy/state/campus_data_scope.dart';
import 'package:campus_buddy/theme/app_theme.dart';
import 'package:campus_buddy/utils/format.dart';
import 'package:campus_buddy/widgets/app_snack_bar.dart';
import 'package:campus_buddy/widgets/empty_state.dart';
import 'package:campus_buddy/widgets/event_card.dart';
import 'package:campus_buddy/widgets/quick_action_card.dart';
import 'package:campus_buddy/widgets/section_header.dart';
import 'package:flutter/material.dart';

/// Écran d'accueil : recherche, filtres, raccourcis et liste d'événements.
class HomeScreen extends StatefulWidget {
  const HomeScreen({this.onOpenAssistant, super.key});

  /// Ouvre l'onglet assistant depuis la coque principale.
  final VoidCallback? onOpenAssistant;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  EventCategory? _category;
  bool _favoritesOnly = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<CampusEvent> _filteredEvents(List<CampusEvent> events) {
    final String query = _searchController.text.trim().toLowerCase();
    return events.where((CampusEvent event) {
        final bool matchesQuery =
            query.isEmpty ||
            event.title.toLowerCase().contains(query) ||
            event.location.toLowerCase().contains(query) ||
            event.tags.any((String tag) => tag.toLowerCase().contains(query));
        final bool matchesCategory =
            _category == null || event.category == _category;
        final bool matchesFavorite = !_favoritesOnly || event.isFavorite;
        return matchesQuery && matchesCategory && matchesFavorite;
      }).toList()
      ..sort((CampusEvent a, CampusEvent b) => a.start.compareTo(b.start));
  }

  bool get _hasActiveFilters =>
      _searchController.text.trim().isNotEmpty ||
      _category != null ||
      _favoritesOnly;

  int _countFor(List<CampusEvent> events, EventCategory? category) =>
      category == null
      ? events.length
      : events.where((CampusEvent e) => e.category == category).length;

  String _programSummary(List<CampusEvent> events) {
    if (events.isEmpty) return 'Aucun événement programmé';
    final List<DateTime> dates = events.map((CampusEvent e) => e.start).toList()
      ..sort();
    return '${events.length} événements · du ${formatDayMonth(dates.first)} au ${formatDayMonth(dates.last)}';
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _category = null;
      _favoritesOnly = false;
    });
  }

  void _showSnackBar(String message) => showAppSnackBar(context, message);

  void _toggleFavorite(CampusEvent event) {
    final CampusEvent updated = event.copyWith(isFavorite: !event.isFavorite);
    CampusDataScope.of(context)
        .setEventFavorite(updated.id, updated.isFavorite);
    _showSnackBar(
      updated.isFavorite
          ? '« ${updated.title} » ajouté aux favoris'
          : '« ${updated.title} » retiré des favoris',
    );
  }

  Future<void> _openDetail(CampusEvent event) async {
    final Object? result = await Navigator.pushNamed(
      context,
      Routes.eventDetail,
      arguments: event,
    );
    if (!mounted) return;
    if (result is CampusEvent) {
      CampusDataScope.of(context)
          .setEventFavorite(result.id, result.isFavorite);
    }
  }

  void _openAssistant() {
    final VoidCallback? callback = widget.onOpenAssistant;
    if (callback != null) {
      callback();
      return;
    }
    Navigator.pushNamed(context, Routes.aiAssistant);
  }

  Future<void> _openAction(String url) async {
    final bool ok = await PlatformServices.openUrl(url);
    if (!mounted) return;
    PlatformServices.showResultSnackBar(
      context,
      'Service ouvert dans le navigateur.',
      'Impossible d’ouvrir ce service.',
      ok,
    );
  }

  /// Largeur maximale du contenu : évite les lignes trop longues et les
  /// tuiles étirées lorsque l'application tourne sur un écran large.
  static const double _maxContentWidth = 1000;

  /// Seuil à partir duquel on passe en disposition « large ».
  static const double _wideBreakpoint = 900;

  Widget _buildEventCard(CampusEvent event, {required bool canFavorite}) {
    return EventCard(
      event: event,
      canFavorite: canFavorite,
      onOpen: () => _openDetail(event),
      onToggleFavorite: () => _toggleFavorite(event),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final CampusDataController dataScope = CampusDataScope.of(context);
    final List<CampusEvent> allEvents = dataScope.visibleEvents;
    final List<CampusEvent> events = _filteredEvents(allEvents);
    final bool canFavorite = PermissionService.canFavoriteEvents(
      dataScope.currentUser,
    );

    return SafeArea(
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool wide = constraints.maxWidth >= _wideBreakpoint;
          final double contentWidth = constraints.maxWidth > _maxContentWidth
              ? _maxContentWidth
              : constraints.maxWidth;

          return Center(
            child: SizedBox(
              width: contentWidth,
              child: CustomScrollView(
                slivers: <Widget>[
                  SliverToBoxAdapter(
                    child: _buildTopBar(
                      theme,
                      allEvents,
                      canFavorite: canFavorite,
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _buildBanner(theme, wide: wide, events: allEvents),
                  ),
                  SliverToBoxAdapter(child: _buildAiEntry(theme)),
                  SliverToBoxAdapter(
                    child: _buildSearchAndFilters(
                      theme,
                      wide: wide,
                      events: allEvents,
                    ),
                  ),
                  SliverToBoxAdapter(child: _buildQuickActions(theme)),
                  SliverToBoxAdapter(
                    child: SectionHeader(
                      title: 'Événements à venir',
                      subtitle: events.isEmpty
                          ? 'Aucun événement trouvé'
                          : '${events.length} événement${events.length > 1 ? 's' : ''} trouvé${events.length > 1 ? 's' : ''}',
                      action: TextButton(
                        onPressed: _hasActiveFilters ? _resetFilters : null,
                        child: const Text('Réinitialiser'),
                      ),
                    ),
                  ),
                  if (events.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyState(
                        icon: Icons.event_busy_outlined,
                        title: 'Aucun événement trouvé',
                        message: 'Essayez un autre mot-clé, une autre catégorie ou affichez à nouveau tous les événements.',
                        action: OutlinedButton.icon(
                          onPressed: _resetFilters,
                          icon: const Icon(Icons.filter_alt_off_outlined),
                          label: const Text('Réinitialiser les filtres'),
                        ),
                      ),
                    )
                  else if (wide)
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: SliverGrid.builder(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisExtent: 156,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                            ),
                        itemCount: events.length,
                        itemBuilder: (BuildContext context, int index) =>
                            _buildEventCard(
                              events[index],
                              canFavorite: canFavorite,
                            ),
                      ),
                    )
                  else
                    SliverList.builder(
                      itemCount: events.length,
                      itemBuilder: (BuildContext context, int index) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: _buildEventCard(
                          events[index],
                          canFavorite: canFavorite,
                        ),
                      ),
                    ),
                  const SliverToBoxAdapter(child: SizedBox(height: 20)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTopBar(
    ThemeData theme,
    List<CampusEvent> events, {
    required bool canFavorite,
  }) {
    final int favorites = events.where((CampusEvent e) => e.isFavorite).length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
      child: Row(
        children: <Widget>[
          Image.asset('assets/images/logo.png', width: 40, height: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'CampusBuddy',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'Votre compagnon de campus',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Ouvrir CampusBuddy AI',
            onPressed: _openAssistant,
            icon: const Icon(Icons.auto_awesome_outlined),
          ),
          if (canFavorite)
            IconButton(
              tooltip: _favoritesOnly
                  ? 'Afficher tous les événements'
                  : 'Afficher mes favoris',
              icon: Badge(
                isLabelVisible: favorites > 0,
                label: Text('$favorites'),
                child: Icon(
                  _favoritesOnly ? Icons.favorite : Icons.favorite_border,
                  color: _favoritesOnly ? Colors.red : null,
                ),
              ),
              onPressed: () => setState(() => _favoritesOnly = !_favoritesOnly),
            ),
        ],
      ),
    );
  }

  Widget _buildBanner(
    ThemeData theme, {
    required bool wide,
    required List<CampusEvent> events,
  }) {
    final double bannerHeight = wide ? 190 : 124;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: Stack(
          children: <Widget>[
            Image.asset(
              'assets/images/banner.png',
              width: double.infinity,
              height: bannerHeight,
              fit: BoxFit.cover,
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: <Color>[
                      theme.colorScheme.primary.withValues(alpha: 0.34),
                      theme.colorScheme.scrim.withValues(alpha: 0.08),
                      theme.colorScheme.scrim.withValues(alpha: 0.78),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomCenter,
                    stops: const <double>[0, 0.45, 1],
                  ),
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.auto_awesome,
                      size: 13,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'À la une',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Votre campus, vos rendez-vous',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _programSummary(events),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAiEntry(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 2),
      child: Material(
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: <Color>[
                theme.colorScheme.primaryContainer,
                theme.colorScheme.tertiaryContainer,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: InkWell(
            onTap: _openAssistant,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
              child: Row(
                children: <Widget>[
                  CircleAvatar(
                    radius: 21,
                    backgroundColor: theme.colorScheme.primary,
                    child: Icon(
                      Icons.auto_awesome,
                      color: theme.colorScheme.onPrimary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'CampusBuddy AI',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                        Text(
                          'Événements, planning et services : posez votre question.',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer
                                .withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchAndFilters(
    ThemeData theme, {
    required bool wide,
    required List<CampusEvent> events,
  }) {
    if (!wide) {
      return Column(
        children: <Widget>[_buildSearch(theme), _buildFilters(theme, events)],
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Expanded(flex: 3, child: _buildSearch(theme)),
          const SizedBox(width: 8),
          Expanded(flex: 4, child: _buildFilters(theme, events)),
        ],
      ),
    );
  }

  Widget _buildSearch(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: TextField(
        controller: _searchController,
        textInputAction: TextInputAction.search,
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => FocusScope.of(context).unfocus(),
        decoration: InputDecoration(
          hintText: 'Rechercher un événement, un lieu…',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchController.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Effacer la recherche',
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {});
                  },
                ),
        ),
      ),
    );
  }

  Widget _buildQuickActions(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: SizedBox(
        height: 96,
        child: GridView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            mainAxisExtent: 96,
            crossAxisSpacing: 8,
          ),
          children: MockData.quickActions
              .map(
                (action) => QuickActionCard(
                  action: action,
                  onTap: () => _openAction(action.url),
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  Widget _buildFilters(ThemeData theme, List<CampusEvent> events) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
      child: Row(
        children: <Widget>[
          _filterChip(
            value: null,
            label: 'Tous',
            icon: Icons.grid_view_rounded,
            theme: theme,
            events: events,
          ),
          for (final EventCategory category in EventCategory.values)
            _filterChip(
              value: category,
              label: category.label,
              icon: category.icon,
              theme: theme,
              events: events,
            ),
        ],
      ),
    );
  }

  Widget _filterChip({
    required EventCategory? value,
    required String label,
    required IconData icon,
    required ThemeData theme,
    required List<CampusEvent> events,
  }) {
    final bool selected = _category == value;
    final bool dark = theme.brightness == Brightness.dark;
    final Color tint = value?.color ?? theme.colorScheme.primary;
    final Color foreground = dark
        ? Color.lerp(tint, Colors.white, 0.42)!
        : tint;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        selected: selected,
        showCheckmark: false,
        materialTapTargetSize: MaterialTapTargetSize.padded,
        avatar: Icon(
          icon,
          size: 18,
          color: selected ? theme.colorScheme.onSecondaryContainer : foreground,
        ),
        label: Text('$label · ${_countFor(events, value)}'),
        labelStyle: TextStyle(
          fontWeight: FontWeight.w600,
          color: selected ? theme.colorScheme.onSecondaryContainer : null,
        ),
        selectedColor: theme.colorScheme.secondaryContainer,
        backgroundColor: theme.colorScheme.surfaceContainerLowest,
        side: BorderSide(
          color: selected
              ? Colors.transparent
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
        onSelected: (bool isSelected) {
          setState(() => _category = isSelected ? value : null);
        },
      ),
    );
  }
}
