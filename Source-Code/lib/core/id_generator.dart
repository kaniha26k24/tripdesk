import 'dart:math';

abstract final class IdGenerator {
  static final Random _random = Random.secure();
  static int _counter = 0;

  static String generate() {
    _counter = (_counter + 1) & 0xffff;
    final timestamp = DateTime.now()
        .toUtc()
        .microsecondsSinceEpoch
        .toRadixString(16);
    final counter = _counter.toRadixString(16).padLeft(4, '0');
    final randomA = _random
        .nextInt(0x100000000)
        .toRadixString(16)
        .padLeft(8, '0');
    final randomB = _random
        .nextInt(0x100000000)
        .toRadixString(16)
        .padLeft(8, '0');
    return '$timestamp-$counter-$randomA-$randomB';
  }
}
