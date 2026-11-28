import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_info.dart';
import '../data/content_repository.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/question_report.dart';
import '../widgets/reminder_sheet.dart';
import 'auth_screen.dart';
import 'delete_account_screen.dart';
import 'info_screens.dart';
import 'lesson_screen.dart';
import 'password_screens.dart';
import 'profile_screen.dart';
import 'sources_screen.dart';
import 'welcome_screen.dart';

// =====================================================================
// Ibindi (konti, ibyabitswe, premium, igenamiterere)
// =====================================================================
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  Future<void> _chooseLanguage(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (BuildContext ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              leading: Icon(Icons.check_circle, color: AppColors.primary),
              title: Text('Ikinyarwanda'),
            ),
            ListTile(
              leading: Icon(Icons.radio_button_unchecked),
              title: Text('English'),
              subtitle: Text('Izaza vuba'),
              onTap: () => Navigator.pop(ctx),
            ),
            ListTile(
              leading: Icon(Icons.radio_button_unchecked),
              title: Text('Français'),
              subtitle: Text('Izaza vuba'),
            ),
          ],
        ),
      ),
    );
  }

  String _themeLabel(ThemeMode m) {
    switch (m) {
      case ThemeMode.light:
        return 'Urumuri';
      case ThemeMode.dark:
        return 'Umwijima';
      case ThemeMode.system:
        return 'Nk\'iya telefoni';
    }
  }

  Future<void> _chooseTheme(BuildContext context, AppState state) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext ctx) {
        Widget option(ThemeMode mode, IconData icon, String subtitle) {
          final bool selected = state.themeMode == mode;
          return ListTile(
            leading: Icon(icon),
            title: Text(_themeLabel(mode)),
            subtitle: Text(subtitle),
            trailing: Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: selected ? AppColors.primary : AppColors.muted,
            ),
            onTap: () {
              state.setThemeMode(mode);
              Navigator.pop(ctx);
            },
          );
        }

        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              option(ThemeMode.light, Icons.light_mode_outlined,
                  'Inyuma h\'umweru'),
              option(ThemeMode.dark, Icons.dark_mode_outlined,
                  'Inyuma hijimye, byiza nijoro'),
              option(ThemeMode.system, Icons.phone_android,
                  'Bikurikira imiterere ya telefoni'),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);

    return SafeArea(
      child: ListView(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: <Widget>[
          Text('Ibindi',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          SizedBox(height: 16),
          AppCard(
            onTap: state.isGuest
                ? null
                : () => _push(context, const EditProfileScreen()),
            child: Row(
              children: <Widget>[
                UserAvatar(
                    name: state.displayName, colorIndex: state.avatarColor),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(state.displayName,
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w800)),
                      SizedBox(height: 2),
                      Text(
                        state.isGuest
                            ? 'Mushyitsi · iterambere ntiribikwa'
                            : AppInfo.premiumEnabled && state.isPremium
                                ? 'Konti ya Premium'
                                : (state.email.isNotEmpty
                                    ? state.email
                                    : 'Konti isanzwe'),
                        style: TextStyle(color: AppColors.muted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                if (state.isGuest)
                  PressScale(
                      child: TextButton(
                    onPressed: () =>
                        _push(context, const AuthScreen(isRegister: true)),
                    child: Text('Iyandikishe'),
                  ))
                else
                  Icon(Icons.edit_outlined, color: AppColors.muted),
              ],
            ),
          ),
          SizedBox(height: 14),
          if (AppInfo.premiumEnabled && !state.isPremium)
            AppCard(
              color: AppColors.primaryDark,
              borderColor: AppColors.primaryDark,
              onTap: () => _push(context, PremiumScreen()),
              child: Row(
                children: <Widget>[
                  Icon(Icons.workspace_premium,
                      color: Color(0xFFFACC15), size: 32),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Fungura Premium',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800)),
                        SizedBox(height: 2),
                        Text('Ibizamini byose, ibibazo byinshi, nta matangazo',
                            style: TextStyle(
                                color: Color(0xFFBFE3F7), fontSize: 13)),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: Colors.white),
                ],
              ),
            ),
          if (!state.isGuest) ...<Widget>[
            SizedBox(height: 14),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: <Widget>[
                  _MenuTile(
                    icon: Icons.person_outline,
                    title: 'Hindura umwirondoro',
                    onTap: () => _push(context, const EditProfileScreen()),
                  ),
                  _MenuTile(
                    icon: Icons.lock_reset,
                    title: 'Hindura ijambo ry\'ibanga',
                    onTap: () => _push(context, const ChangePasswordScreen()),
                  ),
                  _MenuTile(
                    icon: Icons.delete_forever_outlined,
                    title: 'Siba konti',
                    color: AppColors.error,
                    onTap: () => _push(context, const DeleteAccountScreen()),
                  ),
                ],
              ),
            ),
          ],
          SizedBox(height: 14),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                _MenuTile(
                  icon: Icons.bookmark_outline,
                  title: 'Ibyo nabitse',
                  onTap: () => _push(context, BookmarksScreen()),
                ),
                _MenuTile(
                  icon: Icons.notifications_none,
                  title: 'Ubutumwa',
                  trailingText: switch (state.unreadMessages(
                      ContentRepository.instance.notifications)) {
                    0 => null,
                    final int n => '$n bishya',
                  },
                  onTap: () => _push(context, NotificationsScreen()),
                ),
                _MenuTile(
                  icon: Icons.alarm,
                  title: 'Imenyesha',
                  trailingText: state.reminderOn
                      ? reminderLabel(state.reminderMinutes)
                      : 'Rufunze',
                  onTap: () => showReminderSheet(context),
                ),
                _MenuTile(
                  icon: AppColors.isDark
                      ? Icons.dark_mode_outlined
                      : Icons.light_mode_outlined,
                  title: 'Imiterere y\'amabara',
                  trailingText: _themeLabel(state.themeMode),
                  onTap: () => _chooseTheme(context, state),
                ),
                _MenuTile(
                  icon: Icons.language,
                  title: 'Ururimi',
                  trailingText: 'Ikinyarwanda',
                  onTap: () => _chooseLanguage(context),
                ),
              ],
            ),
          ),
          SizedBox(height: 14),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                _MenuTile(
                  icon: Icons.help_outline,
                  title: 'Ibibazo bikunze kubazwa (FAQ)',
                  onTap: () => _push(context, const FaqScreen()),
                ),
                _MenuTile(
                  icon: Icons.gavel,
                  title: "Inkomoko z'amategeko",
                  onTap: () => _push(context, const SourcesScreen()),
                ),
                _MenuTile(
                  icon: Icons.description_outlined,
                  title: "Amategeko n'Amabwiriza",
                  onTap: () => _push(context, const TermsScreen()),
                ),
                _MenuTile(
                  icon: Icons.privacy_tip_outlined,
                  title: "Politiki y'Ibanga",
                  onTap: () => _push(context, const PrivacyScreen()),
                ),
                _MenuTile(
                  icon: Icons.info_outline,
                  title: 'Ibyerekeye app',
                  onTap: () => showAboutDialog(
                    context: context,
                    applicationName: AppInfo.name,
                    applicationVersion: AppInfo.version,
                    children: <Widget>[
                      Text(
                          'App yo kwiga amategeko y\'umuhanda no kwitegura ikizamini cy\'uruhushya rwo gutwara. '
                          'Ibirimo bigomba kugenzurwa n\'amabwiriza agezweho ya Polisi y\'u Rwanda.'),
                      const SizedBox(height: 12),
                      Text(AppInfo.disclaimer),
                    ],
                  ),
                ),
                if (!state.isGuest)
                  _MenuTile(
                    icon: Icons.logout,
                    title: 'Sohoka',
                    color: AppColors.error,
                    onTap: () {
                      state.signOut();
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute<void>(
                            builder: (_) => WelcomeScreen()),
                        (Route<dynamic> r) => false,
                      );
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.trailingText,
    this.color,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final String? trailingText;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final Color color = this.color ?? AppColors.text;
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(title,
          style: TextStyle(color: color, fontWeight: FontWeight.w600)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (trailingText != null)
            Text(trailingText!,
                style: TextStyle(color: AppColors.muted, fontSize: 13)),
          Icon(Icons.chevron_right, color: AppColors.muted),
        ],
      ),
      onTap: onTap,
    );
  }
}

