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

  test('full-screen player unwinds before hidden detail or search layers', () {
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

  test('search result layers unwind before lyrics and queue panels', () {
    expect(
      resolve(homeSearching: true, searching: true, lyricsVisible: true),
      BackAction.exitHomeSearch,
    );
    expect(
      resolve(searching: true, lyricsVisible: true, detailOpen: true),
      BackAction.exitSearch,
    );
  });

  test('lyrics and queue panels close before the detail drill-down', () {
    expect(resolve(lyricsVisible: true, detailOpen: true), BackAction.hideLyrics);
    expect(
      resolve(queuePanelVisible: true, detailOpen: true),
      BackAction.closeQueuePanel,
    );
  });

  test('detail drill-down is the last in-app layer', () {
    expect(resolve(detailOpen: true), BackAction.backDetail);
  });
}
