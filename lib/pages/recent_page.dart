import 'package:flutter/material.dart';

import '../app.dart';
import '../models/channel.dart';
import '../theme/app_palette.dart';
import '../widgets/aurora_background.dart';
import '../widgets/channel_logo.dart';
import 'player_page.dart';

/// 最近播放记录页。
class RecentPage extends StatelessWidget {
  const RecentPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = AppPalette.of(context);
    final recent = state.recent;
    final bottom = 96 + MediaQuery.paddingOf(context).bottom;

    return AuroraScaffold(
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 10, 22, 6),
              child: Row(
                children: [
                  Text(
                    '最近播放',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                      color: p.text,
                    ),
                  ),
                  const Spacer(),
                  if (recent.isNotEmpty)
                    Text(
                      '${recent.length}',
                      style: TextStyle(fontSize: 11.5, color: p.textSub),
                    ),
                ],
              ),
            ),
            Expanded(
              child: recent.isEmpty
                  ? const _EmptyState()
                  : ListView.separated(
                      padding: EdgeInsets.fromLTRB(14, 4, 14, bottom),
                      itemCount: recent.length,
                      separatorBuilder: (_, _) =>
                          Divider(height: 1, indent: 66, color: p.divider),
                      itemBuilder: (context, i) {
                        final channel = recent[i];
                        return _HistoryTile(
                          channel: channel,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  PlayerPage(channels: recent, initialIndex: i),
                            ),
                          ),
                          onRemove: () => state.removeRecent(channel),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({
    required this.channel,
    required this.onTap,
    required this.onRemove,
  });

  final Channel channel;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Row(
          children: [
            ChannelBadge(
              logoUrl: channel.logo,
              name: channel.displayName,
              size: 44,
              radius: 12,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    channel.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      color: p.text,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          channel.group,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11.5, color: p.textSub),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _formatTime(channel.recentAt),
                        style: TextStyle(fontSize: 10.5, color: p.text3),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: Icon(Icons.close_rounded, size: 17, color: p.text3),
              onPressed: onRemove,
            ),
          ],
        ),
      ),
    );
  }

  /// 相对时间：刚刚 / N分钟前 / 今天 HH:mm / 昨天 HH:mm / N天前 / M月D日。
  static String _formatTime(DateTime? t) {
    if (t == null) return '';
    final now = DateTime.now();
    final diff = now.difference(t);
    String two(int n) => n.toString().padLeft(2, '0');
    if (diff.inMinutes < 1) return '刚刚';
    if (diff.inHours < 1) return '${diff.inMinutes}分钟前';
    if (now.day == t.day && now.month == t.month && now.year == t.year) {
      return '今天 ${two(t.hour)}:${two(t.minute)}';
    }
    final yesterday = now.subtract(const Duration(days: 1));
    if (yesterday.day == t.day &&
        yesterday.month == t.month &&
        yesterday.year == t.year) {
      return '昨天 ${two(t.hour)}:${two(t.minute)}';
    }
    if (diff.inDays < 7) return '${diff.inDays}天前';
    return '${t.month}月${t.day}日';
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.schedule_outlined, size: 48, color: p.text3),
          const SizedBox(height: 12),
          Text('还没有播放记录', style: TextStyle(fontSize: 13.5, color: p.textSub)),
          const SizedBox(height: 4),
          Text(
            '播放过的频道会出现在这里',
            style: TextStyle(fontSize: 11.5, color: p.textSub),
          ),
        ],
      ),
    );
  }
}
