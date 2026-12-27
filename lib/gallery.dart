part of 'main.dart';

ImageProvider provider(Work w, {bool zoom = false}) {
  if (met.originals.containsKey(w.id) && (!zoom || met.offline)) {
    return AssetImage('assets/${w.id}.jpg');
  }
  final url = (zoom || lib.high) && w.large.isNotEmpty ? w.large : w.small;
  // Use the museum's CORS-enabled destination directly in browsers.
  return CachedNetworkImageProvider(
    kIsWeb
        ? url.replaceFirst(
            'https://images.metmuseum.org/',
            'https://images2.metmuseum.org/',
          )
        : url,
  );
}

Widget picture(
  Work w, {
  double? width,
  double? height,
  BoxFit fit = BoxFit.cover,
}) => Image(
  image: provider(w),
  width: width,
  height: height,
  fit: fit,
  semanticLabel: w.title,
  errorBuilder: (_, e, s) => SizedBox(
    width: width,
    height: height,
    child: const Center(child: Icon(Icons.broken_image_outlined)),
  ),
  frameBuilder: (_, child, frame, sync) =>
      ColoredBox(color: const Color(0x1576523c), child: child),
);
void details(BuildContext c, Work w) => push(c, Details(work: w));
Widget like(Work w) => ListenableBuilder(
  listenable: lib,
  builder: (_, child) {
    final liked = lib.shelves['likes']?.ids.contains(w.id) ?? false;
    return IconButton.filled(
      style: IconButton.styleFrom(
        backgroundColor: paper,
        foregroundColor: wine,
      ),
      tooltip: liked ? 'Unlike' : 'Like',
      onPressed: () => lib.toggle('likes', w.id),
      icon: Icon(liked ? Icons.favorite : Icons.favorite_border),
    );
  },
);
Widget tile(BuildContext c, Work w, double height) => InkWell(
  onTap: () => details(c, w),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: picture(w, height: height, width: double.infinity),
      ),
      const SizedBox(height: 8),
      Text(
        w.shortTitle,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: display.copyWith(fontSize: 18),
      ),
      const SizedBox(height: 4),
      Text(
        w.artist,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12),
      ),
    ],
  ),
);
Widget departmentCard(BuildContext c, int id) {
  final title = met.departments[id]!;
  final covers = met.local('', id);
  return Card(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    elevation: 0,
    child: InkWell(
      onTap: () => push(
        c,
        Scaffold(
          appBar: AppBar(title: Text(title)),
          body: bounded(Gallery(dept: id)),
        ),
      ),
      child: Row(
        children: [
          if (covers.isNotEmpty)
            picture(covers.first, width: 104, height: 96)
          else
            SizedBox(
              width: 104,
              height: 96,
              child: Center(
                child: Text(
                  id.toString().padLeft(2, '0'),
                  style: display.copyWith(
                    fontSize: 40,
                    color: Theme.of(c).colorScheme.primary,
                  ),
                ),
              ),
            ),
          const SizedBox(width: 15),
          Expanded(child: Text(title, style: display.copyWith(fontSize: 21))),
          const Padding(
            padding: EdgeInsets.all(12),
            child: Icon(Icons.arrow_forward_rounded, size: 20),
          ),
        ],
      ),
    ),
  );
}

class Departments extends StatelessWidget {
  const Departments({super.key});
  @override
  Widget build(BuildContext c) {
    final ids = {
      lib.featured,
      10,
      6,
      14,
      4,
      13,
      ...met.departments.keys,
    }.toList();
    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: ids.length,
      separatorBuilder: (_, i) => const SizedBox(height: 12),
      itemBuilder: (_, i) => departmentCard(c, ids[i]),
    );
  }
}

class Search extends StatefulWidget {
  const Search({super.key});
  @override
  State<Search> createState() => _SearchState();
}

class _SearchState extends State<Search> {
  final field = TextEditingController();
  String query = '';
  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  void submit(String value) {
    FocusScope.of(context).unfocus();
    field.text = value;
    setState(() => query = value.trim());
  }

  @override
  Widget build(BuildContext c) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: pad,
        child: TextField(
          controller: field,
          textInputAction: TextInputAction.search,
          onSubmitted: submit,
          decoration: InputDecoration(
            hintText: 'Artwork, artist or keyword',
            prefixIcon: IconButton(
              onPressed: () => submit(field.text),
              icon: const Icon(Icons.search),
            ),
            suffixIcon: IconButton(
              onPressed: () => submit(''),
              icon: const Icon(Icons.close),
            ),
          ),
        ),
      ),
      gap,
      if (query.isEmpty) ...[
        Padding(padding: pad, child: eyebrow(c, 'Try a search')),
        Padding(
          padding: pad,
          child: Wrap(
            spacing: 8,
            children: [
              for (final s in [
                'Monet',
                'Hokusai',
                'Van Gogh',
                'Flowers',
                'Gold',
              ])
                ActionChip(label: Text(s), onPressed: () => submit(s)),
            ],
          ),
        ),
        gap,
      ],
      Expanded(
        child: Gallery(
          key: ValueKey(query),
          query: query,
          ids: query.isEmpty ? met.originals.keys.toList() : null,
        ),
      ),
    ],
  );
}