// =====================================================================
// Ibyo nabitse
// =====================================================================
class BookmarksScreen extends StatelessWidget {
  const BookmarksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final ContentRepository repo = ContentRepository.instance;
    final List<Lesson> lessons = <Lesson>[
      for (final String id in state.bookmarkedLessons)
        if (repo.lessonById(id) != null) repo.lessonById(id)!,
    ];
    final List<Question> questions = <Question>[
      for (final String id in state.bookmarkedQuestions)
        if (repo.questionById(id) != null) repo.questionById(id)!,
    ];

    return Scaffold(
      appBar: AppBar(title: Text('Ibyo nabitse')),
      body: (lessons.isEmpty && questions.isEmpty)
          ? EmptyState(
              icon: Icons.bookmark_border,
              title: 'Nta kintu urabika',
              message:
                  'Kanda ikimenyetso cyo kubika ku isomo cyangwa ku kibazo kugira ngo kize hano.',
            )
          // Built lazily: a learner can save many questions.
          : Builder(builder: (BuildContext context) {
              final List<Widget Function()> rows =
                  _rows(context, state, lessons, questions);
              return ListView.builder(
                padding: EdgeInsets.fromLTRB(20, 8, 20, 24),
                itemCount: rows.length,
                itemBuilder: (BuildContext context, int i) => rows[i](),
              );
            }),
    );
  }

  List<Widget Function()> _rows(BuildContext context, AppState state,
      List<Lesson> lessons, List<Question> questions) {
    return <Widget Function()>[
      if (lessons.isNotEmpty) ...<Widget Function()>[
        () => SectionTitle('Amasomo (${lessons.length})'),
        () => SizedBox(height: 6),
        for (final Lesson l in lessons)
          () => Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: AppCard(
                  radius: 14,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        builder: (_) => LessonScreen(lesson: l)),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(Icons.article_outlined, color: AppColors.primary),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(l.title,
                            style: TextStyle(fontWeight: FontWeight.w600)),
                      ),
                      Icon(Icons.chevron_right, color: AppColors.muted),
                    ],
                  ),
                ),
              ),
        () => SizedBox(height: 12),
      ],
      if (questions.isNotEmpty) ...<Widget Function()>[
        () => SectionTitle('Ibibazo (${questions.length})'),
        () => SizedBox(height: 6),
        for (final Question q in questions)
          () => Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: AppCard(
                  radius: 14,
                  onTap: () => showQuestionPreview(context, q),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            child: Text(q.text,
                                style: TextStyle(
                                    fontWeight: FontWeight.w700, height: 1.4)),
                          ),
                          IconButton(
                            tooltip: 'Kuramo',
                            icon:
                                Icon(Icons.bookmark, color: AppColors.primary),
                            onPressed: () => state.toggleQuestionBookmark(q.id),
                          ),
                        ],
                      ),
                      Text('Igisubizo: ${q.correctAnswer}',
                          style: TextStyle(
                              color: AppColors.success,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ),
      ],
    ];
  }
}

