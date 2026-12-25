import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../models/creature.dart';
import '../models/word.dart';
import '../models/word_book.dart';
import '../services/word_service.dart';
import '../widgets/flashcard_widget.dart';
import 'result_screen.dart';

class FlashcardScreen extends StatefulWidget {
  final WordBook book;
  final bool isReviewMode;

  const FlashcardScreen({super.key, required this.book, this.isReviewMode = false});

  @override
  State<FlashcardScreen> createState() => _FlashcardScreenState();
}

class _FlashcardScreenState extends State<FlashcardScreen> {
  List<Word> _words = [];
  int _currentIndex = 0;
  int _knownCount = 0;
  int _dontKnowCount = 0;
  bool _loading = true;

  final FlutterTts _tts = FlutterTts();
  bool _disposed = false;

  Future<void> _speak(String text) async {
    if (_disposed) return;
    await _tts.speak(text);
  }

  @override
  void dispose() {
    _disposed = true;
    _tts.stop();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _initTts().then((_) => _loadWords()).catchError((_) => _loadWords());
  }

  Future<void> _initTts() async {
    final lang = widget.book.language == 'JAPANESE' ? 'ja-JP' : 'en-US';
    await _tts.setLanguage(lang);
    await _tts.setSpeechRate(0.7);
    // 預熱 TTS 引擎，避免第一次播放聲音模糊
    await _tts.speak('.');
    await Future.delayed(const Duration(milliseconds: 300));
    await _tts.stop();
  }

  Future<void> _loadWords() async {
    final words = widget.isReviewMode
        ? await WordService.getReviewWords(widget.book.id)
        : await WordService.getStudyWords(widget.book.id);
    if (mounted) {
      setState(() {
        _words = words;
        _loading = false;
      });
      if (words.isNotEmpty) _speak(words[0].word);
    }
  }

  bool _processing = false;

  // 複習模式：送出後不等回應就換下一張，結果回來再顯示
  final List<Future<void>> _pendingFeeds = [];
  final List<String> _evolved = [];
  String _message = '';

  void _answer(bool known) {
    if (_processing) return;
    _processing = true;
    final word = _words[_currentIndex];
    final wordId = int.tryParse(word.id);
    if (wordId != null) {
      if (widget.isReviewMode) {
        _pendingFeeds.add(_feed(word, wordId, known));
      } else {
        WordService.submitResult(wordId, known).catchError((_) {});
      }
    }
    setState(() => known ? _knownCount++ : _dontKnowCount++);
    _nextCard();
  }

  Future<void> _feed(Word word, int wordId, bool known) async {
    try {
      final result = await WordService.submitReview(wordId, known);
      if (result == null) return;
      final message = result.message(word, correct: known);
      if (result.evolved) _evolved.add(message);
      if (mounted) setState(() => _message = message);
    } catch (e) {
      debugPrint('[FlashcardScreen._feed] error: $e'); // 進度丟失不中斷流程
    }
  }

  void _nextCard() {
    if (_currentIndex + 1 >= _words.length) {
      _finish();
    } else {
      setState(() {
        _currentIndex++;
        _processing = false;
      });
      _speak(_words[_currentIndex].word);
    }
  }

  Future<void> _finish() async {
    // 等最後幾題的結果，才能列出這次進化的生物；網路太慢就不等
    await Future.wait(_pendingFeeds)
        .timeout(const Duration(seconds: 3), onTimeout: () => []);
    // 等待期間使用者可能已按 X 離開，此時不能再換頁
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    final xpGained = _knownCount * 10;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ResultScreen(
          book: widget.book,
          language: widget.book.language.toLowerCase(),
          level: '',
          total: _words.length,
          knownCount: _knownCount,
          dontKnowCount: _dontKnowCount,
          xpGained: xpGained,
          evolved: _evolved,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Color(0xFF0D0D1A),
        body: Center(child: CircularProgressIndicator(color: Color(0xFF7C6AFA))),
      );
    }

    if (_words.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFF0D0D1A),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          leading: IconButton(
            icon: const Icon(Icons.close_rounded, color: Colors.white54),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: const Center(
          child: Text('這本單字本還沒有單字', style: TextStyle(color: Colors.white54)),
        ),
      );
    }

    final progress = (_currentIndex + 1) / _words.length;
    final langLabel = widget.book.language == 'JAPANESE' ? '🇯🇵 日文' : '🇺🇸 英文';

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: Colors.white54),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          '$langLabel  ${widget.book.name}',
          style: const TextStyle(color: Colors.white70, fontSize: 15),
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                '${_currentIndex + 1} / ${_words.length}',
                style: const TextStyle(color: Colors.white54, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.white12,
                  valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF7C6AFA)),
                  minHeight: 6,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('✓ $_knownCount',
                      style: const TextStyle(color: Color(0xFF69F0AE), fontSize: 13)),
                  Text('✗ $_dontKnowCount',
                      style: const TextStyle(color: Color(0xFFFF5252), fontSize: 13)),
                ],
              ),
            ),
            if (widget.isReviewMode)
              _buildCreature(_words[_currentIndex].creature)
            else
              const SizedBox(height: 20),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: FlashcardWidget(
                  key: ValueKey(_words[_currentIndex].id),
                  word: _words[_currentIndex],
                  onKnow: () => _answer(true),
                  onDontKnow: () => _answer(false),
                  onSpeak: () => _speak(_words[_currentIndex].word),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildCreature(Creature creature) {
    final caption = creature.stage == 0
        ? '會孵出什麼呢？'
        : '${creature.stageName}${creature.hungry ? ' · 🍖 餓了' : ''}';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Row(
        children: [
          Text(creature.emoji, style: const TextStyle(fontSize: 40)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(caption, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                Text(
                  _message,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Color(0xFFFFD54F), fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
