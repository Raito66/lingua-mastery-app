import 'dart:ui' show Locale;
import 'creature.dart';

/// 顯示單字用的語系；沒指定時，日文漢字會用中文字型顯示
Locale wordLocale(String language) =>
    Locale(language.toLowerCase() == 'japanese' ? 'ja' : 'en');

class Word {
  final String id;
  final String word;
  final String reading;           // 假名讀音（日文用）
  final String romaji;            // 羅馬字（日文用）
  final String translation;       // 中文翻譯
  final String example;           // 例句；從 API 來的只放原文，翻譯另放
  final String exampleTranslation;
  final String language;          // 'english' | 'japanese'
  final String level;             // 'beginner' | 'intermediate' | 'advanced'
  final int proficiencyLevel;     // 0=未學習 1=學習中 2=已熟悉 3=已精通
  final String apiLevel;          // 原始 API level 值，如 JLPT_N5、TOEIC_300
  final Creature creature;

  const Word({
    required this.id,
    required this.word,
    this.reading = '',
    this.romaji = '',
    required this.translation,
    required this.example,
    this.exampleTranslation = '',
    required this.language,
    required this.level,
    this.proficiencyLevel = 0,
    this.apiLevel = '',
    this.creature = const Creature(),
  });

  factory Word.fromJson(Map<String, dynamic> json, String language) {
    return Word(
      id: json['id'] as String,
      word: json['word'] as String,
      reading: (json['reading'] as String?) ?? '',
      romaji: (json['romaji'] as String?) ?? '',
      translation: json['translation'] as String,
      example: json['example'] as String,
      exampleTranslation: (json['exampleTranslation'] as String?) ?? '',
      language: language,
      level: json['level'] as String,
    );
  }

  // 從後端 API 解析
  factory Word.fromApiJson(Map<String, dynamic> json) {
    // 例句第一行是原文，換行後是中文翻譯（自己新增的例句可能沒有翻譯）
    final example = ((json['example'] as String?) ?? '').split('\n');
    return Word(
      id: json['id'].toString(),
      word: json['word'] as String,
      reading: (json['reading'] as String?) ?? '',
      romaji: '',
      translation: json['translation'] as String,
      example: example.first,
      exampleTranslation: example.skip(1).join('\n'),
      language: (json['language'] as String).toLowerCase(),
      level: _mapLevel(json['level'] as String? ?? ''),
      proficiencyLevel: (json['proficiencyLevel'] as int?) ?? 0,
      apiLevel: json['level'] as String? ?? '',
      creature: Creature.fromJson(json['creature'] as Map<String, dynamic>?),
    );
  }

  static String _mapLevel(String apiLevel) {
    switch (apiLevel) {
      case 'JLPT_N1': return 'advanced';
      case 'JLPT_N2': return 'intermediate';
      case 'TOEIC_900PLUS':
      case 'TOEIC_700_900': return 'advanced';
      case 'TOEIC_500_700': return 'intermediate';
      default: return 'beginner';
    }
  }
}
