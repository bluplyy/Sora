import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/sora_colors.dart';
import '../../core/utils/audio_header_reader.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/song_model.dart';
import '../widgets/artwork_box.dart';

/// 11 — File Info matching pen.dev (yHQD9)
class FileInfoScreen extends StatefulWidget {
  final SoraSong song;

  const FileInfoScreen({super.key, required this.song});

  @override
  State<FileInfoScreen> createState() => _FileInfoScreenState();
}

class _FileInfoScreenState extends State<FileInfoScreen> {
  AudioFileTechnicalInfo? _techInfo;

  @override
  void initState() {
    super.initState();
    _loadTechnicalInfo();
  }

  Future<void> _loadTechnicalInfo() async {
    final info = await readAudioFileTechnicalInfo(widget.song);
    if (mounted) {
      setState(() => _techInfo = info);
    }
  }

  @override
  Widget build(BuildContext context) {
    final song = widget.song;
    final extUpper = song.extension.trim().toUpperCase().replaceAll('.', '');
    final formatValue = extUpper.isEmpty ? song.audioFormatBadge : extUpper;
    final sizeText =
        song.size != null && song.size! > 0 ? formatBytes(song.size!) : '—';
    final locationText = song.folderPath.endsWith('/')
        ? song.folderPath
        : '${song.folderPath}/';

    return Scaffold(
      backgroundColor: SoraColors.bgPrimary,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
          children: [
            // Top Nav Bar: < Options | File Info
            SizedBox(
              height: 30,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Center(
                    child: Text(
                      'File Info',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: SoraColors.textPrimary,
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => Navigator.of(context).pop(),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            LucideIcons.chevronLeft,
                            size: 20,
                            color: SoraColors.accentPrimary,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Options',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: SoraColors.accentPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Track Summary Card
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: SoraColors.surfaceCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: SoraColors.divider, width: 1),
              ),
              child: Row(
                children: [
                  ArtworkBox(
                    song: song,
                    width: 56,
                    height: 56,
                    borderRadius: 10,
                    iconSize: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          song.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: SoraColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          song.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            color: SoraColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // AUDIO PROPERTIES
            const Text(
              'AUDIO PROPERTIES',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: SoraColors.textMuted,
              ),
            ),
            const SizedBox(height: 8),

            _InfoCard(
              rows: [
                _InfoRowData('Format', formatValue),
                _InfoRowData('Sample Rate', _techInfo?.sampleRateLabel ?? '—'),
                _InfoRowData('Bit Depth', _techInfo?.bitDepthLabel ?? '—'),
                _InfoRowData(
                  'Bitrate',
                  _techInfo?.bitrateLabel ??
                      computeAverageBitrateLabel(song) ??
                      '—',
                ),
              ],
            ),

            const SizedBox(height: 18),

            // FILE DETAILS
            const Text(
              'FILE DETAILS',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: SoraColors.textMuted,
              ),
            ),
            const SizedBox(height: 8),

            _InfoCard(
              rows: [
                _InfoRowData('File Name', song.fileName),
                _InfoRowData('File Size', sizeText),
                _InfoRowData('Duration', formatMilliseconds(song.durationMs)),
                _InfoRowData('Location', locationText),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRowData {
  final String label;
  final String value;

  const _InfoRowData(this.label, this.value);
}

class _InfoCard extends StatelessWidget {
  final List<_InfoRowData> rows;

  const _InfoCard({required this.rows});

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: SoraColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: SoraColors.divider, width: 1),
      ),
      child: Column(
        children: List.generate(rows.length, (i) {
          final row = rows[i];
          final isLast = i == rows.length - 1;
          return Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              border: !isLast
                  ? const Border(
                      bottom: BorderSide(color: SoraColors.divider, width: 1),
                    )
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  row.label,
                  style: const TextStyle(
                    fontSize: 14,
                    color: SoraColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 16),
                Flexible(
                  child: Text(
                    row.value,
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: SoraColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
