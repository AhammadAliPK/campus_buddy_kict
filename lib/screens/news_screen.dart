import 'package:flutter/material.dart';
import 'package:campus_buddy_kict/models/news_item.dart';
import 'package:campus_buddy_kict/services/news_service.dart';

// Week 13 Steps 9-11 + 16: the list, read from our own server.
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

  // braces, not =>: setState's callback must not return the Future
  void _reload() => setState(() {
    _future = _service.list();
  });

  Future<void> _refresh() async {
    _reload();
    try {
      await _future;
    } catch (_) {
      // the FutureBuilder below already shows the error
    }
  }

  // Step 16: the dialog answers true when something was posted
  Future<void> _openComposer() async {
    final posted = await showDialog<bool>(
      context: context,
      builder: (_) => const NewsComposerDialog(),
    );
    if (posted == true && mounted) _reload();
  }

  // <- ADD (Week 13 HW 1): long-press -> confirm -> DELETE -> reload
  Future<void> _confirmDelete(NewsItem n) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this news?'),
        content: Text('"${n.title}" will be deleted for everyone.'),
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
    if (confirmed != true) return; // Cancel, or a tap outside the dialog
    try {
      await _service.delete(n.id);
      if (mounted) _reload();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not delete — API on?')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus news'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: _reload,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openComposer,
        icon: const Icon(Icons.post_add),
        label: const Text('Post'),
      ),
      body: FutureBuilder<List<NewsItem>>(
        future: _future,
        builder: (context, snapshot) {
          // Step 10. !hasData: while refreshing, keep showing the old list
          // (pull-to-refresh already draws its own spinner)
          if (snapshot.connectionState != ConnectionState.done &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('API unreachable.'),
                  const Text('Is json-server running? Same Wi-Fi?'),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: _reload, child: const Text('Retry')),
                ],
              ),
            );
          }
          // Step 11
          final items = snapshot.data!;
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              // a short or empty list can still be pulled down (HW 2)
              physics: const AlwaysScrollableScrollPhysics(),
              // 88 at the bottom: the Post button must not cover the last card
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
              children: [
                if (items.isEmpty) _emptyState(), // <- ADD (Week 13 HW 2)
                for (final n in items) _card(n),
              ],
            ),
          );
        },
      ),
    );
  }

  // <- ADD (Week 13 HW 2): inside the ListView, so pull-to-refresh still works
  Widget _emptyState() {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 120, 24, 24),
      child: Column(
        children: [
          Icon(
            Icons.campaign_outlined,
            size: 64,
            color: theme.colorScheme.outline,
          ),
          const SizedBox(height: 12),
          Text('No news yet', style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          const Text(
            'Tap Post to share the first one, or pull down to refresh.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _card(NewsItem n) {
    final when = n.createdAt.toLocal();
    return Card(
      child: ListTile(
        leading: const Icon(Icons.campaign_outlined),
        title: Text(n.title),
        subtitle: Text(
          '${n.author} · ${when.day}/${when.month}\n${n.body}',
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        isThreeLine: true,
        onLongPress: () => _confirmDelete(n), // <- ADD (Week 13 HW 1)
      ),
    );
  }
}

// Week 13 Steps 12-15: the form that writes to the server.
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

  // Step 13
  Future<void> _post() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final author = _author.text.trim();
    try {
      await NewsService().add(
        NewsItem(
          id: 0, // the server assigns the real one
          title: _title.text.trim(),
          body: _body.text.trim(),
          author: author.isEmpty ? 'Anonymous' : author, // field is optional
          createdAt: DateTime.now(),
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not post — API on?')));
      setState(() => _busy = false);
    }
  }

  String? _required(String? v) =>
      (v?.trim().isEmpty ?? true) ? 'Required' : null;

  // Steps 14-15
  @override
  Widget build(BuildContext context) {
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
                validator: _required,
              ),
              TextFormField(
                controller: _body,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Body'),
                validator: _required,
              ),
              TextFormField(
                controller: _author,
                decoration: const InputDecoration(
                  labelText: 'Author (kulliyyah)',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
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
