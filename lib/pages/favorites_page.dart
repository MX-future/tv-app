import 'package:flutter/material.dart';

import '../app.dart';
import '../models/channel.dart';
import '../theme/app_palette.dart';
import '../widgets/aurora_background.dart';
import '../widgets/channel_logo.dart';
import 'player_page.dart';

/// 收藏频道页。
class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = AppPalette.of(context);
    final favorites = state.channels.where((c) => state.isFavorite(c)).toList();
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
                    '我的收藏',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                      color: p.text,
                    ),
                  ),
                  const Spacer(),
                  if (favorites.isNotEmpty)
                    Text(
                      '${favorites.length}',
                      style: TextStyle(fontSize: 11.5, color: p.textSub),
                    ),
                ],
              ),
            ),
            Expanded(
              child: favorites.isEmpty
                  ? const _EmptyState()
                  : ListView.separated(
                      padding: EdgeInsets.fromLTRB(14, 4, 14, bottom),
                      itemCount: favorites.length,
                      separatorBuilder: (_, _) =>
                          Divider(height: 1, indent: 66, color: p.divider),
                      itemBuilder: (context, i) {
                        final channel = favorites[i];
                        return _FavoriteTile(
                          channel: channel,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => PlayerPage(
                                channels: favorites,
                                initialIndex: i,
                              ),
                            ),
                          ),
                          onRemove: () => state.toggleFavorite(channel),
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

class _FavoriteTile extends StatelessWidget {
  const _FavoriteTile({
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
                  Text(
                    channel.group,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, color: p.textSub),
                  ),
                ],
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: Icon(Icons.star_rounded, size: 19, color: p.accent),
              onPressed: onRemove,
            ),
          ],
        ),
      ),
    );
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
          Icon(Icons.star_border_rounded, size: 48, color: p.text3),
          const SizedBox(height: 12),
          Text('还没有收藏的频道', style: TextStyle(fontSize: 13.5, color: p.textSub)),
          const SizedBox(height: 4),
          Text(
            '播放频道时点击右上角星标即可收藏',
            style: TextStyle(fontSize: 11.5, color: p.textSub),
          ),
        ],
      ),
    );
  }
}