class Gallery extends StatefulWidget {
  final int? dept;
  final String query;
  final List<int>? ids;
  const Gallery({super.key, this.dept, this.query = '', this.ids});
  @override
  State<Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<Gallery> {
  final works = <Work>[];
  final queue = <int>[];
  final seen = <int>{};
  int offset = 0;
  bool end = false, busy = false, failed = false;
  @override
  void initState() {
    super.initState();
    if (widget.ids != null) {
      queue.addAll(widget.ids!);
      end = true;
    } else {
      works.addAll(met.local(widget.query, widget.dept));
      end = met.offline;
      seen.addAll(works.map((w) => w.id));
    }
    load();
  }

  Future<void> load() async {
    if (busy) return;
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      final target = works.length + 12;
      int attempts = 0;
      while (mounted && works.length < target && attempts < 48) {
        if (queue.isEmpty) {
          if (end) break;
          final page = await met.search(widget.query, widget.dept, offset);
          offset += page.length;
          end = page.length < 60;
          queue.addAll(page.where((id) => !seen.contains(id)));
          if (queue.isEmpty) continue;
        }
        final batch = queue.take(4).toList();
        queue.removeRange(0, batch.length);
        attempts += batch.length;
        final errors = <int>[];
        final results = await Future.wait(
          batch.map((id) async {
            try {
              return await met.get(id);
            } catch (_) {
              errors.add(id);
              return null;
            }
          }),
        );
        if (!mounted) return;
        setState(() {
          works.addAll(results.whereType<Work>().where((w) => seen.add(w.id)));
        });
        if (errors.isNotEmpty) {
          queue.addAll(errors);
          if (errors.length == batch.length) {
            failed = true;
            break;
          }
        }
      }
    } catch (_) {
      failed = true;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext c) => LayoutBuilder(
    builder: (_, box) => CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          sliver: SliverMasonryGrid.count(
            crossAxisCount: (box.maxWidth / 175).floor().clamp(2, 5),
            mainAxisSpacing: 22,
            crossAxisSpacing: 15,
            childCount: works.length,
            itemBuilder: (_, i) =>
                tile(c, works[i], [196.0, 145.0, 212.0, 168.0][i % 4]),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Center(
              child: busy
                  ? const CircularProgressIndicator()
                  : failed
                  ? TextButton(
                      onPressed: load,
                      child: const Text('Unable to load more art · Retry'),
                    )
                  : queue.isNotEmpty || !end
                  ? OutlinedButton(
                      onPressed: load,
                      child: const Text('Load more'),
                    )
                  : works.isEmpty
                  ? Text(
                      widget.ids == null
                          ? 'No artworks found. Try another keyword.'
                          : 'Save an artwork to see it here.',
                    )
                  : null,
            ),
          ),
        ),
      ],
    ),
  );
}

class Details extends StatelessWidget {
  final Work work;
  const Details({super.key, required this.work});
  @override
  Widget build(BuildContext c) {
    final w = work;
    void zoom() => push(c, Zoom(work: w));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Artwork'),
        actions: [like(w), const SizedBox(width: 12)],
      ),
      body: bounded(
        ListView(
          padding: pad,
          children: [
            GestureDetector(
              onTap: zoom,
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: picture(
                      w,
                      width: double.infinity,
                      height: MediaQuery.sizeOf(c).height * .39,
                      fit: BoxFit.contain,
                    ),
                  ),
                  Positioned(
                    bottom: 10,
                    right: 10,
                    child: IconButton.filled(
                      onPressed: zoom,
                      tooltip: 'Zoom',
                      icon: const Icon(Icons.open_in_full),
                    ),
                  ),
                ],
              ),
            ),
            gap,
            eyebrow(c, w.department),
            const SizedBox(height: 10),
            Text(w.title, style: display.copyWith(fontSize: 32)),
            const SizedBox(height: 10),
            Text(
              w.artist,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            gap,
            FilledButton.icon(
              onPressed: () => saveSheet(c, w),
              icon: const Icon(Icons.bookmark_add_outlined),
              label: const Text('Save to collection'),
            ),
            gap,
            for (final entry in {
              'Date': w.date,
              'Medium': w.field('medium'),
              'Credit': w.field('creditLine'),
            }.entries) ...[
              const Divider(),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 86,
                      child: Text(
                        entry.key,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        entry.value.isEmpty ? 'Unrecorded' : entry.value,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            gap,
          ],
        ),
        width: 720,
      ),
    );
  }
}

class Zoom extends StatelessWidget {
  final Work work;
  const Zoom({super.key, required this.work});
  @override
  Widget build(BuildContext c) => Scaffold(
    backgroundColor: Colors.black,
    body: Stack(
      children: [
        PhotoView(
          imageProvider: provider(work, zoom: true),
          minScale: PhotoViewComputedScale.contained,
          maxScale: PhotoViewComputedScale.covered * 5,
          loadingBuilder: (_, event) => Stack(
            fit: StackFit.expand,
            children: [
              picture(work, fit: BoxFit.contain),
              const Center(child: CircularProgressIndicator()),
            ],
          ),
          errorBuilder: (_, error, stack) => PhotoView(
            imageProvider: provider(work),
            errorBuilder: (_, e, s) => const Center(
              child: Text(
                'Image unavailable',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: IconButton.filled(
              onPressed: () => Navigator.pop(c),
              icon: const Icon(Icons.close),
            ),
          ),
        ),
      ],
    ),
  );
}
