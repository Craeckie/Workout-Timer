// The two steps of "Import a backup" that touch files already on the device.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_another_workout_timer/utils/history_helper.dart';
import 'package:just_another_workout_timer/utils/storage_helper.dart';
import 'package:just_another_workout_timer/utils/workout.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

class _FakePathProvider extends PathProviderPlatform {
  _FakePathProvider(this.path);

  final String path;

  @override
  Future<String?> getExternalStoragePath() async => path;
}

void main() {
  late Directory dir;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('storage_test');
    PathProviderPlatform.instance = _FakePathProvider(dir.path);
  });

  tearDown(() => dir.deleteSync(recursive: true));

  test('deleteWorkout returns only after the file is gone', () async {
    final titles = [for (var i = 0; i < 50; i++) 'Workout $i'];
    for (final title in titles) {
      await writeWorkout(Workout(title: title));
    }

    for (final title in titles) {
      await deleteWorkout(title);
      // Overwrite writes the same files right away. Checked synchronously: an
      // async check would queue behind a delete nobody waited for.
      final file = File('${dir.path}/workouts/${title.replaceAll(' ', '_')}.json');
      expect(file.existsSync(), isFalse, reason: title);
    }
  });

  test('deleteWorkout ignores a workout without a file', () async {
    await deleteWorkout('never written');
  });

  test('imported history entries are stored in time order', () async {
    HistoryEntry entry(String title, int day) =>
        HistoryEntry(title: title, completedAt: DateTime(2026, 1, day));

    await addHistoryEntries([entry('last', 9)]);
    await addHistoryEntries([entry('older', 2), entry('middle', 5)]);

    final titles = [for (final e in await loadHistory()) e.title];
    // The home page takes the last entry to pick the next workout.
    expect(titles, ['older', 'middle', 'last']);
  });
}
