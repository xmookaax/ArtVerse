part of 'main.dart';

class Login extends StatefulWidget {
  final bool signup;
  const Login({super.key, this.signup = false});
  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final email = TextEditingController(),
      password = TextEditingController(),
      name = TextEditingController();
  bool busy = false, hide = true;
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    name.dispose();
    super.dispose();
  }

  Future<void> submit({bool google = false, bool reset = false}) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final address = email.text.trim();
      if (!google && !address.contains('@')) throw 'Enter your email address.';
      if (reset) {
        if (!lib.cloud) throw 'Password reset requires Firebase configuration.';
        await FirebaseAuth.instance.sendPasswordResetEmail(email: address);
        if (mounted) {
          message(context, 'Check your inbox for a password reset link.');
        }
        return;
      }
      if (!google && widget.signup && name.text.trim().isEmpty) {
        throw 'Enter your name.';
      }
      if (!google && password.text.length < 6) {
        throw 'Use at least six characters for your password.';
      }
      await lib.authenticate(
        address,
        password.text,
        widget.signup ? name.text.trim() : null,
        google: google,
      );
      if (mounted) visit(context);
    } catch (e) {
      if (mounted) {
        message(
          context,
          e is FirebaseAuthException
              ? e.message ?? e.code
              : e is String
              ? e
              : 'Sign-in could not be completed. Please retry.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext c) {
    final signup = widget.signup;
    return Scaffold(
      appBar: AppBar(title: brand()),
      body: SafeArea(
        child: bounded(
          ListView(
            padding: const EdgeInsets.all(24),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: picture(met.originals[45434]!, height: 130),
              ),
              gap,
              Text(
                signup ? 'Create an account' : 'Welcome back',
                style: display.copyWith(fontSize: 35),
              ),
              gap,
              if (signup) ...[
                TextField(
                  controller: name,
                  maxLength: 80,
                  decoration: const InputDecoration(labelText: 'Name'),
                ),
                gap,
              ],
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              gap,
              TextField(
                controller: password,
                obscureText: hide,
                onSubmitted: (_) => submit(),
                decoration: InputDecoration(
                  labelText: 'Password',
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => hide = !hide),
                    icon: Icon(
                      hide
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
              ),
              if (!signup)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => submit(reset: true),
                    child: const Text('Forgot password?'),
                  ),
                )
              else
                gap,
              FilledButton(
                onPressed: busy ? null : () => submit(),
                child: Text(
                  busy
                      ? 'Please wait…'
                      : signup
                      ? 'Sign up'
                      : 'Log in',
                ),
              ),
              gap,
              if (!signup)
                OutlinedButton(
                  onPressed: busy ? null : () => submit(google: true),
                  child: const Text('Continue with Google'),
                ),
              TextButton(
                onPressed: busy
                    ? null
                    : () {
                        if (signup) {
                          Navigator.pop(c);
                        } else {
                          push(c, const Login(signup: true));
                        }
                      },
                child: Text(
                  signup ? 'Already registered? Log in' : 'Create an account',
                ),
              ),
              if (!signup) ...[
                if (!lib.cloud)
                  const Text(
                    'Cloud sign-in isn’t connected. Guest collections stay on this device.',
                    textAlign: TextAlign.center,
                  ),
                TextButton(
                  onPressed: busy ? null : () => visit(c),
                  child: const Text('Explore as guest'),
                ),
              ],
            ],
          ),
          width: 480,
        ),
      ),
    );
  }
}

Future<void> createShelf(BuildContext c, [Work? work]) async {
  String name = '';
  final result = await showDialog<String>(
    context: c,
    builder: (ctx) => AlertDialog(
      title: const Text('New collection'),
      content: TextField(
        autofocus: true,
        maxLength: 60,
        onChanged: (v) => name = v.trim(),
        decoration: const InputDecoration(labelText: 'Collection name'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (name.isNotEmpty) Navigator.pop(ctx, name);
          },
          child: const Text('Create'),
        ),
      ],
    ),
  );
  if (result != null) {
    if (lib.shelves.values.any(
      (s) => s.name.toLowerCase() == result.toLowerCase(),
    )) {
      if (c.mounted) message(c, 'That collection already exists.');
      return;
    }
    lib.create(result, work?.id);
    if (c.mounted) {
      message(c, work == null ? 'Collection created' : 'Saved to $result');
    }
  }
}

