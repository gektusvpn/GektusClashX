import '../models/config.dart';
import 'provider_palette.dart';
import 'string.dart';
import 'subscription_fallback.dart';

enum SubscriptionApply { once, managed }

enum SubscriptionSetting {
  minimizeOnExit('minimize-on-exit', 'minimize'),
  autoLaunch('auto-launch', 'autorun'),
  silentLaunch('silent-launch', 'shadowstart'),
  autoRun('auto-run', 'autostart'),
  autoCheckUpdate('auto-check-update', 'autoupdate'),
  openLogs('open-logs', 'openlogs'),
  closeConnections('close-connections', 'closeconnections');

  const SubscriptionSetting(this.key, this.legacy);
  final String key;
  final String legacy;
}

typedef SubscriptionSettings = Map<SubscriptionSetting, bool>;

extension ApplySubscriptionSettings on SubscriptionSettings {
  AppSettingProps applyTo(AppSettingProps personal) {
    if (isEmpty || personal.overrideProviderSettings) return personal;
    return personal.copyWith(
      minimizeOnExit:
          this[SubscriptionSetting.minimizeOnExit] ?? personal.minimizeOnExit,
      autoLaunch: this[SubscriptionSetting.autoLaunch] ?? personal.autoLaunch,
      silentLaunch:
          this[SubscriptionSetting.silentLaunch] ?? personal.silentLaunch,
      autoRun: this[SubscriptionSetting.autoRun] ?? personal.autoRun,
      autoCheckUpdate:
          this[SubscriptionSetting.autoCheckUpdate] ?? personal.autoCheckUpdate,
      openLogs: this[SubscriptionSetting.openLogs] ?? personal.openLogs,
      closeConnections: this[SubscriptionSetting.closeConnections] ??
          personal.closeConnections,
    );
  }
}

/// Reads both downloaded and previously saved, lower-cased HTTP headers.
/// A present canonical field replaces its legacy value, even when empty.
class SubscriptionHeaders {
  const SubscriptionHeaders(this._headers);
  final Map<String, String> _headers;
  static const retired = {
    'gektusclashx-newboard',
    'gektusclashx-widgets',
    'gektusclashx-widget',
    'gektusclashx-denywidgets',
    'gektusclashx-hidemode',
    'gektusclashx-serverinfo',
    'gektusclashx-support-image',
  };

  String? _read(String key, [String? legacy]) {
    final raw = _headers['gektusclashx-$key'] ??
        (legacy == null ? null : _headers['gektusclashx-$legacy']);
    final value = raw?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  String? _text(String key, String legacy) =>
      decodeProviderText(_read(key, legacy),
          allowUnprefixedBase64: !_headers.containsKey('gektusclashx-$key'));

  String? get serviceName => _text('service-name', 'servicename');
  String? get serviceLogoUrl =>
      _text('service-logo-url', 'servicelogo') ??
      decodeProviderText(_headers['profile-logo'],
          allowUnprefixedBase64: false);
  String? get buyPlanUrl => _read('buy-plan-url', 'buyplan');
  String? get buyTrafficUrl => _read('buy-traffic-url', 'buytraffic');
  String? get githubProxy => _read('github-proxy', 'gh-proxy');
  String? get newDomain =>
      validSubscriptionDomain(_read('new-domain', 'newdomain'));
  bool get globalMode =>
      _read('global-mode', 'globalmode')?.toLowerCase() != 'false';
  bool get showConfig =>
      _read('show-config', 'showconfig')?.toLowerCase() == 'true';
  bool get androidSecure =>
      _read('android-secure', 'androidsecure')?.toLowerCase() == 'true';

  SubscriptionApply? get apply {
    if (_headers.containsKey('gektusclashx-apply')) {
      return switch (_read('apply')?.toLowerCase()) {
        'once' => SubscriptionApply.once,
        'managed' => SubscriptionApply.managed,
        _ => null,
      };
    }
    return switch (_read('custom')) {
      'add' => SubscriptionApply.once,
      'update' => SubscriptionApply.managed,
      _ => null,
    };
  }

  static Map<String, String> _fields(String? raw) {
    final fields = <String, String>{};
    for (final part in raw?.split(';') ?? const <String>[]) {
      final i = part.indexOf(':');
      if (i <= 0) continue;
      fields[part.substring(0, i).trim().toLowerCase()] =
          part.substring(i + 1).trim().toLowerCase();
    }
    return fields;
  }

  ({bool row, String? shape, bool slantedName}) get branding {
    final fields = _fields(_read('branding'));
    String? field(String name, String legacy) =>
        _headers.containsKey('gektusclashx-branding')
            ? fields[name]
            : _read(legacy)?.toLowerCase();
    return (
      row: field('direction', 'servicelogo-direction') == 'row',
      shape: field('shape', 'servicelogo-shape'),
      slantedName: field('name-style', 'servicename-style') == 'slanted',
    );
  }

  ThemeProps? palette(ThemeProps personal) =>
      _headers.containsKey('gektusclashx-palette')
          ? structuredPalette(personal, _fields(_read('palette')))
          : providerPalette(personal, _read('hex'));

  SubscriptionSettings get settings {
    final raw = _read('settings');
    if (raw == null) return const {};
    if (raw.contains(':')) {
      final fields = _fields(raw);
      return {
        for (final option in SubscriptionSetting.values)
          if (bool.tryParse(fields[option.key] ?? '') case final value?)
            option: value,
      };
    }
    // Legacy lists describe the complete set of enabled switches.
    final enabled = raw.toLowerCase().split(',').map((s) => s.trim()).toSet();
    if (!SubscriptionSetting.values.any((s) => enabled.contains(s.legacy))) {
      return const {};
    }
    return {
      for (final s in SubscriptionSetting.values) s: enabled.contains(s.legacy)
    };
  }

  SubscriptionSettings get managedSettings =>
      apply == SubscriptionApply.managed ? settings : const {};
}
