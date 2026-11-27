import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sora_player/data/models/song_model.dart';
import 'package:sora_player/logic/audio_player_notifier.dart';
import 'package:sora_player/presentation/screens/now_playing_screen.dart';
import 'package:sora_player/presentation/widgets/track_list_tile.dart';

class _FakePlayerNotifier extends AudioPlayerNotifier {
  _FakePlayerNotifier() : super() {
    state = const AudioPlayerState(
      queue: [
        SoraSong(
          id: -1,
          title: 'Test Local Track',
          artist: 'Local Artist',
          album: 'Local Album',
          durationMs: 200000,
          extension: 'mp3',
        ),
      ],
      currentIndex: 0,
      isPlaying: true,
      position: Duration(seconds: 42),
      duration: Duration(seconds: 200),
    );
  }
}

void main() {
  testWidgets('NowPlayingScreen renders and dismisses on swipe down', (tester) async {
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

    // Swipe down to dismiss
    await tester.drag(find.byType(NowPlayingScreen), const Offset(0, 220));
    await tester.pumpAndSettle();

    expect(find.text('Test Local Track'), findsNothing);
    expect(find.text('Open'), findsOneWidget);
  });

  testWidgets('TrackListTile does not render MP3/FLAC audio format badge', (tester) async {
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
            body: TrackListTile(
              song: song,
              onTap: () {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('Clean Song'), findsOneWidget);
    expect(find.text('Clean Artist'), findsOneWidget);
    expect(find.text('MP3'), findsNothing);
  });
}
