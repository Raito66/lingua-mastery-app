import 'dart:async';
import 'package:flutter/material.dart';
import '../models/word_book.dart';
import '../services/word_service.dart';
import 'flashcard_screen.dart';
import 'profile_screen.dart';

class ReviewScreen extends StatefulWidget {
  final WordBook book;

  const ReviewScreen({super.key, required this.book});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  int _dueCount = 0;
  int _newCount = 0;
  String? _todaySummary;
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
      final (detail, todaySummary) = await (
        WordService.getBookReviewDetail(widget.book.id),
        WordService.getTodaySummary(),
      ).wait;
      if (mounted) {
        setState(() {
          _dueCount = detail.$1;
          _newCount = detail.$2;
          _todaySummary = todaySummary;
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('[ReviewScreen._load] error: $e');
      if (mounted) setState(() { _loading = false; _error = true; });
    }
  }

  Future<void> _startReview({bool keepGoing = false}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FlashcardScreen(book: widget.book, isReviewMode: true, keepGoing: keepGoing),
      ),
    );
    if (mounted) unawaited(_load());
  }

  @override
  Widget build(BuildContext context) {
    final isJapanese = widget.book.language == 'JAPANESE';
    final total = _dueCount + _newCount;

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white70),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.book.name,
              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Text(
              isJapanese ? '🇯🇵 日文' : '🇺🇸 英文',
              style: const TextStyle(color: Colors.white38, fontSize: 12),
            ),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF7C6AFA)))
          : _error
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('⚠️', style: TextStyle(fontSize: 40)),
                      const SizedBox(height: 12),
                      const Text('載入失敗，請重試',
                          style: TextStyle(color: Colors.white54, fontSize: 14)),
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: _load,
                        child: const Text('重試', style: TextStyle(color: Color(0xFF7C6AFA))),
                      ),
                    ],
                  ),
                )
          : SafeArea(
              // 內容比畫面高（小螢幕）時可以捲動，否則撐滿畫面
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                        child: _buildContent(total),
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildContent(int total) {
    return Column(
      children: [
        const SizedBox(height: 16),
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: const Color(0xFF7C6AFA).withOpacity(0.15),
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF7C6AFA).withOpacity(0.3)),
          ),
          child: const Icon(Icons.repeat_rounded, color: Color(0xFF7C6AFA), size: 40),
        ),
        const SizedBox(height: 16),
        const Text(
          '今日複習',
          style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 32),
        if (widget.book.wordCount == 0) ...[
          const Spacer(),
          const Text('📚', style: TextStyle(fontSize: 64)),
          const SizedBox(height: 16),
          const Text('這本單字本還沒有單字',
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('新增單字後就可以開始背',
              style: TextStyle(color: Colors.white54, fontSize: 14)),
          const Spacer(),
        ] else if (total == 0) ...[
          const Spacer(),
          const Text('🎉', style: TextStyle(fontSize: 64)),
          const SizedBox(height: 16),
          const Text(
            '今日目標已完成！',
            style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            '可以休息，也可以繼續背新單字',
            style: TextStyle(color: Colors.white54, fontSize: 14),
          ),
          if (_todaySummary != null) ...[
            const SizedBox(height: 24),
            Text(_todaySummary!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF69F0AE), fontSize: 16, height: 1.6)),
          ],
          const Spacer(),
          _primaryButton('繼續背單字', () => _startReview(keepGoing: true)),
          TextButton(
            onPressed: () async {
              await Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen()));
              if (mounted) unawaited(_load());
            },
            child: const Text('調整每日目標', style: TextStyle(color: Colors.white54)),
          ),
        ] else ...[
          Row(
            children: [
              _statCard('到期複習', _dueCount, const Color(0xFF7C6AFA)),
              const SizedBox(width: 16),
              _statCard('新單字', _newCount, const Color(0xFF69F0AE)),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.04),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '共 $total 張待複習',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white54, fontSize: 13),
            ),
          ),
          const Spacer(),
          _primaryButton('開始複習', _startReview),
        ],
      ],
    );
  }

  Widget _primaryButton(String label, VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF7C6AFA),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
        child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _statCard(String label, int count, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 24),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(color: color, fontSize: 36, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(color: Colors.white54, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
