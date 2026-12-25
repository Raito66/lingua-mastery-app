import 'package:flutter/material.dart';
import '../models/word.dart';
import '../models/word_book.dart';
import '../services/word_service.dart';

/// 單字庫：挑選並加入現成的單字本
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  static const _accent = Color(0xFF7C6AFA);
  static const _filters = {'ALL': '全部', 'JAPANESE': '🇯🇵 日文', 'ENGLISH': '🇺🇸 英文'};

  List<BuiltinBook> _books = [];
  Set<String> _addedKeys = {};
  String _filter = 'ALL';
  String? _addingKey;
  bool _loading = true;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = false; });
    try {
      final books = await WordService.getLibrary();
      if (!mounted) return;
      setState(() {
        _books = books;
        _addedKeys = {for (final b in books) if (b.added) b.key};
        _loading = false;
      });
    } catch (e) {
      debugPrint('[LibraryScreen._load] error: $e');
      if (mounted) setState(() { _loading = false; _error = true; });
    }
  }

  Future<void> _add(BuiltinBook book) async {
    setState(() => _addingKey = book.key);
    final ok = await WordService.addBuiltinBook(book.key);
    if (!mounted) return;
    setState(() {
      _addingKey = null;
      if (ok) _addedKeys.add(book.key);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? '已加入「${book.name}」' : '加入失敗，請稍後再試')),
    );
  }

  void _preview(BuiltinBook book) {
    final words = WordService.previewBuiltinBook(book.key);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF1A1A2E),
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.7,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Text('${book.name} 預覽',
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
            ),
            Expanded(
              child: FutureBuilder<List<BuiltinWord>>(
                future: words,
                builder: (_, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(
                        child: Text('預覽載入失敗，請稍後再試', style: TextStyle(color: Colors.white54)));
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator(color: _accent));
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    itemCount: snapshot.data!.length,
                    separatorBuilder: (_, __) => const Divider(color: Colors.white12, height: 1),
                    itemBuilder: (_, i) => _buildPreviewWord(snapshot.data![i], book.language),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewWord(BuiltinWord word, String language) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(word.word,
                    locale: wordLocale(language),
                    style: const TextStyle(color: Colors.white, fontSize: 15)),
                if (word.reading.isNotEmpty)
                  Text(word.reading,
                      locale: wordLocale(language),
                      style: const TextStyle(color: Colors.white38, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(word.translation,
                textAlign: TextAlign.right,
                style: const TextStyle(color: Colors.white70, fontSize: 13)),
          ),
        ],
      ),
    );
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
        title: const Text('單字庫',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: _accent));
    }
    if (_error) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('載入失敗，請重試', style: TextStyle(color: Colors.white54, fontSize: 14)),
            TextButton(
              onPressed: _load,
              child: const Text('重試', style: TextStyle(color: _accent)),
            ),
          ],
        ),
      );
    }
    final visible = _books.where((b) => _filter == 'ALL' || b.language == _filter);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        const Text('挑一本加入，就會變成你自己的單字本，可以自由增刪單字。每個單字都有例句和中文翻譯。',
            style: TextStyle(color: Colors.white54, fontSize: 13)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            for (final f in _filters.entries)
              ChoiceChip(
                label: Text(f.value),
                selected: _filter == f.key,
                showCheckmark: false,
                onSelected: (_) => setState(() => _filter = f.key),
                backgroundColor: const Color(0xFF1A1A2E),
                selectedColor: _accent,
                labelStyle: TextStyle(color: _filter == f.key ? Colors.white : Colors.white54, fontSize: 13),
              ),
          ],
        ),
        const SizedBox(height: 12),
        for (final book in visible) _buildCard(book),
        const SizedBox(height: 8),
        const Text('級別僅供參考。日檢與多益官方都沒有公布單字表，本 App 與主辦單位無關。',
            style: TextStyle(color: Colors.white38, fontSize: 11)),
      ],
    );
  }

  /// 出處與授權條款的網址，長按可複製
  void _showLinks(BuiltinBook book) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('來源與授權', style: TextStyle(color: Colors.white, fontSize: 18)),
        content: SingleChildScrollView(
          child: SelectableText.rich(
            TextSpan(children: [
              for (final l in book.links) ...[
                TextSpan(text: '${l.label}\n', style: const TextStyle(color: Colors.white)),
                TextSpan(text: '${l.url}\n\n', style: const TextStyle(color: Colors.white54, fontSize: 12)),
              ],
              const TextSpan(text: '長按網址可以複製', style: TextStyle(color: Colors.white38, fontSize: 11)),
            ]),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('關閉', style: TextStyle(color: Color(0xFFB3A8FF))),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(BuiltinBook book) {
    final added = _addedKeys.contains(book.key);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${book.language == 'JAPANESE' ? '🇯🇵' : '🇺🇸'} ${book.name}',
              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text('${book.wordCount} 個單字', style: const TextStyle(color: Colors.white38, fontSize: 12)),
          const SizedBox(height: 8),
          Text(book.description, style: const TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 4),
          Text('來源：${book.source}',
              style: const TextStyle(color: Colors.white38, fontSize: 11, height: 1.5)),
          const SizedBox(height: 8),
          // 字體放大時放不下就換行
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Wrap(
                  children: [
                    TextButton(
                      onPressed: () => _preview(book),
                      child: const Text('預覽單字', style: TextStyle(color: Color(0xFFB3A8FF))),
                    ),
                    if (book.links.isNotEmpty)
                      TextButton(
                        onPressed: () => _showLinks(book),
                        child: const Text('來源連結', style: TextStyle(color: Colors.white54)),
                      ),
                  ],
                ),
                if (added)
                  const Text('已加入 ✓', style: TextStyle(color: Color(0xFF69F0AE), fontSize: 14))
                else
                  ElevatedButton(
                    onPressed: _addingKey == null ? () => _add(book) : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _accent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(_addingKey == book.key ? '加入中...' : '加入'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
