/// The signed-in shell: navigation rail, library pane, transport and lyrics.
library;

import 'dart:math' show min;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../state/app_model.dart';
import '../state/back_navigation.dart';
import 'browse_view.dart';
import 'exit_hint.dart';
import 'lyrics_view.dart';
import 'now_playing.dart';
import 'player_bar.dart';
import 'queue_sheet.dart';
import 'settings_page.dart';
import 'theme.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  String? _shownError;
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  /// A back gesture on the library itself needs a second gesture to leave,
  /// so an accidental edge swipe no longer kills the app.
  DateTime? _lastBackAt;
  bool _exitArmed = false;
  bool _exitHintVisible = false;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<AppModel>();
    _surfaceError(model);
    return PopScope(
      // The only route is the root one; let it go only once the user has
      // confirmed the exit (from the library, with no page left to unwind).
      canPop: _exitArmed,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleBack(context);
      },
      child: Stack(
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= kDockedQueueBreakpoint;
              return Scaffold(
                key: _scaffoldKey,
                backgroundColor: Mf.bg,
                // A phone has no room for a rail, so the same sidebar slides
                // in from the left edge; the tab bar that used to sit under
                // the transport is gone.
                drawer: wide ? null : const _MobileDrawer(),
                drawerScrimColor: const Color(0xD9060404),
                // A phone swipe rarely starts within Flutter's default 20dp
                // edge, so widen the grab strip without covering the screen.
                drawerEdgeDragWidth: wide ? null : 56,
                body: wide ? _desktop(model, constraints) : _compact(model),
              );
            },
          ),
          // The confirm-exit hint floats clear of the transport and the home
          // indicator. IgnorePointer keeps the second swipe from being eaten.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: IgnorePointer(
                child: Center(
                  child: MfExitHint(
                    visible: _exitHintVisible,
                    label: '再滑一次退出应用',
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Unwind one UI layer per back gesture. Modal routes (settings, sheets)
  /// are real Navigator routes and pop themselves before this is reached.
  void _handleBack(BuildContext context) {
    final model = context.read<AppModel>();
    final action = model.backActionFor(
      drawerOpen: _scaffoldKey.currentState?.isDrawerOpen ?? false,
    );
    switch (action) {
      case BackAction.closeDrawer:
        _scaffoldKey.currentState?.closeDrawer();
        break;
      case BackAction.exitApp:
        _requestExit(context);
        break;
      default:
        model.consumeBackAction(action);
        break;
    }
  }

  void _requestExit(BuildContext context) {
    final now = DateTime.now();
    final last = _lastBackAt;
    if (last == null || now.difference(last) >= const Duration(seconds: 2)) {
      _lastBackAt = now;
      setState(() => _exitHintVisible = true);
      Future<void>.delayed(const Duration(seconds: 2), () {
        if (mounted) setState(() => _exitHintVisible = false);
      });
      return;
    }
    // Arm the pop first: on the next frame PopScope sees canPop: true and
    // lets the platform finish the ability/activity instead of swallowing it.
    setState(() => _exitArmed = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) SystemNavigator.pop();
    });
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _exitArmed = false);
    });
  }

  void _surfaceError(AppModel model) {
    final error = model.error;
    if (error == null || error == _shownError) return;
    _shownError = error;
    // Transient failures (a dead file being skipped, a momentary network
    // hiccup) used to pop a dark snackbar that vanished after three seconds
    // — more noise than signal. They now go to the debug console only.
    // consumeError() notifies listeners, which must not happen while the
    // widget tree is mid-build — hence the post-frame hop.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      debugPrint('[MusicFly] $error');
      model.consumeError();
    });
  }

  /// The player page owns its own transport, so the shell hides the bottom
  /// bar and the tab bar while it is open instead of stacking two of them.
  bool _showingPlayer(AppModel model) =>
      model.nowPlayingVisible && model.currentTrack != null;

  Widget _desktop(AppModel model, BoxConstraints constraints) {
    if (_showingPlayer(model)) {
      return const NowPlayingPage();
    }
    // The queue docks beside the library, not over it: the Expanded pane
    // gives up its width, so browsing and editing the queue work together
    // with no modal scrim. It deliberately stops above the transport —
    // letting it take a full-height column would squeeze the desktop player
    // bar down to ~390px and overflow its fixed-width control row.
    final panelWidth = (constraints.maxWidth * 0.28).clamp(300.0, 360.0);
    return SafeArea(
      child: Row(
        children: [
          _Sidebar(model: model),
          const VerticalDivider(width: 1, thickness: 1, color: Mf.border),
          Expanded(
            child: Column(
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Stack(
                          children: [
                            const Positioned.fill(child: BrowseView()),
                            if (model.lyricsVisible)
                              const Positioned.fill(child: LyricsPanel()),
                          ],
                        ),
                      ),
                      if (model.queuePanelVisible) ...[
                        const VerticalDivider(
                          width: 1,
                          thickness: 1,
                          color: Mf.border,
                        ),
                        SizedBox(
                          width: panelWidth,
                          child: const QueueSheet(docked: true),
                        ),
                      ],
                    ],
                  ),
                ),
                PlayerBar(wide: true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _compact(AppModel model) {
    if (_showingPlayer(model)) {
      return const NowPlayingPage();
    }
    // Without an AppBar the Scaffold body reaches under the status bar, so on
    // notched phones the page title collided with the system clock. SafeArea
    // also lifts the player bar above the home indicator.
    return SafeArea(
      child: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                const Positioned.fill(child: BrowseView()),
                if (model.lyricsVisible)
                  const Positioned.fill(child: LyricsPanel()),
              ],
            ),
          ),
          PlayerBar(wide: false),
        ],
      ),
    );
  }
}

