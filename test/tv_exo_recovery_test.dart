// ExoPlayer error recovery, fresh play links, error wording, expired-link
// handling (`M19.4`), hung media service guard (`M19.6`), and state
// restoration (`M27.9`) over a fake bridge (docs/tv/PLAN.md, M27.15).
import 'dart:async';
import 'dart:io';

import 'package:PiliPlus/models/common/video/base_quality.dart';
import 'package:PiliPlus/models/common/video/video_decode_type.dart';
import 'package:PiliPlus/models/video/play/url.dart'
    show PlayUrlModel, VideoItem;
import 'package:PiliPlus/pages/danmaku/danmaku_model.dart';
import 'package:PiliPlus/pages/video/controller.dart';
import 'package:PiliPlus/services/audio_session.dart';
import 'package:PiliPlus/services/service_locator.dart';
import 'package:PiliPlus/tv/tv_exo_choice.dart';
import 'package:PiliPlus/tv/tv_exo_hosts.dart';
import 'package:PiliPlus/tv/tv_exo_player.dart';
import 'package:PiliPlus/tv/tv_exo_recovery.dart';
import 'package:PiliPlus/plugin/pl_player/controller.dart';
import 'package:PiliPlus/plugin/pl_player/models/data_source.dart';
import 'package:PiliPlus/plugin/pl_player/models/video_fit_type.dart';
import 'package:PiliPlus/tv/tv_exo_view.dart';
import 'package:PiliPlus/tv/tv_platform.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:material_ui/material_ui.dart'
    show CircularProgressIndicator, MaterialApp;
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:media_kit/media_kit.dart';

