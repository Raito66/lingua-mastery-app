import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_mastery/models/creature.dart';
import 'package:lingua_mastery/models/word.dart';

Map<String, dynamic> _json({Map<String, dynamic>? creature}) => {
      'id': 1,
      'word': '猫',
      'translation': '貓',
      'language': 'JAPANESE',
      'proficiencyLevel': 1,
      if (creature != null) 'creature': creature,
    };

void main() {
  const egg = Creature();
  const chick = Creature(emoji: '🐣', stage: 1);
  const hen = Creature(emoji: '🐔', stage: 2);
  final word = Word.fromApiJson(_json());

  test('解析後端的生物狀態', () {
    final creature = Word.fromApiJson(
        _json(creature: {'emoji': '🐣', 'stage': 1, 'hungry': true})).creature;
    expect(creature.emoji, '🐣');
    expect(creature.stageName, '幼體');
    expect(creature.hungry, isTrue);
  });

  test('後端尚未提供生物時視為蛋', () {
    expect(word.creature.emoji, '🥚');
    expect(word.creature.stage, 0);
  });

  test('餵食訊息', () {
    expect(const FeedResult(egg, chick).message(word, correct: true), '猫 孵化了！ 🥚 → 🐣');
    expect(const FeedResult(chick, hen).message(word, correct: true), '猫 進化了！ 🐣 → 🐔');
    expect(const FeedResult(hen, chick).message(word, correct: false), '猫 退化了… 🐔 → 🐣');
    expect(const FeedResult(chick, chick).message(word, correct: true), '🐣 猫 吃飽了');
    expect(const FeedResult(chick, chick).message(word, correct: false), '🐣 猫 沒吃到，明天再試');
  });
}
