import 'package:flutter_test/flutter_test.dart';
import 'package:revox_music/main.dart';

void main() {
  test('track metadata is derived from the selected audio filename', () {
    final track = MusicTrack.fromPath('/music/Daft Punk - One More Time.mp3');
    expect(track.title, 'Daft Punk - One More Time');
    expect(track.path, '/music/Daft Punk - One More Time.mp3');
  });
}
