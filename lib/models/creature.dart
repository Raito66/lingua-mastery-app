import 'word.dart';

/// 單字養成的生物，圖案由後端決定，Web 與 App 看到的是同一隻
class Creature {
  static const stageNames = ['蛋', '幼體', '成體', '傳說'];

  final String emoji;
  final int stage; // 0=蛋 1=幼體 2=成體 3=傳說
  final bool hungry; // 已到複習日

  const Creature({this.emoji = '🥚', this.stage = 0, this.hungry = false});

  factory Creature.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const Creature();
    return Creature(
      emoji: json['emoji'] as String,
      stage: json['stage'] as int,
      hungry: json['hungry'] as bool,
    );
  }

  String get stageName => stageNames[stage];
}

/// 餵食（複習作答）前後的生物
class FeedResult {
  final Creature before;
  final Creature after;

  const FeedResult(this.before, this.after);

  bool get evolved => after.stage > before.stage;

  String message(Word word, {required bool correct}) {
    if (evolved) {
      return '${word.word} ${before.stage == 0 ? '孵化' : '進化'}了！ ${before.emoji} → ${after.emoji}';
    }
    if (after.stage < before.stage) {
      return '${word.word} 退化了… ${before.emoji} → ${after.emoji}';
    }
    return correct
        ? '${after.emoji} ${word.word} 吃飽了'
        : '${after.emoji} ${word.word} 沒吃到，明天再試';
  }
}
