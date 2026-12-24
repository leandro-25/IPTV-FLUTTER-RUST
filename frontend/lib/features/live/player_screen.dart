import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import '../../core/theme.dart';
import '../../data/models/channel.dart';
import 'hls_web_player.dart';
import '../../widgets/logo_image.dart';
import '../../widgets/ui.dart';
import '../../providers.dart';

class PlayerScreen extends ConsumerStatefulWidget {
  final Channel? channel;
  final String? channelId;
  const PlayerScreen({super.key, this.channel, this.channelId});

  @override
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends ConsumerState<PlayerScreen> {
  // media_kit (native)
  Player? _mkPlayer;
  VideoController? _mkController;

  Channel? _current;
  List<Channel> _playlist = const [];
  bool _showOverlay = true;
  bool _showChannelMenu = false;
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  Timer? _overlayTimer;
  final FocusNode _focusNode = FocusNode();
  String? _error;
  bool _loading = true;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _current = widget.channel;
    _init();
  }

  Future<void> _init() async {
    // load playlist for next/prev
    try {
      final channels = await ref.read(channelsProvider.future);
      _playlist = channels;
      if (_current == null && widget.channelId != null) {
        final needle = widget.channelId!.toLowerCase();
        final idx = channels.indexWhere((c) =>
            c.id.toLowerCase() == needle ||
            c.name.toLowerCase().contains(needle) ||
            c.url == widget.channelId);
        if (idx >= 0) {
          _index = idx;
          _current = channels[idx];
        }
      }
      if (_current != null) {
        final idx = channels.indexWhere((c) => c.url == _current!.url);
        _index = idx >= 0 ? idx : 0;
        _current = channels[_index];
      } else if (channels.isNotEmpty) {
        _index = 0;
        _current = channels[0];
      }
    } catch (_) {
      // still try to play the passed channel
    }
    if (_current != null) {
      await _open(_current!);
    } else {
      setState(() {
        _loading = false;
        _error = 'Nenhum canal selecionado.';
      });
    }
    _startOverlayTimer();
  }

  Future<void> _open(Channel ch) async {
    setState(() {
      _current = ch;
      _loading = true;
      _error = null;
    });
    try {
      final headers = <String, String>{};
      final ref = ch.extras['http-referrer'] ?? ch.extras['http_referrer'];
      if (ref != null) headers['Referer'] = ref;
      final ua = ch.extras['http-user-agent'];
      if (ua != null) headers['User-Agent'] = ua;

      if (kIsWeb) {
        await _openWeb(ch, headers);
      } else {
        await _openNative(ch, headers);
      }
    } catch (e) {
      setState(() {
        _error = 'Não foi possível reproduzir este canal.\n$e';
        _loading = false;
      });
    }
  }

  Future<void> _openNative(Channel ch, Map<String, String> headers) async {
    _mkPlayer ??= Player();
    _mkController ??= VideoController(_mkPlayer!);
    await _mkPlayer!.open(
      Media(ch.url, httpHeaders: headers.isEmpty ? null : headers),
      play: true,
    );
    setState(() => _loading = false);
  }

  Future<void> _openWeb(Channel ch, Map<String, String> headers) async {
    // HLS playback on web is handled by HlsWebPlayer; just mark loading.
    setState(() => _loading = true);
  }

