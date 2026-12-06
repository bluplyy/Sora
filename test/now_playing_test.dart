import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sora_player/data/models/song_model.dart';
import 'package:sora_player/data/repositories/audio_query_repository.dart';
import 'package:sora_player/logic/audio_player_notifier.dart';
import 'package:sora_player/presentation/screens/add_to_playlist_screen.dart';
import 'package:sora_player/presentation/screens/file_info_screen.dart';
import 'package:sora_player/presentation/screens/folders_screen.dart';
import 'package:sora_player/presentation/screens/library_screen.dart';
import 'package:sora_player/presentation/screens/main_navigation_screen.dart';
import 'package:sora_player/presentation/screens/now_playing_screen.dart';
import 'package:sora_player/presentation/screens/queue_screen.dart';
import 'package:sora_player/presentation/screens/recently_added_screen.dart';
import 'package:sora_player/presentation/widgets/bottom_nav_bar.dart';
import 'package:sora_player/presentation/widgets/liquid_glass_surface.dart';
import 'package:sora_player/presentation/widgets/mini_player_widget.dart';
import 'package:sora_player/presentation/widgets/track_list_tile.dart';

const _sampleTrack1 = SoraSong(
  id: -1,
  title: 'Starboy',
  artist: 'The Weeknd',
  album: 'Favorites',
  durationMs: 200000,
  extension: 'mp3',
  size: 4194304,
  data: '/storage/emulated/0/Music/Favorites/Starboy.mp3',
);

const _sampleTrack2 = SoraSong(
  id: -3,
  title: 'Second Track',
  artist: 'Second Artist',
  album: 'Favorites',
  durationMs: 180000,
  extension: 'flac',
  size: 26214400,
  data: '/storage/emulated/0/Music/Favorites/Second Track.flac',
);

List<SoraSong> _manyTracks() => List.generate(
  12,
  (i) => SoraSong(
    id: -(i + 10),
    title: 'Track ${i + 1}',
    artist: 'Artist ${i + 1}',
    album: 'Favorites',
    durationMs: 180000,
    data: '/storage/emulated/0/Music/Favorites/Track_${i + 1}.mp3',
  ),
);

class _FakePlayerNotifier extends AudioPlayerNotifier {
  _FakePlayerNotifier() : super() {
    state = const AudioPlayerState(
      queue: [_sampleTrack1, _sampleTrack2],
      currentIndex: 0,
      isPlaying: true,
      position: Duration(seconds: 42),
      duration: Duration(seconds: 200),
    );
  }

  @override
  Future<void> loadAndPlaySong(SoraSong song) async {}
}

class _ShuffleTestNotifier extends AudioPlayerNotifier {
  @override
  Future<void> loadAndPlaySong(SoraSong song) async {}
}

class _FakeLibraryNotifier extends LibraryNotifier {
  _FakeLibraryNotifier(super.repo);

