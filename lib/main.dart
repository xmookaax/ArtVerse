import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:material_ui/material_ui.dart';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:photo_view/photo_view.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'library.dart';
import 'museum.dart';
part 'gallery.dart';
part 'account.dart';

final lib = Library();
final met = lib.museum;
const wine = Color(0xff852f40),
    paper = Color(0xfffaf7f0),
    ink = Color(0xff231d1a);
const pad = EdgeInsets.symmetric(horizontal: 22);
const display = TextStyle(
  fontFamily: 'Display',
  fontWeight: FontWeight.normal,
  height: 1.08,
);
const label = TextStyle(
  fontSize: 11,
  fontWeight: FontWeight.w800,
  letterSpacing: 1.8,
);
const gap = SizedBox(height: 18);
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ArtVerse());
}

class ArtVerse extends StatelessWidget {
  final bool offline;
  const ArtVerse({super.key, this.offline = false});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: lib,
    builder: (_, child) {
      final scheme =
          ColorScheme.fromSeed(
            seedColor: wine,
            brightness: lib.dark ? Brightness.dark : Brightness.light,
          ).copyWith(
            primary: lib.dark ? const Color(0xffffb2ba) : wine,
            surface: lib.dark ? ink : paper,
          );
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'ArtVerse',
        theme: ThemeData(
          fontFamily: 'Sans',
          colorScheme: scheme,
          scaffoldBackgroundColor: scheme.surface,
          appBarTheme: AppBarTheme(
            backgroundColor: scheme.surface,
            scrolledUnderElevation: 0,
            centerTitle: false,
            titleTextStyle: display.copyWith(
              color: scheme.onSurface,
              fontSize: 25,
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 54),
              textStyle: const TextStyle(
                fontFamily: 'Sans',
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        home: Splash(offline: offline),
      );
    },
  );
}

void push(BuildContext context, Widget page) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
void root(BuildContext context, Widget page) => Navigator.pushAndRemoveUntil(
  context,
  MaterialPageRoute(builder: (_) => page),
  (_) => false,
);
void message(BuildContext c, String s) => ScaffoldMessenger.of(c)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(s)));
void visit(BuildContext c) {
  lib.open();
  root(c, const MuseumHome());
}

Widget bounded(Widget child, {double width = 1024}) => Align(
  alignment: Alignment.topCenter,
  child: ConstrainedBox(
    constraints: BoxConstraints(maxWidth: width),
    child: child,
  ),
);
Widget eyebrow(BuildContext c, String text) => Text(
  text.toUpperCase(),
  style: label.copyWith(color: Theme.of(c).colorScheme.primary),
);
Widget brand() => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    const Icon(Icons.account_balance_outlined, size: 28),
    const SizedBox(width: 9),
    Text('ArtVerse', style: display.copyWith(fontSize: 31)),
  ],
);

class Splash extends StatefulWidget {
  final bool offline;
  const Splash({super.key, this.offline = false});
  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> {
  @override
  void initState() {
    super.initState();
    start();
  }

  Future<void> start() async {
    await Future.wait([
      lib.init(offline: widget.offline),
      Future<void>.delayed(const Duration(milliseconds: 1450)),
    ]);
    if (!mounted) return;
    if (lib.user != null || lib.guest) {
      visit(context);
    } else {
      root(
        context,
        lib.prefs.getBool('seen') == true ? const Login() : const Welcome(),
      );
    }
  }

  @override
  Widget build(BuildContext c) => Scaffold(
    backgroundColor: wine,
    body: Center(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 950),
        curve: Curves.easeOut,
        builder: (_, t, child) => Opacity(
          opacity: t,
          child: Transform.scale(scale: .7 + .3 * t, child: child),
        ),
        child: DefaultTextStyle(
          style: const TextStyle(color: paper),
          child: IconTheme(
            data: const IconThemeData(color: paper),
            child: brand(),
          ),
        ),
      ),
    ),
  );
}

