import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_info.dart';
import '../data/food_repository.dart';
import '../l10n/strings.dart';
import '../providers/settings_controller.dart';
import '../theme/icon_service.dart';
import '../widgets/source_badge.dart';

/// Welcome tour: swipeable pages that explain what the app does.
/// Shown at first launch (until [SettingsController.onboardingSeen]) and
/// again from Settings → About ([fromSettings]: closing it pops the route).
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.fromSettings = false, this.initialPage = 0});

  final bool fromSettings;

  /// Page shown first (web previews: `?route=onboarding&page=3`).
  final int initialPage;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _TourPage {
  const _TourPage(this.id, this.icon, this.pointIcons, {this.repoLinks = false});

  /// Key prefix in ui_copy.json: `onboarding.<id>_title`, `_body`,
  /// `_<i>_title` and `_<i>_text` for each point.
  final String id;
  final String icon;

  /// Icon slot of each point, in order (one point per icon).
  final List<String> pointIcons;

  /// Page with the two GitHub links (open source).
  final bool repoLinks;
}

/// The tour pages, in order.
const _pages = [
  _TourPage('welcome', 'onboarding.welcome', [
    'seasonality.state.peak_season',
    'detail.section.nutrition',
    'settings.database',
  ]),
  _TourPage('method', 'onboarding.method', [
    'detail.section.links',
    'seasonality.estimates.unknown',
    'detail.nutrition_claims',
  ]),
  _TourPage('season', 'onboarding.season', ['seasonality.state.primizie', 'home.view.calendar', 'zone.continental']),
  _TourPage('detail', 'onboarding.detail', [
    'detail.how_to_choose',
    'detail.section.nutrition',
    'detail.carbon_footprint',
    'detail.section.garden',
    'settings.detail_sections',
  ]),
  _TourPage('shopping', 'onboarding.shopping', [
    'nav.shopping',
    'home.shopping_mode',
    'shopping.weight_calculator',
    'shopping.done_shopping',
  ]),
  _TourPage('privacy', 'onboarding.privacy', [
    'onboarding.open_source',
    'onboarding.privacy',
    'onboarding.on_device',
  ], repoLinks: true),
  _TourPage('ready', 'onboarding.ready', ['settings.tour']),
];

class _OnboardingScreenState extends State<OnboardingScreen> {
  late final _controller = PageController(initialPage: widget.initialPage);
  late int _page = widget.initialPage;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _finish() {
    context.read<SettingsController>().setOnboardingSeen(true);
    if (widget.fromSettings) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    final pages = _pages;
    final last = _page == pages.length - 1;
    // First launch: the climate zone screen follows, so "Next", not "Start".
    final setupFollows = !widget.fromSettings && !context.read<SettingsController>().climateSetupDone;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                child: Visibility(
                  visible: !last,
                  maintainSize: true,
                  maintainAnimation: true,
                  maintainState: true,
                  child: TextButton(onPressed: _finish, child: Text(s.onbSkip)),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: pages.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) => _PageBody(page: pages[i]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
              child: Row(
                children: [
                  for (var i = 0; i < pages.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.only(right: 6),
                      width: i == _page ? 20 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _page
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  const Spacer(),
                  FilledButton(
                    onPressed: last
                        ? _finish
                        : () => _controller.nextPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutCubic,
                          ),
                    child: Text(last && !setupFollows ? s.onbStart : s.onbNext),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PageBody extends StatelessWidget {
  const _PageBody({required this.page});

  final _TourPage page;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final db = context.read<FoodDatabase>();
    // Numbers come from the database, so the texts stay right as it grows.
    final params = {'n': db.items.length, 'sources': db.sourcesCount};
    String t(String key) => s.onb('${page.id}_$key', params);
    // Long pages and small screens: the page scrolls, with a scrollbar
    // that shows there is more below.
    return LayoutBuilder(
      builder: (context, box) => Scrollbar(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight - 16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: cs.primary.withValues(alpha: 0.14)),
                  alignment: Alignment.center,
                  child: SlotIcon(page.icon, size: 52, color: cs.primary),
                ),
                const SizedBox(height: 24),
                Text(t('title'), textAlign: TextAlign.center, style: theme.textTheme.headlineSmall),
                const SizedBox(height: 12),
                Text(
                  t('body'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(color: cs.onSurfaceVariant, height: 1.4),
                ),
                const SizedBox(height: 24),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Column(
                      children: [
                        for (var i = 0; i < page.pointIcons.length; i++)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 1),
                                  child: SlotIcon(page.pointIcons[i], size: 22, color: cs.primary),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(t('${i + 1}_title'), style: theme.textTheme.titleSmall),
                                      const SizedBox(height: 2),
                                      Text(
                                        t('${i + 1}_text'),
                                        style: theme.textTheme.bodyMedium?.copyWith(
                                          color: cs.onSurfaceVariant,
                                          height: 1.35,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (page.repoLinks) ...[
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _RepoButton(label: s.githubApp, url: appRepoUrl),
                      _RepoButton(label: s.githubDatabase, url: databaseRepoUrl),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RepoButton extends StatelessWidget {
  const _RepoButton({required this.label, required this.url});

  final String label;
  final String url;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    icon: const SourceBadge(sourceKey: 'github', size: 20),
    label: Text(label),
    onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
  );
}