  @override
  Future<void> scanLibrary() async {
    state = const AsyncValue.data([_sampleTrack1, _sampleTrack2]);
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'NowPlayingScreen hides Crossfade, renders Queue & Shuffle/Repeat, and dismisses on swipe down',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            audioPlayerProvider.overrideWith((ref) => _FakePlayerNotifier()),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        PageRouteBuilder(
                          opaque: false,
                          pageBuilder: (_, _, _) => const NowPlayingScreen(),
                        ),
                      );
                    },
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Starboy'), findsOneWidget);
      expect(find.text('The Weeknd'), findsOneWidget);
      expect(find.byIcon(LucideIcons.audioWaveform), findsNothing);
      expect(find.byIcon(LucideIcons.listEnd), findsOneWidget);

      await tester.drag(find.byType(NowPlayingScreen), const Offset(0, 220));
      await tester.pumpAndSettle();

      expect(find.text('Starboy'), findsNothing);
      expect(find.text('Open'), findsOneWidget);
    },
  );

  testWidgets(
    'TrackListTile opens Track Options on ... tap and enters multi-select on long press',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            audioPlayerProvider.overrideWith((ref) => _FakePlayerNotifier()),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: TrackListTile(song: _sampleTrack1, onTap: () {}),
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(LucideIcons.ellipsis));
      await tester.pumpAndSettle();
      expect(find.text('Play Next'), findsOneWidget);
      expect(find.text('Add to Queue'), findsOneWidget);
      Navigator.of(tester.element(find.text('Play Next'))).pop();
      await tester.pumpAndSettle();

      // Long press enters multi-select mode
      await tester.longPress(find.text('Starboy'));
      await tester.pumpAndSettle();
      expect(find.byIcon(LucideIcons.check), findsOneWidget);
    },
  );

  testWidgets(
    'Library & RecentlyAdded show song titles (not album Favorites) and no Settings button',
    (tester) async {
      final container = ProviderContainer(
        overrides: [
          audioPlayerProvider.overrideWith((ref) => _FakePlayerNotifier()),
          librarySongsProvider.overrideWith(
            (ref) => _FakeLibraryNotifier(AudioQueryRepository()),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: LibraryScreen()),
        ),
      );
      await tester.pump();
      expect(find.text('Library'), findsOneWidget);
      expect(find.byIcon(LucideIcons.settings), findsNothing);
      // Both carousel & All Tracks should show Starboy, never "Favorites"
      expect(find.text('Favorites'), findsNothing);
      expect(find.text('Starboy'), findsNWidgets(2));

      await tester.tap(find.text('See All'));
      await tester.pumpAndSettle();
      expect(find.byType(RecentlyAddedScreen), findsOneWidget);
      expect(find.text('Favorites'), findsNothing);
      expect(find.text('Starboy'), findsOneWidget);

      // 11 — File Info
      await tester.pumpWidget(
        UncontrolledProviderScope(
          key: const ValueKey('scope_file_info'),
          container: container,
          child: const MaterialApp(home: FileInfoScreen(song: _sampleTrack2)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('File Info'), findsOneWidget);
      expect(find.text('1,165 kbps'), findsOneWidget);

      // 12 — Queue
      await tester.pumpWidget(
        UncontrolledProviderScope(
          key: const ValueKey('scope_queue'),
          container: container,
          child: const MaterialApp(home: QueueScreen()),
        ),
      );
      await tester.pump();
      expect(find.text('Playing Next'), findsOneWidget);
      expect(find.text('Starboy'), findsOneWidget);
      expect(find.text('Second Track'), findsOneWidget);
    },
  );

  testWidgets(
    'FoldersScreen has no reload button and system back from /folders/Favorites returns to /folders',
    (tester) async {
      final container = ProviderContainer(
        overrides: [
          audioPlayerProvider.overrideWith((ref) => _FakePlayerNotifier()),
          librarySongsProvider.overrideWith(
            (ref) => _FakeLibraryNotifier(AudioQueryRepository()),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: FoldersScreen()),
        ),
      );
      await tester.pump();

      expect(find.byIcon(LucideIcons.folderSync), findsNothing);
      expect(find.text('Favorites'), findsOneWidget);

      // Navigate into /folders/Favorites
      await tester.tap(find.text('Favorites'));
      await tester.pumpAndSettle();
      expect(find.text('Folders'), findsNothing);
      expect(find.byIcon(LucideIcons.chevronLeft), findsOneWidget);

      // Simulate system Back button press
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Should return cleanly to /folders rather than popping the route
      expect(find.text('Folders'), findsOneWidget);
    },
  );

  testWidgets(
    'Multi-select songs via long press and batch add to chosen playlist',
    (tester) async {
      final container = ProviderContainer(
        overrides: [
          audioPlayerProvider.overrideWith((ref) => _FakePlayerNotifier()),
          librarySongsProvider.overrideWith(
            (ref) => _FakeLibraryNotifier(AudioQueryRepository()),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: MainNavigationScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Scroll down slightly so both tracks sit clearly above the dock
      await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -160));
      await tester.pumpAndSettle();

      // Long press first track in All Tracks
      await tester.longPress(find.byType(TrackListTile).first);
      await tester.pumpAndSettle();
      expect(find.text('1 selected'), findsOneWidget);
      expect(find.text('Add to Playlist'), findsOneWidget);

      // Tap second track to select both
      await tester.tap(find.byType(TrackListTile).at(1));
      await tester.pumpAndSettle();
      expect(find.text('2 selected'), findsOneWidget);

      // Open AddToPlaylistScreen
      await tester.tap(find.text('Add to Playlist'));
      await tester.pumpAndSettle();
      expect(find.byType(AddToPlaylistScreen), findsOneWidget);

      // Select Favorites and confirm Done
      await tester.tap(find.text('Favorites'));
      await tester.pump();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(
        container.read(playlistsProvider).first.songIds,
        containsAll([_sampleTrack1.id, _sampleTrack2.id]),
      );
      expect(container.read(songSelectionProvider), isEmpty);
    },
  );

  testWidgets(
    'MiniPlayerWidget expands upward with Queue Notification and opens QueueScreen on View',
    (tester) async {
      final container = ProviderContainer(
        overrides: [
          audioPlayerProvider.overrideWith((ref) => _FakePlayerNotifier()),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: MiniPlayerWidget(),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('View').hitTestable(), findsNothing);

      container
          .read(queueNotificationProvider.notifier)
          .show('Added Second Track to Queue');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Added Second Track to Queue'), findsOneWidget);
      expect(find.text('View').hitTestable(), findsOneWidget);

      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();
      expect(find.byType(QueueScreen), findsOneWidget);
    },
  );

  testWidgets(
    'SoraBottomNavBar uses LiquidGlassSurface without heavy blur and animates tab switches',
    (tester) async {
      int selected = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              return Scaffold(
                body: Align(
                  alignment: Alignment.bottomCenter,
                  child: SoraBottomNavBar(
                    currentIndex: selected,
                    onTap: (i) => setState(() => selected = i),
                  ),
                ),
              );
            },
          ),
        ),
      );

      final glasses = tester
          .widgetList<LiquidGlassSurface>(find.byType(LiquidGlassSurface))
          .toList();
      expect(glasses.length, 2);
      for (final glass in glasses) {
        expect(glass.blurSigma, 0);
        expect(glass.refraction, greaterThan(0));
      }

      // Search icon is separated without text label and larger than nav icons
      expect(find.text('Search'), findsNothing);
      final searchIcon = tester.widget<Icon>(find.byIcon(LucideIcons.search));
      expect(searchIcon.size, greaterThan(20));

      await tester.tap(find.text('Playlists'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 180));
      await tester.pumpAndSettle();
      expect(selected, 2);

      await tester.tap(find.byIcon(LucideIcons.search));
      await tester.pumpAndSettle();
      expect(selected, 3);
    },
  );

  test('Shuffle genuinely randomizes queue order instead of keeping sequential order', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final tracks = _manyTracks();
    final notifier = _ShuffleTestNotifier();

    await notifier.shuffleAndPlay(tracks);
    final shuffledTitles = notifier.state.queue.map((s) => s.title).toList();
    final originalTitles = tracks.map((s) => s.title).toList();

    expect(notifier.state.isShuffle, isTrue);
    expect(shuffledTitles.length, originalTitles.length);
    expect(shuffledTitles.toSet(), originalTitles.toSet());
    expect(shuffledTitles, isNot(equals(originalTitles)));

    // Turning shuffle off restores original sequential order
    notifier.toggleShuffle();
    expect(notifier.state.isShuffle, isFalse);
    expect(
      notifier.state.queue.map((s) => s.title).toList(),
      equals(originalTitles),
    );
  });
}