import 'tv_exo_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpExoTestEnvironment('tv_exo_recovery_test_');

  group('retries and the failure screen', () {
    testWidgets('a video\'s network error retries 3 times, at 4, 6 and 10 s, '
        'from where it stopped, then shows the failure screen', (tester) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      final errors = exoErrors(player);
      await player.open(Media(exoEdl(exoVideoUrl, exoAudioUrl)));
      await bridge.state(exoReady);
      await bridge.send('position', {
        'pos': 61000,
        'buf': 70000,
        'dur': 300000,
      });

      for (final (i, wait) in const [4, 6, 10].indexed) {
        await bridge.error('network', recoverable: true, code: 'IO_NETWORK');
        // While a retry waits the player reads as buffering, so upstream's
        // spinner shows.
        expect(player.state.buffering, isTrue, reason: 'retry ${i + 1}');
        expect(player.state.playing, isTrue);
        expect(player.failed.value, isNull);
        final opens = bridge.opens.length;
        await tester.pump(
          Duration(seconds: wait) - const Duration(milliseconds: 1),
        );
        expect(bridge.opens.length, opens, reason: 'too early ${i + 1}');
        await tester.pump(const Duration(milliseconds: 1));
        expect(bridge.opens.length, opens + 1, reason: 'retry ${i + 1}');
        expect(bridge.lastOpen['startMs'], 61000);
        expect(bridge.lastOpen['video'], exoVideoUrl);
      }
      await bridge.error('network', recoverable: true, code: 'IO_NETWORK');
      expect(player.failed.value, '视频链接打开失败（IO_NETWORK），已重试 3 次');
      expect(player.state.buffering, isFalse);
      expect(player.state.playing, isFalse);
      expect(bridge.methods.last, 'stop');
      await tester.pump(const Duration(seconds: 30));
      expect(bridge.opens.length, 4);

      // Each retry hands upstream the text it retries on; the end, text it
      // ignores, so only this player's screen shows.
      await tester.pump();
      expect(errors.where(exoUpstreamRetries), hasLength(3));
      expect(errors.last, startsWith('Cannot open (ExoPlayer): 视频链接打开失败'));
      expect(exoUpstreamIgnores(errors.last), isTrue);
      await player.dispose();
    });

    testWidgets('a stream that plays again earns a fresh budget', (
      tester,
    ) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(exoVideoUrl));
      for (var round = 0; round < 3; round++) {
        for (var i = 0; i < TvExoPlayer.videoAttempts; i++) {
          await bridge.error('http', recoverable: true, status: 503);
          await tester.pump(const Duration(seconds: 10));
        }
        await bridge.state(exoReady);
      }
      expect(player.failed.value, isNull);
      expect(bridge.opens.length, 1 + 3 * TvExoPlayer.videoAttempts);
      await player.dispose();
    });

    testWidgets('upstream\'s retry, the same media opened during a retry, '
        'counts against the budget; a new media starts afresh', (tester) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      const media = Media(exoVideoUrl);
      await player.open(media);
      for (var i = 0; i < TvExoPlayer.videoAttempts; i++) {
        await bridge.error('network', recoverable: true);
        // Upstream's refreshPlayer, 3 s in, before this player's own retry.
        await tester.pump(const Duration(seconds: 3));
        await player.open(media);
      }
      await bridge.error('network', recoverable: true);
      expect(player.failed.value, contains('已重试 3 次'));
      await tester.pump(const Duration(seconds: 30));

      await player.open(const Media('https://cdn/next.m4s'));
      expect(player.failed.value, isNull);
      await bridge.error('network', recoverable: true);
      expect(player.failed.value, isNull);
      await tester.pump(const Duration(seconds: 4));
      await player.dispose();
    });

    testWidgets('a seek while a retry waits moves where the retry opens', (
      tester,
    ) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(exoVideoUrl));
      await bridge.send('position', {'pos': 5000, 'buf': 5000, 'dur': 300000});
      await bridge.error('network', recoverable: true);
      bridge.calls.clear();
      await player.seek(const Duration(seconds: 120));
      expect(bridge.methods, isEmpty);
      expect(player.state.position, const Duration(seconds: 120));
      await tester.pump(const Duration(seconds: 4));
      expect(bridge.lastOpen['startMs'], 120000);
      await player.dispose();
    });

    testWidgets('pause while a retry waits keeps it waiting, paused', (
      tester,
    ) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(exoVideoUrl));
      await bridge.error('network', recoverable: true);
      bridge.calls.clear();
      await player.pause();
      expect(bridge.methods, isEmpty);
      expect(player.state.playing, isFalse);
      await tester.pump(const Duration(seconds: 4));
      expect(bridge.lastOpen['play'], isFalse);
      await player.dispose();
    });

    testWidgets('Select on the failure screen reopens on ExoPlayer where it '
        'stopped, with a fresh budget', (tester) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(exoVideoUrl));
      await bridge.send('position', {
        'pos': 30000,
        'buf': 30000,
        'dur': 300000,
      });
      await bridge.error('decoder', code: 'DECODING_FAILED');
      expect(player.failed.value, '解码器出错（DECODING_FAILED），已停止播放');
      expect(player.state.playing, isFalse);
      final failedGen = bridge.lastOpen['gen'];

      // Upstream's play and pause toggle.
      await player.playOrPause();
      expect(player.failed.value, isNull);
      expect(bridge.lastOpen['gen'], isNot(failedGen));
      expect(bridge.lastOpen['startMs'], 30000);
      expect(bridge.lastOpen['play'], isTrue);
      for (var i = 0; i < TvExoPlayer.videoAttempts; i++) {
        await bridge.error('network', recoverable: true);
        await tester.pump(const Duration(seconds: 10));
      }
      expect(player.failed.value, isNull);
      await player.dispose();
    });

    testWidgets('a refusal or a decoder error ends at once, with no retry', (
      tester,
    ) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(exoVideoUrl));
      await bridge.error(
        'unsupported',
        extra: {'codecs': 'av01.0.16M.08', 'width': 8192, 'height': 4320},
      );
      expect(
        player.failed.value,
        '此设备的解码器不支持该视频流（av01.0.16M.08 8192×4320），已停止播放',
      );
      await tester.pump(const Duration(seconds: 30));
      expect(bridge.opens, hasLength(1));
      // Late events from the failed open are dropped.
      await bridge.send('state', {
        'state': exoReady,
        'playWhenReady': true,
      }, gen: bridge.lastOpen['gen']);
      expect(player.state.playing, isFalse);
      await player.dispose();
    });

    testWidgets('a 仍要尝试 open fails at once on a network error, and says '
        'it was a 仍要尝试', (tester) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      TvExoPlayer.tryAnywayNext = true;
      await player.open(const Media(exoVideoUrl));
      expect(bridge.lastOpen['tryAnyway'], isTrue);
      expect(TvExoPlayer.tryAnywayNext, isFalse);
      await bridge.error('network', recoverable: true, status: 404);
      expect(player.failed.value, '仍要尝试失败：视频链接打开失败（HTTP 404），已停止播放');
      await tester.pump(const Duration(seconds: 30));
      expect(bridge.opens, hasLength(1));
      // The retry from the failure screen isn't a 仍要尝试.
      await player.play();
      expect(bridge.lastOpen['tryAnyway'], isFalse);
      await player.dispose();
    });

    testWidgets('a 仍要尝试 flag set for the page\'s open waits for it, '
        'past a retry this player runs itself (V16, M19.14)', (tester) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      await player.open(const Media(exoVideoUrl));
      await bridge.state(exoReady);
      await bridge.error('network', recoverable: true, status: 404);
      // 仍要尝试 while the retry waits: the retry isn't the try.
      TvExoPlayer.tryAnywayNext = true;
      await tester.pump(const Duration(seconds: 30));
      expect(bridge.opens, hasLength(2));
      expect(bridge.lastOpen['tryAnyway'], isFalse);
      expect(TvExoPlayer.tryAnywayNext, isTrue);
      await player.open(const Media('https://cdn/try.m4s'));
      expect(bridge.lastOpen['tryAnyway'], isTrue);
      expect(TvExoPlayer.tryAnywayNext, isFalse);
      await player.dispose();
    });

    test('an open the bridge rejects ends on the failure screen, with '
        'nothing else opened', () async {
      final bridge = ExoBridge(failOpen: true);
      final player = await TvExoPlayer.create(isLive: () => false);
      final errors = exoErrors(player);
      await player.open(const Media(exoVideoUrl));
      expect(player.failed.value, 'ExoPlayer 启动失败（no surface），已停止播放');
      expect(player.state.buffering, isFalse);
      expect(bridge.methods.last, 'stop');
      await pumpEventQueue();
      expect(errors.single, startsWith('Cannot open'));
      await player.dispose();
    });
  });

  group('a fresh play link (M17.11 review)', () {
    /// Hooks as a video page's HUD gives them; [fetch] stands in for
    /// 重载视频's re-query, which opens the new link.
    TvExoHudHooks hooks(Future<void> Function()? fetch) {
      final h = TvExoHudHooks(lowerQuality: () => null, refetch: () => fetch);
      TvExoPlayer.addHooks(h);
      addTearDown(() => TvExoPlayer.removeHooks(h));
      return h;
    }

    const fresh = Media('https://upos-sz-mirrorcos.bilivideo.com/v.m4s?e=2');

    testWidgets('after a video\'s retries, one fresh link instead of the '
        'failure screen', (tester) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var fetched = 0;
      hooks(() async {
        fetched++;
        await player.open(fresh);
      });
      await player.open(const Media(exoVideoUrl));
      for (var i = 0; i < TvExoPlayer.videoAttempts; i++) {
        await bridge.error('http', recoverable: true, status: 502);
        await tester.pump(const Duration(seconds: 10));
      }
      // Through the ripper an expired link is the proxy's 502.
      await bridge.error('http', recoverable: true, status: 502);
      await tester.pump();
      expect(fetched, 1);
      expect(player.failed.value, isNull);
      expect(bridge.lastOpen['video'], fresh.uri);
      expect(player.state.buffering, isTrue);

      // The fresh link fails too: no second fetch before it has played.
      for (var i = 0; i < TvExoPlayer.videoAttempts; i++) {
        await bridge.error('http', recoverable: true, status: 502);
        await tester.pump(const Duration(seconds: 10));
      }
      await bridge.error('http', recoverable: true, status: 502);
      await tester.pump();
      expect(fetched, 1);
      expect(player.failed.value, contains('已重试 3 次'));
      await player.dispose();
    });

    testWidgets('a direct 403 fetches a fresh link at once', (tester) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var fetched = 0;
      hooks(() async {
        fetched++;
        await player.open(fresh);
      });
      await player.open(const Media(exoVideoUrl));
      await bridge.error('http', recoverable: true, status: 403);
      await tester.pump();
      expect(fetched, 1);
      expect(bridge.opens, hasLength(2));
      expect(bridge.lastOpen['video'], fresh.uri);
      // It played: the next expiry may fetch again.
      await bridge.state(exoReady);
      await bridge.error('http', recoverable: true, status: 403);
      await tester.pump();
      expect(fetched, 2);
      await player.dispose();
    });

    testWidgets('on a phone, with no HUD, a direct 403 fetches a fresh link '
        'through the page (M20.4, S21)', (tester) async {
      final saved = TvExoPlayer.pageHooks;
      TvExoChoice.androidForTesting = true;
      addTearDown(() {
        TvExoChoice.androidForTesting = null;
        TvExoPlayer.pageHooks = saved;
      });
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var fetched = 0;
      TvExoPlayer.pageHooks = TvExoHudHooks(
        lowerQuality: () => null,
        refetch: () => () async {
          fetched++;
          await player.open(fresh);
        },
      );
      expect(TvExoPlayer.hooks, same(TvExoPlayer.pageHooks));
      await player.open(const Media(exoVideoUrl));
      await bridge.error('http', recoverable: true, status: 403);
      await tester.pump();
      expect(fetched, 1);
      expect(bridge.opens, hasLength(2));
      expect(bridge.lastOpen['video'], fresh.uri);
      expect(player.failed.value, isNull);
      await player.dispose();
    });

    test('only a phone falls back to the page; the TV\'s come from its HUD, '
        'and with no page there is nothing to offer', () {
      addTearDown(() {
        TvExoChoice.androidForTesting = null;
        TvPlatform.setTvModeForTesting(false);
      });
      expect(TvExoPlayer.hooks, isNull);
      TvExoChoice.androidForTesting = true;
      expect(TvExoPlayer.hooks, isNotNull);
      TvPlatform.setTvModeForTesting(true);
      expect(TvExoPlayer.hooks, isNull);

      // No player and no page yet.
      final page = TvExoRecovery.page();
      expect(page.refetch(), isNull);
      expect(page.linkDeadline(), isNull);
      expect(page.lowerQuality(), isNull);
    });

    testWidgets('a fresh link refused by a host not seen refusing before '
        'fetches another, up to ${TvExoPlayer.refusedRefetches}', (
      tester,
    ) async {
      TvExoHosts.clear();
      addTearDown(TvExoHosts.clear);
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var fetched = 0;
      hooks(() async {
        fetched++;
        await player.open(Media('$exoVideoUrl&fresh=$fetched'));
      });
      Future<void> refuse(String host) async {
        await bridge.error(
          'http',
          recoverable: true,
          status: 403,
          extra: {'host': host},
        );
        await tester.pump();
      }

      await player.open(const Media(exoVideoUrl));
      await refuse('upos-hz-mirrorakam.akamaized.net');
      expect(fetched, 1);
      expect(TvExoHosts.refused, {'upos-hz-mirrorakam.akamaized.net'});

      // The fresh link names another host that refuses: one more.
      await refuse('upos-sz-mirroraliov.bilivideo.com');
      expect(fetched, 2);

      // A host already known gets no further fetch: the retries run.
      await refuse('upos-sz-mirroraliov.bilivideo.com');
      expect(fetched, 2);
      expect(player.failed.value, isNull);
      expect(bridge.opens, hasLength(3));
      await tester.pump(const Duration(seconds: 10));
      expect(bridge.opens, hasLength(4));

      // New hosts again: the third fetch is the last.
      await refuse('upos-sz-mirrorhwov.bilivideo.com');
      expect(fetched, 3);
      await refuse('cn-hk-eq-bcache-01.bilivideo.com');
      expect(fetched, 3);
      await player.dispose();
    });

    testWidgets('the ripper\'s loopback proxy is never marked as refusing', (
      tester,
    ) async {
      TvExoHosts.clear();
      addTearDown(TvExoHosts.clear);
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      hooks(() async {});
      await player.open(const Media('http://127.0.0.1:8080/3'));
      await bridge.error(
        'http',
        recoverable: true,
        status: 403,
        extra: {'host': '127.0.0.1'},
      );
      await tester.pump();
      expect(TvExoHosts.refused, isEmpty);
      await player.dispose();
    });

    testWidgets('a fetch that opens nothing ends on the failure screen', (
      tester,
    ) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      hooks(() async => throw Exception('no network'));
      await player.open(const Media(exoVideoUrl));
      await bridge.error('http', recoverable: true, status: 403);
      await tester.pump();
      // No retry ran before the fresh link (`N6`, M19.8).
      expect(player.failed.value, '视频链接打开失败（HTTP 403），已停止播放');
      expect(player.state.buffering, isFalse);
      await player.dispose();
    });

    testWidgets('Select after a network failure fetches a fresh link; after '
        'a decoder failure it reopens', (tester) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var fetched = 0;
      hooks(() async {
        fetched++;
        await player.open(fresh, play: false);
      });
      await player.open(const Media(exoVideoUrl));
      await bridge.state(exoReady);
      await bridge.error('decoder', code: 'DECODING_FAILED');
      await player.play();
      expect(fetched, 0);
      expect(bridge.lastOpen['video'], exoVideoUrl);

      // A fetch already spent on this open, then the failure screen.
      await bridge.error('http', recoverable: true, status: 403);
      await tester.pump();
      expect(fetched, 1);
      for (var i = 0; i <= TvExoPlayer.videoAttempts; i++) {
        await bridge.error('network', recoverable: true);
        await tester.pump(const Duration(seconds: 10));
      }
      expect(player.failed.value, isNotNull);
      await player.play();
      await tester.pump();
      expect(fetched, 2);
      expect(player.failed.value, isNull);
      await player.dispose();
    });

    testWidgets('no fetch in a live room, for a 仍要尝试, or without a page '
        'that can fetch', (tester) async {
      final bridge = ExoBridge();
      var live = true;
      final player = await TvExoPlayer.create(isLive: () => live);
      var fetched = 0;
      hooks(() async => fetched++);
      await player.open(const Media('https://live/room.m3u8'));
      await bridge.error('http', recoverable: true, status: 403);
      await tester.pump(const Duration(seconds: 4));
      expect(fetched, 0);

      live = false;
      TvExoPlayer.tryAnywayNext = true;
      await player.open(const Media(exoVideoUrl));
      await bridge.error('http', recoverable: true, status: 403);
      await tester.pump();
      expect(fetched, 0);
      expect(player.failed.value, startsWith('仍要尝试失败'));

      hooks(null);
      await player.open(const Media('https://cdn/next.m4s'));
      await bridge.error('http', recoverable: true, status: 403);
      await tester.pump(const Duration(seconds: 4));
      expect(fetched, 0);
      expect(bridge.opens.last['video'], 'https://cdn/next.m4s');
      await player.dispose();
    });

    testWidgets('Select on a live room\'s failure screen fetches a fresh '
        'link, and one that brings none ends there again (M19.2, lead 14)', (
      tester,
    ) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => true);
      var fetched = 0;
      var opens = true;
      hooks(() async {
        fetched++;
        if (opens) await player.open(const Media('https://live/room.m3u8?k=2'));
      });
      await player.open(const Media('https://live/room.m3u8?k=1'));
      for (var i = 0; i <= TvExoPlayer.liveAttempts; i++) {
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump(const Duration(seconds: 4));
      }
      // Its own reconnects reused the link.
      expect(fetched, 0);
      expect(player.failed.value, isNotNull);
      await player.play();
      expect(fetched, 1);
      expect(player.failed.value, isNull);
      expect(bridge.lastOpen['video'], 'https://live/room.m3u8?k=2');
      expect(bridge.lastOpen['play'], isTrue);

      // The room went off air: upstream's query opens nothing.
      opens = false;
      for (var i = 0; i <= TvExoPlayer.liveAttempts; i++) {
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump(const Duration(seconds: 4));
      }
      await player.play();
      expect(fetched, 2);
      expect(player.failed.value, isNotNull);
      await player.dispose();
    });

    group('M19.9', () {
      /// Upstream's re-query as the hooks see it: `playerInit` reads the
      /// play intent ([TvExoPlayer.refetchAutoplay], else upstream's
      /// `_autoPlay`, true once a video has played) and opens [media] with it.
      Future<void> reopen(TvExoPlayer player, Media media) => player.open(
        media,
        play: TvExoPlayer.refetchAutoplay(player) ?? true,
      );

      /// The link after [fresh]: each fetch brings another.
      const fresher = Media('https://upos-sz-mirrorcos.bilivideo.com/v2.m4s');

      testWidgets('a paused video\'s fresh link opens paused, and a playing '
          'one\'s plays (F4)', (tester) async {
        final bridge = ExoBridge();
        final player = await TvExoPlayer.create(isLive: () => false);
        final seen = <bool?>[];
        hooks(() async {
          seen.add(TvExoPlayer.refetchAutoplay(player));
          await reopen(player, seen.length == 1 ? fresh : fresher);
        });
        await player.open(const Media(exoVideoUrl));
        await bridge.state(exoReady, play: false);
        expect(TvExoPlayer.refetchAutoplay(player), isNull);
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump();
        expect(seen, [false]);
        expect(bridge.lastOpen['video'], fresh.uri);
        expect(bridge.lastOpen['play'], isFalse);
        expect(player.state.playing, isFalse);
        expect(TvExoPlayer.refetchAutoplay(player), isNull);

        await bridge.state(exoReady);
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump();
        expect(seen, [false, true]);
        expect(bridge.lastOpen['play'], isTrue);
        await player.dispose();
      });

      testWidgets('Home or a pause during the fetch keeps the reopen paused, '
          'and Play makes it play (F4)', (tester) async {
        final bridge = ExoBridge();
        final player = await TvExoPlayer.create(isLive: () => false);
        var gate = Completer<void>();
        var link = fresh;
        hooks(() async {
          await gate.future;
          await reopen(player, link);
        });
        await player.open(const Media(exoVideoUrl));
        await bridge.state(exoReady);
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump();
        expect(TvExoPlayer.refetchAutoplay(player), isTrue);
        // Home pauses (M17.2).
        await player.pause();
        expect(TvExoPlayer.refetchAutoplay(player), isFalse);
        gate.complete();
        await tester.pump();
        expect(bridge.lastOpen['play'], isFalse);

        gate = Completer<void>();
        link = fresher;
        await bridge.state(exoReady, play: false);
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump();
        await player.play();
        expect(TvExoPlayer.refetchAutoplay(player), isTrue);
        gate.complete();
        await tester.pump();
        expect(bridge.lastOpen['play'], isTrue);
        await player.dispose();
      });

      testWidgets('Select on the failure screen fetches a link that plays, '
          'even after a pause (F4)', (tester) async {
        final bridge = ExoBridge();
        final player = await TvExoPlayer.create(isLive: () => false);
        var fetch = false;
        hooks(() async {
          if (!fetch) throw Exception('no network');
          await reopen(player, fresh);
        });
        await player.open(const Media(exoVideoUrl));
        await bridge.state(exoReady, play: false);
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump();
        expect(player.failed.value, isNotNull);
        fetch = true;
        await player.play();
        await tester.pump();
        expect(bridge.lastOpen['video'], fresh.uri);
        expect(bridge.lastOpen['play'], isTrue);
        expect(player.state.playing, isTrue);
        await player.dispose();
      });

      testWidgets('下集 during the fetch: the stale query gives way, and the '
          'new episode plays with a fetch of its own (F8)', (tester) async {
        final bridge = ExoBridge();
        final player = await TvExoPlayer.create(isLive: () => false);
        const next = Media('https://upos-sz-mirrorcos.bilivideo.com/ep2.m4s');
        var cid = 1;
        var fetched = 0;
        final stale = <bool>[];
        hooks(() async {
          fetched++;
          // The page's query for cid 1; 下集 (pausing first) moves the page
          // to cid 2 before the answer comes back.
          final queried = cid;
          if (fetched == 1) {
            await player.pause();
            cid = 2;
          }
          final isStale = TvExoPlayer.isStaleQuery(player, queried, cid);
          stale.add(isStale);
          await reopen(player, isStale ? next : fresh);
        });
        await player.open(const Media(exoVideoUrl));
        await bridge.state(exoReady);
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump();
        expect(stale, [true]);
        expect(bridge.lastOpen['video'], next.uri);
        // As upstream's episode change: it plays, the pause before it
        // notwithstanding.
        expect(bridge.lastOpen['play'], isTrue);
        expect(player.failed.value, isNull);

        // The new episode's link may be fetched afresh before it plays.
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump();
        expect(fetched, 2);
        expect(stale, [true, false]);
        await player.dispose();
      });

      test(
        'a query is stale only on this player and for another cid (F8)',
        () async {
          ExoBridge();
          final player = await TvExoPlayer.create(isLive: () => false);
          expect(TvExoPlayer.isStaleQuery(null, 1, 2), isFalse);
          expect(TvExoPlayer.isStaleQuery(player, 2, 2), isFalse);
          expect(TvExoPlayer.isStaleQuery(player, 1, 2), isTrue);
          await player.dispose();
        },
      );

      testWidgets('a fetch whose request fails keeps the page\'s player and '
          'ends on the failure screen (V21)', (tester) async {
        final bridge = ExoBridge();
        final player = await TvExoPlayer.create(isLive: () => false);
        final during = <bool>[];
        // Upstream's error path, with the hook: the toast, then nothing.
        hooks(() async => during.add(TvExoPlayer.isRefetching(player)));
        expect(TvExoPlayer.isRefetching(null), isFalse);
        await player.open(const Media(exoVideoUrl));
        await bridge.state(exoReady);
        expect(TvExoPlayer.isRefetching(player), isFalse);
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump();
        expect(during, [true]);
        expect(TvExoPlayer.isRefetching(player), isFalse);
        expect(player.failed.value, '视频链接打开失败（HTTP 403），已停止播放');
        await player.dispose();
      });

      testWidgets('an error from the fresh link\'s open during the fetch is '
          'handled, not dropped (V23)', (tester) async {
        final bridge = ExoBridge();
        final player = await TvExoPlayer.create(isLive: () => false);
        var fatal = true;
        hooks(() async {
          await reopen(player, fresh);
          // Upstream's playerInit goes on after the open; the new link
          // fails before the page's query returns.
          if (fatal) {
            await bridge.error('decoder', code: 'DECODING_FAILED');
          } else {
            await bridge.error('network', recoverable: true);
          }
        });
        await player.open(const Media(exoVideoUrl));
        await bridge.state(exoReady);
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump();
        expect(player.failed.value, '解码器出错（DECODING_FAILED），已停止播放');

        fatal = false;
        await player.open(const Media(exoVideoUrl));
        await bridge.state(exoReady);
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump();
        expect(player.failed.value, isNull);
        expect(player.state.buffering, isTrue);
        final opens = bridge.opens.length;
        await tester.pump(const Duration(seconds: 10));
        // The fresh link retried.
        expect(bridge.opens, hasLength(opens + 1));
        expect(bridge.lastOpen['video'], fresh.uri);
        await player.dispose();
      });

      testWidgets('a fetch spent on one media leaves the next media its own, '
          'and the fresh link\'s own 403 doesn\'t fetch again (V30)', (
        tester,
      ) async {
        final bridge = ExoBridge();
        final player = await TvExoPlayer.create(isLive: () => false);
        var fetched = 0;
        hooks(() async {
          fetched++;
          await reopen(player, fresh);
        });
        await player.open(const Media(exoVideoUrl));
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump();
        expect(fetched, 1);
        // The fresh link is refused too: retries, no loop of fetches.
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump();
        expect(fetched, 1);
        expect(player.state.buffering, isTrue);

        // Another quality or video, before anything played.
        await player.open(const Media('https://cdn/1080p.m4s'));
        await bridge.error('http', recoverable: true, status: 403);
        await tester.pump();
        expect(fetched, 2);
        await player.dispose();
      });
    });

    test('the newest page\'s hooks apply, and the one below takes over', () {
      ({String label, VoidCallback run}) option(String label) =>
          (label: label, run: () {});
      final video = TvExoHudHooks(
        lowerQuality: () => option('1080P'),
        refetch: () => null,
      );
      final live = TvExoHudHooks(
        lowerQuality: () => option('高清'),
        refetch: () => null,
      );
      TvExoPlayer.addHooks(video);
      TvExoPlayer.addHooks(live);
      expect(TvExoView.lowerQuality?.call()?.label, '高清');
      TvExoPlayer.removeHooks(live);
      expect(TvExoView.lowerQuality?.call()?.label, '1080P');
      TvExoPlayer.removeHooks(video);
      expect(TvExoView.lowerQuality, isNull);
    });
  });

  group('the player comes back as it was left (M27.9)', () {
    late ExoBridge bridge;
    late PlPlayerController pl;
    late _VideoPage page;
    late _Focus focus;
    TvExoPlayer exo() => pl.videoPlayerController! as TvExoPlayer;

    setUpAll(() async {
      GStorage.video = await Hive.openBox('video', bytes: Uint8List(0));
      GStorage.localCache = await Hive.openBox(
        'localCache',
        bytes: Uint8List(0),
      );
    });

    setUp(() {
      TvExoChoice.androidForTesting = true;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const wakelock =
          'dev.flutter.pigeon.wakelock_plus_platform_interface.'
          'WakelockPlusApi.toggle';
      messenger.setMockMessageHandler(
        wakelock,
        (_) async => const StandardMessageCodec().encodeMessage([null]),
      );
      audioSessionHandler = focus = _Focus();
      addTearDown(() {
        audioSessionHandler = null;
        messenger.setMockMessageHandler(wakelock, null);
        TvExoChoice.androidForTesting = null;
      });
    });

    /// The app's own player controller with a video open and ready at 1:00,
    /// [paused] or playing. [page] fetches its links and [TvExoRecovery]
    /// offers them, as on a phone. The test ends it with [close].
    Future<void> open(WidgetTester tester, {bool paused = false}) async {
      bridge = ExoBridge();
      final controller = pl = PlPlayerController.getInstance();
      // A test that failed on the way leaves none to the next.
      addTearDown(() {
        if (PlPlayerController.instance == controller) controller.dispose();
      });
      page = _VideoPage(pl);
      PlPlayerController.setPlayCallBack(pl.play);
      final hooks = TvExoRecovery(
        player: () => pl,
        video: () => page,
        live: () => null,
        lowerHere: () => false,
      ).hooks;
      TvExoPlayer.addHooks(hooks);
      addTearDown(() => TvExoPlayer.removeHooks(hooks));
      await page.queryVideoUrl();
      pl.addPositionListener(page.positionListener);
      await bridge.state(exoReady);
      await bridge.tracks();
      await bridge.send('firstFrame', {'ms': 300});
      await bridge.position(60);
      if (paused) {
        await pl.pause();
        await bridge.state(exoReady, play: false);
      }
      await tester.pump();
      bridge.calls.clear();
    }

    /// Past every timer the page's player still has.
    Future<void> close(WidgetTester tester) async {
      pl.dispose();
      await tester.pump(const Duration(seconds: 11));
    }

    /// A link the CDN refuses: the page is asked for a fresh one.
    Future<void> refuse(WidgetTester tester) async {
      await bridge.error('http', recoverable: true, status: 403);
      await tester.pump();
    }

    /// The network gone for a moment.
    Future<void> cut(WidgetTester tester) async {
      await bridge.error('network', recoverable: true);
      await tester.pump();
    }

    /// The page's re-query answers.
    Future<void> answer(WidgetTester tester) async {
      page.answer!.complete();
      page.answer = null;
      await tester.pump();
    }

    const to = Duration(seconds: 90);

    group('a seek while 正在刷新链接… shows', () {
      testWidgets('is where the fresh link opens', (tester) async {
        for (final paused in [false, true]) {
          await open(tester, paused: paused);
          page.answer = Completer();
          await refuse(tester);
          expect(exo().recovering.value, paused ? '正在刷新链接…' : null);
          await pl.seekTo(to);
          await tester.pump();
          // The bar shows it at once, as while a retry waits.
          expect(pl.position.value, 90);
          expect(exo().state.position, to);
          await answer(tester);
          expect(bridge.lastOpen['video'], contains('link=2'));
          expect(bridge.lastOpen['startMs'], 90000);
          expect(exo().state.playing, !paused);
          await close(tester);
        }
      });

      testWidgets('is kept too when the page has already read the old '
          'position', (tester) async {
        await open(tester);
        final gate = Completer<void>();
        page.answer = Completer();
        await refuse(tester);
        // Upstream's setDataSource pauses first, and waits for it.
        bridge.hold = (call) async {
          if (call.method == 'pause') await gate.future;
        };
        await answer(tester);
        expect(bridge.opens, isEmpty);
        await pl.seekTo(to);
        gate.complete();
        await tester.pump();
        expect(bridge.lastOpen['startMs'], 90000);
        await close(tester);
      });

      testWidgets('counts too in the reopen\'s own round trips, as play and '
          'pause do, and in a retry\'s', (tester) async {
        await open(tester, paused: true);
        for (final retry in [false, true]) {
          final gate = Completer<void>();
          bridge.hold = (call) async {
            if (call.method == 'setNormalization') await gate.future;
          };
          bridge.calls.clear();
          if (retry) {
            await cut(tester);
            await tester.pump(const Duration(seconds: 4));
          } else {
            await refuse(tester);
          }
          expect(exo().recovering.value, isNotNull);
          expect(bridge.opens, isEmpty);
          await pl.seekTo(to);
          gate.complete();
          await tester.pump();
          expect(bridge.lastOpen['startMs'], 90000);
          expect(bridge.methods, isNot(contains('seek')));
          await bridge.state(exoReady, play: false);
          await bridge.position(60);
          // The open is out: a seek is the bridge's again.
          await pl.seekTo(to);
          expect(bridge.methods.last, 'seek');
          await bridge.position(60);
        }
        await close(tester);
      });

      testWidgets('doesn\'t follow the page to another episode, whose own '
          'progress counts', (tester) async {
        await open(tester);
        page.answer = Completer();
        await refuse(tester);
        await pl.seekTo(to);
        await tester.pump();
        page
          ..progress = const Duration(seconds: 7)
          ..changeEpisode(2);
        await tester.pump();
        await answer(tester);
        expect(bridge.lastOpen['video'], contains('/2-'));
        expect(bridge.lastOpen['startMs'], 7000);
        expect(exo().state.playing, isTrue);

        // Nor one made after the page moved on.
        page.answer = Completer();
        await refuse(tester);
        page
          ..progress = Duration.zero
          ..changeEpisode(3);
        await pl.seekTo(to);
        await tester.pump();
        await answer(tester);
        expect(bridge.lastOpen['video'], contains('/3-'));
        expect(bridge.lastOpen['startMs'], 0);
        await close(tester);
      });

      testWidgets('near a Hi-Res video\'s end stays short of its last '
          'seconds, as on a retry (M17.5)', (tester) async {
        await open(tester);
        await bridge.send('audioFormat', {'mime': 'audio/flac'});
        page.answer = Completer();
        await refuse(tester);
        await pl.seekTo(const Duration(seconds: 599));
        await tester.pump();
        expect(exo().state.completed, isFalse);
        await answer(tester);
        expect(bridge.lastOpen['startMs'], 597000);
        await close(tester);
      });
    });

    group('听视频', () {
      void listen(bool on) {
        // The header's 听视频, as far as the player goes.
        pl.onlyPlayAudio.value = on;
        exo().setProperty('file-local-options/vid', on ? 'no' : 'auto');
      }

      testWidgets('stays audio only through a network retry and 重试, and '
          'turned off it brings the picture back', (tester) async {
        await open(tester);
        listen(true);
        await cut(tester);
        await tester.pump(const Duration(seconds: 4));
        expect(bridge.opens, hasLength(1));
        expect(bridge.lastOpen['videoOff'], isTrue);
        // Nothing was drawn or covered meanwhile.
        expect(exo().covered.value, isFalse);

        // 重试 after a failure.
        await bridge.error('decoder', code: 'DECODING_FAILED');
        await pl.play();
        expect(bridge.opens, hasLength(2));
        expect(bridge.lastOpen['videoOff'], isTrue);

        // Upstream's own retry, or a tap on its spinner.
        await pl.refreshPlayer();
        expect(bridge.opens, hasLength(3));
        expect(bridge.lastOpen['videoOff'], isTrue);

        // Turned off while a retry waits: the retry has the picture.
        await cut(tester);
        listen(false);
        expect(exo().covered.value, isTrue);
        await tester.pump(const Duration(seconds: 4));
        expect(bridge.opens, hasLength(4));
        expect(bridge.lastOpen['videoOff'], isFalse);
        await close(tester);
      });

      test('the bridge opens with the picture as Dart asks', () {
        // `TvExoEngine.open` needs Android's own `Uri`, so its text is read.
        String kotlin(String file) => File(
          'android/app/src/main/kotlin/com/example/piliplus/tv/exo/$file.kt',
        ).readAsStringSync();
        expect(
          kotlin('TvExoPlayer'),
          contains(
            'videoOff = call.argument<Boolean>("videoOff") ?: false,\n',
          ),
        );
        final engine = kotlin('TvExoEngine');
        final open = engine.substring(
          engine.indexOf('    fun open(o: Open, begin: () -> Unit) {'),
          engine.indexOf('    fun play() {'),
        );
        expect(
          open.indexOf('setVideoEnabled(!o.videoOff)\n'),
          allOf(greaterThan(0), lessThan(open.indexOf('p.prepare()'))),
        );
        expect('setVideoEnabled('.allMatches(open), hasLength(1));
      });

      testWidgets('picked during an open\'s round trip counts', (
        tester,
      ) async {
        await open(tester);
        final gate = Completer<void>();
        bridge.hold = (call) async {
          if (call.method == 'setNormalization') await gate.future;
        };
        await cut(tester);
        await tester.pump(const Duration(seconds: 4));
        listen(true);
        gate.complete();
        await tester.pump();
        expect(bridge.lastOpen['videoOff'], isTrue);
        await close(tester);
      });

      testWidgets('paused, a fresh link stops waiting for a picture that '
          'never comes', (tester) async {
        await open(tester, paused: true);
        listen(true);
        page.answer = Completer();
        await refuse(tester);
        expect(exo().recovering.value, '正在刷新链接…');
        await answer(tester);
        // The page opens the sound alone.
        expect(bridge.lastOpen['video'], contains('.m4a'));
        expect(bridge.lastOpen['play'], isFalse);
        await bridge.tracks(video: 0);
        await bridge.state(exoReady, play: false);
        expect(exo().recovering.value, isNull);
        expect(exo().state.playing, isFalse);

        // And so does a retry of it.
        await cut(tester);
        expect(exo().recovering.value, '正在恢复画面…');
        await tester.pump(const Duration(seconds: 4));
        await bridge.tracks(video: 0);
        await bridge.state(exoReady, play: false);
        expect(exo().recovering.value, isNull);
        await close(tester);
      });

      testWidgets('paused, the sound alone isn\'t waited on for a picture, '
          'whichever of its tracks and its state comes first', (tester) async {
        await open(tester, paused: true);
        listen(true);
        await refuse(tester);
        await bridge.state(exoReady, play: false);
        // Any picture might still come.
        expect(exo().recovering.value, '正在恢复画面…');
        await bridge.tracks(video: 0);
        expect(exo().recovering.value, isNull);
        await close(tester);
      });

      testWidgets('paused, a retry with the picture off stops waiting for it '
          'too', (tester) async {
        await open(tester, paused: true);
        listen(true);
        await cut(tester);
        expect(exo().recovering.value, '正在恢复画面…');
        await tester.pump(const Duration(seconds: 4));
        await bridge.tracks(selected: false);
        await bridge.state(exoReady, play: false);
        expect(exo().recovering.value, isNull);
        await close(tester);
      });

      testWidgets('turned on or off while a paused picture comes back, the '
          'text follows', (tester) async {
        await open(tester, paused: true);
        await refuse(tester);
        await bridge.tracks();
        expect(exo().recovering.value, '正在恢复画面…');
        listen(true);
        expect(exo().recovering.value, isNull);
        listen(false);
        expect(exo().recovering.value, '正在恢复画面…');
        await bridge.send('firstFrame', {'ms': 200});
        expect(exo().recovering.value, isNull);
        await close(tester);
      });
    });

    group('a video paused during a fresh link', () {
      /// 重试 asks for a fresh link, and the user pauses before it's there.
      Future<void> pausedMeanwhile(WidgetTester tester) async {
        await open(tester);
        page.refused = true;
        await refuse(tester);
        expect(exo().failed.value, isNotNull);
        page
          ..refused = false
          ..answer = Completer();
        unawaited(pl.play());
        await tester.pump();
        expect(pl.playerStatus.isPlaying, isTrue);
        expect(focus.active, isTrue);
        await pl.pause();
        await tester.pump();
        expect(pl.playerStatus.isPlaying, isFalse);
        expect(focus.active, isFalse);
      }

      testWidgets('stays paused for the app and for other apps\' sound once '
          'the link is there', (tester) async {
        await pausedMeanwhile(tester);
        await answer(tester);
        expect(bridge.lastOpen['play'], isFalse);
        expect(exo().state.playing, isFalse);
        expect(pl.playerStatus.isPlaying, isFalse);
        expect(focus.active, isFalse);
        await close(tester);
      });

      testWidgets('stays paused too when Play found the link expired (M19.4)', (
        tester,
      ) async {
        await open(tester, paused: true);
        page
          ..firstVideo = VideoItem(
            id: VideoQuality.high1080.code,
            baseUrl: 'https://cdn/1.m4s?deadline=1',
            quality: VideoQuality.high1080,
          )
          ..answer = Completer();
        unawaited(pl.play());
        await tester.pump();
        expect(TvExoPlayer.isRefetching(exo()), isTrue);
        expect(focus.active, isTrue);
        await pl.pause();
        await answer(tester);
        expect(bridge.lastOpen['play'], isFalse);
        expect(pl.playerStatus.isPlaying, isFalse);
        expect(focus.active, isFalse);
        await close(tester);
      });

      testWidgets('and once it failed', (tester) async {
        await pausedMeanwhile(tester);
        page.refused = true;
        await answer(tester);
        expect(exo().failed.value, isNotNull);
        expect(pl.playerStatus.isPlaying, isFalse);
        expect(focus.active, isFalse);
        await close(tester);
      });
    });

    group('the 解码格式 picked for this video', () {
      testWidgets('is a fresh link\'s first, before the setting\'s order', (
        tester,
      ) async {
        await open(tester);
        expect(page.asked, [_VideoPage.order]);
        page.currentDecodeFormats = VideoDecodeFormatType.AV1;
        await refuse(tester);
        expect(page.asked.last, const [
          VideoDecodeFormatType.AV1,
          VideoDecodeFormatType.AVC,
          VideoDecodeFormatType.HEVC,
        ]);
        expect(bridge.lastOpen['video'], contains('/1-AV1.'));
        // For that query only: what else reads the order finds the setting's.
        expect(page.preferCodecs, _VideoPage.order);
        await close(tester);
      });

      testWidgets('isn\'t the next episode\'s, nor a later reload\'s', (
        tester,
      ) async {
        await open(tester);
        page
          ..currentDecodeFormats = VideoDecodeFormatType.AV1
          ..answer = Completer();
        await refuse(tester);
        page.changeEpisode(2);
        await tester.pump();
        await answer(tester);
        expect(page.asked, hasLength(2));
        expect(page.asked.last, _VideoPage.order);
        expect(bridge.lastOpen['video'], contains('/2-AVC.'));
        expect(page.preferCodecs, _VideoPage.order);

        page.currentDecodeFormats = VideoDecodeFormatType.AV1;
        await page.queryVideoUrl(fromReset: true);
        expect(page.asked.last, _VideoPage.order);
        await close(tester);
      });

      testWidgets('nor the next episode\'s after a fetch that failed under it, '
          'as 降低画质\'s quality isn\'t', (tester) async {
        await open(tester);
        pl.cacheVideoQa = VideoQuality.high1080.code;
        page
          ..currentDecodeFormats = VideoDecodeFormatType.AV1
          ..currentVideoQa.value = VideoQuality.clear480
          ..answer = Completer()
          ..refused = true;
        await refuse(tester);
        expect(pl.cacheVideoQa, VideoQuality.clear480.code);
        page.changeEpisode(2);
        await tester.pump();
        await answer(tester);
        // Its own query never ran: 重试 on the failure screen asks for it.
        expect(exo().failed.value, isNotNull);
        page.refused = false;
        await pl.play();
        await tester.pump();
        expect(page.asked, hasLength(2));
        expect(page.asked.last, _VideoPage.order);
        expect(page.askedQa.last, VideoQuality.high1080.code);
        expect(bridge.lastOpen['video'], contains('/2-AVC.'));
        expect(exo().state.playing, isTrue);
        await close(tester);
      });
    });

    testWidgets('下集 while 降低画质\'s video fetches a link opens in the saved '
        '画质', (tester) async {
      await open(tester);
      pl.cacheVideoQa = VideoQuality.high1080.code;
      page
        ..currentVideoQa.value = VideoQuality.clear480
        ..answer = Completer();
      await refuse(tester);
      expect(pl.cacheVideoQa, VideoQuality.clear480.code);
      page.changeEpisode(2);
      await tester.pump();
      await answer(tester);
      expect(bridge.lastOpen['video'], contains('/2-'));
      expect(page.askedQa.last, VideoQuality.high1080.code);
      expect(pl.cacheVideoQa, VideoQuality.high1080.code);
      await close(tester);
    });

    testWidgets('缓冲时长 is the same at every speed: the bridge counts it in '
        'playing time', (tester) async {
      await open(tester);
      for (final speed in [2.0, 0.5, 1.0]) {
        await pl.setPlaybackSpeed(speed);
        await refuse(tester);
        await bridge.state(exoReady);
        expect(bridge.lastOpen['bufferMs'], 180000, reason: '$speed×');
      }
      await close(tester);
    });

    testWidgets('the failure screen has no danmaku over it, and 重试 runs '
        'them again', (tester) async {
      await open(tester);
      late DanmakuController<DanmakuExtra> danmaku;
      final screen = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: RepaintBoundary(
            key: screen,
            child: DanmakuScreen<DanmakuExtra>(
              createdController: (e) => danmaku = pl.danmakuController = e,
              option: const DanmakuOption(),
            ),
          ),
        ),
      );
      // Upstream's `playerListener` in `lib/pages/danmaku/view.dart`.
      pl.addStatusLister(
        (status) => status.isPlaying ? danmaku.resume() : danmaku.pause(),
      );
      // What is on screen, which a cleared canvas may still show: one that
      // stops before its next frame keeps its last.
      Future<bool> drawn() async {
        final boundary =
            screen.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final pixels = await tester.runAsync(() async {
          final image = await boundary.toImage();
          final bytes = await image.toByteData();
          image.dispose();
          return bytes!.buffer.asUint8List();
        });
        return pixels!.any((b) => b != 0);
      }

      Future<void> say(String text) async {
        expect(danmaku.addDanmaku(DanmakuContentItem(text)), isTrue);
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      expect(await drawn(), isFalse);
      await say('一');
      expect(await drawn(), isTrue);

      await bridge.error('decoder', code: 'DECODING_FAILED');
      await tester.pump();
      await tester.pump();
      expect(exo().failed.value, isNotNull);
      expect(danmaku.running, isFalse);
      expect(await drawn(), isFalse);

      await pl.play();
      await tester.pump();
      expect(exo().failed.value, isNull);
      expect(danmaku.running, isTrue);
      await say('二');
      expect(await drawn(), isTrue);
      await tester.pumpWidget(const SizedBox());
      await close(tester);
    });

    // Every command in every state: a state one command forgot is how the
    // first two bugs came about. `after` is what the bridge is asked once the
    // state has run its course: `open <ms>`, a play or a pause, or a seek.
    group('play, pause and seek, a pick and 加载中', () {
      /// Puts the player in the state, and lets it run its course.
      final states =
          <
            String,
            ({
              Future<void> Function(WidgetTester) enter,
              Future<void> Function(WidgetTester) leave,
            })
          >{
            'open': (enter: (_) async {}, leave: (_) async {}),
            'retrying': (
              enter: cut,
              leave: (tester) => tester.pump(const Duration(seconds: 4)),
            ),
            'fetching a link': (
              enter: (tester) {
                page.answer = Completer();
                return refuse(tester);
              },
              leave: answer,
            ),
            'failed': (
              enter: (tester) async {
                await bridge.error('decoder', code: 'DECODING_FAILED');
                await tester.pump();
              },
              leave: (_) async {},
            ),
            'ended': (
              enter: (tester) async {
                await bridge.position(600);
                await bridge.state(exoEnded);
                await tester.pump();
              },
              leave: (_) async {},
            ),
          };
      final commands = <String, Future<void> Function()>{
        'play': () => pl.play(),
        'pause': () => pl.pause(),
        'seek': () => pl.seekTo(to),
        // 解码格式, as any menu's pick that ends in `updatePlayer`.
        'a pick': () async => page
          ..currentDecodeFormats = VideoDecodeFormatType.AV1
          ..updatePlayer(),
        // Upstream's loading sign, which its own retry reopens by too.
        'a tap on 加载中': () async => pl.refreshPlayer(),
      };

      /// The state, whether the video was paused there, the command: what the
      /// bridge is asked, whether it plays then, and where it is. Upstream
      /// plays on after a pick, also of a paused video; a fresh link keeps it
      /// as it was left.
      const table = <(String, bool, String), (List<String>, bool, int)>{
        ('open', false, 'play'): (['play'], true, 60),
        ('open', false, 'pause'): (['pause'], false, 60),
        ('open', false, 'seek'): (['seek 90000'], true, 60),
        ('open', true, 'play'): (['play'], true, 60),
        ('open', true, 'pause'): (['pause'], false, 60),
        ('open', true, 'seek'): (['seek 90000'], false, 60),
        ('open', false, 'a pick'): (['open 60000 AV1'], true, 60),
        ('open', true, 'a pick'): (['open 60000 AV1'], true, 60),
        ('open', false, 'a tap on 加载中'): (['open 60000'], true, 60),
        ('retrying', false, 'play'): (['open 60000'], true, 60),
        ('retrying', false, 'pause'): (['open 60000'], false, 60),
        ('retrying', false, 'seek'): (['open 90000'], true, 90),
        ('retrying', true, 'play'): (['open 60000'], true, 60),
        ('retrying', true, 'pause'): (['open 60000'], false, 60),
        ('retrying', true, 'seek'): (['open 90000'], false, 90),
        ('retrying', false, 'a pick'): (['open 60000 AV1'], true, 60),
        ('retrying', true, 'a pick'): (['open 60000 AV1'], true, 60),
        ('retrying', false, 'a tap on 加载中'): (['open 60000'], true, 60),
        ('fetching a link', false, 'play'): (['open 60000'], true, 60),
        ('fetching a link', false, 'pause'): (['open 60000'], false, 60),
        ('fetching a link', false, 'seek'): (['open 90000'], true, 90),
        ('fetching a link', true, 'play'): (['open 60000'], true, 60),
        ('fetching a link', true, 'pause'): (['open 60000'], false, 60),
        ('fetching a link', true, 'seek'): (['open 90000'], false, 90),
        ('fetching a link', false, 'a pick'): (['open 60000 AV1'], true, 60),
        ('fetching a link', true, 'a pick'): (['open 60000 AV1'], false, 60),
        ('fetching a link', false, 'a tap on 加载中'): (['open 60000'], true, 60),
        ('fetching a link', true, 'a tap on 加载中'): (['open 60000'], false, 60),
        ('failed', false, 'play'): (['open 60000'], true, 60),
        ('failed', false, 'pause'): ([], false, 60),
        ('failed', false, 'seek'): ([], false, 90),
        ('failed', false, 'a pick'): (['open 60000 AV1'], true, 60),
        ('failed', true, 'play'): (['open 60000'], true, 60),
        ('failed', true, 'pause'): ([], false, 60),
        ('failed', true, 'seek'): ([], false, 90),
        ('failed', true, 'a pick'): (['open 60000 AV1'], true, 60),
        ('ended', false, 'play'): (['seek 0', 'play'], true, 600),
        ('ended', false, 'pause'): (['pause'], false, 600),
        ('ended', false, 'seek'): (['seek 90000'], false, 600),
        ('ended', false, 'a pick'): (['open 600000 AV1'], true, 600),
      };

      for (final MapEntry(key: (state, paused, command), :value)
          in table.entries) {
        testWidgets('$command, $state${paused ? ' and paused' : ''}', (
          tester,
        ) async {
          final (asked, plays, at) = value;
          await open(tester, paused: paused);
          await states[state]!.enter(tester);
          bridge.calls.clear();
          await commands[command]!();
          await tester.pump();
          await states[state]!.leave(tester);

          final opens = asked.any((e) => e.startsWith('open'));
          expect([
            for (final c in bridge.calls)
              if (c.method == 'open')
                'open ${(c.arguments as Map)['startMs']}'
                    '${'${(c.arguments as Map)['video']}'.contains('AV1') ? ' AV1' : ''}'
              else if (c.method == 'seek')
                'seek ${(c.arguments as Map)['ms']}'
              // Around a reopen, the app's own: what counts is where it ends.
              else if (!opens && {'play', 'pause'}.contains(c.method))
                if (state != 'failed') c.method,
          ], asked);
          expect(exo().state.playing, plays);
          expect(exo().state.position, Duration(seconds: at));
          expect(exo().failed.value != null, state == 'failed' && !opens);
          // The app counts it the same, and only then has the sound.
          expect(pl.playerStatus.isPlaying, plays);
          if (state != 'failed' && state != 'ended') {
            expect(focus.active, plays);
          }

          // 重试 opens where the seek left it.
          if (state == 'failed' && !opens) {
            await pl.play();
            await tester.pump();
            expect(bridge.lastOpen['startMs'], at * 1000);
            expect(exo().state.playing, isTrue);
          }
          await close(tester);
        });
      }
    });

    // The bridge has one player for every open, and its events go by the
    // open Dart is at: a refused speed isn't heard once the next has begun.
    group('倍速 after a refusal that the next open covered (M27.21)', () {
      late double plays;
      late List<String> toasts;
      Completer<void>? trip;

      /// [open], with 1.5x picked. [plays] is what the bridge plays at: what
      /// it was told last, or 1x where it refused.
      Future<void> pick(WidgetTester tester) async {
        toasts = [];
        TvExoPlayer.rateToast = toasts.add;
        TvExoPlayer.ratePage = () => pl;
        addTearDown(() {
          TvExoPlayer.rateToast = (_) {};
          TvExoPlayer.ratePage = () => null;
        });
        await open(tester);
        plays = 1;
        bridge.hold = (call) async {
          final args = call.arguments;
          if (call.method == 'setRate') plays = args['rate'];
          if (call.method == 'open') plays = args['rate'] ?? plays;
          if (call.method == 'setNormalization') await trip?.future;
        };
        await pl.setPlaybackSpeed(1.5);
      }

      /// The sound of the open [gen], or of the last one, takes no speed.
      Future<void> refuseSpeed(WidgetTester tester, {int? gen}) async {
        final asked = plays;
        plays = 1;
        await bridge.send('rateRefused', {
          'asked': asked,
          'rate': 1.0,
        }, gen: gen);
        await tester.pump();
      }

      void both(double speed) {
        expect(plays, speed);
        expect(exo().state.rate, speed);
        expect(pl.playbackSpeed, speed);
      }

      /// [next] begins, and only then comes the refusal of the last sound.
      Future<void> cover(
        WidgetTester tester,
        Future<void> Function(WidgetTester) next,
      ) async {
        final last = bridge.gen! as int;
        trip = Completer();
        await next(tester);
        await refuseSpeed(tester, gen: last);
        expect(toasts, isEmpty);
        trip!.complete();
        trip = null;
        await tester.pump();
      }

      final opens = <String, Future<void> Function(WidgetTester)>{
        '下集': (tester) async {
          page.changeEpisode(2);
          await tester.pump();
        },
        '画质 or 音质': (tester) async {
          page.updatePlayer();
          await tester.pump();
        },
        'a retry': (tester) async {
          await cut(tester);
          await tester.pump(const Duration(seconds: 4));
        },
        'a fresh link': refuse,
        'a pick that waits for the fresh link': (tester) async {
          page.answer = Completer();
          await refuse(tester);
          page.updatePlayer();
          await answer(tester);
        },
        '重试': (tester) async {
          await bridge.error('decoder', code: 'DECODING_FAILED');
          await tester.pump();
          unawaited(pl.play());
          await tester.pump();
        },
        'a tap on 加载中': (tester) async {
          unawaited(pl.refreshPlayer());
          await tester.pump();
        },
      };
      for (final MapEntry(key: way, value: next) in opens.entries) {
        testWidgets('$way: the new sound takes it, or says why not', (
          tester,
        ) async {
          await pick(tester);
          await cover(tester, next);
          both(1.5);
          expect(toasts, isEmpty);

          await refuseSpeed(tester);
          both(1);
          expect(toasts, hasLength(1));
          // The same speed again is a pick again.
          await pl.setPlaybackSpeed(1.5);
          both(1.5);
          await close(tester);
        });
      }

      testWidgets('a live room plays at 1x, and the video after it at the '
          '倍速 again', (tester) async {
        await pick(tester);
        await cover(tester, (tester) async {
          PlPlayerController.getInstance(isLive: true);
          unawaited(
            pl.setDataSource(
              NetworkSource(
                videoSource: 'https://cdn/live.flv',
                audioSource: null,
              ),
              isLive: true,
            ),
          );
          await tester.pump();
        });
        expect(plays, 1);
        expect(exo().state.rate, 1);
        await cut(tester);
        await tester.pump(const Duration(seconds: 4));
        expect(plays, 1);

        pl.isLive = false;
        page.changeEpisode(2);
        await tester.pump();
        both(1.5);
        await refuseSpeed(tester);
        both(1);
        expect(toasts, hasLength(1));
        await close(tester);
      });

      testWidgets('长按倍速 goes on over the next open until it is let go, or '
          'refused', (tester) async {
        for (final refused in [false, true]) {
          await pick(tester);
          await pl.setLongPressStatus(true);
          both(3);
          await cover(tester, opens['下集']!);
          both(3);
          expect(pl.longPressStatus.value, isTrue);
          if (refused) {
            await refuseSpeed(tester);
            both(1);
            expect(pl.longPressStatus.value, isFalse);
          }
          await pl.setLongPressStatus(false);
          both(refused ? 1 : 1.5);
          expect(toasts, hasLength(refused ? 1 : 0));
          await close(tester);
        }
      });

      testWidgets('a pick during the open\'s round trips counts', (
        tester,
      ) async {
        await pick(tester);
        await cover(tester, (tester) async {
          await opens['下集']!(tester);
          await pl.setPlaybackSpeed(2);
        });
        expect(bridge.lastOpen['rate'], 2);
        both(2);
        await close(tester);
      });

      test(
        'a player that the bridge could only make for this open has it',
        () async {
          final bridge = ExoBridge();
          var works = false;
          bridge.hold = (call) async {
            if (call.method == 'create' && !works) {
              throw PlatformException(code: 'exo');
            }
          };
          final player = await TvExoPlayer.create(isLive: () => false);
          await player.setRate(1.5);
          works = true;
          await player.open(const Media(exoVideoUrl));
          expect(bridge.lastOpen['rate'], 1.5);
          await player.dispose();
        },
      );

      // `TvExoSpeedSinkTest` has what follows from it.
      test('Kotlin asks for it once it has the new media', () {
        final engine = File(
          'android/app/src/main/kotlin/com/example/piliplus/tv/exo/TvExoEngine.kt',
        ).readAsStringSync();
        expect(
          engine,
          matches(
            RegExp(
              r'p\.setMediaSource\(source, o\.startMs\)\s*\}\s*'
              r'speedPick\.onOpen\(p, speedSink, o\.gen, o\.rate\)',
            ),
          ),
        );
        expect(engine, contains('speedPick.onRefused(player, open, speed)'));
      });
    });
  });

  group('error wording', () {
    String text(Map args, {bool live = false, int? retried}) =>
        TvExoPlayer.failureText(args, live: live, retried: retried);

    test('each kind the bridge sends has its own words', () {
      expect(
        text({'kind': 'unsupported', 'dolbyVision': true, 'profile': 7}),
        '此设备没有可播放该杜比视界视频（Profile 7）的解码器，已停止播放',
      );
      expect(
        text({'kind': 'unsupported', 'width': 7680, 'height': 4320}),
        '此设备的解码器不支持该视频流（未知编码 7680×4320），已停止播放',
      );
      expect(
        text({'kind': 'format', 'code': 'PARSING_CONTAINER_MALFORMED'}),
        '无法解析该视频流（PARSING_CONTAINER_MALFORMED），已停止播放',
      );
      expect(text({'kind': 'decoder'}), '解码器出错（decoder），已停止播放');
      expect(
        text({'kind': 'audio', 'code': 'AUDIO_TRACK_INIT_FAILED'}),
        '音频输出出错（AUDIO_TRACK_INIT_FAILED），已停止播放',
      );
      expect(text({'kind': 'ended'}, live: true), '直播已断开，重连失败');
      expect(text({'kind': 'other'}), 'ExoPlayer 播放失败（other），已停止播放');
    });

    test('an HTTP status is named before the code, and a spent budget says '
        'how many tries', () {
      expect(
        text({'kind': 'http', 'status': 403, 'code': 'IO_BAD_HTTP_STATUS'}),
        'ExoPlayer 播放失败（HTTP 403），已停止播放',
      );
      expect(
        text({'kind': 'http', 'status': 403}, retried: 3),
        '视频链接打开失败（HTTP 403），已重试 3 次',
      );
      expect(
        text({'kind': 'behindLiveWindow'}, live: true, retried: 5),
        '直播连接失败（behindLiveWindow），已重试 5 次',
      );
      // No retry ran: a 仍要尝试, or a direct 403's fresh link (`N6`, M19.8).
      expect(
        text({'kind': 'http', 'status': 403}, retried: 0),
        '视频链接打开失败（HTTP 403），已停止播放',
      );
      expect(
        text({'kind': 'network'}, live: true, retried: 0),
        '直播连接失败（network），已停止播放',
      );
    });

    test('a permanent IO error says the link failed, with no retry (N6)', () {
      expect(
        text({'kind': 'io', 'code': 'ERROR_CODE_IO_FILE_NOT_FOUND'}),
        '视频链接打开失败（ERROR_CODE_IO_FILE_NOT_FOUND），已停止播放',
      );
      expect(
        text({'kind': 'io', 'status': 416}, live: true),
        '直播连接失败（HTTP 416），已停止播放',
      );
    });

    test('retries wait 4, 6 and 10 s for a video and 4 s for a live room, '
        'after upstream\'s own 3 s retry', () {
      expect(
        [for (var a = 1; a <= 4; a++) TvExoPlayer.retryDelay(a, live: false)],
        const [
          Duration(seconds: 4),
          Duration(seconds: 6),
          Duration(seconds: 10),
          Duration(seconds: 10),
        ],
      );
      expect(TvExoPlayer.retryDelay(5, live: true), const Duration(seconds: 4));
      expect(
        exoUpstreamRetries(TvExoPlayer.retryErrorText(exoVideoUrl)),
        isTrue,
      );
      expect(
        exoUpstreamRetries(
          TvExoPlayer.retryErrorText('http://127.0.0.1:41234/v.m4s'),
        ),
        isTrue,
      );
      expect(exoUpstreamIgnores(TvExoPlayer.failureErrorText('x')), isTrue);
    });
  });

  group('a link past its deadline (M19.4)', () {
    final deadline = DateTime.utc(2026, 11, 29, 12);
    late DateTime now;

    setUp(() {
      now = deadline.subtract(const Duration(hours: 1));
      TvExoPlayer.clock = () => now;
    });
    tearDown(() => TvExoPlayer.clock = DateTime.now);

    TvExoHudHooks hooks(Future<void> Function() fetch, {bool known = true}) {
      final h = TvExoHudHooks(
        lowerQuality: () => null,
        refetch: () => fetch,
        linkDeadline: () => known ? deadline : null,
      );
      TvExoPlayer.addHooks(h);
      addTearDown(() => TvExoPlayer.removeHooks(h));
      return h;
    }

    const fresh = Media('https://upos-sz-mirrorcos.bilivideo.com/v.m4s?e=2');

    test('a play link\'s deadline is read from its query', () {
      expect(
        TvExoPlayer.deadlineOf(
          'https://upos-sz-mirrorcos.bilivideo.com/v.m4s?e=1&deadline=1764417600&gen=playurlv2',
        ),
        DateTime.fromMillisecondsSinceEpoch(1764417600 * 1000),
      );
      expect(TvExoPlayer.deadlineOf(exoVideoUrl), isNull);
      expect(TvExoPlayer.deadlineOf('https://x/v.m4s?deadline=soon'), isNull);
      expect(TvExoPlayer.deadlineOf('http://127.0.0.1:8080/3'), isNull);
      expect(TvExoPlayer.deadlineOf(null), isNull);
    });

    testWidgets('Play after a pause past the deadline fetches a fresh link '
        'at once, and it plays', (tester) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var fetched = 0;
      hooks(() async {
        fetched++;
        // Upstream's reopen, with its `playerInit` hook (`F4`, M19.9).
        await player.open(
          fresh,
          play: TvExoPlayer.refetchAutoplay(player) ?? false,
        );
      });
      await player.open(const Media(exoVideoUrl));
      await bridge.state(exoReady);
      await bridge.send('position', {'pos': 61000, 'buf': 70000, 'dur': 3e6});
      await player.pause();
      await bridge.state(exoReady, play: false);

      // Ten hours later, the TV woken.
      now = deadline.add(const Duration(hours: 9));
      bridge.calls.clear();
      await player.play();
      await tester.pump();
      expect(fetched, 1);
      expect(bridge.methods, isNot(contains('play')));
      expect(bridge.lastOpen['video'], fresh.uri);
      // The reopen plays, as Play asked.
      expect(bridge.lastOpen['play'], isTrue);
      expect(player.failed.value, isNull);
      await player.dispose();
    });

    testWidgets('Play well before the deadline just plays; within the margin '
        'it fetches', (tester) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var fetched = 0;
      hooks(() async {
        fetched++;
        await player.open(fresh);
      });
      await player.open(const Media(exoVideoUrl));
      await bridge.state(exoReady);
      await player.pause();
      now = deadline.subtract(
        TvExoPlayer.linkMargin + const Duration(seconds: 1),
      );
      await player.play();
      expect(fetched, 0);
      expect(bridge.methods.last, 'play');

      await player.pause();
      now = deadline.subtract(TvExoPlayer.linkMargin);
      await player.play();
      await tester.pump();
      expect(fetched, 1);
      await player.dispose();
    });

    testWidgets('a timeout past the deadline fetches at once instead of '
        'three retries on the dead link', (tester) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var fetched = 0;
      hooks(() async {
        fetched++;
        await player.open(fresh);
      });
      await player.open(const Media(exoVideoUrl));
      await bridge.state(exoReady);

      // Before the deadline a timeout retries as before.
      await bridge.error('network', recoverable: true, code: 'IO_TIMEOUT');
      expect(fetched, 0);
      await tester.pump(const Duration(seconds: 4));
      expect(bridge.opens, hasLength(2));
      await bridge.state(exoReady);

      now = deadline.add(const Duration(minutes: 1));
      await bridge.error('network', recoverable: true, code: 'IO_TIMEOUT');
      await tester.pump();
      expect(fetched, 1);
      expect(bridge.lastOpen['video'], fresh.uri);
      await player.dispose();
    });

    testWidgets('a fresh link that can\'t be fetched ends on the failure '
        'screen, and Select tries again', (tester) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var fetched = 0;
      var online = false;
      hooks(() async {
        fetched++;
        if (!online) throw Exception('no network');
        await player.open(fresh);
      });
      await player.open(const Media(exoVideoUrl));
      await bridge.state(exoReady);
      await player.pause();
      now = deadline.add(const Duration(hours: 1));
      await player.play();
      await tester.pump();
      expect(fetched, 1);
      expect(player.failed.value, '视频链接打开失败（链接已过期），已停止播放');

      online = true;
      await player.play();
      await tester.pump();
      expect(fetched, 2);
      expect(player.failed.value, isNull);
      expect(bridge.lastOpen['video'], fresh.uri);
      await player.dispose();
    });

    testWidgets('a paused video woken past its deadline fetches a fresh link '
        'at once, and another when a host refuses it; both open paused', (
      tester,
    ) async {
      TvExoHosts.clear();
      addTearDown(TvExoHosts.clear);
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var linkDeadline = deadline;
      var fetched = 0;
      final h = TvExoHudHooks(
        lowerQuality: () => null,
        refetch: () => () async {
          fetched++;
          linkDeadline = now.add(const Duration(hours: 2));
          await player.open(
            Media('${fresh.uri}&fresh=$fetched'),
            play: TvExoPlayer.refetchAutoplay(player) ?? false,
          );
        },
        linkDeadline: () => linkDeadline,
      );
      TvExoPlayer.addHooks(h);
      addTearDown(() => TvExoPlayer.removeHooks(h));
      await player.open(const Media(exoVideoUrl));
      await bridge.state(exoReady);
      await bridge.send('position', {'pos': 29600, 'buf': 90000, 'dur': 3e6});
      await player.pause();
      await bridge.state(exoReady, play: false);

      // Woken past the deadline, the paused player loads again: 403.
      now = deadline.add(const Duration(minutes: 10));
      await bridge.error(
        'http',
        recoverable: true,
        status: 403,
        extra: {'host': 'upos-sz-mirrorcos.bilivideo.com'},
      );
      await tester.pump();
      expect(fetched, 1);
      expect(TvExoHosts.refused, isEmpty);
      expect(bridge.lastOpen['play'], isFalse);

      // The fresh link's audio is on a host that refuses this network
      // (2026-12-02's run B): one more link, still paused.
      await bridge.error(
        'http',
        recoverable: true,
        status: 403,
        extra: {'host': 'upos-hz-mirrorakam.akamaized.net'},
      );
      await tester.pump();
      expect(fetched, 2);
      expect(TvExoHosts.refused, {'upos-hz-mirrorakam.akamaized.net'});
      expect(bridge.lastOpen['play'], isFalse);
      expect(player.failed.value, isNull);
      await player.dispose();
    });

    testWidgets('an expired link\'s 403 doesn\'t mark its host as refusing', (
      tester,
    ) async {
      TvExoHosts.clear();
      addTearDown(TvExoHosts.clear);
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var fetched = 0;
      hooks(() async {
        fetched++;
        await player.open(fresh);
      });
      await player.open(const Media(exoVideoUrl));
      await bridge.state(exoReady);
      now = deadline.add(const Duration(minutes: 1));
      await bridge.error(
        'http',
        recoverable: true,
        status: 403,
        extra: {'host': 'upos-sz-mirrorcos.bilivideo.com'},
      );
      await tester.pump();
      expect(fetched, 1);
      expect(TvExoHosts.refused, isEmpty);
      await player.dispose();
    });

    testWidgets('no deadline known, or a live room: no early fetch', (
      tester,
    ) async {
      final bridge = ExoBridge();
      var live = false;
      final player = await TvExoPlayer.create(isLive: () => live);
      var fetched = 0;
      hooks(() async => fetched++, known: false);
      await player.open(const Media(exoVideoUrl));
      await bridge.state(exoReady);
      await player.pause();
      now = deadline.add(const Duration(hours: 5));
      await player.play();
      expect(fetched, 0);
      expect(bridge.methods.last, 'play');

      TvExoPlayer.removeHooks(TvExoPlayer.hooks!);
      hooks(() async => fetched++);
      live = true;
      await player.open(const Media('https://live/room.m3u8'));
      await bridge.state(exoReady);
      await player.pause();
      await player.play();
      expect(fetched, 0);
      expect(bridge.methods.last, 'play');
      await player.dispose();
    });

    testWidgets('surfaceBound(afterLoss: true) while paused past deadline '
        'refetches immediately and drives recovering state until firstFrame', (
      tester,
    ) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var fetched = 0;
      final gate = Completer<void>();
      hooks(() async {
        fetched++;
        await gate.future;
        await player.open(
          fresh,
          play: TvExoPlayer.refetchAutoplay(player) ?? false,
        );
      });
      await player.open(const Media(exoVideoUrl));
      await bridge.state(exoReady);
      await player.pause();
      await bridge.state(exoReady, play: false);
      expect(player.recovering.value, isNull);

      now = deadline.add(const Duration(minutes: 10));
      final beforeCalls = bridge.calls.length;
      await bridge.send('surfaceBound', {'afterLoss': true});
      await tester.pump();
      expect(fetched, 1);
      expect(bridge.methods.sublist(beforeCalls), contains('stop'));
      expect(player.recovering.value, '正在刷新链接…');

      gate.complete();
      await tester.pump();
      expect(bridge.lastOpen['video'], fresh.uri);
      expect(bridge.lastOpen['play'], isFalse);
      expect(player.recovering.value, '正在恢复画面…');

      await bridge.send('firstFrame', {'ms': 180});
      expect(player.recovering.value, isNull);
      await player.dispose();
    });

    testWidgets('surfaceBound(afterLoss: true) with fresh link and '
        'surfaceBound(afterLoss: false) with expired link do not refetch', (
      tester,
    ) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var fetched = 0;
      hooks(() async {
        fetched++;
        await player.open(fresh);
      });
      await player.open(const Media(exoVideoUrl));
      await bridge.state(exoReady);
      await player.pause();
      await bridge.state(exoReady, play: false);

      // Fresh link + afterLoss: true -> no refetch, recovering stays null.
      await bridge.send('surfaceBound', {'afterLoss': true});
      await tester.pump();
      expect(fetched, 0);
      expect(player.recovering.value, isNull);

      // Expired link + afterLoss: false -> ignored, no refetch.
      now = deadline.add(const Duration(minutes: 10));
      await bridge.send('surfaceBound', {'afterLoss': false});
      await tester.pump();
      expect(fetched, 0);
      expect(player.recovering.value, isNull);
      await player.dispose();
    });

    testWidgets('play() and fatal failure clear recovering.value to null', (
      tester,
    ) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var linkDeadline = deadline;
      final h = TvExoHudHooks(
        lowerQuality: () => null,
        refetch: () => () async {
          linkDeadline = now.add(const Duration(hours: 2));
          await player.open(
            fresh,
            play: TvExoPlayer.refetchAutoplay(player) ?? false,
          );
        },
        linkDeadline: () => linkDeadline,
      );
      TvExoPlayer.addHooks(h);
      addTearDown(() => TvExoPlayer.removeHooks(h));
      await player.open(const Media(exoVideoUrl));
      await bridge.state(exoReady);
      await player.pause();
      await bridge.state(exoReady, play: false);

      // Enter '正在恢复画面…', then play() clears it immediately.
      now = deadline.add(const Duration(minutes: 10));
      await bridge.send('surfaceBound', {'afterLoss': true});
      await tester.pump();
      expect(player.recovering.value, '正在恢复画面…');
      await player.play();
      expect(player.recovering.value, isNull);

      // Enter '正在恢复画面…' again, then _fail() clears it.
      await player.pause();
      await bridge.state(exoReady, play: false);
      now = linkDeadline.add(const Duration(minutes: 10));
      await bridge.send('surfaceBound', {'afterLoss': true});
      await tester.pump();
      expect(player.recovering.value, '正在恢复画面…');
      await bridge.error('decoder', code: 'DECODING_FAILED');
      expect(player.failed.value, isNotNull);
      expect(player.recovering.value, isNull);
      await player.dispose();
    });

    testWidgets('TvExoView shows recovery overlay under Directionality only '
        'and hides it on firstFrame or failure', (tester) async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      var linkDeadline = deadline;
      Completer<void>? gate;
      final h = TvExoHudHooks(
        lowerQuality: () => null,
        refetch: () => () async {
          await gate?.future;
          linkDeadline = now.add(const Duration(hours: 2));
          await player.open(
            fresh,
            play: TvExoPlayer.refetchAutoplay(player) ?? false,
          );
        },
        linkDeadline: () => linkDeadline,
      );
      TvExoPlayer.addHooks(h);
      addTearDown(() => TvExoPlayer.removeHooks(h));
      await player.open(const Media(exoVideoUrl));
      await bridge.state(exoReady);
      await player.pause();
      await bridge.state(exoReady, play: false);

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox(
            width: 640,
            height: 360,
            child: TvExoView(
              player: player,
              videoFit: VideoFitType.contain,
              alignment: Alignment.center,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);

      gate = Completer<void>();
      now = deadline.add(const Duration(minutes: 10));
      await bridge.send('surfaceBound', {'afterLoss': true});
      await tester.pump();
      expect(find.text('正在刷新链接…'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      gate.complete();
      await tester.pump();
      expect(find.text('正在恢复画面…'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await bridge.send('firstFrame', {'ms': 120});
      await tester.pump();
      expect(find.text('正在恢复画面…'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      // Failure hides the recovery overlay even if recovering was active.
      await bridge.state(exoReady, play: false);
      gate = null;
      now = linkDeadline.add(const Duration(minutes: 10));
      await bridge.send('surfaceBound', {'afterLoss': true});
      await tester.pump();
      expect(find.text('正在恢复画面…'), findsOneWidget);
      await bridge.error('decoder', code: 'DECODING_FAILED');
      await tester.pump();
      expect(find.text('正在恢复画面…'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.textContaining('解码器出错'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await player.dispose();
    });
  });

  group('a hung media service (M19.6)', () {
    void answer(Future<Object?> Function(MethodCall call) handler) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(exoChannel, handler);
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(exoChannel, null),
      );
    }

    final toasts = <String>[];

    setUp(() {
      TvExoPlayer.clearAudioSupportForTesting();
      TvExoPlayer.mediaServiceHung.value = false;
      TvExoPlayer.codecQueryTimeout = const Duration(milliseconds: 50);
      toasts.clear();
      TvExoPlayer.hungToast = toasts.add;
    });

    tearDown(() {
      TvExoPlayer.mediaServiceHung.value = false;
      TvExoPlayer.codecQueryTimeout = const Duration(seconds: 8);
    });

    test('a decoder query with no answer gives up, and says the service '
        'is hung', () async {
      answer((call) => Completer<Object?>().future);
      expect(
        TvExoPlayer.codecQueryTimeout,
        lessThan(const Duration(seconds: 1)),
      );
      await expectLater(
        TvExoPlayer.codecQuery<List>('supports', const []),
        throwsA(
          isA<PlatformException>().having(
            (e) => e.code,
            'code',
            TvExoPlayer.mediaServiceHungCode,
          ),
        ),
      );
      expect(TvExoPlayer.mediaServiceHung.value, isTrue);
      expect(toasts, [TvExoPlayer.mediaServiceHungText]);
      // Said once, not on every query while it lasts.
      await expectLater(
        TvExoPlayer.codecQuery<List>('supports', const []),
        throwsA(isA<PlatformException>()),
      );
      expect(toasts, hasLength(1));
    });

    test('the default timeout leaves a slow first codec list room', () {
      TvExoPlayer.codecQueryTimeout = const Duration(seconds: 8);
      expect(
        TvExoPlayer.codecQueryTimeout,
        greaterThanOrEqualTo(const Duration(seconds: 5)),
      );
    });

    test('the bridge\'s own refusal (its query thread still waits) says '
        'the same, and a later answer clears it', () async {
      var hung = true;
      answer((call) async {
        if (hung) {
          throw PlatformException(code: TvExoPlayer.mediaServiceHungCode);
        }
        return ['decode'];
      });
      await expectLater(
        TvExoPlayer.codecQuery<List>('audioSupport', ['mp4a.40.2']),
        throwsA(isA<PlatformException>()),
      );
      expect(TvExoPlayer.mediaServiceHung.value, isTrue);
      hung = false;
      expect(await TvExoPlayer.codecQuery<List>('audioSupport', ['x']), [
        'decode',
      ]);
      expect(TvExoPlayer.mediaServiceHung.value, isFalse);
    });

    test('any other bridge error is no hang', () async {
      answer((call) async => throw PlatformException(code: 'exo'));
      await expectLater(
        TvExoPlayer.codecQuery<Map>('capabilities'),
        throwsA(isA<PlatformException>()),
      );
      expect(TvExoPlayer.mediaServiceHung.value, isFalse);
    });

    test('音质\'s audio support with no answer reads as unknown, not a '
        'failure', () async {
      answer((call) => Completer<Object?>().future);
      expect(await TvExoPlayer.audioSupport(['ec-3', null]), [null, null]);
      expect(TvExoPlayer.mediaServiceHung.value, isTrue);
    });

    test('an open while it hangs goes to the failure screen with why, and '
        'asks the bridge to open nothing', () async {
      final bridge = ExoBridge();
      final player = await TvExoPlayer.create(isLive: () => false);
      TvExoPlayer.mediaServiceHung.value = true;
      await player.open(Media(exoEdl(exoVideoUrl, exoAudioUrl)));
      expect(player.failed.value, TvExoPlayer.mediaServiceHungText);
      expect(bridge.methods, isNot(contains('open')));
      expect(player.state.playing, isFalse);
      await player.dispose();
    });
  });

}

/// The app's audio focus, as far as who has it goes.
class _Focus extends Fake implements AudioSessionHandler {
  bool active = false;

  @override
  Future<bool> setActive(bool active) async => this.active = active;
}

/// Upstream's video page as far as its play links go (`queryVideoUrl`,
/// `playerInit`, `onReset` in `lib/pages/video/controller.dart` and
/// `positionListener` in `view.dart`), with this player's hooks where
/// upstream's file has them (`tv_exo_hooks_test.dart`), over the app's own
/// [PlPlayerController].
class _VideoPage extends Fake implements VideoDetailController {
  _VideoPage(this.plPlayerController);

  /// 首选解码格式.
  static const order = [
    VideoDecodeFormatType.AVC,
    VideoDecodeFormatType.HEVC,
    VideoDecodeFormatType.AV1,
  ];

  @override
  final PlPlayerController plPlayerController;

  @override
  final RxInt cid = 1.obs;

  @override
  bool get isClosed => false;

  @override
  final RxBool videoState = true.obs;

  @override
  bool isFileSource = false;

  @override
  final Rxn<VideoQuality> currentVideoQa = Rxn(VideoQuality.high1080);

  @override
  late PlayUrlModel data;

  @override
  VideoItem firstVideo = VideoItem(
    id: VideoQuality.high1080.code,
    quality: VideoQuality.high1080,
  );

  @override
  late VideoDecodeFormatType currentDecodeFormats;

  @override
  List<VideoDecodeFormatType> preferCodecs = order;

  @override
  Duration? defaultST;

  @override
  Duration? playedTime;

  @override
  bool isQuerying = false;

  /// Where the server says an episode was left.
  Duration progress = Duration.zero;

  /// Holds the answers until it completes.
  Completer<void>? answer;

  /// The request fails.
  bool refused = false;

  /// The codec order each answer was picked by.
  final asked = <List<VideoDecodeFormatType>>[];

  /// The 画质 each answer was picked by.
  final askedQa = <int?>[];

  /// The links handed out.
  int links = 0;

  void positionListener(Duration position) => playedTime = position;

  void changeEpisode(int next) {
    plPlayerController.pause();
    playedTime = null;
    defaultST = null;
    cid.value = next;
    queryVideoUrl();
  }

  /// Opens what was picked from the link the page has.
  @override
  void updatePlayer() {
    playedTime = plPlayerController.videoPlayerController?.state.position;
    plPlayerController.isBuffering.value = false;
    playerInit();
  }

  @override
  Future<void> queryVideoUrl({
    bool fromReset = false,
    bool autoFullScreenFlag = false,
  }) async {
    if (isQuerying) return;
    isQuerying = true;
    try {
      await _query(fromReset);
    } finally {
      isQuerying = false;
    }
  }

  Future<void> _query(bool fromReset) async {
    preferCodecs = order;
    final queriedCid = cid.value;
    await answer?.future;
    if (refused) {
      final player = plPlayerController.videoPlayerController;
      expect(TvExoPlayer.isRefetching(player), isTrue);
      return;
    }
    data = PlayUrlModel.fromJson({'quality': 80});
    if (await TvExoRecovery.isStaleAnswer(this, queriedCid)) {
      return _query(false);
    }
    asked.add(preferCodecs);
    askedQa.add(plPlayerController.cacheVideoQa);
    if (!fromReset) defaultST = progress;
    currentDecodeFormats = preferCodecs.first;
    links++;
    await playerInit();
  }

  @override
  Future<void> playerInit({
    bool? autoplay,
    bool autoFullScreenFlag = false,
  }) async {
    if (TvExoRecovery.holdsOpen(this, autoplay: autoplay)) return;
    Duration? seek = defaultST ?? playedTime;
    if (seek == Duration.zero) seek = null;
    await plPlayerController.setDataSource(
      NetworkSource(
        videoSource:
            'https://cdn/${cid.value}-${currentDecodeFormats.name}.m4s'
            '?link=$links',
        audioSource: 'https://cdn/${cid.value}.m4a?link=$links',
      ),
      seekTo: seek,
      cid: cid.value,
      autoplay: autoplay ?? TvExoRecovery.refetchAutoplay(this) ?? true,
    );
    defaultST = null;
  }
}
