import 'package:flutter_test/flutter_test.dart';
import 'package:musicfly/state/back_navigation.dart';

void main() {
  BackAction resolve({
    bool drawerOpen = false,
    bool playerOpen = false,
    bool homeSearching = false,
    bool searching = false,
    bool lyricsVisible = false,
    bool queuePanelVisible = false,
    bool detailOpen = false,
  }) =>
      resolveBackAction(BackUiState(
        drawerOpen: drawerOpen,
        playerOpen: playerOpen,
        homeSearching: homeSearching,
        searching: searching,
        lyricsVisible: lyricsVisible,
        queuePanelVisible: queuePanelVisible,
        detailOpen: detailOpen,
      ));

  test('empty state asks the shell to confirm exit', () {
    expect(resolve(), BackAction.exitApp);
  });

  test('drawer floats above the player and closes first', () {
    expect(
      resolve(drawerOpen: true, playerOpen: true, detailOpen: true),
      BackAction.closeDrawer,
    );
  });

  test('full-screen player unwinds before all content layers', () {
    expect(
      resolve(
        playerOpen: true,
        homeSearching: true,
        searching: true,
        detailOpen: true,
        lyricsVisible: true,
        queuePanelVisible: true,
      ),
      BackAction.closePlayer,
    );
  });

  test('overlay panels close before the pages underneath them', () {
    expect(
      resolve(lyricsVisible: true, homeSearching: true, detailOpen: true),
      BackAction.hideLyrics,
    );
    expect(
      resolve(queuePanelVisible: true, detailOpen: true),
      BackAction.closeQueuePanel,
    );
  });

  // Regression: home search stays active after drilling into an album, so a
  // back gesture must close the visible detail page instead of silently
  // clearing the hidden search state (which looked like the swipe did nothing).
  test('detail page unwinds before the search state it was opened from', () {
    expect(
      resolve(homeSearching: true, detailOpen: true),
      BackAction.backDetail,
    );
    expect(
      resolve(searching: true, detailOpen: true),
      BackAction.backDetail,
    );
    expect(
      resolve(homeSearching: true, searching: true, detailOpen: true),
      BackAction.backDetail,
    );
  });

  test('search state clears once no detail page is open', () {
    expect(
      resolve(homeSearching: true, searching: true),
      BackAction.exitHomeSearch,
    );
    expect(resolve(searching: true), BackAction.exitSearch);
  });
}
