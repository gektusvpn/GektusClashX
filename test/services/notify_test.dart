import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gektusclashx/notify/controller.dart';
import 'package:gektusclashx/notify/desktop.dart';
import 'package:gektusclashx/notify/desktop_notices.dart';
import 'package:gektusclashx/notify/protocol.dart';
import 'package:gektusclashx/notify/source.dart';

const feedUrl = 'https://notify.example.org/v1/latest.json';
const origin = 'https://sub.example.org';
String example(String name) =>
    File('test/fixtures/notify/$name.json').readAsStringSync();
Json document() => jsonDecode(example('maintenance'));
Json item() => document()['notifications'].first;
String changed(Json edits, {int version = 43}) => jsonEncode(document()
  ..['version'] = version
  ..['notifications'] = [
    {...item(), ...edits}
  ]);
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final time = DateTime.utc(2026, 12, 24, 10);
  test('feed requires exact, verified subscription and public endpoint', () {
    final sources = NotifySources('$origin|$feedUrl', 'help.example.org');
    final headers = {NotifySources.header: feedUrl};
    expect(sources.resolve(origin, headers), isNull);
    headers[NotifySources.verified] = feedUrl;
    expect(sources.resolve('$origin/sub/abcdef', headers), feedUrl);
    expect(sources.resolve('$origin.evil.test', headers), isNull);
    expect(NotifySources('', '').resolve(origin, headers), isNull);
    for (final url in [
      '$feedUrl?uuid=1',
      '$feedUrl#x',
      'http://a.test/path',
      'https://user:pass@a.test/path',
      'https://a.test:8443/feed'
    ]) {
      expect(sources.matches(origin, url), isFalse);
    }
    expect(sources.allowsAction('https://help.example.org/news'), isTrue);
    for (final url in [
      'javascript:alert(1)',
      'file:///tmp/xx',
      'intent://app',
      'https://help.example.org.example.com/path',
      'https://help.example.org@a.test/',
      'https://a@help.example.org/',
      'https://help.example.org:4433/',
      r'https://help.example.org\@a.test/',
      'http://help.example.org/'
    ]) {
      expect(sources.allowsAction(url), isFalse);
    }
  });
  test('schema, UTC dates, limits, unique ids and optional unknown fields', () {
    for (final name in [
      'latest',
      'empty',
      'maintenance',
      'news',
      'promo',
      'update'
    ]) {
      expect(Feed.parse(example(name)).version, greaterThan(0));
    }
    expect(Feed.parse(changed({'other': true})).items.length, 1);
    for (final raw in [
      '{',
      jsonEncode(document()..['schema_version'] = 2),
      jsonEncode(document()..['notifications'] = [item(), item()]),
      jsonEncode(document()..['notifications'] = List.filled(201, item())),
      changed({'published_at': '2026-02-30T14:00:00Z'}),
      changed({'priority': 'bad'}),
      changed({'min_version': '1.0'}),
      changed({'revision': 0}),
      changed({'id': 'a' * 129}),
      changed({'title': 'f' * 121}),
      changed({'message': 'f' * 4001}),
      changed({'show_banner': 'true'}),
      changed({
        'platforms': ['other']
      }),
      changed({'extra': 'x' * maxFeedBytes})
    ]) {
      expect(() => Feed.parse(raw), throwsA(anything));
    }
  });
  test('local audience, category, release boundaries and publication dates',
      () {
    final n = Notice({
      ...item(),
      'min_version': '1.0.0',
      'max_version': '1.10.0',
      'platforms': ['android']
    });
    bool visible(DateTime t,
            {String v = '1.2.0', String p = 'android', bool on = true}) =>
        n.visible(t, p, v, {...defaults, 'maintenance': on}, {});
    expect(visible(time), isTrue);
    expect(visible(time, on: false), isFalse);
    expect(visible(n.start), isTrue);
    expect(visible(n.end!), isFalse);
    expect(visible(n.start.subtract(const Duration(seconds: 1))), isFalse);
    expect(visible(time, v: '1.0.0-pre.1'), isFalse);
    expect(visible(time, v: '1.11.0'), isFalse);
    expect(visible(time, p: 'linux'), isFalse);
  });
  test('promotions are enabled by default and respect a saved opt-out', () {
    final promo = Feed.parse(example('promo')).items.single;
    final muted = Map.of(defaults)..['promotions'] = false;
    for (final platform in ['android', 'linux', 'macos', 'windows']) {
      expect(
          promo.visible(time, platform, '1.0.0-pre.3', defaults, {}), isTrue);
      expect(promo.visible(time, platform, '1.0.0-pre.3', muted, {}), isFalse);
    }
  });
  test('dismissed and read survive revisions unless renotify is explicit', () {
    final n = Feed.parse(example('maintenance'));
    final id = n.items.single.id;
    final old = n.merge({}, 1);
    old[id].addAll({'read': true, 'shown': true, 'dismissed': true});
    final next = Feed.parse(changed({'revision': 2, 'message': 'Revised'}))
        .merge(old, 2);
    expect(next[id]['read'], true);
    expect(next[id]['dismissed'], true);
    expect(() => n.merge(next, 3), throwsFormatException);
    expect(() => Feed.parse(changed({'message': 'altered'})).merge(old, 2),
        throwsFormatException);
    final revoked = Feed.parse(example('empty')).merge(next, 3);
    expect(revoked[id]['shown'], true);
    final urgent = Feed.parse(changed({'revision': 3, 'renotify': true}));
    final again = urgent.merge(revoked, 4);
    expect(again[id]['read'], isNull);
    again[id]['shown'] = true;
    expect(urgent.merge(again, 5)[id]['shown'], true);
    expect(Feed.parse(example('empty')).merge(again, 100 * 86400000), isEmpty);
  });
  test('news defaults to no banner, explicit opt-in still works', () {
    final m = NotifyController()..source = feedUrl;
    addTearDown(m.dispose);
    final data = {...item(), 'type': 'news'}..remove('show_banner');
    m.items = [Notice(data)];
    expect(m.banner, isNull);
    m.items = [
      Notice({...data, 'show_banner': true})
    ];
    expect(m.banner, m.items.single);
    expect(() => Notice({...data, 'show_banner': null}), throwsFormatException);
    expect(
        () => Notice({...data, 'type': 'maintenance'}), throwsFormatException);
  });
  test('banner priority, read count and dismissal', () {
    final c = NotifyController()..source = feedUrl;
    addTearDown(c.dispose);
    final a = Notice(item()),
        b = Notice(
            {...item(), 'id': 'b', 'priority': 'critical', 'pinned': false});
    c.items = [a, b];
    expect(c.banner, b);
    c.journal['b'] = {'dismissed': true, 'read': true};
    expect(c.banner, a);
    expect(c.unread, 1);
    c.settings['banners'] = false;
    expect(c.banner, isNull);
  });
  group('desktop sync', () {
    late Directory dir;
    late DateTime now;
    late DesktopFeed d;
    late FeedResponse response;
    late List<Map<String, String>> requests;
    DesktopFeed make() => DesktopFeed(dir, feedUrl,
        clock: () => now,
        fetch: (url, headers, client) async {
          expect(url.toString(), feedUrl);
          requests.add(headers);
          return response;
        });
    setUp(() async {
      now = time;
      dir = await Directory.systemTemp.createTemp();
      requests = [];
      response = FeedResponse(200,
          raw: example('maintenance'), etag: '"v1"', modified: 'yesterday');
      d = make();
    });
    tearDown(() async {
      await d.close();
      await dir.delete(recursive: true);
    });
    group('system delivery', () {
      const channel = MethodChannel('com.gektus.clashx/desktop-notices');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      late DesktopNotices notices;
      late List<MethodCall> calls;
      setUp(() {
        notices = DesktopNotices();
        calls = [];
        messenger.setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return null;
        });
      });
      tearDown(() {
        notices.dispose();
        messenger.setMockMethodCallHandler(channel, null);
      });
      Future<void> sync({bool enabled = true, List<Notice>? visible}) =>
          notices.sync(d, visible ?? d.feed!.items,
              enabled: enabled,
              current: () => true,
              summary: (n) => 'Batch $n');

      test('single, restart, update, renotify, read and cancellation',
          () async {
        await d.check();
        await sync();
        final first = d.feed!.items.single;
        expect(calls.single.method, 'show');
        expect(calls.single.arguments, {
          'title': first.title,
          'body': first.message,
          'target': '${digest(feedUrl)}.${first.id}',
        });
        await d.close();
        d = make();
        await d.load();
        await sync();
        expect(calls, hasLength(1));
        for (final rev in [2, 3]) {
          response = FeedResponse(200,
              raw: changed({'revision': rev, 'renotify': rev == 3},
                  version: 42 + rev));
          now = now.add(const Duration(minutes: 10));
          await d.check();
          await sync();
        }
        expect(calls.map((e) => e.method), ['show', 'cancel', 'show']);
        await d.mark(d.feed!.items, 'read');
        await sync();
        expect(calls.last.method, 'cancel');
        await sync();
        expect(calls, hasLength(4));
      });

      test('one summary per batch, remove on expiration or withdrawal',
          () async {
        final several = [
          for (var i = 0; i < 5; i++) {...item(), 'id': 'id$i'}
        ];
        response = FeedResponse(200,
            raw: jsonEncode(document()..['notifications'] = several));
        await d.check();
        await sync();
        await sync();
        expect(calls.single.arguments['title'], 'Batch 5');
        expect(calls.single.arguments['target'], '${digest(feedUrl)}.*');
        await sync(visible: []);
        expect(calls.last.method, 'cancel');
      });

      test('muting or a missing plugin cannot replay a backlog', () async {
        await d.check();
        await sync(enabled: false);
        await sync();
        expect(calls, isEmpty);
        messenger.setMockMethodCallHandler(channel, null);
        now = now.add(const Duration(minutes: 10));
        response = FeedResponse(200, raw: changed({'id': 'another'}));
        await d.check();
        await sync();
        expect(d.journal['another']['shown'], isTrue);
        expect(d.journal['another']['read'], isNull);
      });

      test('desktop does not post banner-only messages', () async {
        response =
            FeedResponse(200, raw: changed({'show_notification': false}));
        await d.check();
        await sync();
        expect(calls, isEmpty);
      });

      test('turning system alerts off withdraws a notice without hiding it',
          () async {
        await d.check();
        await sync();
        await sync(enabled: false);
        await sync();
        expect(calls.map((e) => e.method), ['show', 'cancel']);
        final entry = d.journal[d.feed!.items.single.id];
        expect(entry['read'], isNull);
        expect(entry['hidden'], isNull);
      });

      test('the desktop channel forwards only tap targets', () async {
        final taps = <String>[];
        notices.listen(taps.add);
        for (final call in const [
          MethodCall('open_url', 'ignored'),
          MethodCall('tap', 3),
          MethodCall('tap', 'feed.id'),
        ]) {
          await messenger.handlePlatformMessage(
              channel.name, channel.codec.encodeMethodCall(call), (_) {});
        }
        expect(taps, ['feed.id']);
      });
    });
    test(
        'simultaneous checks coalesce, validators survive restart, 304 keeps feed',
        () async {
      await Future.wait([d.check(), d.check(), d.check(manual: true)]);
      expect(requests, [{}]);
      await d.mark(d.feed!.items, 'read');
      await d.close();
      d = make();
      await d.load();
      response = const FeedResponse(304);
      now = now.add(const Duration(minutes: 1));
      await d.check();
      expect(requests.length, 1);
      await d.check(event: true);
      expect(requests.last, {'If-None-Match': '"v1"'});
      expect(d.journal[d.feed!.items.first.id]['read'], true);
      expect(d.state['last'], now.millisecondsSinceEpoch);
      await d.check(manual: true);
      expect(requests.length, 2);
    });
    test('Last-Modified fallback, corrupted cache forces a full fetch',
        () async {
      response =
          FeedResponse(200, raw: example('maintenance'), modified: 'yesterday');
      await d.check();
      now = now.add(const Duration(minutes: 7));
      await d.check();
      expect(requests.last, {'If-Modified-Since': 'yesterday'});
      await d.close();
      await File('${dir.path}/${d.key}.cache').writeAsString('broken');
      d = make();
      await d.load();
      now = now.add(const Duration(minutes: 7));
      await d.check();
      expect(requests.last, isEmpty);
      expect(d.feed?.version, 42);
    });
    test('bad responses keep cache, retry-after respected, valid empty revokes',
        () async {
      await d.check();
      for (final raw in [
        '{',
        changed({}, version: 41),
        changed({'message': 'changed'}, version: 42)
      ]) {
        response = FeedResponse(200, raw: raw);
        now = now.add(const Duration(hours: 2));
        await d.check();
        expect(d.feed!.items, isNotEmpty);
        expect(d.state['etag'], '"v1"');
      }
      response = const FeedResponse(429, retryAfter: '7200');
      now = now.add(const Duration(hours: 2));
      await d.check();
      now = now.add(const Duration(minutes: 10));
      await d.check(manual: true);
      expect(requests.length, 5);
      now = now.add(const Duration(hours: 2));
      response = FeedResponse(200, raw: example('empty'));
      await d.check();
      expect(d.feed!.items, isEmpty);
      expect(d.state['failures'], 0);
    });
    test('offline uses capped exponential delays and manual cooldown',
        () async {
      d = DesktopFeed(dir, feedUrl,
          clock: () => now,
          fetch: (_, __, ___) async => throw const SocketException('offline'));
      for (final minutes in [5, 10, 20, 30, 60, 60]) {
        await d.check();
        expect(d.next - now.millisecondsSinceEpoch, minutes * 60000);
        now = now.add(Duration(minutes: minutes));
      }
    });
    test('disabled during a fetch discards the late response', () async {
      final gate = Completer<FeedResponse>(), start = Completer<void>();
      d = DesktopFeed(dir, feedUrl,
          clock: () => now,
          fetch: (_, __, ___) {
            start.complete();
            return gate.future;
          });
      final sync = d.check();
      await start.future;
      d.cancel();
      gate.complete(response);
      await sync;
      expect(d.feed, isNull);
    });
  });
}
