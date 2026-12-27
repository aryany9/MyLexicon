import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/app_feature.dart';
import '../providers/feature_flags_provider.dart';
import '../providers/tab_order_provider.dart';
import '../utils/responsive_layout.dart';
import '../../models/lexicon_type.dart';
import 'package:mylexicon/l10n/app_localizations.dart';

class _TabDescriptor {
  final AppFeature? feature;
  final String path;
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _TabDescriptor({
    required this.feature,
    required this.path,
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

const _allTabs = <_TabDescriptor>[
  _TabDescriptor(
    feature: null,
    path: '/',
    icon: Icons.dashboard_outlined,
    activeIcon: Icons.dashboard,
    label: 'Dashboard',
  ),
  _TabDescriptor(
    feature: AppFeature.word,
    path: '/category/word',
    icon: Icons.wordpress_rounded,
    activeIcon: Icons.wordpress_outlined,
    label: 'Words',
  ),
  _TabDescriptor(
    feature: AppFeature.phrase,
    path: '/category/phrase',
    icon: Icons.text_snippet_outlined,
    activeIcon: Icons.text_snippet,
    label: 'Phrases',
  ),
  _TabDescriptor(
    feature: AppFeature.idiom,
    path: '/category/idiom',
    icon: Icons.auto_awesome_outlined,
    activeIcon: Icons.auto_awesome,
    label: 'Idioms',
  ),
  _TabDescriptor(
    feature: AppFeature.quote,
    path: '/category/quote',
    icon: Icons.format_quote_outlined,
    activeIcon: Icons.format_quote,
    label: 'Quotes',
  ),
  _TabDescriptor(
    feature: AppFeature.collections,
    path: '/collections',
    icon: Icons.collections_bookmark_outlined,
    activeIcon: Icons.collections_bookmark,
    label: 'Collections',
  ),
  _TabDescriptor(
    feature: null,
    path: '/settings',
    icon: Icons.settings_outlined,
    activeIcon: Icons.settings,
    label: 'Settings',
  ),
];

class AppShell extends ConsumerWidget {
  final Widget child;

  const AppShell({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flags = ref.watch(featureFlagsProvider);
    final customOrder = ref.watch(tabOrderProvider);

    final tabMap = {for (final t in _allTabs) t.path: t};

    // Ordered list of paths: customOrder for moveable tabs, with '/settings' pinned at the end.
    final orderedPaths = [...customOrder, '/settings'];

    final visibleTabs = <_TabDescriptor>[];
    for (final path in orderedPaths) {
      final descriptor = tabMap[path];
      if (descriptor != null) {
        if (descriptor.feature == null || flags[descriptor.feature] == true) {
          visibleTabs.add(descriptor);
        }
      }
    }

    final location = GoRouterState.of(context).uri.path;

    final currentIndex = () {
      final idx = visibleTabs.indexWhere(
        (tab) => location.startsWith(tab.path) && tab.path != '/',
      );
      if (idx != -1) return idx;
      final homeIdx = visibleTabs.indexWhere((tab) => tab.path == '/');
      return homeIdx != -1 ? homeIdx : 0;
    }();

    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final sizeClass = ResponsiveLayout.sizeClassOf(context);
    final borderColor = () {
      final shape = theme.cardTheme.shape;
      if (shape is RoundedRectangleBorder && shape.side != BorderSide.none) {
        return shape.side.color;
      }
      return theme.brightness == Brightness.dark
          ? Colors.grey.shade800
          : Colors.grey.shade200;
    }();

    String resolveLabel(_TabDescriptor tab) {
      switch (tab.path) {
        case '/':
          return l10n.navDashboard;
        case '/category/word':
          return l10n.navWords;
        case '/category/phrase':
          return l10n.navPhrases;
        case '/category/idiom':
          return l10n.navIdioms;
        case '/category/quote':
          return l10n.navQuotes;
        case '/collections':
          return l10n.navCollections;
        case '/settings':
          return l10n.navSettings;
        default:
          return tab.label;
      }
    }

    void onDestinationSelected(int index) {
      final targetPath = visibleTabs[index].path;
      if (location != targetPath) {
        context.go(targetPath);
      }
    }

    if (sizeClass != WindowSizeClass.compact) {
      final isExpanded = sizeClass == WindowSizeClass.expanded;
      return Scaffold(
        body: Row(
          children: [
            Container(
              decoration: BoxDecoration(
                border: Border(
                  right: BorderSide(color: borderColor, width: 1),
                ),
              ),
              child: SafeArea(
                right: false,
                child: _ScrollableRail(
                  child: NavigationRail(
                    extended: isExpanded,
                    minWidth: 80,
                    minExtendedWidth: 224,
                    selectedIndex: currentIndex,
                    onDestinationSelected: onDestinationSelected,
                    labelType: isExpanded
                        ? NavigationRailLabelType.none
                        : NavigationRailLabelType.all,
                    leading: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: isExpanded
                          ? CrossAxisAlignment.start
                          : CrossAxisAlignment.center,
                      children: [
                        Padding(
                          padding: EdgeInsets.only(
                            top: 12,
                            bottom: 16,
                            left: isExpanded ? 16 : 0,
                            right: isExpanded ? 16 : 0,
                          ),
                          child: isExpanded
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: theme.colorScheme.primary
                                            .withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        Icons.auto_stories_rounded,
                                        color: theme.colorScheme.primary,
                                        size: 22,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      l10n.appTitle,
                                      style:
                                          theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                )
                              : Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primary.withValues(
                                      alpha: 0.12,
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    Icons.auto_stories_rounded,
                                    color: theme.colorScheme.primary,
                                    size: 22,
                                  ),
                                ),
                        ),
                        Padding(
                          padding: EdgeInsets.only(
                            bottom: 16,
                            left: isExpanded ? 12 : 0,
                            right: isExpanded ? 12 : 0,
                          ),
                          child: _RailAddEntryButton(
                            isExpanded: isExpanded,
                            flags: flags,
                            borderColor: borderColor,
                          ),
                        ),
                      ],
                    ),
                    destinations: visibleTabs
                        .map(
                          (tab) => NavigationRailDestination(
                            icon: Icon(tab.icon),
                            selectedIcon: Icon(tab.activeIcon),
                            label: Text(resolveLabel(tab)),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ),
            ),
            Expanded(child: child),
          ],
        ),
      );
    }

    return Scaffold(
      body: child,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: borderColor, width: 1),
          ),
        ),
        child: NavigationBar(
          selectedIndex: currentIndex,
          onDestinationSelected: onDestinationSelected,
          destinations: visibleTabs
              .map(
                (tab) => NavigationDestination(
                  icon: Icon(tab.icon),
                  selectedIcon: Icon(tab.activeIcon),
                  label: resolveLabel(tab),
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}

class _ScrollableRail extends StatefulWidget {
  final Widget child;

  const _ScrollableRail({required this.child});

  @override
  State<_ScrollableRail> createState() => _ScrollableRailState();
}

class _ScrollableRailState extends State<_ScrollableRail> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
          child: SingleChildScrollView(
            controller: _scrollController,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(child: widget.child),
            ),
          ),
        );
      },
    );
  }
}

class _RailAddEntryButton extends StatelessWidget {
  final bool isExpanded;
  final Map<AppFeature, bool> flags;
  final Color borderColor;

