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

/// The drawer floats above the player, so it closes first; otherwise the
/// visible page (player) wins over the content hidden underneath it.
BackAction resolveBackAction(BackUiState state) {
  if (state.drawerOpen) return BackAction.closeDrawer;
  if (state.playerOpen) return BackAction.closePlayer;
  if (state.homeSearching) return BackAction.exitHomeSearch;
  if (state.searching) return BackAction.exitSearch;
  if (state.lyricsVisible) return BackAction.hideLyrics;
  if (state.queuePanelVisible) return BackAction.closeQueuePanel;
  if (state.detailOpen) return BackAction.backDetail;
  return BackAction.exitApp;
}
