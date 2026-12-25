import 'package:flutter/material.dart';
import '../models/creature.dart';
import '../models/word.dart';
import '../models/word_book.dart';
import '../services/word_service.dart';
import 'flashcard_screen.dart';

class CollectionScreen extends StatefulWidget {
  final WordBook book;

  const CollectionScreen({super.key, required this.book});

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  static const _stageColors = [
    Color(0xFF9E9E9E),
    Color(0xFFFFD54F),
    Color(0xFF69F0AE),
    Color(0xFFCE93D8),
  ];

  List<Word> _words = [];
  bool _loading = true;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() { _loading = true; _error = false; });
    try {
      final words = await WordService.getWords(widget.book.id);
      // 餓的排最前面，其次是養得最大的，蛋放最後
      int rank(Word w) => (w.creature.hungry ? 10 : 0) + w.creature.stage;
      // Dart 的 sort 不保證同分時的順序，自行分組以維持單字本原本的順序
      final groups = <int, List<Word>>{};
      for (final w in words) {
        groups.putIfAbsent(rank(w), () => []).add(w);
      }
      final ranks = groups.keys.toList()..sort((a, b) => b.compareTo(a));
      final sorted = [for (final r in ranks) ...groups[r]!];
      if (mounted) setState(() { _words = sorted; _loading = false; });
    } catch (e) {
      debugPrint('[CollectionScreen._load] error: $e');
      if (mounted) setState(() { _loading = false; _error = true; });
    }
  }

  Future<void> _feed() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FlashcardScreen(book: widget.book, isReviewMode: true, keepGoing: true),
      ),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white70),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          '${widget.book.name} 圖鑑',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF7C6AFA)));
    }
    if (_error) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('載入失敗，請重試', style: TextStyle(color: Colors.white54, fontSize: 14)),
            TextButton(
              onPressed: _load,
              child: const Text('重試', style: TextStyle(color: Color(0xFF7C6AFA))),
            ),
          ],
        ),
      );
    }
    if (_words.isEmpty) {
      return const Center(
        child: Text('🥚\n新增單字，就會得到一顆蛋',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white54, fontSize: 16, height: 2)),
      );
    }

    final hatched = _words.where((w) => w.creature.stage > 0).length;
    final hungry = _words.where((w) => w.creature.hungry).length;

    return Column(
      children: [
        Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 12), child: _buildSummary(hatched)),
        if (hungry > 0 || hatched < _words.length)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _feed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF7043),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(hungry > 0 ? '🍖 $hungry 隻餓了，去餵食' : '🥚 去孵蛋'),
              ),
            ),
          ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 130,
              mainAxisExtent: 124,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
            ),
            itemCount: _words.length,
            itemBuilder: (_, i) => _buildCard(_words[i]),
          ),
        ),
      ],
    );
  }

  Widget _buildSummary(int hatched) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('已孵化', style: TextStyle(color: Colors.white54, fontSize: 13)),
              Text('$hatched / ${_words.length}',
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: hatched / _words.length,
            minHeight: 6,
            borderRadius: BorderRadius.circular(4),
            backgroundColor: Colors.white12,
            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFFFD54F)),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var stage = 0; stage < Creature.stageNames.length; stage++)
                Expanded(
                  child: Column(
                    children: [
                      Text('${_words.where((w) => w.creature.stage == stage).length}',
                          style: TextStyle(color: _stageColors[stage], fontWeight: FontWeight.bold)),
                      Text(Creature.stageNames[stage],
                          style: const TextStyle(color: Colors.white54, fontSize: 12)),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCard(Word word) {
    final creature = word.creature;
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _stageColors[creature.stage].withAlpha(90)),
      ),
      child: Stack(
        children: [
          if (creature.hungry)
            const Positioned(top: 6, right: 8, child: Text('🍖', style: TextStyle(fontSize: 14))),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(creature.emoji, style: const TextStyle(fontSize: 36)),
                  const SizedBox(height: 4),
                  Text(word.word,
                      locale: wordLocale(word.language),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                  Text(word.translation,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white54, fontSize: 12)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
