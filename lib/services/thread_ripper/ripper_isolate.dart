// The thread ripper's loopback proxy in an isolate of its own
// (docs/tv/PLAN.md, M18.5, the spike). The isolate runs the proxy's server,
// so the players fetch from it directly and no media bytes cross between
// isolates: only the candidates registered, automatic concurrency's signals
// and close do. Automatic concurrency stays with the player here, in the
// main isolate, where the player's signals (buffer ahead, stalls) come from
// and where its learned levels outlive a video; the proxy's own signals
// (bytes delivered, pressure, demand) come back as messages, and each new
// level goes out to the proxy.
import 'dart:async';
import 'dart:isolate';

import 'package:PiliPlus/services/thread_ripper/auto_concurrency.dart';
import 'package:PiliPlus/services/thread_ripper/range_proxy.dart';

/// One video's session in the ripper's isolate: the loopback URLs the
/// player opens, and the player's automatic concurrency, if it is on.
class RipperSession {
  RipperSession._(
    this._service,
    this._id,
    this.video,
    this.audio,
    this.autoConcurrency,
  );

  final RipperIsolate _service;
  final int _id;

  /// The loopback URL for the video's candidates.
  final String video;

  /// The loopback URL for the audio's candidates, when it has any.
  final String? audio;

  /// The main isolate's controller, fed by the proxy's signals.
  final RipperAutoConcurrency? autoConcurrency;
  bool _closed = false;

  void close() {
    if (_closed) return;
    _closed = true;
    _service._close(_id);
  }
}

class RipperIsolate {
  RipperIsolate._(this._isolate, this._commands, this._receive);

  final Isolate _isolate;
  final SendPort _commands;
  final ReceivePort _receive;
  int _ids = 0;
  final _opening = <int, Completer<RipperSession>>{};
  final _auto = <int, RipperAutoConcurrency>{};
  // Each session's level callback, so a stale session's close leaves a
  // newer session's alone.
  final _onChanged = <int, void Function()>{};
  bool _dead = false;

  static Future<RipperIsolate>? _shared;
  static RipperIsolate? _current;

  /// One isolate for the app, started at the first video through the
  /// ripper. A dead isolate is replaced at the next one.
  static Future<RipperIsolate> shared() => _shared ??= _spawn().catchError(
    (Object e) {
      _shared = null;
      throw e;
    },
  );

  static Future<RipperIsolate> _spawn() async {
    final receive = ReceivePort();
    final errors = ReceivePort();
    final ready = Completer<SendPort>();
    late final RipperIsolate service;
    receive.listen((message) {
      if (!ready.isCompleted && message is SendPort) {
        ready.complete(message);
        return;
      }
      service._onMessage(message as List<Object?>);
    });
    final isolate = await Isolate.spawn(
      _main,
      receive.sendPort,
      debugName: 'ThreadRipper',
      onError: errors.sendPort,
      onExit: errors.sendPort,
      errorsAreFatal: true,
    );
    service = RipperIsolate._(isolate, await ready.future, receive);
    _current = service;
    errors.listen((_) {
      errors.close();
      service._die();
    });
    return service;
  }

  /// Starts a session for a video's candidates (and its audio's), with
  /// the proxy's settings. Throws if the isolate can't serve it; the caller
  /// plays direct then, as with the proxy in this isolate.
  Future<RipperSession> open({
    required int concurrency,
    required bool overseas,
    required List<String> customHosts,
    RipperAutoConcurrency? autoConcurrency,
    required String userAgent,
    required List<String> video,
    List<String>? audio,
    // The loopback fixtures' explicit candidates (as `registerCandidates`).
    bool asGiven = false,
  }) {
    if (_dead) return Future.error(StateError('The ripper isolate is gone'));
    final id = ++_ids;
    final done = Completer<RipperSession>();
    _opening[id] = done;
    if (autoConcurrency != null) {
      _auto[id] = autoConcurrency;
      // The proxy's level, whenever the controller changes it.
      void onChanged() =>
          _commands.send(<Object?>['threads', id, autoConcurrency.threads]);
      _onChanged[id] = onChanged;
      autoConcurrency.onChanged = onChanged;
    }
    _commands.send(<Object?>[
      'open',
      id,
      concurrency,
      overseas,
      customHosts,
      autoConcurrency?.threads,
      userAgent,
      video,
      audio,
      asGiven,
    ]);
    return done.future;
  }

  final _probes = <int, Completer<int?>>{};

  /// For tests: the concurrency [session]'s proxy runs at now.
  Future<int?> debugConcurrency(RipperSession session) {
    final done = Completer<int?>();
    _probes[session._id] = done;
    _commands.send(<Object?>['concurrency', session._id]);
    return done.future;
  }

  void _close(int id) {
    // As the proxy's own close: the controller hears no more of it, and its
    // demand drops to nothing.
    _forget(id, drop: true);
    if (!_dead) _commands.send(<Object?>['close', id]);
  }

  /// Unhooks [id] from its controller, unless a newer session has it.
  void _forget(int id, {required bool drop}) {
    final auto = _auto.remove(id);
    final onChanged = _onChanged.remove(id);
    if (auto == null || !identical(auto.onChanged, onChanged)) return;
    auto.onChanged = null;
    if (drop) auto.demand(0, auto.threads, 0);
  }