  void _startOverlayTimer() {
    _overlayTimer?.cancel();
    _overlayTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _showOverlay = false);
    });
  }

  void _toggleOverlay() {
    setState(() => _showOverlay = !_showOverlay);
    if (_showOverlay) _startOverlayTimer();
  }

  void _toggleChannelMenu() {
    final opening = !_showChannelMenu;
    setState(() {
      _showChannelMenu = opening;
      if (opening) {
        _showOverlay = true;
        _overlayTimer?.cancel();
      }
    });
    if (!opening) {
      // return keyboard focus to the player so M keeps working
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focusNode.requestFocus();
      });
    }
  }

  void _selectChannel(Channel ch) {
    final idx = _playlist.indexWhere((c) => c.url == ch.url);
    _index = idx >= 0 ? idx : _index;
    _open(ch);
    setState(() {
      _showChannelMenu = false;
      _showOverlay = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
    _startOverlayTimer();
  }

  void _next() {
    if (_playlist.isEmpty) return;
    _index = (_index + 1) % _playlist.length;
    _open(_playlist[_index]);
    _showOverlayNow();
  }

  void _prev() {
    if (_playlist.isEmpty) return;
    _index = (_index - 1 + _playlist.length) % _playlist.length;
    _open(_playlist[_index]);
    _showOverlayNow();
  }

  void _showOverlayNow() {
    setState(() => _showOverlay = true);
    _startOverlayTimer();
  }

  Widget _statusDot(String s) {
    Color c;
    if (s == 'online') c = AppTheme.success;
    else if (s == 'offline') c = AppTheme.live;
    else c = AppTheme.muted;
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(color: c, shape: BoxShape.circle),
    );
  }

  @override
  void dispose() {
    _overlayTimer?.cancel();
    _searchCtrl.dispose();
    _focusNode.dispose();
    _mkPlayer?.dispose();
    super.dispose();
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.channelUp ||
        key == LogicalKeyboardKey.pageUp) {
      _next();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.channelDown ||
        key == LogicalKeyboardKey.pageDown) {
      _prev();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft) {
      _showOverlayNow();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      _showOverlayNow();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.space) {
      _toggleOverlay();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.goBack ||
        key == LogicalKeyboardKey.browserBack) {
      if (_showChannelMenu) {
        setState(() => _showChannelMenu = false);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _focusNode.requestFocus();
        });
        return KeyEventResult.handled;
      }
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/');
      }
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyM || key == LogicalKeyboardKey.contextMenu) {
      _toggleChannelMenu();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final ch = _current;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Focus(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: _handleKey,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _toggleOverlay,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Center(child: _buildVideo()),
              if (_showOverlay) _buildOverlay(ch),
              if (!_showChannelMenu && !_showOverlay)
                Positioned(
                  top: 16,
                  left: 16,
                  child: _OverlayButton(
                    icon: Icons.list,
                    label: 'Canais',
                    onTap: _toggleChannelMenu,
                  ),
                ),
              if (_showChannelMenu) _buildChannelMenu(),
              if (_loading)
                const Center(
                  child: CircularProgressIndicator(color: AppTheme.accent),
                ),
              if (_error != null && !_loading) _buildError(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVideo() {
    if (kIsWeb) {
      final ch = _current;
      if (ch == null) return const SizedBox.shrink();
      return HlsWebPlayer(
        url: ch.url,
        onReady: () {
          if (mounted) setState(() => _loading = false);
        },
        onError: (e) {
          if (mounted) {
            setState(() {
              _error = 'Não foi possível reproduzir este canal.\n$e';
              _loading = false;
            });
          }
        },
      );
    } else {
      final mk = _mkController;
      if (mk == null) return const SizedBox.shrink();
      return Video(
        controller: mk,
        fit: BoxFit.contain,
        controls: NoVideoControls,
      );
    }
  }

  Widget _buildOverlay(Channel? ch) {
    final favs = ref.watch(favoritesProvider);
    final isFav = ch != null && favs.contains(ch.id);
    final now = DateTime.now();
    final clock = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xF20F1014), Color(0xA60F1014), Colors.transparent, Colors.transparent, AppTheme.bg],
          stops: [0.0, 0.18, 0.35, 0.7, 1.0],
        ),
      ),
      child: Column(
        children: [
          // Top bar (OSD)
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(32, 24, 32, 0),
              child: Row(
                children: [
                  _OverlayButton(
                    icon: Icons.arrow_back,
                    label: 'Voltar',
                    onTap: () {
                      if (context.canPop()) context.pop();
                      else context.go('/');
                    },
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                'CH ${(_index + 1).toString().padLeft(3, '0')} • ${ch?.name ?? 'Canal'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: AppTheme.primary, fontSize: 12, fontWeight: FontWeight.w500),
                              ),
                            ),
                            const SizedBox(width: 10),
                            const LiveBadge(),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(ch?.primaryGroup ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AppTheme.text, fontSize: 24, fontWeight: FontWeight.w600, height: 1.25)),
                      ],
                    ),
                  ),
                  _OverlayButton(
                    icon: isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    label: isFav ? 'Favorito' : 'Favoritar',
                    onTap: () {
                      if (ch != null) ref.read(favoritesProvider.notifier).toggle(ch.id);
                    },
                  ),
                  const SizedBox(width: 12),
                  _OverlayButton(
                    icon: Icons.list_rounded,
                    label: 'Canais',
                    onTap: _toggleChannelMenu,
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceHigh,
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                      border: Border.all(color: AppTheme.outlineVariant),
                    ),
                    child: Text(clock,
                        style: const TextStyle(
                            color: AppTheme.text,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            fontFeatures: [FontFeature.tabularFigures()])),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          // Bottom controls (OSD)
          Padding(
            padding: const EdgeInsets.fromLTRB(32, 0, 32, 32),
            child: Column(
              children: [
                Row(
                  children: [
                    const Text('Transmissão ao vivo',
                        style: TextStyle(color: AppTheme.muted, fontSize: 12)),
                    const Spacer(),
                    Text('Tempo real ($clock)',
                        style: const TextStyle(color: AppTheme.primary, fontSize: 12, fontWeight: FontWeight.w500)),
                    const Spacer(),
                    const Text('Ao vivo', style: TextStyle(color: AppTheme.muted, fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    height: 6,
                    color: AppTheme.surfaceHighest,
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: 0.6,
                      child: Container(color: AppTheme.live),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    _OverlayButton(icon: Icons.skip_previous_rounded, label: 'Anterior (↓)', onTap: _prev),
                    const SizedBox(width: 12),
                    _OverlayButton(icon: Icons.skip_next_rounded, label: 'Próximo (↑)', onTap: _next),
                    const SizedBox(width: 20),
                    const Expanded(
                      child: Text(
                        'Use ↑/↓ para trocar de canal • Enter para mostrar/ocultar • Esc para voltar',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: AppTheme.muted, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChannelMenu() {
    final q = _searchQuery.trim().toLowerCase();
    final status = ref.watch(channelStatusProvider).maybeWhen(
      data: (m) => m,
      orElse: () => <String, String>{},
    );
    int rank(Channel c) {
      final s = status[c.url] ?? 'unknown';
      if (s == 'online') return 0;
      if (s == 'unknown') return 1;
      return 2;
    }
    final filtered = q.isEmpty
        ? _playlist
        : _playlist.where((c) => c.name.toLowerCase().contains(q) || c.primaryGroup.toLowerCase().contains(q)).toList();
    final items = [...filtered]..sort((a, b) {
      final r = rank(a).compareTo(rank(b));
      if (r != 0) return r;
      return a.name.compareTo(b.name);
    });
    return Positioned(
      right: 0,
      top: 0,
      bottom: 0,
      width: 400,
      child: Material(
        color: AppTheme.surfaceLow,
        child: Container(
          decoration: const BoxDecoration(
            border: Border(left: BorderSide(color: AppTheme.outlineVariant)),
          ),
          child: SafeArea(
            left: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(
                    children: [
                      const Icon(Icons.list_rounded, color: AppTheme.primary),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text('Canais',
                            style: TextStyle(color: AppTheme.text, fontSize: 20, fontWeight: FontWeight.w600)),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: AppTheme.text),
                        onPressed: () {
                          setState(() => _showChannelMenu = false);
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted) _focusNode.requestFocus();
                          });
                        },
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: TextField(
                    controller: _searchCtrl,
                    autofocus: true,
                    style: const TextStyle(color: AppTheme.text, fontSize: 13),
                    decoration: const InputDecoration(
                      hintText: 'Pesquisar canal ou categoria...',
                      prefixIcon: Icon(Icons.search, size: 18),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12),
                    ),
                    onChanged: (v) => setState(() => _searchQuery = v),
                  ),
                ),
                Expanded(
                  child: items.isEmpty
                      ? const Center(
                          child: Text('Nenhum canal encontrado',
                              style: TextStyle(color: AppTheme.muted)))
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                          itemCount: items.length,
                          itemBuilder: (context, i) {
                            final ch = items[i];
                            final isCurrent = _current?.url == ch.url;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Material(
                                color: isCurrent ? AppTheme.surfaceHigh : Colors.transparent,
                                borderRadius: BorderRadius.circular(AppTheme.radiusDefault),
                                child: ListTile(
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(AppTheme.radiusDefault)),
                                  leading: ch.logo != null
                                      ? SizedBox(
                                          width: 36,
                                          height: 36,
                                          child: LogoImage(url: ch.logo, fit: BoxFit.contain,
                                              fallback: const Icon(Icons.tv_rounded, color: AppTheme.outlineVariant)))
                                      : const Icon(Icons.tv_rounded, color: AppTheme.outlineVariant),
                                  title: Text(ch.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          color: isCurrent ? AppTheme.primary : AppTheme.text,
                                          fontSize: 14,
                                          fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w400)),
                                  subtitle: Text(ch.primaryGroup,
                                      style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _statusDot(status[ch.url] ?? 'unknown'),
                                      if (isCurrent) ...[
                                        const SizedBox(width: 8),
                                        const Icon(Icons.play_circle_fill_rounded, color: AppTheme.primary, size: 20),
                                      ],
                                    ],
                                  ),
                                  onTap: () => _selectChannel(ch),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(24),
        margin: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          border: Border.all(color: AppTheme.outlineVariant),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.warning_amber_rounded, color: AppTheme.live, size: 48),
            const SizedBox(height: 12),
            Text(_error ?? 'Erro', textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.text)),
            const SizedBox(height: 16),
            Wrap(spacing: 12, children: [
              SinalButton(
                label: 'Tentar novamente',
                primary: true,
                onTap: () {
                  if (_current != null) _open(_current!);
                },
              ),
              SinalButton(label: 'Próximo canal', onTap: _next),
            ]),
          ],
        ),
      ),
    );
  }
}

class _OverlayButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _OverlayButton({required this.icon, required this.label, required this.onTap});
  @override
  State<_OverlayButton> createState() => _OverlayButtonState();
}

class _OverlayButtonState extends State<_OverlayButton> {
  bool _focused = false;
  @override
  Widget build(BuildContext context) {
    return FocusableActionDetector(
      onShowFocusHighlight: (v) => setState(() => _focused = v),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
          widget.onTap();
          return null;
        }),
      },
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: widget.onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: _focused ? AppTheme.primary : AppTheme.surfaceHigh,
              borderRadius: BorderRadius.circular(AppTheme.radiusDefault),
              border: Border.all(
                  color: _focused ? AppTheme.primary : AppTheme.outlineVariant, width: _focused ? 2 : 1),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(widget.icon, size: 18, color: _focused ? AppTheme.onPrimary : AppTheme.text),
              const SizedBox(width: 8),
              Text(widget.label,
                  style: TextStyle(
                      color: _focused ? AppTheme.onPrimary : AppTheme.text, fontSize: 14, fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      ),
    );
  }
}
