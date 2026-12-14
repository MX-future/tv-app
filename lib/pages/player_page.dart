import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../app.dart';
import '../theme/app_palette.dart';
import '../widgets/aurora_background.dart';
import '../widgets/glass.dart';
import '../models/channel.dart';
import '../state/app_state.dart';

/// 直播播放页：默认竖屏（画面 + 频道信息卡），可切换全屏横屏。
class PlayerPage extends StatefulWidget {
  const PlayerPage({
    super.key,
    required this.channels,
    required this.initialIndex,
  });

  final List<Channel> channels;
  final int initialIndex;

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  late final Player _player;
  late VideoController _controller;
  late int _index;

  bool _buffering = true;
  String? _error;
  bool _showOverlay = true;
  Timer? _overlayTimer;

  /// 是否处于全屏（横屏沉浸）模式；默认竖屏，由用户主动进入全屏
  bool _fullscreen = false;

  /// 竖屏/全屏切换时复用同一个 Video widget，避免纹理重复创建导致闪黑
  final GlobalKey _videoKey = GlobalKey();

  // 候选播放地址（主地址 + 跨源备用）
  List<String> _candidates = [];
  int _candidateIndex = 0;
  String? _altNote; // "备用源 2/3…"
  Timer? _errorDebounce;

  /// 本次播放会话内是否已确认"移动数据继续播放"
  bool _trafficConfirmed = false;

  /// 当前流是否已成功播放过（用于区分瞬时错误与真实失败）
  bool _hasPlayed = false;
  int _channelRequest = 0;

