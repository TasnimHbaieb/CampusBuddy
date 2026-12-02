import 'package:campus_buddy/data/mock_data.dart';
import 'package:campus_buddy/models/campus_event.dart';
import 'package:campus_buddy/models/event_category.dart';
import 'package:campus_buddy/routes.dart';
import 'package:campus_buddy/services/platform_services.dart';
import 'package:campus_buddy/theme/app_theme.dart';
import 'package:campus_buddy/widgets/event_card.dart';
import 'package:campus_buddy/widgets/quick_action_card.dart';
import 'package:campus_buddy/widgets/section_header.dart';
import 'package:flutter/material.dart';

/// Écran d'accueil : recherche, filtres, raccourcis et liste d'événements.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<CampusEvent> _events = List<CampusEvent>.of(MockData.events);
  EventCategory? _category;
  bool _favoritesOnly = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<CampusEvent> get _filteredEvents {
    final String query = _searchController.text.trim().toLowerCase();
    return _events.where((CampusEvent event) {
      final bool matchesQuery =
          query.isEmpty ||
          event.title.toLowerCase().contains(query) ||
          event.location.toLowerCase().contains(query) ||
          event.tags.any((String tag) => tag.toLowerCase().contains(query));
      final bool matchesCategory =
          _category == null || event.category == _category;
      final bool matchesFavorite = !_favoritesOnly || event.isFavorite;
      return matchesQuery && matchesCategory && matchesFavorite;
    }).toList();
  }

  void _replaceEvent(CampusEvent updated) {
    if (!mounted) return;
    setState(() {
      _events = _events
          .map((CampusEvent e) => e.id == updated.id ? updated : e)
          .toList();
    });
  }

  void _toggleFavorite(CampusEvent event) {
    final CampusEvent updated = event.copyWith(isFavorite: !event.isFavorite);
    _replaceEvent(updated);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          updated.isFavorite
              ? '« ${updated.title} » ajouté aux favoris'
              : '« ${updated.title} » retiré des favoris',
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _openDetail(CampusEvent event) async {
    final Object? result = await Navigator.pushNamed(
      context,
      Routes.eventDetail,
      arguments: event,
    );
    if (result is CampusEvent) _replaceEvent(result);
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

  Widget _buildEventCard(CampusEvent event) {
    return EventCard(
      event: event,
      onOpen: () => _openDetail(event),
      onToggleFavorite: () => _toggleFavorite(event),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final List<CampusEvent> events = _filteredEvents;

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
                  SliverToBoxAdapter(child: _buildTopBar(theme)),
                  SliverToBoxAdapter(child: _buildBanner(theme, wide: wide)),
                  SliverToBoxAdapter(
                    child: _buildSearchAndFilters(theme, wide: wide),
                  ),
                  SliverToBoxAdapter(child: _buildQuickActions(theme)),
                  SliverToBoxAdapter(
                    child: SectionHeader(
                      title: 'Événements à venir',
                      subtitle:
                          '${events.length} événement${events.length > 1 ? 's' : ''} trouvé${events.length > 1 ? 's' : ''}',
                      action: TextButton(
                        onPressed: () => setState(() {
                          _searchController.clear();
                          _category = null;
                          _favoritesOnly = false;
                        }),
                        child: const Text('Réinitialiser'),
                      ),
                    ),
                  ),
                  if (events.isEmpty)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(Icons.search_off, size: 48),
                              SizedBox(height: 12),
                              Text(
                                'Aucun événement ne correspond à votre recherche.',
                              ),
                            ],
                          ),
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
                            _buildEventCard(events[index]),
                      ),
                    )
                  else
                    SliverList.builder(
                      itemCount: events.length,
                      itemBuilder: (BuildContext context, int index) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: _buildEventCard(events[index]),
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

  Widget _buildTopBar(ThemeData theme) {
    final int favorites = _events.where((CampusEvent e) => e.isFavorite).length;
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
            tooltip: 'Afficher mes favoris',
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

  Widget _buildBanner(ThemeData theme, {required bool wide}) {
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
            Container(
              height: bannerHeight,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[
                    Colors.transparent,
                    theme.colorScheme.scrim.withValues(alpha: 0.72),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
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
                    '${MockData.events.length} événements · 3 jours à venir',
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

  Widget _buildSearchAndFilters(ThemeData theme, {required bool wide}) {
    if (!wide) {
      return Column(
        children: <Widget>[_buildSearch(theme), _buildFilters(theme)],
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Expanded(flex: 3, child: _buildSearch(theme)),
          const SizedBox(width: 8),
          Expanded(flex: 4, child: _buildFilters(theme)),
        ],
      ),
    );
  }

  Widget _buildSearch(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: TextField(
        controller: _searchController,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: 'Rechercher un événement, un lieu…',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchController.text.isEmpty
              ? null
              : IconButton(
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

  Widget _buildFilters(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
      child: RadioGroup<EventCategory?>(
        groupValue: _category,
        onChanged: (EventCategory? selected) =>
            setState(() => _category = selected),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              _filterOption(null, 'Tous', theme),
              for (final EventCategory category in EventCategory.values)
                _filterOption(category, category.label, theme),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filterOption(EventCategory? value, String label, ThemeData theme) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Radio<EventCategory?>(
          value: value,
          visualDensity: VisualDensity.compact,
        ),
        Text(label, style: theme.textTheme.labelMedium),
      ],
    );
  }
}