  const _RailAddEntryButton({
    required this.isExpanded,
    required this.flags,
    required this.borderColor,
  });

  Widget _buildTrigger(
    BuildContext context, {
    required VoidCallback onPressed,
    required bool hasMenu,
    required bool isMenuOpen,
  }) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = theme.colorScheme;

    if (isExpanded) {
      return SizedBox(
        width: 200,
        height: 44,
        child: Material(
          color: colorScheme.primary,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  Icon(
                    Icons.add_rounded,
                    size: 20,
                    color: colorScheme.onPrimary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.addNewEntry,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: colorScheme.onPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (hasMenu)
                    AnimatedRotation(
                      turns: isMenuOpen ? 0.5 : 0.0,
                      duration: const Duration(milliseconds: 180),
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: colorScheme.onPrimary.withValues(alpha: 0.9),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Tooltip(
      message: l10n.addNewEntry,
      child: SizedBox(
        width: 48,
        height: 48,
        child: Material(
          color: colorScheme.primary,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(14),
            child: Icon(
              Icons.add_rounded,
              size: 24,
              color: colorScheme.onPrimary,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context)!;
    final options = [
      (
        feature: AppFeature.word,
        label: l10n.addWord,
        icon: Icons.abc,
        color: Colors.blue,
        type: LexiconType.word,
      ),
      (
        feature: AppFeature.phrase,
        label: l10n.addPhrase,
        icon: Icons.chat_bubble_outline,
        color: Colors.teal,
        type: LexiconType.phrase,
      ),
      (
        feature: AppFeature.idiom,
        label: l10n.addIdiom,
        icon: Icons.auto_awesome,
        color: Colors.orange,
        type: LexiconType.idiom,
      ),
      (
        feature: AppFeature.quote,
        label: l10n.addQuote,
        icon: Icons.format_quote,
        color: Colors.purple,
        type: LexiconType.quote,
      ),
    ].where((opt) => flags[opt.feature] ?? true).toList();

    if (options.isEmpty) {
      return _buildTrigger(
        context,
        onPressed: () => context.push('/entry-form'),
        hasMenu: false,
        isMenuOpen: false,
      );
    }

    final menuBgColor = isDark
        ? theme.colorScheme.surfaceContainerHigh
        : theme.colorScheme.surface;

    return MenuAnchor(
      alignmentOffset:
          isExpanded ? const Offset(0, 6) : const Offset(58, -48),
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(menuBgColor),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: WidgetStatePropertyAll(isDark ? 4 : 8),
        shadowColor: WidgetStatePropertyAll(
          Colors.black.withValues(alpha: isDark ? 0.45 : 0.14),
        ),
        padding: const WidgetStatePropertyAll(EdgeInsets.all(6)),
        minimumSize: WidgetStatePropertyAll(
          Size(isExpanded ? 200 : 212, 0),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: borderColor, width: 1),
          ),
        ),
      ),
      menuChildren: options.map((opt) {
        return MenuItemButton(
          style: ButtonStyle(
            padding: const WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
            minimumSize: const WidgetStatePropertyAll(Size(188, 44)),
            shape: WidgetStatePropertyAll(
              RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          onPressed: () => context.push('/entry-form?type=${opt.type.name}'),
          leadingIcon: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: opt.color.withValues(alpha: isDark ? 0.2 : 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(opt.icon, color: opt.color, size: 18),
          ),
          trailingIcon: Icon(
            Icons.chevron_right_rounded,
            size: 16,
            color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
          ),
          child: Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Text(
              opt.label,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        );
      }).toList(),
      builder: (context, controller, child) {
        return _buildTrigger(
          context,
          onPressed: () {
            if (controller.isOpen) {
              controller.close();
            } else {
              controller.open();
            }
          },
          hasMenu: true,
          isMenuOpen: controller.isOpen,
        );
      },
    );
  }
}