// =====================================================================
// Ubutumwa
// =====================================================================
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  /// Messages that were new when this screen showed them; they keep a dot
  /// while it stays open.
  final Set<String> _fresh = <String>{};

  static const String _all = 'all';
  static const String _new = 'fresh';
  String _filter = _all;
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// The kinds of messages the dashboard can send (`notifications.icon`).
  static const Map<String, String> _kinds = <String, String>{
    'info': 'Amakuru',
    'new': 'Ibishya',
    'tip': 'Inama',
    'reminder': 'Urwibutso',
    'warning': 'Iburira',
    'exam': 'Ikizamini',
  };

  static String _kindOf(AppNotification n) =>
      _kinds.containsKey(n.iconKey) ? n.iconKey : 'info';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _markSeen());
    _refresh();
  }

  void _markSeen() {
    if (!mounted) return;
    final AppState state = AppScope.of(context);
    final List<AppNotification> items =
        ContentRepository.instance.notifications;
    setState(() => _fresh.addAll(items
        .map((AppNotification n) => n.id)
        .where(state.isUnread)));
    state.markMessagesRead(items);
  }

  // Shows the cached messages at once, then replaces them with the latest from Supabase.
  Future<void> _refresh() async {
    await ContentRepository.instance.refreshNotifications();
    _markSeen();
  }

  /// Removes messages from this phone, with a way back.
  void _delete(List<AppNotification> removed) {
    final AppState state = AppScope.of(context);
    final List<String> ids =
        removed.map((AppNotification n) => n.id).toList();
    state.hideMessages(ids);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(ids.length == 1
            ? 'Ubutumwa bwasibwe'
            : 'Ubutumwa ${ids.length} bwasibwe'),
        action: SnackBarAction(
            label: 'Garura', onPressed: () => state.restoreMessages(ids)),
        duration: const Duration(seconds: 4),
        persist: false,
      ));
  }

  Future<void> _deleteShown(List<AppNotification> shown) async {
    final bool? yes = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Gusiba ubutumwa?'),
        content: Text(shown.length == 1
            ? 'Ubu butumwa burasibwa kuri iyi telefoni.'
            : 'Ubutumwa ${shown.length} burasibwa kuri iyi telefoni.'),
        actions: <Widget>[
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Reka')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('Siba', style: TextStyle(color: AppColors.error))),
        ],
      ),
    );
    if (yes == true && mounted) _delete(shown);
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final List<AppNotification> items =
        state.visibleMessages(ContentRepository.instance.notifications);

    // Only filters that would show something are offered.
    final Map<String, String> filters = <String, String>{
      _all: 'Byose',
      if (items.any((AppNotification n) => _fresh.contains(n.id)))
        _new: 'Ibitarasomwa',
      if (items.map(_kindOf).toSet().length > 1)
        for (final MapEntry<String, String> k in _kinds.entries)
          if (items.any((AppNotification n) => _kindOf(n) == k.key))
            k.key: k.value,
    };
    final String filter = filters.containsKey(_filter) ? _filter : _all;
    final String query = _search.text.trim().toLowerCase();
    final List<AppNotification> shown = items
        .where((AppNotification n) => switch (filter) {
              _all => true,
              _new => _fresh.contains(n.id),
              _ => _kindOf(n) == filter,
            })
        .where((AppNotification n) =>
            query.isEmpty || '${n.title} ${n.body}'.toLowerCase().contains(query))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('Ubutumwa'),
        actions: <Widget>[
          if (shown.isNotEmpty)
            IconButton(
              tooltip: 'Siba ubugaragara',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () => _deleteShown(shown),
            ),
        ],
      ),
      bottomNavigationBar: state.pushOn
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: OutlinedButton.icon(
                  onPressed: () => showReminderSheet(context),
                  icon: const Icon(Icons.notifications_active_outlined),
                  label: const Text('Bimenyeshe kuri telefoni'),
                ),
              ),
            ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 6),
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Shakisha ubutumwa...',
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Siba ibyo washakaga',
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(_search.clear),
                        ),
                ),
              ),
            ),
          if (filters.length > 1)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
              child: Row(
                children: <Widget>[
                  for (final MapEntry<String, String> f in filters.entries)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(f.value),
                        selected: f.key == filter,
                        onSelected: (_) => setState(() => _filter = f.key),
                      ),
                    ),
                ],
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: shown.isEmpty
                  ? ListView(
                      physics: AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.only(top: 80),
                      children: <Widget>[
                        EmptyState(
                          icon: Icons.notifications_none,
                          title: query.isEmpty
                              ? 'Nta butumwa buhari'
                              : 'Nta butumwa buhuye',
                          message: query.isEmpty
                              ? 'Ubutumwa bushya buzagaragara hano. Kurura hasi kugira ngo urebe ubushya.'
                              : 'Gerageza irindi jambo.',
                        ),
                      ],
                    )
                  : _buildList(shown),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(List<AppNotification> items) {
    return ListView.separated(
      physics: AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(20, 8, 20, 24),
      itemCount: items.length,
      separatorBuilder: (_, __) => SizedBox(height: 10),
      itemBuilder: (BuildContext context, int i) {
        final AppNotification n = items[i];
        // Swipe a message away, or use its delete button.
        return Dismissible(
          key: ValueKey<String>(n.id),
          onDismissed: (_) => _delete(<AppNotification>[n]),
          background: _swipeBackground(Alignment.centerLeft),
          secondaryBackground: _swipeBackground(Alignment.centerRight),
          child: _card(n),
        );
      },
    );
  }

  Widget _swipeBackground(Alignment side) => Container(
        alignment: side,
        padding: const EdgeInsets.symmetric(horizontal: 22),
        decoration: BoxDecoration(
            color: AppColors.error, borderRadius: BorderRadius.circular(14)),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      );

  Widget _card(AppNotification n) {
    return AppCard(
      radius: 14,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          IconBadge(
              icon: n.icon,
              color: AppColors.primary,
              background: AppColors.primarySoft,
              size: 40),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(n.title,
                          style: TextStyle(
                              fontWeight: _fresh.contains(n.id)
                                  ? FontWeight.w900
                                  : FontWeight.w700)),
                    ),
                    if (_fresh.contains(n.id))
                      Container(
                        width: 10,
                        height: 10,
                        margin: const EdgeInsets.only(left: 8),
                        decoration: BoxDecoration(
                            color: AppColors.error, shape: BoxShape.circle),
                      ),
                  ],
                ),
                SizedBox(height: 2),
                Text(n.body,
                    style: TextStyle(color: AppColors.muted, height: 1.4)),
                if (n.when.isNotEmpty) ...<Widget>[
                  SizedBox(height: 4),
                  Text(n.when,
                      style: TextStyle(color: AppColors.muted, fontSize: 12)),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Siba',
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.delete_outline, color: AppColors.muted),
            onPressed: () => _delete(<AppNotification>[n]),
          ),
        ],
      ),
    );
  }
}

