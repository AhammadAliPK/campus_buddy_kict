import 'package:flutter/material.dart';                         // loads Flutter widgets
import 'package:campus_buddy_kict/models/news_item.dart';       // so this file knows what NewsItem looks like
import 'package:campus_buddy_kict/services/news_service.dart';  // so this file can ask the server for news

class NewsScreen extends StatefulWidget {                       // Stateful = list can be loaded again
  const NewsScreen({super.key});                                // the constructor. home_screen.dart uses it

  @override
  State<NewsScreen> createState() => _NewsScreenState();        // connect to the State class below
}

class _NewsScreenState extends State<NewsScreen> {              // holds what can change
  final _service = NewsService();                               // the helper that talks to your server
  late Future<List<NewsItem>> _future;                          // the news that is on its way. late = filled in initState

  @override
  void initState() {                                            // runs once, when the screen opens
    super.initState();                                          // Flutter's own setup first
    _future = _service.list();                                  // ask the server for the news straight away
  }

  void _reload() => setState(() { _future = _service.list(); }); // ask the server again and redraw. Use { } here, not =>, because => would hand the Future to setState and cause an error

  Future<void> _openComposer() async {                          // Step 16: opens the "Post campus news" pop-up
    final posted = await showDialog<bool>(                      // open it and WAIT for its answer (true = posted, null = cancelled)
      context: context,                                         // show it on top of this screen
      builder: (_) => const NewsComposerDialog(),               // the pop-up to show (the class further down)
    );
    if (posted == true) _reload();                              // something was posted → load the list again. WITHOUT this: your new post doesn't show
  }

