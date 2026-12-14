import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../widgets/aurora_background.dart';
import '../widgets/glass.dart';
import 'channel_list_page.dart';
import 'favorites_page.dart';
import 'mine_page.dart';
import 'recent_page.dart';

/// 主框架：底部悬浮玻璃胶囊，切换 直播 / 最近 / 收藏 / 我的。
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;

  static const _items = <_NavItem>[
    _NavItem('直播', Icons.live_tv_outlined, Icons.live_tv),
    _NavItem('最近', Icons.schedule_outlined, Icons.schedule),
    _NavItem('收藏', Icons.star_border, Icons.star),
    // 「我的」不是一个设置入口，而是一个人 -> 用人物图标，不用齿轮
    _NavItem('我的', Icons.person_outline, Icons.person),
  ];

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.viewPaddingOf(context).bottom;
    final p = AppPalette.of(context);
    return AuroraScaffold(
      bottomNavigationBar: Padding(
        padding: EdgeInsets.fromLTRB(14, 0, 14, inset > 0 ? inset + 6 : 14),
        child: SizedBox(
          height: 60,
          child: GlassPanel(
            borderRadius: BorderRadius.circular(999),
            // 比头部实一档：下面滑过的台标字不能跟导航文字抢读
            fill: p.glassFill.withValues(alpha: p.glassFill.a * 0.94),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                for (var i = 0; i < _items.length; i++)
                  Expanded(
                    child: _NavButton(
                      item: _items[i],
                      selected: _tab == i,
                      onTap: () => setState(() => _tab = i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      // 内容延伸到底部导航之下，导航胶囊才能透出被模糊的频道格子
      child: IndexedStack(
        index: _tab,
        children: const [
          ChannelListPage(),
          RecentPage(),
          FavoritesPage(),
          MinePage(),
        ],
      ),
    );
  }
}

class _NavItem {
  const _NavItem(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final color = selected ? p.accent : p.text3;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            selected ? item.selectedIcon : item.icon,
            size: 20,
            color: color,
          ),
          const SizedBox(height: 3),
          Text(
            item.label,
            style: TextStyle(
              fontSize: 9.5,
              height: 1,
              color: color,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