// =====================================================================
// Premium (kwishyura na MoMo / Airtel Money) — UI gusa
// =====================================================================
class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key});

  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  String _method = 'mtn';
  final TextEditingController _phone = TextEditingController();

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  void _pay() {
    final String digits = _phone.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10) {
      showComingSoon(context, 'Andika nimero ya telefoni yuzuye.');
      return;
    }
    // TODO: Hamagara backend (Payments module) ihuza na MTN MoMo / Airtel Money API.
    AppScope.of(context).activatePremium();
    showComingSoon(context,
        'Igerageza: Premium yafunguwe. Kwishyura nyabyo bizahuzwa na backend.');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Premium')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: <Widget>[
          Center(
            child: Icon(Icons.workspace_premium,
                size: 64, color: Color(0xFFEAB308)),
          ),
          SizedBox(height: 10),
          Text('Fungura Premium',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          SizedBox(height: 6),
          Text('[IGICIRO] RWF / ukwezi',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, fontSize: 15)),
          SizedBox(height: 18),
          AppCard(
            child: Column(
              children: <Widget>[
                _Perk('Ibizamini by\'igerageza bitagira umubare'),
                _Perk('Ibibazo byose n\'ibisobanuro byabyo'),
                _Perk('Amasomo yose akora nta interineti'),
                _Perk('Nta matangazo'),
              ],
            ),
          ),
          SizedBox(height: 20),
          Text('Uburyo bwo kwishyura',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          SizedBox(height: 10),
          _PayMethod(
            label: 'MTN Mobile Money',
            color: Color(0xFFFFCC00),
            selected: _method == 'mtn',
            onTap: () => setState(() => _method = 'mtn'),
          ),
          SizedBox(height: 10),
          _PayMethod(
            label: 'Airtel Money',
            color: Color(0xFFE40000),
            selected: _method == 'airtel',
            onTap: () => setState(() => _method = 'airtel'),
          ),
          SizedBox(height: 16),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: 'Nimero ya telefoni',
              hintText: '07X XXX XXXX',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
          ),
          SizedBox(height: 20),
          PressScale(
              child: ElevatedButton(onPressed: _pay, child: Text('Ishyura'))),
          SizedBox(height: 10),
          Text(
            'Uzakira ubutumwa kuri telefoni bwo kwemeza kwishyura.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}

class _Perk extends StatelessWidget {
  const _Perk(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: <Widget>[
          Icon(Icons.check_circle, color: AppColors.success, size: 20),
          SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _PayMethod extends StatelessWidget {
  const _PayMethod({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      radius: 14,
      color: selected ? AppColors.primarySoft : AppColors.surface,
      borderColor: selected ? AppColors.primary : AppColors.border,
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
                color: color, borderRadius: BorderRadius.circular(10)),
            child: Icon(Icons.phone_android, color: Colors.white, size: 20),
          ),
          SizedBox(width: 12),
          Expanded(
              child:
                  Text(label, style: TextStyle(fontWeight: FontWeight.w700))),
          Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: selected ? AppColors.primary : AppColors.muted),
        ],
      ),
    );
  }
}