/// The desktop rail on a phone: opened by an edge swipe or the toolbar's menu
/// button, with the same logo, section list and account footer.
class _MobileDrawer extends StatelessWidget {
  const _MobileDrawer();

  @override
  Widget build(BuildContext context) {
    return Drawer(
      width: min(292.0, MediaQuery.sizeOf(context).width - 56),
      backgroundColor: Mf.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(14)),
      ),
      child: SafeArea(
        right: false,
        child: _Sidebar(
          model: context.watch<AppModel>(),
          width: null,
          roomy: true,
          onNavigate: () => Scaffold.maybeOf(context)?.closeDrawer(),
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.model,
    this.width = 208,
    this.roomy = false,
    this.onNavigate,
  });

  final AppModel model;
  final double? width;
  final bool roomy;

  /// The drawer closes itself after a section is picked.
  final VoidCallback? onNavigate;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      color: Mf.surface,
      padding: EdgeInsets.fromLTRB(
        roomy ? 18 : 14,
        roomy ? 24 : 18,
        roomy ? 18 : 14,
        roomy ? 20 : 14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(left: 6, bottom: roomy ? 24 : 20),
            child: Row(
              children: [
                ClipOval(
                  child: Image.asset(
                    'assets/logo.png',
                    width: roomy ? 34 : 30,
                    height: roomy ? 34 : 30,
                    filterQuality: FilterQuality.high,
                  ),
                ),
                const SizedBox(width: 9),
                Text(
                  '乐记',
                  style: TextStyle(
                    color: Mf.text,
                    fontSize: roomy ? 16 : 14,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
          ),
          // The section list scrolls when the window is too short (phone
          // landscape), while the logo and account chip stay pinned.
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final section in Section.values)
                    _NavItem(
                      section: section,
                      selected:
                          model.section == section && model.detail == null,
                      roomy: roomy,
                      onTap: () {
                        // A section picked from the drawer returns to the
                        // library, even if the full-screen player was open.
                        model.closeNowPlaying();
                        model.select(section);
                        onNavigate?.call();
                      },
                    ),
                ],
              ),
            ),
          ),
          // The whole account chip opens the settings page (server status,
          // switch server, sign out); the old inline logout icon moved there.
          Tooltip(
            message: '账号与设置',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _openSettings(context),
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Mf.surfaceAlt,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      AvatarLetter(username: model.session?.username ?? ''),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          model.session?.username ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Mf.textSoft,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 17,
                        color: Mf.muted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openSettings(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SettingsPage()));
  }
}

/// Circular avatar showing the first character of the username, in the same
/// clay gradient as the primary buttons.
class AvatarLetter extends StatelessWidget {
  const AvatarLetter({super.key, required this.username});

  final String username;

  @override
  Widget build(BuildContext context) {
    final letter = username.characters.isEmpty
        ? '?'
        : username.characters.first.toUpperCase();
    return Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Mf.accentHover, Mf.accent],
        ),
      ),
      child: Text(
        letter,
        style: const TextStyle(
          color: Mf.cream,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          height: 1,
        ),
      ),
    );
  }
}

class _NavItem extends StatefulWidget {
  const _NavItem({
    required this.section,
    required this.selected,
    required this.onTap,
    this.roomy = false,
  });

  final Section section;
  final bool selected;
  final VoidCallback onTap;
  final bool roomy;

  @override
  State<_NavItem> createState() => _NavItemState();
}

/// The rail and the phone drawer share the same glyph per section.
IconData _sectionIcon(Section section) => switch (section) {
  Section.home => Icons.home_outlined,
  Section.tracks => Icons.library_music_outlined,
  Section.albums => Icons.album_outlined,
  Section.artists => Icons.person_outline,
  Section.playlists => Icons.queue_music_outlined,
  Section.favorites => Icons.favorite_border,
};

class _NavItemState extends State<_NavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final color = selected ? Mf.accent : (_hovered ? Mf.text : Mf.muted);
    return Semantics(
      button: true,
      selected: selected,
      label: widget.section.label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Container(
            margin: EdgeInsets.only(bottom: widget.roomy ? 6 : 3),
            padding: EdgeInsets.symmetric(
              horizontal: 10,
              vertical: widget.roomy ? 14 : 9,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? Mf.accentWash
                  : (_hovered ? Mf.rowHoverSoft : Mf.transparent),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Row(
              children: [
                Icon(
                  _sectionIcon(widget.section),
                  size: widget.roomy ? 20 : 17,
                  color: color,
                ),
                SizedBox(width: widget.roomy ? 14 : 10),
                Text(
                  widget.section.label,
                  style: TextStyle(
                    color: color,
                    fontSize: widget.roomy ? 15 : 13,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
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
