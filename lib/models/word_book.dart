class WordBook {
  final int id;
  final String name;
  final String language;
  final int wordCount;

  const WordBook({
    required this.id,
    required this.name,
    required this.language,
    required this.wordCount,
  });

  factory WordBook.fromJson(Map<String, dynamic> json) {
    return WordBook(
      id: json['id'] as int,
      name: json['name'] as String,
      language: json['language'] as String,
      wordCount: json['wordCount'] as int,
    );
  }

  String get languageLabel => language == 'JAPANESE' ? '🇯🇵 日文' : '🇺🇸 英文';
}

/// 可一鍵加入的內建單字本；added 表示已經擁有
class BuiltinBook {
  final String key;
  final String name;
  final String language;
  final int wordCount;
  final String source;
  final bool added;

  const BuiltinBook({
    required this.key,
    required this.name,
    required this.language,
    required this.wordCount,
    required this.source,
    required this.added,
  });

  factory BuiltinBook.fromJson(Map<String, dynamic> json) {
    return BuiltinBook(
      key: json['key'] as String,
      name: json['name'] as String,
      language: json['language'] as String,
      wordCount: json['wordCount'] as int,
      source: json['source'] as String,
      added: json['added'] as bool,
    );
  }
}
