import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'museum.dart';

class Shelf {
  final String name;
  final List<int> ids;
  Shelf(this.name, this.ids);
  Shelf.from(Json data)
    : name = data['name'],
      ids = List<int>.from(data['ids']);
  Json get json => {'name': name, 'ids': ids};
}

class Library extends ChangeNotifier {
  final museum = Museum();
  late SharedPreferences prefs;
  bool cloud = false, guest = false, dark = false, high = false;
  int featured = 11;
  User? get user => cloud ? FirebaseAuth.instance.currentUser : null;
  Map<String, Shelf> shelves = {};
  String? warning;
  StreamSubscription? _stream;
  Future<void>? _google;
  DocumentReference<Json> get profile =>
      FirebaseFirestore.instance.collection('users').doc(user!.uid);
  Future<void> init({bool offline = false}) async {
    prefs = await SharedPreferences.getInstance();
    dark = prefs.getBool('dark') ?? false;
    high = prefs.getBool('high') ?? false;
    guest = prefs.getBool('guest') ?? false;
    await museum.init();
    museum.offline = offline;
    if (offline) return;
    unawaited(
      museum
          .refresh()
          .then((_) {
            notifyListeners();
          })
          .catchError((_) {}),
    );
    const key = String.fromEnvironment('API_KEY');
    if (key.isNotEmpty) {
      try {
        await Firebase.initializeApp(
          options: const FirebaseOptions(
            apiKey: key,
            appId: String.fromEnvironment('APP_ID'),
            messagingSenderId: String.fromEnvironment('SENDER_ID'),
            projectId: String.fromEnvironment('PROJECT_ID'),
            authDomain: String.fromEnvironment('AUTH_DOMAIN'),
          ),
        );
        cloud = true;
        unawaited(_feature());
      } catch (e) {
        debugPrint('Firebase unavailable: $e');
      }
    }
  }

  Future<void> _feature() async {
    try {
      final rc = FirebaseRemoteConfig.instance;
      await rc.setDefaults({'featured_department': 11});
      await rc.fetchAndActivate();
      final id = rc.getInt('featured_department');
      if (museum.departments.containsKey(id)) {
        featured = id;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> authenticate(
    String email,
    String password,
    String? name, {
    bool google = false,
  }) async {
    if (!cloud) {
      throw 'Cloud sign-in is unavailable in this build. Explore as a guest.';
    }
    final auth = FirebaseAuth.instance;
    if (google) {
      if (kIsWeb) {
        await auth.signInWithPopup(GoogleAuthProvider());
      } else {
        _google ??= GoogleSignIn.instance.initialize(
          serverClientId: const String.fromEnvironment('WEB_CLIENT_ID'),
        );
        await _google;
        final account = await GoogleSignIn.instance.authenticate();
        await auth.signInWithCredential(
          GoogleAuthProvider.credential(
            idToken: account.authentication.idToken,
          ),
        );
      }
    } else if (name != null) {
      await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await user!.updateDisplayName(name);
    } else {
      await auth.signInWithEmailAndPassword(email: email, password: password);
    }
    await prefs.setBool('guest', false);
    guest = false;
  }

  void open() {
    warning = null;
    shelves = {'likes': Shelf('Liked artworks', [])};
    if (user == null) {
      guest = true;
      prefs.setBool('guest', true);
      final Json data = jsonDecode(prefs.getString('library') ?? '{}');
      shelves.addAll(data.map((k, v) => MapEntry(k, Shelf.from(v))));
    } else {
      profile
          .set({
            'name': user!.displayName ?? 'Visitor',
            'email': user!.email ?? '',
          }, SetOptions(merge: true))
          .catchError((_) => _warn());
      _stream = profile.collection('collections').snapshots().listen((event) {
        shelves = {
          'likes': Shelf('Liked artworks', []),
          for (final doc in event.docs) doc.id: Shelf.from(doc.data()),
        };
        notifyListeners();
      }, onError: (_) => _warn());
    }
  }

  void _warn() {
    warning = 'Cloud sync failed. Check your connection and account.';
    notifyListeners();
  }

  Future<void> logout() async {
    await _stream?.cancel();
    if (user != null) await FirebaseAuth.instance.signOut();
    guest = false;
    await prefs.setBool('guest', false);
    shelves.clear();
  }

  void _save(String id, [int? work]) {
    final shelf = shelves[id]!;
    if (user == null) {
      prefs.setString(
        'library',
        jsonEncode(shelves.map((key, s) => MapEntry(key, s.json))),
      );
    } else {
      final data = work == null
          ? shelf.json
          : {
              'name': shelf.name,
              'ids': shelf.ids.contains(work)
                  ? FieldValue.arrayUnion([work])
                  : FieldValue.arrayRemove([work]),
            };
      profile
          .collection('collections')
          .doc(id)
          .set(data, SetOptions(merge: true))
          .catchError((_) => _warn());
    }
    notifyListeners();
  }

  void create(String name, [int? work]) {
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    shelves[id] = Shelf(name, [?work]);
    _save(id);
  }

  void toggle(String id, int work) {
    final ids = shelves[id]!.ids;
    if (!ids.remove(work)) ids.insert(0, work);
    _save(id, work);
  }

  void settings({bool? theme, bool? quality}) {
    dark = theme ?? dark;
    high = quality ?? high;
    prefs.setBool('dark', dark);
    prefs.setBool('high', high);
    notifyListeners();
  }
}
