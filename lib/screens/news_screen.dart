// Week 13 Lab Steps 9-16 — Campus News screen: FutureBuilder list
// (Week 8 pattern) fed by our own server, plus a composer dialog
// that POSTs new items. Assignment 10: #1 long-press delete,
// #2 pull-to-refresh (below) + friendly empty state.
import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/news_item.dart';
import 'package:campus_buddy_kict/services/news_service.dart';

class NewsScreen extends StatefulWidget {
  const NewsScreen({super.key});
  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> {
  final _service = NewsService();
  late Future<List<NewsItem>> _future;
  @override
  void initState() {
    super.initState();
    _future = _service.list();
  }

  // Block body on purpose: setState's callback must return void.
  void _reload() {
    setState(() {
      _future = _service.list();
    });
  }

  // Step 16 (ADD): opens the composer; refreshes when it closes
  // having posted (dialog pops `true`).
  Future<void> _openComposer() async {
    // <- ADD
    final posted = await showDialog<bool>(
      context: context,
      builder: (_) => const NewsComposerDialog(),
    );
    if (posted == true) _reload();
  } // <- ADD

  // Assignment 10 #1 (ADD): long-press -> confirm -> DELETE -> reload.
  Future<void> _confirmDelete(NewsItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this news?'),
        content: Text('"${item.title}" will be removed from the server.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await _service.delete(item.id);
      _reload();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Could not delete — API on?')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus news'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _reload),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        // <- ADD (Step 16)
        onPressed: _openComposer,
        icon: const Icon(Icons.post_add),
        label: const Text('Post'),
      ), // <- ADD
      body: FutureBuilder<List<NewsItem>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('API unreachable.'),
                  const Text('Is json-server running? Same Wi-Fi?'),
                  FilledButton(onPressed: _reload, child: const Text('Retry')),
                ],
              ),
            );
          }
          final items = snapshot.data!; // <- ADD (Step 11)
          // Assignment 10 #2: friendly empty state — and it is still
          // pull-to-refreshable (AlwaysScrollableScrollPhysics).
          if (items.isEmpty) {
            return RefreshIndicator(
              onRefresh: () async {
                _reload();
                await _future;
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  Padding(
                    padding: EdgeInsets.only(top: 160),
                    child: Column(
                      children: [
                        Icon(Icons.campaign_outlined, size: 48),
                        SizedBox(height: 12),
                        Text(
                          'No news yet',
                          style: TextStyle(fontSize: 18),
                        ),
                        Text(
                          'Pull to refresh, or tap Post to\nshare the first item.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }
          return RefreshIndicator(
            // <- ADD (Step 11)
            onRefresh: () async {
              _reload();
              await _future;
            },
            child: ListView(
              physics:
                  const AlwaysScrollableScrollPhysics(), // Assignment 10 #2
              padding: const EdgeInsets.all(8),
              children: [
                for (final n in items)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.campaign_outlined),
                      title: Text(n.title),
                      subtitle: Text(
                        '${n.author} · '
                        '${n.createdAt.day}/${n.createdAt.month}\n${n.body}',
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      isThreeLine: true,
                      onLongPress: () => _confirmDelete(n), // Assignment 10 #1
                    ),
                  ),
              ],
            ),
          ); // <- ADD
        },
      ),
    );
  }
}

// Week 13 Lab Steps 12-15 (ADD) — the composer: Week 5 form in new
// clothes. Posts via NewsService.add(); pops `true` on success so
// the news screen reloads.
class NewsComposerDialog extends StatefulWidget {
  const NewsComposerDialog({super.key});
  @override
  State<NewsComposerDialog> createState() => _NewsComposerDialogState();
}

class _NewsComposerDialogState extends State<NewsComposerDialog> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _author = TextEditingController();
  bool _busy = false;
  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _author.dispose();
    super.dispose();
  }

  Future<void> _post() async {
    // <- ADD (Step 13)
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await NewsService().add(
        NewsItem(
          id: 0, // server assigns
          title: _title.text.trim(),
          body: _body.text.trim(),
          author: _author.text.trim(),
          createdAt: DateTime.now(),
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not post — API on?')),
        );
        setState(() => _busy = false);
      }
    }
  } // <- ADD

  @override
  Widget build(BuildContext context) {
    // <- UPDATE (Steps 14-15): the real dialog.
    return AlertDialog(
      title: const Text('Post campus news'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _title,
                decoration: const InputDecoration(labelText: 'Title'),
                validator: (v) =>
                    (v?.trim().isEmpty ?? true) ? 'Required' : null,
              ),
              TextFormField(
                controller: _body,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Body'),
                validator: (v) =>
                    (v?.trim().isEmpty ?? true) ? 'Required' : null,
              ),
              TextFormField(
                controller: _author, // <- ADD (Step 15)
                decoration: const InputDecoration(
                  labelText: 'Author (kulliyyah)',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        // <- ADD (Step 15)
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy ? null : _post,
          child: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Post'),
        ),
      ],
    );
  }
}