  /// 已播放状态下收到错误后的观察计时器（等待播放器自动恢复）
  Timer? _recoverTimer;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _initOrientation();
    _player = Player();
    _controller = VideoController(_player);
    _listenPlayer();
    // AppScope.of 依赖 InheritedWidget，只能在首帧之后取；
    // 直接在 initState 里调用会在 debug 下抛依赖断言（release 下静默失败）。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _openChannel(_index, first: true);
    });
  }

  @override
  void dispose() {
    _overlayTimer?.cancel();
    _errorDebounce?.cancel();
    _recoverTimer?.cancel();
    _player.dispose();
    WakelockPlus.disable();
    _restoreOrientation();
    super.dispose();
  }

  // ---------- 系统 UI ----------

  /// 进入页面时保持竖屏，把播放画面嵌在竖屏信息页里。
  void _initOrientation() {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  /// 进入全屏：横屏 + 沉浸式（隐藏状态栏/导航栏）。
  void _enterFullscreen() {
    if (_fullscreen) return;
    setState(() {
      _fullscreen = true;
      _showOverlay = true;
    });
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _flashOverlay();
  }

  /// 退出全屏：回到竖屏信息页。
  void _exitFullscreen() {
    if (!_fullscreen) return;
    _overlayTimer?.cancel();
    setState(() {
      _fullscreen = false;
      _showOverlay = true;
    });
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  /// 离开页面时恢复竖屏与常规系统 UI。
  void _restoreOrientation() {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  // ---------- 播放 ----------

  void _listenPlayer() {
    _player.stream.buffering.listen((b) {
      if (!mounted) return;
      setState(() => _buffering = b);
    });
    _player.stream.error.listen((e) {
      if (!mounted) return;
      _onStreamError(e.isEmpty ? '播放失败' : e);
    });
    _player.stream.playing.listen((p) {
      if (!mounted) return;
      if (p) {
        // 成功播放：清除错误状态与观察计时器
        _hasPlayed = true;
        _recoverTimer?.cancel();
        _recoverTimer = null;
        setState(() {
          _error = null;
          _altNote = null;
          _buffering = false;
        });
      }
    });
  }

  /// 统一错误入口：区分瞬时错误（播放中分片失败，可自动恢复）与真实失败。
  void _onStreamError(String raw) {
    if (_hasPlayed) {
      // 已成功播放过：先观察，等待播放器自动恢复；超过时限仍未恢复才判失败
      _recoverTimer?.cancel();
      _recoverTimer = Timer(const Duration(seconds: 4), () {
        _recoverTimer = null;
        if (!mounted) return;
        if (_player.state.playing) return; // 已恢复，忽略
        _onPlayError(raw); // 确实中断，按失败处理
      });
      return;
    }
    // 尚未播放成功：直接按失败处理（尝试候选/报错）
    _onPlayError(raw);
  }

  /// 打开指定索引的频道（构建候选地址列表）。
  Future<void> _openChannel(int index, {bool first = false}) async {
    if (index < 0 || index >= widget.channels.length) return;
    final request = ++_channelRequest;
    _errorDebounce?.cancel();
    _recoverTimer?.cancel();
    final state = AppScope.of(context);

    // 流量提醒：开启"仅 WiFi 下播放"且当前为移动网络时，首次需确认
    if (!_trafficConfirmed && state.wifiOnly) {
      final isMobile = await _isMobileNetwork();
      if (!mounted || request != _channelRequest) return;
      if (isMobile) {
        final ok = await _showTrafficConfirm();
        if (!mounted || request != _channelRequest) return;
        if (ok != true) {
          // 用户取消：立即停止播放并退出播放页，避免流量继续消耗
          await _player.stop();
          if (mounted && request == _channelRequest) {
            Navigator.of(context).maybePop();
          }
          return;
        }
        _trafficConfirmed = true;
      }
    }
    if (!mounted || request != _channelRequest) return;

    final channel = widget.channels[index];
    setState(() {
      _index = index;
      _buffering = true;
      _error = null;
      _altNote = null;
    });
    _hasPlayed = false;
    _recoverTimer?.cancel();
    _recoverTimer = null;
    _candidates = state.candidateUrls(channel);
    _candidateIndex = 0;
    await _openUrl(_candidates.first);
    if (!mounted || request != _channelRequest) return;

    await state.addRecent(channel);
    if (!mounted || request != _channelRequest) return;
    if (state.keepScreenOn) await WakelockPlus.enable();
  }

  /// 检测当前是否为移动数据网络（检测失败时不拦截）。
  Future<bool> _isMobileNetwork() async {
    try {
      final results = await Connectivity().checkConnectivity();
      return results.any((r) => r == ConnectivityResult.mobile);
    } catch (_) {
      return false;
    }
  }

  Future<bool?> _showTrafficConfirm() {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.wifi_off, size: 22, color: Colors.orangeAccent),
            SizedBox(width: 10),
            Text('当前为移动数据', style: TextStyle(fontSize: 17)),
          ],
        ),
        content: const Text(
          '当前使用移动数据流量播放直播，会消耗手机流量。\n是否继续播放？',
          style: TextStyle(fontSize: 14, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('继续播放'),
          ),
        ],
      ),
    );
  }

  Future<void> _openUrl(String url) async {
    await _player.open(Media(url));
  }

  /// 播放失败：自动尝试下一个候选地址，全部失败才显示错误。
  void _onPlayError(String raw) {
    if (_errorDebounce?.isActive ?? false) return;
    _errorDebounce = Timer(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      if (_candidateIndex < _candidates.length - 1) {
        _candidateIndex++;
        _hasPlayed = false;
        _recoverTimer?.cancel();
        _recoverTimer = null;
        setState(() {
          _buffering = true;
          _altNote = _candidates.length > 1
              ? '备用源 ${_candidateIndex + 1}/${_candidates.length}，正在尝试…'
              : null;
        });
        _openUrl(_candidates[_candidateIndex]);
      } else {
        setState(() {
          _buffering = false;
          _error = _friendlyError(raw, _candidates.last);
        });
      }
    });
  }

  /// 把底层错误转成用户可读的提示。
  String _friendlyError(String raw, String url) {
    final base = raw.trim();
    if (url.contains('[') || url.contains(']:')) {
      return '$base\n\n该频道为 IPv6 直播源，当前网络可能不支持 IPv6，请切换其它频道或直播源。';
    }
    if (base.contains('HTTP 403') || base.contains('403')) {
      return '$base\n该源可能已失效或禁止访问。';
    }
    return base;
  }

  void _retry() {
    _openChannel(_index);
  }

  void _switchBy(int delta) {
    _openChannel(
      (_index + delta + widget.channels.length) % widget.channels.length,
    );
    if (_fullscreen) _flashOverlay(); // 竖屏信息区常显，无需刷新覆盖层
  }

  // ---------- 覆盖层 ----------

  void _flashOverlay() {
    _overlayTimer?.cancel();
    setState(() => _showOverlay = true);
    _overlayTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _showOverlay = false);
    });
  }

  void _toggleOverlay() {
    setState(() => _showOverlay = !_showOverlay);
    if (_showOverlay) _flashOverlay();
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    final channel = widget.channels[_index];
    return PopScope(
      // 全屏时系统返回键先退出全屏，避免误退出整个播放页
      canPop: !_fullscreen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _fullscreen) _exitFullscreen();
      },
      child: _fullscreen
          ? Scaffold(
              backgroundColor: Colors.black,
              body: _buildFullscreen(channel),
            )
          : AuroraScaffold(
              child: SafeArea(bottom: false, child: _buildPortrait(channel)),
            ),
    );
  }

  /// 全屏（横屏沉浸）布局：画面铺满，控制条浮在画面上。
  Widget _buildFullscreen(Channel channel) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _toggleOverlay,
      onHorizontalDragEnd: (details) {
        final v = details.primaryVelocity ?? 0;
        if (v.abs() < 200) return;
        _switchBy(v > 0 ? -1 : 1);
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          Video(
            key: _videoKey,
            controller: _controller,
            controls: NoVideoControls,
          ),
          if (_buffering && _error == null) _buildBuffering(),
          if (_error != null) _buildErrorOverlay(channel),
          if (_showOverlay) ...[
            _buildTopBar(channel),
            _buildBottomBar(channel),
          ],
        ],
      ),
    );
  }

  /// 竖屏布局：画面通栏在上，信息与操作在下。
  ///
  /// 信息卡**不压画面**——视频属内容层，材质不许盖在上面。
  Widget _buildPortrait(Channel channel) {
    final state = AppScope.of(context);
    final p = AppPalette.of(context);
    final fav = state.isFavorite(channel);
    final recentSiblings = _recentSiblings(state, channel);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildPortraitHeader(channel, state, p, fav),
        ClipRRect(
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.circular(22),
          ),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: _buildVideoSurface(channel),
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_altNote != null) _buildAltNote(p),
                    if (_error != null)
                      _buildErrorCard(channel)
                    else
                      _buildInfoCard(channel),
                    if (_error == null && _candidates.length > 1)
                      _buildLineSelector(p),
                    if (_error == null && recentSiblings.isNotEmpty)
                      _buildRecentRow(p, recentSiblings),
                  ],
                ),
              ),
            ),
          ),
        ),
        _buildHint(p),
        _buildPortraitActions(p),
      ],
    );
  }

  Widget _buildPortraitHeader(
    Channel channel,
    AppState state,
    AppPalette p,
    bool fav,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 2, 8, 8),
      child: Row(
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 18,
              color: p.text,
            ),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  channel.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 17.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: p.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${channel.group} · ${_index + 1} / ${widget.channels.length}',
                  style: TextStyle(fontSize: 10.5, color: p.text3),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: fav ? '取消收藏' : '收藏',
            visualDensity: VisualDensity.compact,
            icon: Icon(
              fav ? Icons.star_rounded : Icons.star_border_rounded,
              size: 20,
              color: fav ? p.accent : p.text3,
            ),
            onPressed: () => state.toggleFavorite(channel),
          ),
        ],
      ),
    );
  }

  Widget _buildAltNote(AppPalette p) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          Icon(Icons.swap_horiz_rounded, size: 14, color: p.warn),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              _altNote!,
              style: TextStyle(fontSize: 11.5, color: p.warn),
            ),
          ),
        ],
      ),
    );
  }

  /// 竖屏下的画面区域：视频 + 缓冲/错误层 + 直播标记 + 全屏按钮。
  Widget _buildVideoSurface(Channel channel) {
    final p = AppPalette.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onDoubleTap: _enterFullscreen,
      onHorizontalDragEnd: (details) {
        final v = details.primaryVelocity ?? 0;
        if (v.abs() < 200) return;
        _switchBy(v > 0 ? -1 : 1);
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Colors.black),
          Video(
            key: _videoKey,
            controller: _controller,
            controls: NoVideoControls,
          ),
          if (_buffering && _error == null) _buildBuffering(),
          if (_error != null) _buildErrorOverlay(channel, compact: true),
          // 直播标记：半透明深底小胶囊，不抢画面
          Positioned(
            left: 9,
            top: 9,
            child: Container(
              padding: const EdgeInsets.fromLTRB(7, 3, 9, 3),
              decoration: BoxDecoration(
                color: p.livePill,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                children: [
                  Container(
                    width: 5,
                    height: 5,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFF4D5E),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  const Text(
                    '直播中',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_error == null)
            Positioned(
              right: 10,
              bottom: 12,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _enterFullscreen,
                child: const Padding(
                  padding: EdgeInsets.all(6),
                  // 不加底色：亮画面上靠投影保证可见
                  child: Icon(
                    Icons.fullscreen_rounded,
                    size: 22,
                    color: Colors.white,
                    shadows: [
                      Shadow(color: Colors.black87, blurRadius: 8),
                      Shadow(color: Colors.black45, blurRadius: 2),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBuffering() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: Colors.white70,
              backgroundColor: Colors.white24,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '加载中…',
            style: TextStyle(
              fontSize: 11.5,
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  /// 竖屏底部三个操作按钮。
  Widget _buildPortraitActions(AppPalette p) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        2,
        16,
        MediaQuery.viewPaddingOf(context).bottom + 10,
      ),
      child: Row(
        children: [
          Expanded(
            child: _actPill(
              p,
              '上一频道',
              Icons.skip_previous_rounded,
              () => _switchBy(-1),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: _actPill(
              p,
              '全屏',
              Icons.fullscreen_rounded,
              _enterFullscreen,
              primary: true,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: _actPill(
              p,
              '下一频道',
              Icons.skip_next_rounded,
              () => _switchBy(1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actPill(
    AppPalette p,
    String label,
    IconData icon,
    VoidCallback onTap, {
    bool primary = false,
  }) {
    return SoftCard(
      borderRadius: BorderRadius.circular(999),
      fill: primary ? p.accentSoft : p.fieldFill,
      borderColor: primary ? p.accentBorder : p.fieldBorder,
      topSheen: false,
      showShadow: false,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: SizedBox(
          height: 42,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: primary ? p.accentText : p.textSub),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: primary ? p.accentText : p.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHint(AppPalette p) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Text(
        '双击画面进入全屏 · 点播放地址复制链接',
        style: TextStyle(fontSize: 10, color: p.text3),
      ),
    );
  }

  /// 切换播放线路（点击序号直接换候选地址）。
  void _selectCandidate(int index) {
    if (index < 0 || index >= _candidates.length || index == _candidateIndex) {
      return;
    }
    _hasPlayed = false;
    _recoverTimer?.cancel();
    _recoverTimer = null;
    setState(() {
      _candidateIndex = index;
      _buffering = true;
      _error = null;
      _altNote = null;
    });
    _openUrl(_candidates[index]);
  }

  Widget _buildRecentRow(AppPalette p, List<Channel> items) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 0, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('最近观看', style: TextStyle(fontSize: 10, color: p.text3)),
          const SizedBox(height: 8),
          SizedBox(
            height: 30,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: 16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 7),
              itemBuilder: (context, i) => _buildRecentChip(items[i], p),
            ),
          ),
        ],
      ),
    );
  }

  /// 最近观看里、当前列表里也存在、且不是正在播放的频道（用于快捷换台）。
  List<Channel> _recentSiblings(AppState state, Channel current) {
    final result = <Channel>[];
    for (final c in state.recent) {
      if (c.normalizedKey == current.normalizedKey) continue;
      if (_indexOfChannel(c) == null) continue;
      result.add(c);
      if (result.length >= 10) break;
    }
    return result;
  }

  int? _indexOfChannel(Channel target) {
    for (var i = 0; i < widget.channels.length; i++) {
      final c = widget.channels[i];
      if (c.id == target.id || c.normalizedKey == target.normalizedKey) {
        return i;
      }
    }
    return null;
  }

  Widget _buildRecentChip(Channel c, AppPalette p) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        final i = _indexOfChannel(c);
        if (i != null) _openChannel(i);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: p.fieldFill,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: p.fieldBorder),
        ),
        child: Text(
          c.displayName,
          style: TextStyle(fontSize: 11, color: p.textSub),
        ),
      ),
    );
  }

  /// 竖屏频道信息卡：播放状态、直播源、当前线路、播放地址（可复制）。
  /// 竖屏频道信息卡：播放状态、分组、直播源、线路、地址（可复制）。
  Widget _buildInfoCard(Channel channel) {
    final p = AppPalette.of(context);
    final total = _candidates.isEmpty ? 1 : _candidates.length;
    final playing = _candidates.isEmpty
        ? channel.url
        : _candidates[_candidateIndex.clamp(0, total - 1)];
    final statusColor = _buffering ? p.warn : p.ok;
    final valueStyle = TextStyle(fontSize: 11, color: p.textSub);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: GlassPanel(
        borderRadius: BorderRadius.circular(22),
        sigma: 24,
        padding: const EdgeInsets.fromLTRB(16, 15, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 6.5,
                  height: 6.5,
                  decoration: BoxDecoration(
                    color: statusColor,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: statusColor.withValues(alpha: 0.45),
                        blurRadius: 6,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  _buffering ? '缓冲中…' : '正在播放',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: p.text,
                  ),
                ),
                const Spacer(),
                Text(
                  '线路 ${_candidateIndex + 1} / $total',
                  style: TextStyle(fontSize: 10, color: p.text3),
                ),
              ],
            ),
            const SizedBox(height: 13),
            _infoRow(
              p,
              '频道分组',
              Text(
                channel.group,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: valueStyle,
              ),
            ),
            _infoRow(
              p,
              '直播源',
              Text(
                channel.sourceName ?? '内置直播源',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: valueStyle,
              ),
            ),
            _infoRow(
              p,
              '播放线路',
              Row(
                children: [
                  Text(
                    total <= 1
                        ? '仅 1 条线路可用'
                        : '第 ${_candidateIndex + 1} / $total 条',
                    style: valueStyle.copyWith(
                      color: _candidateIndex > 0 ? p.warn : p.textSub,
                    ),
                  ),
                  if (_candidateIndex > 0) ...[
                    const SizedBox(width: 6),
                    Text('备用源', style: TextStyle(fontSize: 10, color: p.warn)),
                  ],
                ],
              ),
            ),
            _infoRow(
              p,
              '播放地址',
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _copyUrl(playing),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        playing,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 10, color: p.textSub),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(Icons.copy_rounded, size: 12, color: p.text3),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 播放线路选择：App 里本来就有 9 条候选地址，做成可直接点的序号。
  Widget _buildLineSelector(AppPalette p) {
    final total = _candidates.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text('播放线路', style: TextStyle(fontSize: 10, color: p.text3)),
              const Spacer(),
              Text(
                '已选 ${_candidateIndex + 1}',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: p.accentText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 0; i < total; i++)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(left: i == 0 ? 0 : 6),
                    child: _lineChip(p, i),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _lineChip(AppPalette p, int index) {
    final selected = index == _candidateIndex;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _selectCandidate(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 30,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? p.accentSoft : p.fieldFill,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: selected ? p.accentBorder : p.fieldBorder),
        ),
        child: Text(
          '${index + 1}',
          style: TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
            color: selected ? p.accentText : p.textSub,
          ),
        ),
      ),
    );
  }

  Widget _infoRow(AppPalette p, String label, Widget value) {
    return Padding(
      padding: const EdgeInsets.only(top: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 52,
            child: Text(
              label,
              style: TextStyle(fontSize: 10.5, color: p.text3),
            ),
          ),
          Expanded(child: value),
        ],
      ),
    );
  }

  void _copyUrl(String url) {
    Clipboard.setData(ClipboardData(text: url));
    final p = AppPalette.of(context);
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          '播放地址已复制',
          style: TextStyle(fontSize: 12.5, color: Colors.white),
        ),
        duration: const Duration(seconds: 2),
        backgroundColor: p.snackBg,
        margin: EdgeInsets.fromLTRB(16, 0, 16, bottomInset + 16),
      ),
    );
  }

  /// 竖屏下的播放失败卡片（含完整错误原因与操作）。
  Widget _buildErrorCard(Channel channel) {
    final p = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: SoftCard(
        borderRadius: BorderRadius.circular(22),
        borderColor: p.danger.withValues(alpha: 0.35),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.error_outline_rounded, size: 16, color: p.danger),
                const SizedBox(width: 6),
                Text(
                  '播放失败',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: p.danger,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _error ?? '',
              style: TextStyle(fontSize: 11.5, height: 1.6, color: p.textSub),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                FilledButton.icon(
                  onPressed: _retry,
                  icon: const Icon(Icons.refresh, size: 15),
                  label: const Text('重试', style: TextStyle(fontSize: 12.5)),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed: () => _switchBy(1),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('下一个频道', style: TextStyle(fontSize: 12.5)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(Channel channel) {
    final state = AppScope.of(context);
    final fav = state.isFavorite(channel);
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.black87, Colors.transparent],
          ),
        ),
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top + 4,
          left: 4,
          right: 4,
          bottom: 16,
        ),
        child: Row(
          children: [
            IconButton(
              tooltip: '退出全屏',
              icon: const Icon(Icons.arrow_back),
              onPressed: _exitFullscreen,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    channel.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${channel.group} · ${_index + 1}/${widget.channels.length}',
                    style: const TextStyle(fontSize: 12, color: Colors.white60),
                  ),
                  if (_altNote != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      _altNote!,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFFFFC107),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            IconButton(
              tooltip: fav ? '取消收藏' : '收藏',
              icon: Icon(
                fav ? Icons.star : Icons.star_border,
                color: fav ? const Color(0xFFFFC107) : Colors.white,
              ),
              onPressed: () => state.toggleFavorite(channel),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar(Channel channel) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [Colors.black87, Colors.transparent],
          ),
        ),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(Icons.swipe, size: 14, color: Colors.white30),
                const SizedBox(width: 6),
                Text(
                  '左右滑动换台 · 返回键退出全屏 · 点击屏幕隐藏菜单',
                  style: TextStyle(fontSize: 11.5, color: Colors.white30),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorOverlay(Channel channel, {bool compact = false}) {
    // 竖屏画面区只有 16:9 高度，用紧凑版避免溢出；详细信息在下方信息区展示
    if (compact) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 26, color: Colors.redAccent),
            const SizedBox(height: 6),
            const Text(
              '播放失败',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _retry,
              icon: const Icon(Icons.refresh, size: 15),
              label: const Text('重试', style: TextStyle(fontSize: 12.5)),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
        ),
      );
    }
    return Center(
      child: Container(
        margin: const EdgeInsets.all(32),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 40, color: Colors.redAccent),
            const SizedBox(height: 12),
            const Text(
              '播放失败',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              _error ?? '',
              textAlign: TextAlign.center,
              maxLines: 5,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5, color: Colors.white54),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                FilledButton.icon(
                  onPressed: _retry,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('重试'),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed: () => _switchBy(1),
                  child: const Text('下一个频道'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
