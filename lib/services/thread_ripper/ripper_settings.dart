// The thread ripper's entries in 音视频设置 (docs/tv/PLAN.md, M18.5, S14),
// in one list that `video_settings.dart` spreads with one line, as it does
// `TvExoSettings.entries`.
import 'package:PiliPlus/pages/setting/models/model.dart';
import 'package:PiliPlus/pages/setting/widgets/select_dialog.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:material_ui/material_ui.dart';

abstract final class RipperSettings {
  static final _hosts = RegExp(
    r'(^|\.)(bilivideo\.(com|cn|net)|akamaized\.net|szbdyd\.com|hdslb\.com|xycdn\.com|mountaintoys\.cn|nexusedgeio\.com|ahdohpiechei\.com)$',
  );

  // Matches TvRipperHosts.normalizeHost.
  static String? normalizeHost(String value) {
    final text = value.trim().toLowerCase();
    if (text.isEmpty || text.length > 253) return null;
    final uri = Uri.tryParse(text.contains('://') ? text : 'https://$text');
    final host = uri?.host ?? '';
    return RegExp(
              r'^[a-z\d](?:[a-z\d-]*[a-z\d])?(?:\.[a-z\d](?:[a-z\d-]*[a-z\d])?)+$',
            ).hasMatch(host) &&
            _hosts.hasMatch(host)
        ? host
        : null;
  }

  static const String liveAccelTitle = '线程撕裂者：直播加速';
  static const String liveAccelKey = 'tvExoLiveAccel';

  static bool get liveAccelEnabled {
    try {
      return GStorage.setting.get(liveAccelKey, defaultValue: true) as bool;
    } catch (_) {
      // GStorage.setting may not be initialized in isolated widget tests.
      return true;
    }
  }

  static SettingsModel get liveAccelEntry => const SwitchModel(
    title: liveAccelTitle,
    subtitle:
        '直播为 HLS fMP4 时，在多个 B 站节点间竞速下载分片，并预取已公布的分片；'
        '支持 ExoPlayer 和 mpv，需开启线程撕裂者，下次进入直播间生效',
    leading: Icon(Icons.live_tv_rounded),
    setKey: liveAccelKey,
    defaultVal: true,
  );

  static List<SettingsModel> get entries => [
    const SwitchModel(
      title: '线程撕裂者',
      subtitle: '2026.10.8.1 下载核心，并发下载音视频；下次加载视频生效',
      leading: Icon(Icons.speed),
      setKey: SettingBoxKey.threadRipperEnabled,
      defaultVal: true,
    ),
    const SwitchModel(
      title: '线程撕裂者：剧集加速',
      subtitle: '加速番剧、电影、纪录片等剧集；有数字版权保护或只能试看的剧集不加速，下次加载生效',
      leading: Icon(Icons.movie_outlined),
      setKey: SettingBoxKey.threadRipperEpisodeEnabled,
      defaultVal: true,
    ),
    const SwitchModel(
      title: '线程撕裂者：海外节点',
      subtitle:
          '默认关闭，使用大陆节点（海外观看也推荐，冷门视频不会卡在没有缓存的海外节点上）；只在连大陆网络很差时开启。自定义节点为空时生效',
      leading: Icon(Icons.public),
      setKey: SettingBoxKey.threadRipperOverseas,
      defaultVal: false,
    ),
    NormalModel(
      title: '线程撕裂者：并发数',
      leading: const Icon(Icons.call_split),
      getSubtitle: () => Pref.threadRipperAutoConcurrency
          ? '自动（手动设为 ${Pref.threadRipperConcurrency}，自动并发数开启时不生效）'
          : '当前 ${Pref.threadRipperConcurrency}，音视频共享连接上限；下次加载生效',
      onTap: (context, setState) async {
        final result = await showDialog<int>(
          context: context,
          builder: (context) => SelectDialog<int>(
            title: '线程撕裂者：并发数',
            value: Pref.threadRipperConcurrency,
            values: Pref.threadRipperConcurrencyValues
                .map((e) => (e, '$e'))
                .toList(),
          ),
        );
        if (result != null) {
          await GStorage.setting.put(
            SettingBoxKey.threadRipperConcurrency,
            result,
          );
          if (context.mounted) setState();
        }
      },
    ),
    const SwitchModel(
      title: '线程撕裂者：自动并发数（推荐）',
      subtitle: '开播先用 16 线程，再根据卡顿和缓冲在 8–64 线程间调整；关闭时使用手动并发数，下次加载生效',
      leading: Icon(Icons.auto_graph),
      setKey: SettingBoxKey.threadRipperAutoConcurrency,
      defaultVal: true,
    ),
    NormalModel(
      title: '线程撕裂者：自定义节点',
      leading: const Icon(Icons.dns_outlined),
      getSubtitle: () => Pref.threadRipperCustomHosts.isEmpty
          ? '未启用，使用大陆／海外节点；下次加载生效'
          : '只使用 ${Pref.threadRipperCustomHosts.length} 个自定义节点；下次加载生效',
      onTap: (context, setState) async {
        var input = Pref.threadRipperCustomHosts.join('\n');
        final form = GlobalKey<FormState>();
        final result = await showDialog<List<String>>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('线程撕裂者：自定义节点'),
            content: SingleChildScrollView(
              child: Form(
                key: form,
                child: TextFormField(
                  initialValue: input,
                  minLines: 3,
                  maxLines: 8,
                  onChanged: (value) => input = value,
                  decoration: const InputDecoration(
                    hintText: 'upos-sz-mirroraliov.bilivideo.com',
                    helperText: '每行一个 B站媒体节点，最多 32 个。\n清空恢复大陆／海外模式。',
                  ),
                  validator: (value) {
                    final hosts = (value ?? '')
                        .split(RegExp(r'[\s,，]+'))
                        .where((s) => s.isNotEmpty)
                        .toList();
                    if (hosts.length > 32) return '最多添加 32 个节点';
                    if (hosts.any(
                      (host) => normalizeHost(host) == null,
                    )) {
                      return '请输入有效的 B站媒体服务器地址';
                    }
                    return null;
                  },
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () {
                  if (form.currentState!.validate()) {
                    Navigator.pop(
                      context,
                      input
                          .split(RegExp(r'[\s,，]+'))
                          .map(normalizeHost)
                          .whereType<String>()
                          .toSet()
                          .toList(),
                    );
                  }
                },
                child: const Text('保存'),
              ),
            ],
          ),
        );
        if (result != null) {
          await GStorage.setting.put(
            SettingBoxKey.threadRipperCustomHosts,
            result,
          );
          if (context.mounted) setState();
        }
      },
    ),
    liveAccelEntry,
  ];
}
