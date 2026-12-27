import 'package:mylexicon/l10n/app_localizations.dart';
import 'package:mylexicon/l10n/lexicon_type_l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/size_constants.dart';
import '../../core/constants/path_constants.dart';
import '../../core/services/database_service.dart';
import '../../core/utils/responsive_layout.dart';
import '../../models/lexicon_entry.dart';
import '../../models/lexicon_type.dart';
import '../../core/models/app_feature.dart';
import '../../core/providers/display_preferences_provider.dart';
import '../../core/providers/feature_flags_provider.dart';
import '../../widgets/gap.dart';
import '../../widgets/responsive_container.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/fan_out_fab.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final statsAsync = ref.watch(statsProvider);
    final entriesAsync = ref.watch(entriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        centerTitle: false,
        actions: [
          IconButton(
            icon: Icon(Icons.search),
            onPressed: () => context.push(PathConstants.search),
            tooltip: l10n.searchTitle,
          ),
        ],
      ),
      body: statsAsync.when(
        data: (stats) {
          final total = stats['total'] ?? 0;
          return RefreshIndicator(
            onRefresh: () async {
              // Hive is local, so this just triggers a redraw
              ref.invalidate(statsProvider);
              ref.invalidate(entriesProvider);
            },
            child: SingleChildScrollView(
              physics: AlwaysScrollableScrollPhysics(),
              child: ResponsiveContainer(
                maxWidth: ResponsiveLayout.maxDashboardWidth,
                padding: EdgeInsets.all(ResponsiveLayout.pagePaddingOf(context)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Welcome & Search Box shortcut
                    // _buildSearchBar(context),
                    // SizedBox(height: 24),

                    // Stats Grid Section
                    Text(
                      l10n.yourLexiconStats,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Gap.vertical(SizeConstants.lg),
                    _buildStatsGrid(context, ref, stats),
                    Gap.vertical(SizeConstants.lg),

                    // Quick Actions
                    Text(
                      l10n.quickActions,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Gap.vertical(SizeConstants.lg),
                    _buildQuickActions(context, ref),
                    Gap.vertical(SizeConstants.lg),

                    // Tags Index
                    _buildTagsSection(context, ref),
                    Gap.vertical(SizeConstants.lg),

                    // Recent Items Section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          l10n.recentEntries,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        if (total > 0)
                          TextButton(
                            onPressed: () => context.push(PathConstants.search),
                            child: Text(l10n.viewAll),
                          ),
                      ],
                    ),
                    Gap.vertical(SizeConstants.sm),

                    entriesAsync.when(
                      data: (entries) {
                        if (entries.isEmpty) {
                          return _buildEmptyState(context);
                        }
                        // Sort by newest first and limit to top 5 recent entries
                        // (or 6 on wider screens so a 2-column grid stays balanced).
                        final sorted = List<LexiconEntry>.from(entries)
                          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
                        final isCompact = ResponsiveLayout.isCompact(context);
                        final recent = sorted.take(isCompact ? 5 : 6).toList();
                        return LayoutBuilder(
                          builder: (context, constraints) {
                            if (constraints.maxWidth < 700) {
                              return ListView.separated(
                                shrinkWrap: true,
                                physics: NeverScrollableScrollPhysics(),
                                itemCount: recent.length,
                                separatorBuilder: (context, index) =>
                                    Gap.vertical(SizeConstants.space10),
                                itemBuilder: (context, index) {
                                  return _buildEntryCard(
                                    context,
                                    ref,
                                    recent[index],
                                  );
                                },
                              );
                            }

                            final rows = <Widget>[];
                            for (int i = 0; i < recent.length; i += 2) {
                              final first = recent[i];
                              final second = (i + 1 < recent.length)
                                  ? recent[i + 1]
                                  : null;
                              rows.add(
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: _buildEntryCard(
                                        context,
                                        ref,
                                        first,
                                      ),
                                    ),
                                    Gap.horizontal(SizeConstants.md),
                                    Expanded(
                                      child: second != null
                                          ? _buildEntryCard(
                                              context,
                                              ref,
                                              second,
                                            )
                                          : const SizedBox.shrink(),
                                    ),
                                  ],
                                ),
                              );
                              if (i + 2 < recent.length) {
                                rows.add(Gap.vertical(SizeConstants.md));
                              }
                            }
                            return Column(children: rows);
                          },
                        );
                      },
                      loading: () =>
                          Center(child: CircularProgressIndicator()),
                      error: (err, stack) =>
                          Text(l10n.errorLoadingEntries(err.toString())),
                    ),
                    Gap.vertical(
                      ResponsiveLayout.useSideNav(context)
                          ? SizeConstants.xl
                          : SizeConstants.fabSpacer,
                    ), // Space for FAB on compact screens
                  ],
                ),
              ),
            ),
          );
        },
        loading: () =>
            Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (err, stack) =>
            Scaffold(body: Center(child: Text(l10n.error(err.toString())))),
      ),
      floatingActionButton:
          ResponsiveLayout.useSideNav(context) ? null : FanOutFab(),
    );
  }

  Widget _buildTagsSection(BuildContext context, WidgetRef ref) {
    final db = ref.watch(databaseServiceProvider);
    final tags = db.getAllTags();

    if (tags.isEmpty) {
      return SizedBox.shrink();
    }

    return DashboardTagsSection(tags: tags);
  }

  Widget _buildStatsGrid(
    BuildContext context,
    WidgetRef ref,
    Map<String, int> stats,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final flags = ref.watch(featureFlagsProvider);
    final wordCount = stats['words'] ?? 0;
    final quoteCount = stats['quotes'] ?? 0;
    final phraseCount = stats['phrases'] ?? 0;
    final idiomCount = stats['idioms'] ?? 0;

    final cards = <Widget>[
      if (flags[AppFeature.word] ?? true)
        StatCard(
          title: l10n.typeWords,
          count: wordCount,
          icon: Icons.abc,
          color: Colors.blue,
          onTap: () => context.push(PathConstants.categoryByType('word')),
        ),
      if (flags[AppFeature.quote] ?? true)
        StatCard(
          title: l10n.typeQuotes,
          count: quoteCount,
          icon: Icons.format_quote,
          color: Colors.purple,
          onTap: () => context.push(PathConstants.categoryByType('quote')),
        ),
      if (flags[AppFeature.phrase] ?? true)
        StatCard(
          title: l10n.typePhrases,
          count: phraseCount,
          icon: Icons.chat_bubble_outline,
          color: Colors.teal,
          onTap: () => context.push(PathConstants.categoryByType('phrase')),
        ),
      if (flags[AppFeature.idiom] ?? true)
        StatCard(
          title: l10n.typeIdioms,
          count: idiomCount,
          icon: Icons.auto_awesome,
          color: Colors.orange,
          onTap: () => context.push(PathConstants.categoryByType('idiom')),
        ),
    ];

    if (cards.isEmpty) {
      return SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final int crossAxisCount;
        final double? mainAxisExtent;
        if (cards.length == 1) {
          crossAxisCount = 1;
          mainAxisExtent = constraints.maxWidth >= 500 ? 92.0 : 100.0;
        } else if (constraints.maxWidth >= 860) {
          crossAxisCount = cards.length.clamp(2, 4);
          mainAxisExtent = 96.0;
        } else if (constraints.maxWidth >= 500) {
          crossAxisCount = 2;
          mainAxisExtent = 92.0;
        } else {
          crossAxisCount = 2;
          mainAxisExtent = null;
        }

        return GridView(
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisExtent: mainAxisExtent,
            childAspectRatio: mainAxisExtent == null ? 1.6 : 1.0,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
          ),
          children: cards,
        );
      },
    );
  }

  Widget _buildQuickActions(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final flags = ref.watch(featureFlagsProvider);
    final showCollections = flags[AppFeature.collections] ?? true;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildActionButton(
            context,
            label: l10n.favorites,
            icon: Icons.favorite,
            color: Colors.redAccent,
            onTap: () => context.push(PathConstants.searchFavorites()),
          ),
          if (showCollections) ...[
            Gap.horizontal(SizeConstants.md),
            _buildActionButton(
              context,
              label: l10n.navCollections,
              icon: Icons.folder_special,
              color: Colors.indigo,
              onTap: () => context.push(PathConstants.collections),
            ),
          ],
          Gap.horizontal(SizeConstants.md),
          _buildActionButton(
            context,
            label: l10n.searchTags,
            icon: Icons.sell,
            color: Colors.green,
            onTap: () => context.push(PathConstants.searchFocusTags()),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(
    BuildContext context, {
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: 4),
      child: Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 12.0,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: color, size: 18),
                SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.0, vertical: 36.0),
        child: Column(
          children: [
            Icon(
              Icons.auto_stories_outlined,
              size: 64,
              color: Theme.of(
                context,
              ).colorScheme.primary.withValues(alpha: 0.5),
            ),
            Gap.vertical(SizeConstants.lg),
            Text(
              l10n.yourLexiconIsEmpty,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            Gap.vertical(SizeConstants.sm),
            Text(
              l10n.emptyStateDescription,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                fontSize: 14,
              ),
            ),
            Gap.vertical(SizeConstants.xl),
            ElevatedButton.icon(
              onPressed: () => context.push(PathConstants.entryForm),
              icon: Icon(Icons.add),
              label: Text(l10n.addFirstEntry),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEntryCard(
    BuildContext context,
    WidgetRef ref,
    LexiconEntry entry,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Color typeColor = Colors.grey;
    switch (entry.type) {
      case LexiconType.word:
        typeColor = Colors.blue;
        break;
      case LexiconType.quote:
        typeColor = Colors.purple;
        break;
      case LexiconType.phrase:
        typeColor = Colors.teal;
        break;
      case LexiconType.idiom:
        typeColor = Colors.orange;
        break;
    }

    return Card(
      child: InkWell(
        onTap: () => context.push(PathConstants.entryDetail(entry.id)),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Text(
                      entry.term,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(
                        context,
                      ).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Gap.horizontal(SizeConstants.sm),
                  IconButton(
                    constraints: BoxConstraints(),
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      entry.isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: entry.isFavorite
                          ? Colors.redAccent
                          : Colors.grey.shade400,
                      size: 20,
                    ),
                    onPressed: () async {
                      final db = ref.read(databaseServiceProvider);
                      entry.isFavorite = !entry.isFavorite;
                      await db.saveEntry(entry);
                      ref.invalidate(statsProvider);
                      ref.invalidate(entriesProvider);
                    },
                  ),
                ],
              ),
              if (ref.watch(showTypeBadgesProvider)) ...[
                Gap.vertical(SizeConstants.xs),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: typeColor.withValues(
                      alpha: isDark ? 0.2 : 0.1,
                    ),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    entry.type.localizedBadge(AppLocalizations.of(context)!),
                    style: TextStyle(
                      color: typeColor,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
              Gap.vertical(SizeConstants.sm),
              Text(
                entry.definition,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                  fontSize: 14,
                ),
              ),
              if (entry.tags.isNotEmpty) ...[
                Gap.vertical(SizeConstants.md),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: entry.tags.take(3).map((tag) {
                    return Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.grey.shade800
                            : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        '#$tag',
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark
                              ? Colors.grey.shade300
                              : Colors.grey.shade700,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class DashboardTagsSection extends StatefulWidget {
  final List<String> tags;

  const DashboardTagsSection({super.key, required this.tags});

  @override
  State<DashboardTagsSection> createState() => _DashboardTagsSectionState();
}

class _DashboardTagsSectionState extends State<DashboardTagsSection> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tags = widget.tags;
    if (tags.isEmpty) {
      return SizedBox.shrink();
    }

    // Restrict to up to 2 or 3 rows max (1 row for <=3, 2 rows for <=7, 3 rows max).
    // Any further additions scroll horizontally.
    final int rowCount;
    if (tags.length <= 3) {
      rowCount = 1;
    } else if (tags.length <= 7) {
      rowCount = 2;
    } else {
      rowCount = 3;
    }

    final List<List<String>> rows = List.generate(rowCount, (_) => []);
    for (int i = 0; i < tags.length; i++) {
      rows[i % rowCount].add(tags[i]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.yourTags,
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        Gap.vertical(SizeConstants.space10),
        Scrollbar(
          controller: _scrollController,
          thumbVisibility: false,
          child: SingleChildScrollView(
            controller: _scrollController,
            scrollDirection: Axis.horizontal,
            physics: BouncingScrollPhysics(),
            padding: EdgeInsets.only(bottom: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (int r = 0; r < rowCount; r++) ...[
                  if (r > 0) SizedBox(height: 8),
                  Row(
                    children: [
                      for (final tag in rows[r])
                        Padding(
                          padding: EdgeInsetsDirectional.only(end: 8.0),
                          child: ActionChip(
                            label: Text('#$tag'),
                            onPressed: () =>
                                context.push(PathConstants.searchByTag(tag)),
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
