import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app.dart';
import '../models/play_source.dart';
import '../state/app_state.dart';
import '../theme/app_palette.dart';
import '../widgets/aurora_background.dart';
import '../widgets/glass.dart';

/// "我的"页：直播源管理、外观、设置、关于。
class MinePage extends StatelessWidget {
  const MinePage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = AppPalette.of(context);
    final bottom = 96 + MediaQuery.paddingOf(context).bottom;

    return AuroraScaffold(
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(16, 10, 16, bottom),
          children: [
            Text(
              '我的',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
                color: p.text,
              ),
            ),
            const SizedBox(height: 16),
            const _SectionTitle('外观'),
            _AppearanceCard(state: state),
            const SizedBox(height: 18),
            const _SectionTitle('直播源'),
            _SourcesCard(state: state),
            const SizedBox(height: 18),
            const _SectionTitle('设置'),
            _SettingsCard(state: state),
            const SizedBox(height: 18),
            const _SectionTitle('关于'),
            const _AboutCard(),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: p.text3,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

/// 外观：两套皮肤二选一。
class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      borderRadius: BorderRadius.circular(18),
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          Expanded(
            child: _ThemeOption(
              label: '晨雾',
              hint: '日间',
              icon: Icons.wb_sunny_outlined,
              selected: !state.darkMode,
              onTap: () => state.setDarkMode(false),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _ThemeOption(
              label: '液态光',
              hint: '夜间',
              icon: Icons.dark_mode_outlined,
              selected: state.darkMode,
              onTap: () => state.setDarkMode(true),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.label,
    required this.hint,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String hint;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? p.accentSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: selected ? p.accentBorder : p.fieldBorder),
        ),
        child: Row(
          children: [
            Icon(icon, size: 17, color: selected ? p.accentText : p.text3),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: selected ? p.accentText : p.text,
                    ),
                  ),
                  Text(
                    hint,
                    style: TextStyle(
                      fontSize: 10,
                      color: selected ? p.accentText : p.text3,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              Icon(Icons.check_circle_rounded, size: 15, color: p.accent),
          ],
        ),
      ),
    );
  }
}

/// 直播源列表。
class _SourcesCard extends StatelessWidget {
  const _SourcesCard({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return SoftCard(
      borderRadius: BorderRadius.circular(18),
      child: Column(
        children: [
          for (var i = 0; i < state.sources.length; i++) ...[
            if (i > 0) Divider(height: 1, color: p.divider),
            _SourceRow(state: state, source: state.sources[i]),
          ],
          Divider(height: 1, color: p.divider),
          InkWell(
            onTap: () => _showAddSourceDialog(context, state),
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(18),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  Icon(Icons.add_circle_outline, size: 18, color: p.accent),
                  const SizedBox(width: 10),
                  Text(
                    '添加自定义源',
                    style: TextStyle(
                      fontSize: 13.5,
                      color: p.accentText,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SourceRow extends StatelessWidget {
  const _SourceRow({required this.state, required this.source});

  final AppState state;
  final PlaySource source;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final selected = state.activeSource?.id == source.id;
    return InkWell(
      onTap: () {
        if (!selected && !state.loading) state.loadChannels(source);
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 11, 6, 11),
        child: Row(
          children: [
            Icon(
              source.builtIn ? Icons.cloud_done_outlined : Icons.link,
              size: 18,
              color: selected ? p.accent : p.text3,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    source.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      color: selected ? p.accentText : p.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          source.url,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 10.5, color: p.text3),
                        ),
                      ),
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: () => _copyUrl(context, source.url),
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.all(3),
                          child: Icon(
                            Icons.copy_rounded,
                            size: 11,
                            color: p.text3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (state.loading && selected)
              SizedBox(
                width: 15,
                height: 15,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: p.accent,
                ),
              )
            else if (!source.builtIn)
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.delete_outline, size: 17, color: p.text3),
                onPressed: () => state.removeSource(source),
              )
            else
              const SizedBox(width: 34),
          ],
        ),
      ),
    );
  }

  void _copyUrl(BuildContext context, String url) {
    Clipboard.setData(ClipboardData(text: url));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '已复制链接：$url',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

/// 设置项。
class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return SoftCard(
      borderRadius: BorderRadius.circular(18),
      child: Column(
        children: [
          _SwitchRow(
            icon: Icons.brightness_high_outlined,
            title: '播放时保持屏幕常亮',
            subtitle: '全屏观看直播时不自动息屏',
            value: state.keepScreenOn,
            onChanged: state.setKeepScreenOn,
          ),
          Divider(height: 1, color: p.divider),
          _SwitchRow(
            icon: Icons.wifi_outlined,
            title: '仅 WiFi 下播放',
            subtitle: '使用移动数据播放时弹窗确认，防止流量消耗',
            value: state.wifiOnly,
            onChanged: state.setWifiOnly,
          ),
          Divider(height: 1, color: p.divider),
          InkWell(
            onTap: () async {
              await state.clearRecent();
              if (context.mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('已清空播放记录')));
              }
            },
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(18),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  Icon(Icons.schedule_outlined, size: 18, color: p.textSub),
                  const SizedBox(width: 10),
                  Text(
                    '清空最近播放记录',
                    style: TextStyle(fontSize: 13.5, color: p.text),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      child: Row(
        children: [
          Icon(icon, size: 18, color: p.textSub),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 13.5, color: p.text)),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 10.5, color: p.text3, height: 1.4),
                ),
              ],
            ),
          ),
          Transform.scale(
            scale: 0.82,
            child: Switch(value: value, onChanged: onChanged),
          ),
        ],
      ),
    );
  }
}

class _AboutCard extends StatelessWidget {
  const _AboutCard();

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return SoftCard(
      borderRadius: BorderRadius.circular(18),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '电视直播 v1.0.8',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: p.text,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '直播源来自 best-fan/iptv-sources 开源项目'
            '（github.com/best-fan/iptv-sources），每日自动检测有效性。'
            '频道与节目数据均为互联网公开资源，仅供个人测试学习使用。',
            style: TextStyle(fontSize: 11.5, color: p.textSub, height: 1.6),
          ),
        ],
      ),
    );
  }
}

Future<void> _showAddSourceDialog(BuildContext context, AppState state) async {
  final nameCtrl = TextEditingController();
  final urlCtrl = TextEditingController();
  final formKey = GlobalKey<FormState>();

  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('添加直播源'),
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: '名称（可选）',
                hintText: '如：我的源',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: urlCtrl,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: '订阅地址',
                hintText: 'https://.../playlist.m3u 或 .txt',
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return '请输入订阅地址';
                final uri = Uri.tryParse(v.trim());
                if (uri == null ||
                    !const {
                      'http',
                      'https',
                    }.contains(uri.scheme.toLowerCase()) ||
                    uri.host.isEmpty) {
                  return '请输入有效的 http(s) 地址';
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () {
            if (formKey.currentState!.validate()) Navigator.pop(ctx, true);
          },
          child: const Text('添加'),
        ),
      ],
    ),
  );

  final sourceName = nameCtrl.text;
  final sourceUrl = urlCtrl.text;
  nameCtrl.dispose();
  urlCtrl.dispose();

  if (ok == true) {
    await state.addCustomSource(sourceName, sourceUrl);
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('已添加，点击该源即可加载频道')));
    }
  }
}
