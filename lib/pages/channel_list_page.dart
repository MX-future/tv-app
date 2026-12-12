import 'package:flutter/material.dart';

import '../app.dart';
import '../models/channel.dart';
import '../state/app_state.dart';
import '../theme/app_palette.dart';
import '../widgets/aurora_background.dart';
import '../widgets/channel_logo.dart';
import '../widgets/glass.dart';
import 'player_page.dart';

/// 直播频道列表页（晨雾 / 液态光）。
///
/// 版式：大标题 + 源胶囊 + 搜索框 + 分组网格；底部内容延伸进导航胶囊，
/// 让玻璃有东西可模糊。
class ChannelListPage extends StatefulWidget {
  const ChannelListPage({super.key});

  @override
  State<ChannelListPage> createState() => _ChannelListPageState();
}

class _ChannelListPageState extends State<ChannelListPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = AppPalette.of(context);
    return AuroraScaffold(
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildHeader(state, p),
            if (state.sources.isNotEmpty) _buildSourceBar(state),
            if (state.loading)
              SizedBox(
                height: 2,
                child: LinearProgressIndicator(
                  minHeight: 2,
                  color: p.accent,
                  backgroundColor: Colors.transparent,
                ),
              ),
            _buildSearchBar(p),
            Expanded(child: _buildBody(state)),
          ],
        ),
      ),
    );
  }

  // ---------- 头部 ----------

  Widget _buildHeader(AppState state, AppPalette p) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 10, 10, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            '电视直播',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              color: p.text,
            ),
          ),
          const Spacer(),
          IconButton(
            tooltip: '刷新频道',
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.refresh_rounded, size: 20, color: p.text3),
            onPressed: state.loading
                ? null
                : () {
                    final s = state.activeSource;
                    if (s != null) state.loadChannels(s);
                  },
          ),
        ],
      ),
    );
  }

  // ---------- 源胶囊 ----------

  Widget _buildSourceBar(AppState state) {
    final p = AppPalette.of(context);
    return SizedBox(
      height: 46,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(22, 6, 22, 8),
        scrollDirection: Axis.horizontal,
        itemCount: state.sources.length,
        separatorBuilder: (_, _) => const SizedBox(width: 7),
        itemBuilder: (context, i) {
          final source = state.sources[i];
          final selected = state.activeSource?.id == source.id;
          return _SourceChip(
            label: source.name,
            selected: selected,
            palette: p,
            onTap: () {
              if (!selected && !state.loading) state.loadChannels(source);
            },
          );
        },
      ),
    );
  }

  // ---------- 搜索 ----------

  Widget _buildSearchBar(AppPalette p) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 4, 22, 2),
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 13),
        decoration: BoxDecoration(
          color: p.fieldFill,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: p.fieldBorder),
          boxShadow: [
            BoxShadow(
              color: p.cardShadow.withValues(alpha: p.cardShadow.a * 0.4),
              blurRadius: 12,
              offset: const Offset(0, 4),
              spreadRadius: -6,
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(Icons.search_rounded, size: 15, color: p.text3),
            const SizedBox(width: 7),
            Expanded(
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
                style: TextStyle(fontSize: 13, color: p.text),
                cursorColor: p.accent,
                cursorHeight: 15,
                decoration: InputDecoration(
                  // 不用 isCollapsed：它会把内容贴顶塞进固定高度，提示文字因此偏上；
                  // isDense + 零内边距会让输入行在胶囊内垂直居中，也不再多出 16px 左缩进。
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  hintText: '搜索频道，如：CCTV、卫视…',
                  hintStyle: TextStyle(fontSize: 13, color: p.text3),
                ),
              ),
            ),
            if (_query.isNotEmpty)
              GestureDetector(
                onTap: () {
                  _searchCtrl.clear();
                  setState(() => _query = '');
                },
                child: Icon(Icons.cancel, size: 15, color: p.text3),
              ),
          ],
        ),
      ),
    );
  }

  // ---------- 主体 ----------

  Widget _buildBody(AppState state) {
    final p = AppPalette.of(context);
    if (state.loading && state.channels.isEmpty) {
      return Center(child: CircularProgressIndicator(color: p.accent));
    }
    if (state.loadError != null && state.channels.isEmpty) {
      return _buildError(state.loadError!);
    }
    if (state.channels.isEmpty) {
      return Center(
        child: Text(
          '暂无频道，请选择上方直播源',
          style: TextStyle(fontSize: 13, color: p.textSub),
        ),
      );
    }

    final query = _query.trim();
    if (query.isNotEmpty) {
      final results = AppState.search(state.channels, query);
      if (results.isEmpty) {
        return Center(
          child: Text(
            '没有找到匹配的频道',
            style: TextStyle(fontSize: 13, color: p.textSub),
          ),
        );
      }
      return _buildGrid(results);
    }
    return _buildGroupedList(state);
  }

  Widget _buildGrid(List<Channel> channels) {
    return GridView.builder(
      padding: EdgeInsets.fromLTRB(
        18,
        6,
        18,
        96 + MediaQuery.paddingOf(context).bottom,
      ),
      gridDelegate: _gridDelegate,
      itemCount: channels.length,
      itemBuilder: (context, i) => _ChannelTile(
        channel: channels[i],
        onTap: () => _openPlayer(channels, i),
      ),
    );
  }

  /// 按格子宽度自适应列数：手机 4 列，平板/大屏自动加列，
  /// 避免宽屏下 4 列拉出一片空档。
  static const _gridDelegate = SliverGridDelegateWithMaxCrossAxisExtent(
    maxCrossAxisExtent: 92,
    mainAxisSpacing: 8,
    crossAxisSpacing: 7,
    mainAxisExtent: 84,
  );

  Widget _buildGroupedList(AppState state) {
    final p = AppPalette.of(context);
    return RefreshIndicator(
      onRefresh: () async {
        final s = state.activeSource;
        if (s != null) await state.loadChannels(s);
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          for (final group in state.groups) ...[
            SliverToBoxAdapter(
              child: SectionLabel(
                group,
                trailing: Text(
                  '${state.channelsOf(group).length}',
                  style: TextStyle(fontSize: 10.5, color: p.text3),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              sliver: SliverGrid(
                gridDelegate: _gridDelegate,
                delegate: SliverChildBuilderDelegate((context, i) {
                  final channels = state.channelsOf(group);
                  final channel = channels[i];
                  final flatIndex = state.channels.indexOf(channel);
                  return _ChannelTile(
                    channel: channel,
                    onTap: () => _openPlayer(state.channels, flatIndex),
                  );
                }, childCount: state.channelsOf(group).length),
              ),
            ),
          ],
          SliverToBoxAdapter(
            child: SizedBox(height: 96 + MediaQuery.paddingOf(context).bottom),
          ),
        ],
      ),
    );
  }

  Widget _buildError(String message) {
    final state = AppScope.of(context);
    final p = AppPalette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 42, color: p.text3),
            const SizedBox(height: 12),
            Text(
              '频道加载失败',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: p.text,
              ),
            ),
            if (state.fallbackNote != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: p.accentSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.accentBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.autorenew, size: 14, color: p.accentText),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        state.fallbackNote!,
                        style: TextStyle(fontSize: 11.5, color: p.accentText),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: p.textSub, height: 1.5),
            ),
            const SizedBox(height: 6),
            Text(
              '请检查网络连接，或点击上方直播源切换其它源',
              style: TextStyle(fontSize: 11, color: p.text3),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () {
                final s = state.activeSource ?? state.sources.firstOrNull;
                if (s != null) state.loadChannels(s);
              },
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('重试', style: TextStyle(fontSize: 13)),
            ),
          ],
        ),
      ),
    );
  }

  void _openPlayer(List<Channel> channels, int index) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PlayerPage(channels: channels, initialIndex: index),
      ),
    );
  }
}

/// 直播源胶囊。
class _SourceChip extends StatelessWidget {
  const _SourceChip({
    required this.label,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final AppPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? p.accentSoft : p.fieldFill,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? p.accentBorder : p.fieldBorder),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? p.accentText : p.textSub,
          ),
        ),
      ),
    );
  }
}

/// 单个频道格子：白玻璃卡 + 名称。
class _ChannelTile extends StatelessWidget {
  const _ChannelTile({required this.channel, required this.onTap});

  final Channel channel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ChannelBadge(
            logoUrl: channel.logo,
            name: channel.displayName,
            size: 56,
          ),
          const SizedBox(height: 5),
          Text(
            channel.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 10.5, color: p.textSub, height: 1.1),
          ),
        ],
      ),
    );
  }
}
