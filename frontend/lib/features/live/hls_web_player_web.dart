// Web-only player using hls.js for HLS, mpegts.js for raw MPEG-TS,
// and native <video> for direct MP4/WebM.
import 'dart:html' as html;
import 'dart:js' as js;
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';

class HlsWebPlayer extends StatefulWidget {
  final String url;
  final bool controls;
  final bool autoplay;
  final VoidCallback? onReady;
  final void Function(String error)? onError;

  const HlsWebPlayer({
    super.key,
    required this.url,
    this.controls = false,
    this.autoplay = true,
    this.onReady,
    this.onError,
  });

  @override
  State<HlsWebPlayer> createState() => _HlsWebPlayerState();
}

class _HlsWebPlayerState extends State<HlsWebPlayer> {
  late final String _viewType;
  html.VideoElement? _video;
  dynamic _hls;
  dynamic _mpegts;
  bool _readyCalled = false;

  void _ready() {
    if (_readyCalled) return;
    _readyCalled = true;
    widget.onReady?.call();
  }

  @override
  void initState() {
    super.initState();
    final autoplay = widget.autoplay;
    final controls = widget.controls;
    final url = widget.url;
    _viewType = 'hls-video-${url.hashCode}-${DateTime.now().microsecondsSinceEpoch}';
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
      final v = html.VideoElement()
        ..autoplay = autoplay
        ..controls = controls
        ..style.width = '100%'
        ..style.height = '100%'
        ..setAttribute('playsinline', 'true');
      _video = v;
      _load(v, url);
      return v;
    });
  }

  @override
  void didUpdateWidget(covariant HlsWebPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.url != oldWidget.url) {
      final v = _video;
      if (v != null) {
        _readyCalled = false;
        _disposePlayers();
        _load(v, widget.url);
      }
    }
  }

  void _disposePlayers() {
    try { (_hls as dynamic)?.destroy(); } catch (_) {}
    try { (_mpegts as dynamic)?.destroy(); } catch (_) {}
    _hls = null;
    _mpegts = null;
  }

  bool _isHls(String url) => url.toLowerCase().contains('.m3u8');
  bool _isDirectVideo(String url) {
    final u = url.toLowerCase();
    return u.contains('.mp4') || u.contains('.webm') || u.contains('.ogg') ||
        u.contains('.mov') || u.contains('.m4v') || u.contains('.mkv');
  }

  void _load(html.VideoElement video, String url) {
    _readyCalled = false;
    if (_isHls(url)) {
      _loadHls(video, url);
      return;
    }
    if (_isDirectVideo(url)) {
      _loadDirect(video, url);
      return;
    }
    // Otherwise assume raw MPEG-TS (IPTV) and use mpegts.js.
    _loadMpegts(video, url);
  }

  void _loadDirect(html.VideoElement video, String url) {
    video.src = url;
    video.onCanPlay.listen((_) => _ready());
    video.onPlaying.listen((_) => _ready());
    video.onLoadedData.listen((_) => _ready());
    video.onError.listen((_) => widget.onError?.call('Erro de reprodução'));
    if (widget.autoplay) {
      try { video.play(); } catch (_) {}
    }
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) _ready();
    });
  }

  void _loadHls(html.VideoElement video, String url) {
    if (html.document.getElementById('hls-js') == null) {
      final script = html.ScriptElement()
        ..id = 'hls-js'
        ..src = 'https://cdn.jsdelivr.net/npm/hls.js@1.5.13/dist/hls.min.js';
      script.onLoad.listen((_) => _attachHls(video, url));
      script.onError.listen((_) {
        // Fallback to native.
        _loadDirect(video, url);
      });
      html.document.head!.append(script);
    } else {
      _attachHls(video, url);
    }
  }

  void _attachHls(html.VideoElement video, String url) {
    dynamic hlsCtor;
    try {
      hlsCtor = js.context.callMethod('eval', ['window.Hls']);
    } catch (_) {
      hlsCtor = null;
    }
    if (hlsCtor == null) {
      _loadDirect(video, url);
      return;
    }
    bool supported = true;
    try {
      supported = (js.context.callMethod('eval', ['(window.Hls && window.Hls.isSupported) ? window.Hls.isSupported() : true']) as bool? ?? true);
    } catch (_) {}
    if (!supported) {
      _loadDirect(video, url);
      return;
    }
    js.JsObject? hlsInstance;
    try {
      hlsInstance = js.context.callMethod('eval', ['new window.Hls()']) as js.JsObject;
    } catch (_) {
      try {
        hlsInstance = js.context.callMethod('eval', ['new Hls()']) as js.JsObject;
      } catch (_) {
        widget.onError?.call('Falha ao criar Hls');
        _loadDirect(video, url);
        return;
      }
    }
    _hls = hlsInstance;
    try {
      hlsInstance!.callMethod('loadSource', [url]);
      hlsInstance.callMethod('attachMedia', [video]);
    } catch (e) {
      widget.onError?.call('Falha Hls: $e');
      _loadDirect(video, url);
      return;
    }
    video.onCanPlay.listen((_) => _ready());
    video.onPlaying.listen((_) => _ready());
    video.onLoadedData.listen((_) => _ready());
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) _ready();
    });
    video.onError.listen((_) => widget.onError?.call('Erro de reprodução'));
  }

  void _loadMpegts(html.VideoElement video, String url) {
    if (html.document.getElementById('mpegts-js') == null) {
      final script = html.ScriptElement()
        ..id = 'mpegts-js'
        ..src = 'https://cdn.jsdelivr.net/npm/mpegts.js@1.7.3/dist/mpegts.min.js';
      script.onLoad.listen((_) => _attachMpegts(video, url));
      script.onError.listen((_) {
        // Fallback to direct.
        _loadDirect(video, url);
      });
      html.document.head!.append(script);
    } else {
      _attachMpegts(video, url);
    }
  }

  void _attachMpegts(html.VideoElement video, String url) {
    dynamic ctor;
    try {
      ctor = js.context.callMethod('eval', ['window.mpegts']);
    } catch (_) {
      ctor = null;
    }
    if (ctor == null) {
      _loadDirect(video, url);
      return;
    }
    dynamic player;
    try {
      // mpegts.createPlayer(config, optionalConfig)
      player = js.context.callMethod('eval', [
        'window.mpegts.createPlayer({ type: "mpegts", isLive: true, hasAudio: true, hasVideo: true, cors: true, url: ' + _jsStr(url) + ' })'
      ]);
    } catch (e) {
      widget.onError?.call('Falha mpegts create: $e');
      _loadDirect(video, url);
      return;
    }
    _mpegts = player;
    try {
      player.callMethod('attachMediaElement', [video]);
      player.callMethod('load');
      if (widget.autoplay) {
        try { player.callMethod('play'); } catch (_) {}
        try { video.play(); } catch (_) {}
      }
    } catch (e) {
      widget.onError?.call('Falha mpegts attach: $e');
      _loadDirect(video, url);
      return;
    }
    video.onPlaying.listen((_) => _ready());
    video.onCanPlay.listen((_) => _ready());
    video.onLoadedData.listen((_) => _ready());
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted) _ready();
    });
    video.onError.listen((_) => widget.onError?.call('Erro de reprodução'));
    // Listen to mpegts error event if possible.
    try {
      player.callMethod('on', ['error', (e, d) {
        widget.onError?.call('mpegts erro: $e');
      }]);
    } catch (_) {}
  }

  String _jsStr(String s) {
    return '"' + s.replaceAll('\\', '\\\\').replaceAll('"', '\\"') + '"';
  }

  @override
  void dispose() {
    _disposePlayers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(viewType: _viewType);
  }
}
