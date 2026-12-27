import 'package:mylexicon/l10n/app_localizations.dart';
import 'package:mylexicon/l10n/lexicon_type_l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/services/database_service.dart';
import '../../core/utils/responsive_layout.dart';
import '../../models/lexicon_entry.dart';
import '../../models/lexicon_type.dart';
import '../../core/models/app_feature.dart';
import '../../core/providers/display_preferences_provider.dart';
import '../../core/providers/feature_flags_provider.dart';
import '../../widgets/responsive_container.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();

  String _query = '';
  LexiconType? _selectedType;
  String? _selectedTag;
  bool _isFavoriteOnly = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);

    // Read route query parameters after the first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final uri = GoRouterState.of(context).uri;
      final favoriteParam = uri.queryParameters['favorite'];
      final tagParam = uri.queryParameters['tag'];
      final focusTagsParam = uri.queryParameters['focusTags'];

      setState(() {
        if (favoriteParam == 'true') {
          _isFavoriteOnly = true;
        }
        if (tagParam != null && tagParam.isNotEmpty) {
          _selectedTag = tagParam;
        }
        if (focusTagsParam == 'true') {
          // Open tag picker directly
          _showTagPicker();
        } else {
          _searchFocusNode.requestFocus();
        }
      });
    });
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {
      _query = _searchController.text;
    });
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _query = '';
      _selectedType = null;
      _selectedTag = null;
      _isFavoriteOnly = false;
    });
  }

  void _showTagPicker() {
    final db = ref.read(databaseServiceProvider);
    final allTags = db.getAllTags();

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Select a Tag',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                if (allTags.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24.0),
                    child: Center(
                      child: Text(
                        'No tags found in database',
                        style: TextStyle(fontStyle: FontStyle.italic),
                      ),
                    ),
                  )
                else
                  SizedBox(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(context).size.height * 0.4,
                      ),
                      child: SingleChildScrollView(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: allTags.map((tag) {
                            final isSelected = _selectedTag == tag;
                            return ChoiceChip(
                              label: Text('#$tag'),
                              selected: isSelected,
                              onSelected: (selected) {
                                setState(() {
                                  _selectedTag = selected ? tag : null;
                                });
                                Navigator.of(context).pop();
                              },
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final db = ref.watch(databaseServiceProvider);
    final entriesAsync = ref.watch(entriesProvider);

    // Determine if any filters are active
    final hasActiveFilters =
        _query.isNotEmpty ||
        _selectedType != null ||
        _selectedTag != null ||
        _isFavoriteOnly;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.searchAndFilter),
        actions: [
          if (hasActiveFilters)
            TextButton(onPressed: _clearFilters, child: Text(l10n.reset)),
        ],
      ),
      body: ResponsiveContainer(
        maxWidth: ResponsiveLayout.maxSearchWidth,
        child: Column(
          children: [
          // Search Input Bar
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 8.0,
            ),
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocusNode,
              decoration: InputDecoration(
                hintText: l10n.searchHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => _searchController.clear(),
                      )
                    : null,
              ),
            ),
          ),

          // Filters Row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 4.0,
            ),
            child: Row(
              children: [
                // Favorites Chip
                FilterChip(
                  label: Text(l10n.favorites),
                  selected: _isFavoriteOnly,
                  onSelected: (selected) {
                    setState(() {
                      _isFavoriteOnly = selected;
                    });
                  },
                  selectedColor: Colors.redAccent.withValues(alpha: 0.2),
                  checkmarkColor: Colors.redAccent,
                ),
                const SizedBox(width: 8),

                // Tags Chip
                ActionChip(
                  label: Text(
                    _selectedTag != null ? '#$_selectedTag' : AppLocalizations.of(context)!.selectTag,
                  ),
                  onPressed: _showTagPicker,
                  avatar: const Icon(Icons.sell_outlined, size: 16),
                  backgroundColor: _selectedTag != null
                      ? Theme.of(
                          context,
                        ).colorScheme.primary.withValues(alpha: 0.1)
                      : null,
                ),
                const SizedBox(width: 8),

                // Type Chips
                ...LexiconType.values.where((type) {
                  final flags = ref.watch(featureFlagsProvider);
                  final feature = AppFeature.categoryFeatures.firstWhere(
                    (f) => f.lexiconType == type,
                  );
                  return flags[feature] ?? true;
                }).map((type) {
                  final isSelected = _selectedType == type;
                  Color chipColor = Colors.grey;
                  switch (type) {
                    case LexiconType.word:
                      chipColor = Colors.blue;
                      break;
                    case LexiconType.quote:
                      chipColor = Colors.purple;
                      break;
                    case LexiconType.phrase:
                      chipColor = Colors.teal;
                      break;
                    case LexiconType.idiom:
                      chipColor = Colors.orange;
                      break;
                  }
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8.0),
                    child: FilterChip(
                      label: Text(type.localizedSingular(AppLocalizations.of(context)!)),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          _selectedType = selected ? type : null;
                        });
                      },
                      selectedColor: chipColor.withValues(alpha: 0.2),
                      checkmarkColor: chipColor,
                    ),
                  );
                }),
              ],
            ),
          ),

          const Divider(),

          // Search Results
          Expanded(
            child: entriesAsync.when(
              data: (_) {
                // Apply current active filters reactively
                final results = db.searchAndFilter(
                  query: _query,
                  type: _selectedType,
                  tag: _selectedTag,
                  isFavorite: _isFavoriteOnly ? true : null,
                );

                if (results.isEmpty) {
                  return _buildEmptyState(context, hasActiveFilters);
                }

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final pagePad = ResponsiveLayout.pagePaddingOf(context);
                    if (constraints.maxWidth < 700) {
                      return ListView.separated(
                        padding: EdgeInsets.all(pagePad),
                        itemCount: results.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          return _buildEntryCard(context, ref, results[index]);
                        },
                      );
                    }

                    final rowCount = (results.length / 2).ceil();
                    return ListView.separated(
                      padding: EdgeInsets.all(pagePad),
                      itemCount: rowCount,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 12),
                      itemBuilder: (context, rowIndex) {
                        final firstIndex = rowIndex * 2;
                        final secondIndex = firstIndex + 1;
                        final first = results[firstIndex];
                        final second = secondIndex < results.length
                            ? results[secondIndex]
                            : null;
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _buildEntryCard(context, ref, first),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: second != null
                                  ? _buildEntryCard(context, ref, second)
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        );
                      },
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Center(child: Text(AppLocalizations.of(context)!.error(err.toString()))),
            ),
          ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool hasActiveFilters) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(32.0),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: IntrinsicHeight(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    hasActiveFilters
                        ? Icons.search_off
                        : Icons.find_in_page_outlined,
                    size: 72,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    hasActiveFilters
                        ? AppLocalizations.of(context)!.noResultsFound
                        : AppLocalizations.of(context)!.yourLexiconIsEmpty,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    hasActiveFilters
                        ? AppLocalizations.of(context)!.tryAdjustingSearch
                        : AppLocalizations.of(context)!.startAddingNewEntries,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isDark
                          ? Colors.grey.shade400
                          : Colors.grey.shade600,
                      fontSize: 14,
                    ),
                  ),
                  if (hasActiveFilters) ...[
                    const SizedBox(height: 24),
                    OutlinedButton.icon(
                      onPressed: _clearFilters,
                      icon: const Icon(Icons.refresh),
                      label: Text(l10n.clearFilters),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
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
        onTap: () => context.push('/entry/${entry.id}'),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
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
                  const SizedBox(width: 8),
                  IconButton(
                    constraints: const BoxConstraints(),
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
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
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
              const SizedBox(height: 8),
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
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: entry.tags.map((tag) {
                    final isCurrentTag = _selectedTag == tag;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isCurrentTag
                            ? Theme.of(context).colorScheme.primary.withValues(
                                alpha: isDark ? 0.3 : 0.1,
                              )
                            : (isDark
                                  ? Colors.grey.shade800
                                  : Colors.grey.shade100),
                        borderRadius: BorderRadius.circular(100),
                        border: isCurrentTag
                            ? Border.all(
                                color: Theme.of(context).colorScheme.primary,
                                width: 0.5,
                              )
                            : null,
                      ),
                      child: Text(
                        '#$tag',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: isCurrentTag
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: isCurrentTag
                              ? Theme.of(context).colorScheme.primary
                              : (isDark
                                    ? Colors.grey.shade300
                                    : Colors.grey.shade700),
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
