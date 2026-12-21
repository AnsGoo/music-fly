/// System-back handling for the state-driven pages.
///
/// The app keeps a single Navigator route: the player, detail drill-downs and
/// search results are all switched by [AppModel] flags instead of being pushed
/// as routes. A platform back gesture therefore pops the root route and closes
/// the app unless we unwind those flags first. Keeping the priority order here
/// (as pure data) makes it testable without pumping the widget tree.
library;

/// One back gesture unwinds exactly one layer, innermost first.
enum BackAction {
  closeDrawer,
  closePlayer,
  exitHomeSearch,
  exitSearch,
  hideLyrics,
  closeQueuePanel,
  backDetail,
  exitApp,
}

/// Snapshot of the UI layers a back gesture can close.
class BackUiState {
  const BackUiState({
    this.drawerOpen = false,
    this.playerOpen = false,
    this.homeSearching = false,
    this.searching = false,
    this.lyricsVisible = false,
    this.queuePanelVisible = false,
    this.detailOpen = false,
  });

  final bool drawerOpen;
  final bool playerOpen;
  final bool homeSearching;
  final bool searching;
  final bool lyricsVisible;
  final bool queuePanelVisible;
  final bool detailOpen;
}

/// Unwind from the topmost visible layer down. The detail page covers the
/// whole browse pane, so it sits above the search state underneath it: opening
/// an album from home search leaves both flags set, and a back gesture must
/// close the album first (clearing the search first looked like a no-op).
BackAction resolveBackAction(BackUiState state) {
  if (state.drawerOpen) return BackAction.closeDrawer;
  if (state.playerOpen) return BackAction.closePlayer;
  if (state.lyricsVisible) return BackAction.hideLyrics;
  if (state.queuePanelVisible) return BackAction.closeQueuePanel;
  if (state.detailOpen) return BackAction.backDetail;
  if (state.homeSearching) return BackAction.exitHomeSearch;
  if (state.searching) return BackAction.exitSearch;
  return BackAction.exitApp;
}
