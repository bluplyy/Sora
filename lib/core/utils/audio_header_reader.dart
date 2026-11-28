import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../data/models/song_model.dart';

class AudioFileTechnicalInfo {
  final String? sampleRateLabel;
  final String? bitDepthLabel;
  final String? bitrateLabel;

  const AudioFileTechnicalInfo({
    this.sampleRateLabel,
    this.bitDepthLabel,
    this.bitrateLabel,
  });
}

/// Computes average bitrate synchronously when size and duration are available.
String? computeAverageBitrateLabel(SoraSong song) {
  if (song.size == null || song.size! <= 0 || song.durationMs <= 0) {
    return null;
  }
  final seconds = song.durationMs / 1000.0;
  final kbps = ((song.size! * 8) / seconds / 1000.0).round();
  if (kbps <= 0) return null;
  return '${_formatThousands(kbps)} kbps';
}

/// Reads real sample rate, bit depth, and bitrate metadata from local audio file headers.
Future<AudioFileTechnicalInfo> readAudioFileTechnicalInfo(SoraSong song) async {
  int? sampleRateHz;
  int? bitDepth;
  int? bitrateKbps;

  if (!kIsWeb && song.data != null && song.data!.isNotEmpty) {
    try {
      final file = File(song.data!);
      if (await file.exists()) {
        final len = await file.length();
        final toRead = math.min(len, 65536);
        final raf = await file.open();
        Uint8List bytes;
        try {
          bytes = await raf.read(toRead);
        } finally {
          await raf.close();
        }

        final parsed = _parseHeaderBytes(bytes);
        sampleRateHz = parsed.$1;
        bitDepth = parsed.$2;
        bitrateKbps = parsed.$3;
      }
    } catch (_) {}
  }

  // Fallback average bitrate from exact file size & duration when container omits CBR header
  if (bitrateKbps == null && song.size != null && song.size! > 0 && song.durationMs > 0) {
    final seconds = song.durationMs / 1000.0;
    final kbps = ((song.size! * 8) / seconds / 1000.0).round();
    if (kbps > 0) bitrateKbps = kbps;
  }

  return AudioFileTechnicalInfo(
    sampleRateLabel: sampleRateHz != null
        ? '${(sampleRateHz / 1000.0).toStringAsFixed(1)} kHz'
        : null,
    bitDepthLabel: bitDepth != null ? '$bitDepth-bit' : null,
    bitrateLabel: bitrateKbps != null ? '${_formatThousands(bitrateKbps)} kbps' : null,
  );
}

(int?, int?, int?) _parseHeaderBytes(Uint8List b) {
  if (b.length < 16) return (null, null, null);

  // 1. FLAC: 'fLaC' followed by metadata blocks (block 0 = STREAMINFO)
  if (b[0] == 0x66 && b[1] == 0x4C && b[2] == 0x61 && b[3] == 0x43 && b.length >= 26) {
    final blockType = b[4] & 0x7F;
    if (blockType == 0) {
      // STREAMINFO payload starts at byte 8; sampleRate at payload+10 (bytes 18..20)
      final sampleRate = (b[18] << 12) | (b[19] << 4) | (b[20] >> 4);
      final bitDepth = (((b[20] & 0x01) << 4) | (b[21] >> 4)) + 1;
      return (
        sampleRate > 0 ? sampleRate : null,
        bitDepth > 0 ? bitDepth : null,
        null,
      );
    }
  }

  // 2. WAV: 'RIFF'....'WAVE'
  if (b[0] == 0x52 &&
      b[1] == 0x49 &&
      b[2] == 0x46 &&
      b[3] == 0x46 &&
      b[8] == 0x57 &&
      b[9] == 0x41 &&
      b[10] == 0x56 &&
      b[11] == 0x45) {
    int pos = 12;
    while (pos + 8 <= b.length) {
      final chunkId = String.fromCharCodes(b.sublist(pos, pos + 4));
      final chunkSize = b[pos + 4] |
          (b[pos + 5] << 8) |
          (b[pos + 6] << 16) |
          (b[pos + 7] << 24);
      if (chunkId == 'fmt ' && pos + 24 <= b.length) {
        final d = pos + 8;
        final sampleRate =
            b[d + 4] | (b[d + 5] << 8) | (b[d + 6] << 16) | (b[d + 7] << 24);
        final byteRate =
            b[d + 8] | (b[d + 9] << 8) | (b[d + 10] << 16) | (b[d + 11] << 24);
        final bps = b[d + 14] | (b[d + 15] << 8);
        final kbps = byteRate > 0 ? (byteRate * 8 / 1000).round() : null;
        return (
          sampleRate > 0 ? sampleRate : null,
          bps > 0 ? bps : null,
          kbps,
        );
      }
      if (chunkSize <= 0) break;
      pos += 8 + chunkSize + (chunkSize.isOdd ? 1 : 0);
    }
  }

  // 3. MP3: optional ID3v2 tag + MPEG frame header sync
  int offset = 0;
  if (b[0] == 0x49 && b[1] == 0x44 && b[2] == 0x33 && b.length >= 10) {
    final tagSize = ((b[6] & 0x7F) << 21) |
        ((b[7] & 0x7F) << 14) |
        ((b[8] & 0x7F) << 7) |
        (b[9] & 0x7F);
    offset = math.min(b.length, 10 + tagSize);
  }

  for (int i = offset; i + 4 <= b.length; i++) {
    if (b[i] == 0xFF && (b[i + 1] & 0xE0) == 0xE0) {
      final versionBits = (b[i + 1] >> 3) & 0x03;
      final layerBits = (b[i + 1] >> 1) & 0x03;
      final bitrateIdx = (b[i + 2] >> 4) & 0x0F;
      final sampleRateIdx = (b[i + 2] >> 2) & 0x03;
      if (versionBits == 1 || layerBits == 0 || bitrateIdx == 15 || sampleRateIdx == 3) {
        continue;
      }

      const mpeg1Rates = [44100, 48000, 32000];
      const mpeg2Rates = [22050, 24000, 16000];
      const mpeg25Rates = [11025, 12000, 8000];
      final sampleRate = versionBits == 3
          ? mpeg1Rates[sampleRateIdx]
          : versionBits == 2
              ? mpeg2Rates[sampleRateIdx]
              : mpeg25Rates[sampleRateIdx];

      int? kbps;
      if (versionBits == 3 && layerBits == 1 && bitrateIdx > 0) {
        const mpeg1L3Bitrates = [
          0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320,
        ];
        kbps = mpeg1L3Bitrates[bitrateIdx];
      }
      return (sampleRate, null, kbps);
    }
  }

  return (null, null, null);
}

String _formatThousands(int value) {
  final s = value.toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return buf.toString();
}