void saveSheet(BuildContext c, Work w) => showModalBottomSheet(
  context: c,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (ctx) => SafeArea(
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(ctx).height * .65,
      ),
      child: ListView(
        shrinkWrap: true,
        children: [
          Padding(
            padding: pad,
            child: Text(
              'Save to collection',
              style: display.copyWith(fontSize: 26),
            ),
          ),
          gap,
          ListTile(
            leading: const Icon(Icons.add),
            title: const Text('New collection'),
            onTap: () {
              Navigator.pop(ctx);
              createShelf(c, w);
            },
          ),
          for (final entry in lib.shelves.entries)
            CheckboxListTile(
              value: entry.value.ids.contains(w.id),
              title: Text(entry.value.name),
              onChanged: (v) {
                lib.toggle(entry.key, w.id);
                Navigator.pop(ctx);
                message(
                  c,
                  v == true
                      ? 'Saved to ${entry.value.name}'
                      : 'Removed from ${entry.value.name}',
                );
              },
            ),
          gap,
        ],
      ),
    ),
  ),
);

class Shelves extends StatelessWidget {
  const Shelves({super.key});
  @override
  Widget build(BuildContext c) => ListView(
    padding: pad,
    children: [
      gap,
      for (final entry in lib.shelves.entries) ...[
        Card(
          clipBehavior: Clip.antiAlias,
          elevation: 0,
          margin: EdgeInsets.zero,
          child: InkWell(
            onTap: () => push(c, CollectionPage(id: entry.key)),
            child: Row(
              children: [
                SizedBox(height: 112, width: 106, child: cover(entry)),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.value.name,
                        style: display.copyWith(fontSize: 22),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${entry.value.ids.length} ${entry.value.ids.length == 1 ? 'artwork' : 'artworks'}',
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
        ),
        gap,
      ],
      OutlinedButton.icon(
        onPressed: () => createShelf(c),
        icon: const Icon(Icons.add),
        label: const Text('New collection'),
      ),
    ],
  );
  Widget cover(MapEntry<String, Shelf> e) {
    final work = met.cache[e.value.ids.firstOrNull];
    return work != null
        ? picture(work)
        : ColoredBox(
            color: wine,
            child: Icon(
              e.key == 'likes'
                  ? Icons.favorite_border
                  : Icons.bookmarks_outlined,
              color: paper,
              size: 34,
            ),
          );
  }
}

class CollectionPage extends StatelessWidget {
  final String id;
  const CollectionPage({super.key, required this.id});
  @override
  Widget build(BuildContext c) => ListenableBuilder(
    listenable: lib,
    builder: (_, child) {
      final shelf = lib.shelves[id];
      return Scaffold(
        appBar: AppBar(title: Text(shelf?.name ?? 'Collection')),
        body: bounded(
          Gallery(key: ValueKey(shelf?.ids.join(',')), ids: shelf?.ids ?? []),
        ),
      );
    },
  );
}

class Profile extends StatelessWidget {
  const Profile({super.key});
  @override
  Widget build(BuildContext c) => ListView(
    padding: pad,
    children: [
      gap,
      const CircleAvatar(
        radius: 48,
        backgroundColor: wine,
        child: Icon(Icons.person_outline, color: paper, size: 50),
      ),
      gap,
      Text(
        lib.user?.displayName ?? 'Museum guest',
        textAlign: TextAlign.center,
        style: display.copyWith(fontSize: 29),
      ),
      Text(
        lib.user?.email ?? 'Collections saved on this device',
        textAlign: TextAlign.center,
      ),
      gap,
      const Divider(),
      gap,
      eyebrow(c, 'Preferences'),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Dark theme'),
        secondary: const Icon(Icons.dark_mode_outlined),
        value: lib.dark,
        onChanged: (v) => lib.settings(theme: v),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('High image quality'),
        subtitle: const Text('Load larger images while browsing online'),
        secondary: const Icon(Icons.hd_outlined),
        value: lib.high,
        onChanged: (v) => lib.settings(quality: v),
      ),
      gap,
      OutlinedButton.icon(
        onPressed: () async {
          await lib.logout();
          if (c.mounted) root(c, const Login());
        },
        icon: const Icon(Icons.logout),
        label: Text(lib.user == null ? 'Leave guest mode' : 'Log out'),
      ),
      gap,
      const Text(
        'ArtVerse   /   The Metropolitan Museum of Art\nOpen Access collection',
        textAlign: TextAlign.center,
      ),
    ],
  );
}