  void _onMessage(List<Object?> message) {
    final id = message[1] as int;
    switch (message[0]) {
      case 'opened':
        final done = _opening.remove(id);
        if (done == null) return;
        done.complete(
          RipperSession._(
            this,
            id,
            message[2] as String,
            message[3] as String?,
            _auto[id],
          ),
        );
      case 'failed':
        _forget(id, drop: false);
        _opening.remove(id)?.completeError(StateError(message[2] as String));
      case 'concurrency':
        _probes.remove(id)?.complete(message[2] as int?);
      case 'signal':
        final auto = _auto[id];
        if (auto == null) return;
        switch (message[2]) {
          case 'delivered':
            auto.delivered(message[3] as int);
          case 'activity':
            auto.activity();
          case 'demand':
            auto.demand(
              message[3] as int,
              message[4] as int,
              message[5] as int,
            );
          case 'slow':
            auto.slow();
          case 'pushback':
            auto.pushback();
          case 'newSession':
            auto.newSession();
        }
    }
  }

  void _die() {
    if (_dead) return;
    _dead = true;
    if (identical(_current, this)) {
      _current = null;
      _shared = null;
    }
    _receive.close();
    for (final id in _auto.keys.toList()) {
      _forget(id, drop: true);
    }
    for (final done in _opening.values) {
      done.completeError(StateError('The ripper isolate is gone'));
    }
    _opening.clear();
  }

  /// For tests: ends the isolate as a crash would.
  void kill() => _isolate.kill(priority: Isolate.immediate);
}

// ---- The isolate ----

void _main(SendPort toMain) {
  final commands = ReceivePort();
  toMain.send(commands.sendPort);
  final sessions = <int, RipperRangeProxy>{};
  final remotes = <int, _RemoteConcurrency>{};
  commands.listen((message) async {
    final m = message as List<Object?>;
    final id = m[1] as int;
    switch (m[0]) {
      case 'open':
        final threads = m[5] as int?;
        final remote = threads == null
            ? null
            : _RemoteConcurrency(threads, (signal) {
                toMain.send(<Object?>['signal', id, ...signal]);
              });
        final proxy = RipperRangeProxy(
          concurrency: m[2] as int,
          overseas: m[3] as bool,
          customHosts: (m[4] as List).cast<String>(),
          autoConcurrency: remote,
          userAgent: m[6] as String,
        );
        sessions[id] = proxy;
        if (remote != null) remotes[id] = remote;
        try {
          await proxy.start();
          final asGiven = m[9] as bool;
          String add(List<String> urls, {bool isAudio = false}) => asGiven
              ? proxy.registerCandidates(
                  urls.map(Uri.parse).toList(),
                  isAudio: isAudio,
                )
              : proxy.register(urls, isAudio: isAudio);
          final video = add((m[7] as List).cast<String>());
          final audioCandidates = (m[8] as List?)?.cast<String>();
          final audio = audioCandidates == null
              ? null
              : add(audioCandidates, isAudio: true);
          toMain.send(<Object?>['opened', id, video, audio]);
        } catch (e) {
          proxy.close();
          sessions.remove(id);
          remotes.remove(id);
          toMain.send(<Object?>['failed', id, '$e']);
        }
      case 'threads':
        remotes[id]?.level(m[2] as int);
      case 'concurrency':
        toMain.send(<Object?>['concurrency', id, sessions[id]?.concurrency]);
      case 'close':
        remotes.remove(id);
        sessions.remove(id)?.close();
    }
  });
}

/// The player's automatic concurrency as the proxy sees it in its isolate:
/// the level comes from the main isolate, and what the proxy reports goes
/// back there.
class _RemoteConcurrency extends RipperAutoConcurrency {
  _RemoteConcurrency(this._threads, this._send);

  int _threads;
  final void Function(List<Object?> signal) _send;
  bool _saturated = false;
  final _sinceActivity = Stopwatch();

  @override
  int get threads => _threads;

  void level(int threads) {
    if (threads == _threads) return;
    _threads = threads;
    onChanged?.call();
  }

  @override
  void delivered(int bytes) => _send(['delivered', bytes]);

  // Every chunk of every transfer reports activity, and the controller
  // only asks whether there was any in the last 1.5 s: one message per
  // 100 ms is enough.
  @override
  void activity() {
    if (_sinceActivity.isRunning && _sinceActivity.elapsedMilliseconds < 100) {
      return;
    }
    _sinceActivity
      ..reset()
      ..start();
    _send(const ['activity']);
  }

  @override
  void demand(int active, int limit, int queued) {
    // The controller acts only when this changes.
    final saturated = active >= limit && queued > 0;
    if (saturated == _saturated) return;
    _saturated = saturated;
    _send(['demand', active, limit, queued]);
  }

  @override
  bool slow() {
    _send(const ['slow']);
    return false;
  }

  @override
  void pushback() => _send(const ['pushback']);

  @override
  void newSession() => _send(const ['newSession']);
}
