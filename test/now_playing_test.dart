import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sora_player/data/models/song_model.dart';
import 'package:sora_player/data/repositories/audio_query_repository.dart';
import 'package:sora_player/logic/audio_player_notifier.dart';
import 'package:sora_player/logic/audio_settings_notifier.dart';
import 'package:sora_player/presentation/screens/add_to_playlist_screen.dart';
import 'package:sora_player/presentation/screens/file_info_screen.dart';
import 'package:sora_player/presentation/screens/library_screen.dart';
import 'package:sora_player/presentation/screens/now_playing_screen.dart';
import 'package:sora_player/presentation/screens/queue_screen.dart';
import 'package:sora_player/presentation/screens/recently_added_screen.dart';
import 'package:sora_player/presentation/screens/settings_screen.dart';
import 'package:sora_player/presentation/widgets/mini_player_widget.dart';
import 'package:sora_player/presentation/widgets/track_list_tile.dart';

const _sampleTrack1 = SoraSong(
  id: -1,
  title: 'Test Local Track',
  artist: 'Local Artist',
  album: 'Local Album',
  durationMs: 200000,
  extension: 'mp3',
  size: 4194304,
  data: '/storage/emulated/0/Music/Test Local Track.mp3',
);

const _sampleTrack2 = SoraSong(
  id: -3,
  title: 'Second Track',
  artist: 'Second Artist',
  album: 'Second Album',
  durationMs: 180000,
  extension: 'flac',
  size: 26214400,
  data: '/storage/emulated/0/Music/Second Track.flac',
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
    'NowPlayingScreen renders Crossfade/Queue controls and dismisses on swipe down',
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

      expect(find.text('Test Local Track'), findsOneWidget);
      expect(find.text('Local Artist'), findsOneWidget);
      expect(find.byIcon(LucideIcons.audioWaveform), findsOneWidget);
      expect(find.byIcon(LucideIcons.listEnd), findsOneWidget);

      // Toggle crossfade icon from Now Playing
      await tester.tap(find.byIcon(LucideIcons.audioWaveform));
      await tester.pump();

      // Swipe down to dismiss
      await tester.drag(find.byType(NowPlayingScreen), const Offset(0, 220));
      await tester.pumpAndSettle();

      expect(find.text('Test Local Track'), findsNothing);
      expect(find.text('Open'), findsOneWidget);
    },
  );

  testWidgets(
    'TrackListTile does not render MP3/FLAC audio format badge and opens Track Options sheet',
    (tester) async {
      const song = SoraSong(
        id: -2,
        title: 'Clean Song',
        artist: 'Clean Artist',
        album: 'Clean Album',
        durationMs: 120000,
        extension: 'mp3',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            audioPlayerProvider.overrideWith((ref) => _FakePlayerNotifier()),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: TrackListTile(song: song, onTap: () {}),
            ),
          ),
        ),
      );

      expect(find.text('Clean Song'), findsOneWidget);
      expect(find.text('Clean Artist'), findsOneWidget);
      expect(find.text('MP3'), findsNothing);

      await tester.tap(find.byIcon(LucideIcons.ellipsis));
      await tester.pumpAndSettle();

      expect(find.text('Play Next'), findsOneWidget);
      expect(find.text('Add to Playlist'), findsOneWidget);
      expect(find.text('Add to Queue'), findsOneWidget);
      expect(find.text('View File Info'), findsOneWidget);
    },
  );

  testWidgets('Screens 08-13 render and Library navigation links work', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        audioPlayerProvider.overrideWith((ref) => _FakePlayerNotifier()),
        librarySongsProvider.overrideWith(
          (ref) => _FakeLibraryNotifier(AudioQueryRepository()),
        ),
      ],
    );
    addTearDown(container.dispose);

    // 01 -> 08 (See All) -> back -> 13 (Settings)
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: LibraryScreen()),
      ),
    );
    await tester.pump();
    expect(find.text('Library'), findsOneWidget);
    expect(find.byIcon(LucideIcons.settings), findsOneWidget);
    expect(find.text('See All'), findsOneWidget);

    await tester.tap(find.text('See All'));
    await tester.pumpAndSettle();
    expect(find.byType(RecentlyAddedScreen), findsOneWidget);
    expect(find.byIcon(LucideIcons.arrowUpDown), findsOneWidget);

    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    expect(find.byType(RecentlyAddedScreen), findsNothing);

    await tester.tap(find.byIcon(LucideIcons.settings));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('Crossfade'), findsOneWidget);
    expect(find.text('Gapless Playback'), findsOneWidget);

    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsNothing);

    // 10 — Add to Playlist
    await tester.pumpWidget(
      UncontrolledProviderScope(
        key: const ValueKey('scope_add_playlist'),
        container: container,
        child: const MaterialApp(
          home: AddToPlaylistScreen(song: _sampleTrack2),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Add to Playlist'), findsOneWidget);
    expect(find.text('Favorites'), findsOneWidget);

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
    expect(find.text('AUDIO PROPERTIES'), findsOneWidget);
    expect(find.text('Sample Rate'), findsOneWidget);
    expect(find.text('Bit Depth'), findsOneWidget);
    expect(find.text('Bitrate'), findsOneWidget);
    expect(find.text('1,165 kbps'), findsOneWidget);
    expect(find.text('FILE DETAILS'), findsOneWidget);
    expect(find.text('25.0 MB'), findsOneWidget);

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
    expect(find.text('Test Local Track'), findsOneWidget);
    expect(find.text('Second Track'), findsOneWidget);
  });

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

  test(
    'AudioSettingsNotifier toggles crossfade and gapless playback',
    () async {
      final notifier = AudioSettingsNotifier();
      expect(notifier.state.crossfadeEnabled, isFalse);
      expect(notifier.state.gaplessPlayback, isTrue);

      await notifier.setCrossfadeSeconds(8);
      expect(notifier.state.crossfadeEnabled, isTrue);
      expect(notifier.state.crossfadeSeconds, 8);

      await notifier.setGaplessPlayback(false);
      expect(notifier.state.gaplessPlayback, isFalse);
    },
  );
}