class Welcome extends StatefulWidget {
  const Welcome({super.key});
  @override
  State<Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends State<Welcome> {
  int index = 0;
  final pages = PageController();
  @override
  void dispose() {
    pages.dispose();
    super.dispose();
  }

  void finish() {
    lib.prefs.setBool('seen', true);
    root(context, const Login());
  }

  @override
  Widget build(BuildContext c) => Scaffold(
    body: SafeArea(
      child: bounded(
        Column(
          children: [
            Padding(
              padding: pad,
              child: Row(
                children: [
                  brand(),
                  const Spacer(),
                  TextButton(onPressed: finish, child: const Text('Skip')),
                ],
              ),
            ),
            gap,
            Expanded(
              child: PageView.builder(
                controller: pages,
                itemCount: 3,
                onPageChanged: (i) => setState(() => index = i),
                itemBuilder: (_, i) {
                  final w = met.originals[[436535, 45434, 436528][i]]!;
                  return Padding(
                    padding: pad,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(240),
                              bottom: Radius.circular(14),
                            ),
                            child: picture(
                              w,
                              width: double.infinity,
                              height: double.infinity,
                            ),
                          ),
                        ),
                        gap,
                        eyebrow(c, '0${i + 1}   /   03'),
                        const SizedBox(height: 10),
                        Text(
                          [
                            'A museum in your pocket',
                            'Zoom into masterpieces',
                            'Curate your collection',
                          ][i],
                          style: display.copyWith(fontSize: 42),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          [
                            'Explore The Met, one artwork at a time.',
                            'Pinch to see the lines, textures and brushstrokes.',
                            'Save your favorites and build personal galleries.',
                          ][i],
                          style: const TextStyle(fontSize: 16),
                        ),
                        gap,
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: pad,
              child: Row(
                children: [
                  for (int i = 0; i < 3; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.only(right: 6),
                      width: i == index ? 27 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: i == index
                            ? Theme.of(c).colorScheme.primary
                            : Colors.grey,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: index == 2
                        ? finish
                        : () => pages.nextPage(
                            duration: const Duration(milliseconds: 350),
                            curve: Curves.easeOut,
                          ),
                    label: Text(index == 2 ? 'Get started' : 'Next'),
                    icon: const Icon(Icons.arrow_forward),
                    iconAlignment: IconAlignment.end,
                  ),
                ],
              ),
            ),
            gap,
          ],
        ),
        width: 540,
      ),
    ),
  );
}

class MuseumHome extends StatefulWidget {
  const MuseumHome({super.key});
  @override
  State<MuseumHome> createState() => _MuseumHomeState();
}

class _MuseumHomeState extends State<MuseumHome> {
  int tab = 0;
  @override
  Widget build(BuildContext c) => ListenableBuilder(
    listenable: lib,
    builder: (_, child) => Scaffold(
      appBar: AppBar(
        title: tab == 0
            ? brand()
            : Text(
                ['', 'Departments', 'Search', 'My collections', 'Profile'][tab],
              ),
        actions: [
          if (tab == 0)
            IconButton(
              tooltip: 'Search art',
              icon: const Icon(Icons.search_rounded, size: 28),
              onPressed: () => setState(() => tab = 2),
            ),
          if (tab == 3)
            IconButton(
              tooltip: 'New collection',
              onPressed: () => createShelf(c),
              icon: const Icon(Icons.add_circle_outline),
            ),
          const SizedBox(width: 10),
        ],
      ),
      body: SafeArea(
        child: bounded(
          Column(
            children: [
              if (lib.warning != null) Text(lib.warning!),
              Expanded(
                child: IndexedStack(
                  index: tab,
                  children: [
                    HomePage(onAll: () => setState(() => tab = 1)),
                    Departments(),
                    Search(),
                    Shelves(),
                    Profile(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        height: 72,
        selectedIndex: tab,
        onDestinationSelected: (i) {
          FocusScope.of(c).unfocus();
          setState(() => tab = i);
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(
            icon: Icon(Icons.account_balance_outlined),
            label: 'Explore',
          ),
          NavigationDestination(icon: Icon(Icons.search), label: 'Search'),
          NavigationDestination(
            icon: Icon(Icons.bookmarks_outlined),
            label: 'Saved',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    ),
  );
}

class HomePage extends StatelessWidget {
  final VoidCallback onAll;
  const HomePage({super.key, required this.onAll});
  @override
  Widget build(BuildContext c) {
    final now = DateTime.now();
    final day =
        DateTime.utc(now.year, now.month, now.day).millisecondsSinceEpoch ~/
        86400000;
    final w = met.originals.values.elementAt(day % met.originals.length);
    final dept = lib.featured;
    return ListView(
      padding: pad,
      children: [
        gap,
        Row(
          children: [
            eyebrow(c, 'Artwork of the day'),
            const Spacer(),
            Text(MaterialLocalizations.of(c).formatMediumDate(now)),
          ],
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: () => details(c, w),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: MediaQuery.sizeOf(c).height.clamp(600, 950) * .43,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  picture(w),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0xe5100905)],
                        stops: [.27, 1],
                      ),
                    ),
                  ),
                  Positioned(right: 14, top: 14, child: like(w)),
                  Positioned(
                    bottom: 23,
                    left: 20,
                    right: 18,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          w.shortTitle,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: display.copyWith(
                            fontSize: 34,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          [w.artist, w.date].join('   ·   '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 25),
        Row(
          children: [
            Expanded(
              child: Text(
                'This week’s focus',
                style: display.copyWith(fontSize: 25),
              ),
            ),
            TextButton(onPressed: onAll, child: const Text('View all')),
          ],
        ),
        const SizedBox(height: 6),
        departmentCard(c, dept),
        const SizedBox(height: 24),
        Text('From the collection', style: display.copyWith(fontSize: 26)),
        gap,
        SizedBox(
          height: 220,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: met.originals.length,
            separatorBuilder: (_, i) => const SizedBox(width: 14),
            itemBuilder: (_, i) => SizedBox(
              width: 148,
              child: tile(c, met.originals.values.elementAt(i), 145),
            ),
          ),
        ),
        gap,
      ],
    );
  }
}
