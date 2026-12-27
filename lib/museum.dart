import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:dio/dio.dart';

typedef Json = Map<String, dynamic>;

class Work {
  final Json data;
  Work(this.data);
  int get id => data['objectID'];
  String field(String key) => data[key]?.toString().trim() ?? '';
  String get title => field('title');
  String get shortTitle =>
      id == 45434 ? 'The Great Wave' : title.split(' (').first;
  String get artist => [
    field('artistDisplayName'),
    field('culture'),
    'Unknown artist',
  ].firstWhere((s) => s.isNotEmpty);
  String get date => field('objectDate');
  String get department => field('department');
  String get small =>
      field('primaryImageSmall').isEmpty ? large : field('primaryImageSmall');
  String get large => field('primaryImage');
}

class Museum {
  bool offline = false;
  final api = Dio(
    BaseOptions(
      baseUrl: 'https://collectionapi.metmuseum.org/public/collection/v1/',
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );
  final Map<int, Work> originals = {};
  final Map<int, Work> cache = {};
  final Map<int, String> departments = {};
  void readDepartments(Json json) {
    for (final d in json['departments']) {
      departments[d['departmentId']] = d['displayName'];
    }
  }

  Future<void> init() async {
    readDepartments(
      jsonDecode(await rootBundle.loadString('assets/departments.json')),
    );
    for (final item in jsonDecode(
      await rootBundle.loadString('assets/works.json'),
    )) {
      final w = Work(item);
      originals[w.id] = w;
    }
    cache.addAll(originals);
  }

  Future<void> refresh() async =>
      readDepartments((await api.get('departments')).data);
  List<Work> local(String query, int? dept) {
    final words = query.toLowerCase().split(RegExp(r'\s+'));
    return originals.values
        .where(
          (w) =>
              (dept == null || w.department == departments[dept]) &&
              words.every(
                (s) => [
                  w.artist,
                  w.title,
                  w.shortTitle,
                  w.department,
                  w.field('medium'),
                ].join(' ').toLowerCase().contains(s),
              ),
        )
        .toList();
  }

  Future<List<int>> search(String query, int? dept, int offset) async {
    final response = await api.get(
      'https://collectionapi.metmuseum.org/public/collection/v1.1/search',
      queryParameters: {
        'offset': offset,
        'limit': 60,
        'q': query.isEmpty ? '*' : query,
        'hasImages': true,
        'departmentId': ?dept,
      },
    );
    return List<int>.from(response.data['objectIDs'] ?? []);
  }

  Future<Work?> get(int id) async {
    if (cache.containsKey(id)) return cache[id];
    final w = Work((await api.get('objects/$id')).data);
    if (w.small.isEmpty) return null;
    if (cache.length > 600) {
      cache.remove(cache.keys.firstWhere((i) => !originals.containsKey(i)));
    }
    return cache[id] = w;
  }
}
