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

/// 單字庫裡可一鍵加入的單字本；added 表示已經擁有
class BuiltinBook {
  final String key;
  final String name;
  final String language;
  final int wordCount;
  final String description;
  final String source;
  final List<({String label, String url})> links; // 出處與授權條款
  final bool added;

  const BuiltinBook({
    required this.key,
    required this.name,
    required this.language,
    required this.wordCount,
    required this.description,
    required this.source,
    required this.links,
    required this.added,
  });

  factory BuiltinBook.fromJson(Map<String, dynamic> json) {
    return BuiltinBook(
      key: json['key'] as String,
      name: json['name'] as String,
      language: json['language'] as String,
      wordCount: json['wordCount'] as int,
      description: (json['description'] as String?) ?? '',
      source: json['source'] as String,
      links: [
        for (final l in (json['links'] as List? ?? []))
          (label: l['label'] as String, url: l['url'] as String),
      ],
      added: json['added'] as bool,
    );
  }
}

/// 單字庫的預覽單字
class BuiltinWord {
  final String word;
  final String reading;
  final String translation;

  const BuiltinWord({required this.word, required this.reading, required this.translation});

  factory BuiltinWord.fromJson(Map<String, dynamic> json) {
    return BuiltinWord(
      word: json['word'] as String,
      reading: (json['reading'] as String?) ?? '',
      translation: json['translation'] as String,
    );
  }
}