  @override
  Widget build(BuildContext context) {                          // Step 10: draws the screen
    return Scaffold(                                            // the basic page
      appBar: AppBar(                                           // the top bar
        title: const Text('Campus news'),                       // its title
        actions: [                                              // buttons on the right
          IconButton(icon: const Icon(Icons.refresh), onPressed: _reload), // tap ↻ to load again
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(      // Step 16: a round button with an icon AND a word
        onPressed: _openComposer,                               // tap → open the pop-up
        icon: const Icon(Icons.post_add),                       // the icon
        label: const Text('Post'),                              // the word
      ),
      body: FutureBuilder<List<NewsItem>>(                      // draws something different while waiting, on error, and when done
        future: _future,                                        // the request to watch
        builder: (context, snapshot) {                          // runs when the request changes. snapshot = its latest state
          if (snapshot.connectionState != ConnectionState.done) { // not finished yet?
            return const Center(child: CircularProgressIndicator()); // show a spinner
          }
          if (snapshot.hasError) {                              // did it fail?
            return Center(child: Column(                        // show a message in the middle
              mainAxisAlignment: MainAxisAlignment.center,      // centre it up and down
              children: [                                       // the message parts
                const Text('API unreachable.'),                 // what went wrong
                const Text('Is json-server running? Same Wi-Fi?'), // what to check
                FilledButton(onPressed: _reload, child: const Text('Retry')), // a button to try again
              ],
            ));
          }
          final items = snapshot.data!;                         // Step 11: the news list. ! = it surely exists, because we passed both checks above
          return RefreshIndicator(                              // lets you pull down to refresh
            onRefresh: () async { _reload(); await _future; },  // load again, and wait until it's done
            child: ListView(                                    // a scrolling list
              padding: const EdgeInsets.all(8),                 // a little space around it
              children: [                                       // the cards
                for (final n in items)                          // make one card for each news item, called n
                  Card(                                         // a white box with a shadow
                    child: ListTile(                            // ListTile = icon on the left, text on the right
                      leading: const Icon(Icons.campaign_outlined), // a loudspeaker icon
                      title: Text(n.title),                     // the news title
                      subtitle: Text('${n.author} · '           // who posted it…
                          '${n.createdAt.day}/${n.createdAt.month}\n${n.body}', // …the date as day/month, then the body on a new line
                          maxLines: 3, overflow: TextOverflow.ellipsis), // three lines at most, then …
                      isThreeLine: true,                        // make the card tall enough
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

class NewsComposerDialog extends StatefulWidget {               // Step 12: the pop-up form for writing news
  const NewsComposerDialog({super.key});                        // its constructor

  @override
  State<NewsComposerDialog> createState() => _NewsComposerDialogState(); // connect to the State class below
}

class _NewsComposerDialogState extends State<NewsComposerDialog> { // holds the form's data
  final _formKey = GlobalKey<FormState>();                      // the remote control for the Form
  final _title = TextEditingController();                       // the text in the Title box
  final _body = TextEditingController();                        // the text in the Body box
  final _author = TextEditingController();                      // the text in the Author box
  bool _busy = false;                                           // true = waiting for the server

  @override
  void dispose() {                                              // runs when the pop-up closes
    _title.dispose(); _body.dispose(); _author.dispose();       // free the three controllers
    super.dispose();                                            // Flutter's own cleanup, always last
  }

  Future<void> _post() async {                                  // Step 13: runs when you tap Post
    if (!_formKey.currentState!.validate()) return;             // Title or Body empty? Show the error and stop
    setState(() => _busy = true);                               // button off + spinner. WITHOUT this: a double tap posts twice
    try {                                                       // try, because the server may be off
      await NewsService().add(NewsItem(                         // send a new item to the server and wait
        id: 0,                                                  // just a filler. The server chooses the real id
        title: _title.text.trim(),                              // the title, without extra spaces
        body: _body.text.trim(),                                // the body, without extra spaces
        author: _author.text.trim(),                            // the author, without extra spaces
        createdAt: DateTime.now(),                              // the time now
      ));
      if (mounted) Navigator.pop(context, true);                // worked → close the pop-up and answer true = "posted!"
    } catch (_) {                                               // failed, for any reason
      if (mounted) {                                            // only if the pop-up is still open
        ScaffoldMessenger.of(context).showSnackBar(             // show a message at the bottom
            const SnackBar(content: Text('Could not post — API on?'))); // a plain sentence, not a code
        setState(() => _busy = false);                          // turn the button back on, so you can try again
      }
    }
  }

  @override
  Widget build(BuildContext context) {                          // Step 14: draws the pop-up
    return AlertDialog(                                         // a pop-up box
      title: const Text('Post campus news'),                    // its title
      content: Form(                                            // groups the boxes so they're checked together
        key: _formKey,                                          // links the Form to the remote control
        child: SingleChildScrollView(                           // lets it scroll when the keyboard is open
          child: Column(mainAxisSize: MainAxisSize.min, children: [ // min = only as tall as needed. WITHOUT this: the pop-up is much too tall
            TextFormField(controller: _title,                   // the Title box
                decoration: const InputDecoration(labelText: 'Title'), // its label
                validator: (v) =>                               // its rule
                    (v?.trim().isEmpty ?? true) ? 'Required' : null), // empty → error
            TextFormField(controller: _body, maxLines: 4,       // the Body box, 4 lines tall
                decoration: const InputDecoration(labelText: 'Body'), // its label
                validator: (v) =>                               // its rule
                    (v?.trim().isEmpty ?? true) ? 'Required' : null), // empty → error
            TextFormField(controller: _author,                  // Step 15: the Author box. No rule, so it can be empty
                decoration:                                     // how it looks
                    const InputDecoration(labelText: 'Author (kulliyyah)')), // its label
          ]),
        ),
      ),
      actions: [                                                // the buttons at the bottom of the pop-up
        TextButton(                                             // Cancel
            onPressed: () => Navigator.pop(context),            // close with no answer, so nothing reloads
            child: const Text('Cancel')),                       // its word
        FilledButton(                                           // Post
            onPressed: _busy ? null : _post,                    // waiting → can't be tapped. Otherwise run _post
            child: _busy                                        // waiting?
                ? const SizedBox(width: 18, height: 18,         // yes → a small box…
                    child: CircularProgressIndicator(strokeWidth: 2)) // …with a spinner
                : const Text('Post')),                          // no → the word Post
      ],
    );
  }
}