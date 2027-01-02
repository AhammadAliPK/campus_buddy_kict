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

  void _reload() => setState(() {
    _future = _service.list();
  });

  Future<void> _refresh() async {
    _reload();
    try {
      await _future;
    } catch (_) {
      // FutureBuilder shows the error state
    }
  }

  Future<void> _openComposer() async {
    final posted = await showDialog<bool>(
      context: context,
      builder: (_) => const NewsComposerDialog(),
    );
    if (posted == true && mounted) _reload();
  }

  Future<void> _delete(NewsItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this news?'),
        content: Text('"${item.title}" will be removed for everyone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _service.delete(item.id);
      if (mounted) _reload();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not delete — API on?')),
        );
      }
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
          final items = snapshot.data!;
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              // a short or empty list must still be pullable
              physics: const AlwaysScrollableScrollPhysics(),
              // bottom space keeps the last card clear of the Post button
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
              children: [
                if (items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 160),
                    child: Column(
                      children: [
                        Icon(Icons.campaign_outlined, size: 64),
                        SizedBox(height: 12),
                        Text('No campus news yet'),
                        Text('Tap Post to share the first one.'),
                      ],
                    ),
                  ),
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
                      onLongPress: () => _delete(n),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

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
  }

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
