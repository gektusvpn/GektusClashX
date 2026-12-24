// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a ja locale. All the
// messages from the main program should be duplicated here with the same
// function name.

// Ignore issues from commonly used lints in this file.
// ignore_for_file:unnecessary_brace_in_string_interps, unnecessary_new
// ignore_for_file:prefer_single_quotes,comment_references, directives_ordering
// ignore_for_file:annotate_overrides,prefer_generic_function_type_aliases
// ignore_for_file:unused_import, file_names, avoid_escaping_inner_quotes
// ignore_for_file:unnecessary_string_interpolations, unnecessary_string_escapes

import 'package:intl/intl.dart';
import 'package:intl/message_lookup_by_library.dart';

final messages = new MessageLookup();

typedef String MessageIfAbsent(String messageStr, List<dynamic> args);

class MessageLookup extends MessageLookupByLibrary {
  String get localeName => 'ja';

  static String m0(error) => "${error}。詳細を表示";

  static String m1(count) => "${count}日前";

  static String m2(label) => "選択された${label}を削除してもよろしいですか？";

  static String m3(name) => "プロファイル「${name}」を削除しますか？";

  static String m4(label) => "現在の${label}を削除してもよろしいですか？";

  static String m5(label) => "${label}は空欄にできません";

  static String m6(label) => "現在の${label}は既に存在しています";

  static String m7(count) => "${count}時間前";

  static String m8(group, current) => "「${group}」で「${current}」が自動選択されました。";

  static String m9(count) => "${count}分前";

  static String m10(count) => "${count}か月前";

  static String m11(count) => "新しい通知が${count}件あります";

  static String m12(count) =>
      "${Intl.plural(count, zero: 'すべて既読です', other: '未読 ${count} 件')}";

  static String m13(label) => "現在${label}はありません";

  static String m14(label) => "${label}は数字でなければなりません";

  static String m15(label) => "${label} は 1024 から 49151 の間でなければなりません";

  static String m16(name) => "プロファイル「${name}」の操作";

  static String m17(count) => "${count} 件";

  static String m18(group) => "${group} の遅延を測定";

  static String m19(milliseconds) => "${milliseconds} ms";

  static String m20(count) => "${count} 項目が選択されています";

  static String m21(days) => "残り${days}日";

  static String m22(days) => "サブスクリプションは${days}日後に期限切れになります";

  static String m23(date) => "通信量は${date}にリセット";

  static String m24(total) => "上限 ${total}";

  static String m25(date) => "${date}まで";

  static String m26(label) => "${label}はURLである必要があります";

  static String m27(days, time) => "${days}日 ${time}";

  static String m28(port) =>
      "ローカルポート ${port} を開けませんでした。別のアプリが使用していないか確認してください。";

  static String m29(count) => "${count}年前";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "about": MessageLookupByLibrary.simpleMessage("について"),
    "aboutLinks": MessageLookupByLibrary.simpleMessage("リンク"),
    "aboutUpdates": MessageLookupByLibrary.simpleMessage("更新"),
    "accessControl": MessageLookupByLibrary.simpleMessage("アクセス制御"),
    "accessControlAllowDesc": MessageLookupByLibrary.simpleMessage(
      "選択したアプリのみVPNを許可",
    ),
    "accessControlDesc": MessageLookupByLibrary.simpleMessage(
      "アプリケーションのプロキシアクセスを設定",
    ),
    "accessControlNotAllowDesc": MessageLookupByLibrary.simpleMessage(
      "選択したアプリをVPNから除外",
    ),
    "account": MessageLookupByLibrary.simpleMessage("アカウント"),
    "action": MessageLookupByLibrary.simpleMessage("アクション"),
    "action_mode": MessageLookupByLibrary.simpleMessage("モード切替"),
    "action_proxy": MessageLookupByLibrary.simpleMessage("システムプロキシ"),
    "action_start": MessageLookupByLibrary.simpleMessage("開始/停止"),
    "action_tun": MessageLookupByLibrary.simpleMessage("TUN"),
    "action_view": MessageLookupByLibrary.simpleMessage("表示/非表示"),
    "add": MessageLookupByLibrary.simpleMessage("追加"),
    "addFromPhoneSubtitle": MessageLookupByLibrary.simpleMessage(
      "スマートフォンでQRコードをスキャン",
    ),
    "addFromPhoneTitle": MessageLookupByLibrary.simpleMessage("スマートフォンから追加"),
    "addProfile": MessageLookupByLibrary.simpleMessage("プロファイルを追加"),
    "addRule": MessageLookupByLibrary.simpleMessage("ルールを追加"),
    "addedOriginRules": MessageLookupByLibrary.simpleMessage("元のルールに追加"),
    "address": MessageLookupByLibrary.simpleMessage("アドレス"),
    "addressHelp": MessageLookupByLibrary.simpleMessage("WebDAVサーバーアドレス"),
    "addressTip": MessageLookupByLibrary.simpleMessage("有効なWebDAVアドレスを入力"),
    "adminAutoLaunch": MessageLookupByLibrary.simpleMessage("管理者自動起動"),
    "adminAutoLaunchDesc": MessageLookupByLibrary.simpleMessage("管理者モードで起動"),
    "ago": MessageLookupByLibrary.simpleMessage("前"),
    "agree": MessageLookupByLibrary.simpleMessage("同意"),
    "allApps": MessageLookupByLibrary.simpleMessage("全アプリ"),
    "allNews": MessageLookupByLibrary.simpleMessage("すべてのニュース"),
    "allProxyGroups": MessageLookupByLibrary.simpleMessage("すべてのグループ"),
    "allowBypass": MessageLookupByLibrary.simpleMessage("アプリがVPNをバイパスすることを許可"),
    "allowBypassDesc": MessageLookupByLibrary.simpleMessage(
      "有効化すると一部アプリがVPNをバイパス",
    ),
    "allowLan": MessageLookupByLibrary.simpleMessage("LANを許可"),
    "allowLanDesc": MessageLookupByLibrary.simpleMessage("LAN経由でのプロキシアクセスを許可"),
    "announcement": MessageLookupByLibrary.simpleMessage("お知らせ"),
    "app": MessageLookupByLibrary.simpleMessage("アプリ"),
    "appAccessControl": MessageLookupByLibrary.simpleMessage("アプリアクセス制御"),
    "appDesc": MessageLookupByLibrary.simpleMessage("アプリ関連設定の処理"),
    "appUpdateAssetNotFound": MessageLookupByLibrary.simpleMessage(
      "この端末用の APK が GitHub リリースに見つかりませんでした。",
    ),
    "appUpdateAvailable": MessageLookupByLibrary.simpleMessage(
      "新しいバージョンがあります：",
    ),
    "appUpdateCheckFailed": MessageLookupByLibrary.simpleMessage(
      "更新を確認できませんでした。もう一度お試しください。",
    ),
    "appUpdateDownloadError": MessageLookupByLibrary.simpleMessage("ダウンロード失敗"),
    "appUpdateDownloadFailed": MessageLookupByLibrary.simpleMessage(
      "アップデートをダウンロードできませんでした。",
    ),
    "appUpdateErrorDetails": m0,
    "appUpdateInstallError": MessageLookupByLibrary.simpleMessage("インストール失敗"),
    "appUpdateInstallFailed": MessageLookupByLibrary.simpleMessage(
      "アップデートのインストーラーを開けませんでした。",
    ),
    "appUpdateInstallPermissionDenied": MessageLookupByLibrary.simpleMessage(
      "GektusClashX からアプリをインストールする権限が許可されていません。",
    ),
    "appUpdateInvalidPackage": MessageLookupByLibrary.simpleMessage(
      "現在のビルドにはこのアップデートを上書きインストールできません。一度アプリを再インストールすると、以降は通常どおり更新できます。",
    ),
    "appUpdateLater": MessageLookupByLibrary.simpleMessage("後で"),
    "appUpdateNewVersion": MessageLookupByLibrary.simpleMessage("新しいバージョン"),
    "appUpdatePromptDescription": MessageLookupByLibrary.simpleMessage(
      "ダウンロード中もアプリを使用できます。",
    ),
    "appUpdatePromptDesktopDescription": MessageLookupByLibrary.simpleMessage(
      "ブラウザーで新しいバージョンのダウンロードを開きます。",
    ),
    "appUpdatePromptTitle": MessageLookupByLibrary.simpleMessage("アップデートがあります"),
    "appUpdateReady": MessageLookupByLibrary.simpleMessage(
      "アップデートをインストールできます。",
    ),
    "appUpdateVerificationFailed": MessageLookupByLibrary.simpleMessage(
      "アップデートの整合性を確認できませんでした。",
    ),
    "application": MessageLookupByLibrary.simpleMessage("アプリケーション設定"),
    "applicationDesc": MessageLookupByLibrary.simpleMessage("標準アプリ設定"),
    "auto": MessageLookupByLibrary.simpleMessage("自動"),
    "autoCheckUpdate": MessageLookupByLibrary.simpleMessage("自動更新チェック"),
    "autoCheckUpdateDesc": MessageLookupByLibrary.simpleMessage(
      "起動時に更新を自動チェック",
    ),
    "autoCloseConnections": MessageLookupByLibrary.simpleMessage("接続を自動閉じる"),
    "autoCloseConnectionsDesc": MessageLookupByLibrary.simpleMessage(
      "サーバー、プロファイル、ルーティングモードの切り替え後に既存の接続を閉じる",
    ),
    "autoLaunch": MessageLookupByLibrary.simpleMessage("自動起動"),
    "autoLaunchDesc": MessageLookupByLibrary.simpleMessage("システムの自動起動に従う"),
    "autoRun": MessageLookupByLibrary.simpleMessage("自動実行"),
    "autoRunDesc": MessageLookupByLibrary.simpleMessage("アプリ起動時に自動実行"),
    "autoSetSystemDns": MessageLookupByLibrary.simpleMessage("オートセットシステムDNS"),
    "autoStart": MessageLookupByLibrary.simpleMessage("自動起動"),
    "autoStartDesc": MessageLookupByLibrary.simpleMessage(
      "再起動や更新後もVPNが復帰するよう自動起動を許可します（MIUI/EMUIなど）",
    ),
    "autoUpdate": MessageLookupByLibrary.simpleMessage("自動更新"),
    "autoUpdateInterval": MessageLookupByLibrary.simpleMessage("自動更新間隔（分）"),
    "backup": MessageLookupByLibrary.simpleMessage("バックアップ"),
    "backupAndRecovery": MessageLookupByLibrary.simpleMessage("バックアップと復元"),
    "backupAndRecoveryDesc": MessageLookupByLibrary.simpleMessage(
      "WebDAVまたはファイルでデータを同期",
    ),
    "backupSuccess": MessageLookupByLibrary.simpleMessage("バックアップ成功"),
    "basicConfig": MessageLookupByLibrary.simpleMessage("基本設定"),
    "basicConfigDesc": MessageLookupByLibrary.simpleMessage("基本設定をグローバルに変更"),
    "batteryExempt": MessageLookupByLibrary.simpleMessage(
      "このアプリはバッテリー最適化の対象外です。",
    ),
    "batteryOptimization": MessageLookupByLibrary.simpleMessage(
      "VPN のバックグラウンド動作",
    ),
    "batteryOptimizationDesc": MessageLookupByLibrary.simpleMessage(
      "VPN をバッテリー最適化の対象から除外します。電池の消費量が増える場合があります。",
    ),
    "batteryPromptBody": MessageLookupByLibrary.simpleMessage(
      "画面ロック中にVPNが切断されにくくなるよう、バッテリー使用の制限を解除します。電池の消費が増えることがあります。",
    ),
    "batteryPromptNever": MessageLookupByLibrary.simpleMessage("今後表示しない"),
    "batteryPromptSetup": MessageLookupByLibrary.simpleMessage("設定する"),
    "batteryPromptTitle": MessageLookupByLibrary.simpleMessage(
      "バックグラウンドでVPNを維持",
    ),
    "bind": MessageLookupByLibrary.simpleMessage("バインド"),
    "blacklistMode": MessageLookupByLibrary.simpleMessage("ブラックリストモード"),
    "buyMoreTraffic": MessageLookupByLibrary.simpleMessage("追加トラフィックを購入"),
    "bypassDomain": MessageLookupByLibrary.simpleMessage("バイパスドメイン"),
    "bypassDomainDesc": MessageLookupByLibrary.simpleMessage("システムプロキシ有効時のみ適用"),
    "cacheCorrupt": MessageLookupByLibrary.simpleMessage(
      "キャッシュが破損しています。クリアしますか？",
    ),
    "cancel": MessageLookupByLibrary.simpleMessage("キャンセル"),
    "cancelFilterSystemApp": MessageLookupByLibrary.simpleMessage(
      "システムアプリの除外を解除",
    ),
    "cancelSelectAll": MessageLookupByLibrary.simpleMessage("全選択解除"),
    "change": MessageLookupByLibrary.simpleMessage("変更"),
    "changeServer": MessageLookupByLibrary.simpleMessage("サーバーを変更"),
    "checkError": MessageLookupByLibrary.simpleMessage("確認エラー"),
    "checkUpdate": MessageLookupByLibrary.simpleMessage("更新を確認"),
    "checkUpdateError": MessageLookupByLibrary.simpleMessage("更新はありません"),
    "checking": MessageLookupByLibrary.simpleMessage("確認中..."),
    "chooseGlobalLocation": MessageLookupByLibrary.simpleMessage(
      "グローバルモードの接続先を選択",
    ),
    "chooseQrImage": MessageLookupByLibrary.simpleMessage("QRコードの画像を選択"),
    "clearData": MessageLookupByLibrary.simpleMessage("データを消去"),
    "clearDataTip": MessageLookupByLibrary.simpleMessage(
      "これによりすべてのアプリデータが削除され、アプリケーションが再起動されます。よろしいですか？",
    ),
    "clipboardExport": MessageLookupByLibrary.simpleMessage("クリップボードにエクスポート"),
    "clipboardImport": MessageLookupByLibrary.simpleMessage("クリップボードからインポート"),
    "closeAllConnections": MessageLookupByLibrary.simpleMessage("すべての接続を閉じる"),
    "collapseNavigationRail": MessageLookupByLibrary.simpleMessage(
      "メニューを折りたたむ",
    ),
    "collapseProxyGroup": MessageLookupByLibrary.simpleMessage("グループを折りたたむ"),
    "color": MessageLookupByLibrary.simpleMessage("カラー"),
    "colorSchemes": MessageLookupByLibrary.simpleMessage("カラースキーム"),
    "columns": MessageLookupByLibrary.simpleMessage("列"),
    "compatible": MessageLookupByLibrary.simpleMessage("互換モード"),
    "compatibleDesc": MessageLookupByLibrary.simpleMessage(
      "有効化すると一部機能を失いますが、Clashの完全サポートを獲得",
    ),
    "confirm": MessageLookupByLibrary.simpleMessage("確認"),
    "connections": MessageLookupByLibrary.simpleMessage("接続"),
    "connectionsDesc": MessageLookupByLibrary.simpleMessage("接続先、アプリ、通信経路を確認"),
    "connectivity": MessageLookupByLibrary.simpleMessage("接続性："),
    "contactMe": MessageLookupByLibrary.simpleMessage("連絡する"),
    "content": MessageLookupByLibrary.simpleMessage("内容"),
    "contentScheme": MessageLookupByLibrary.simpleMessage("コンテンツテーマ"),
    "copy": MessageLookupByLibrary.simpleMessage("コピー"),
    "copyEnvVar": MessageLookupByLibrary.simpleMessage("環境変数をコピー"),
    "copyLink": MessageLookupByLibrary.simpleMessage("リンクをコピー"),
    "copySuccess": MessageLookupByLibrary.simpleMessage("コピー成功"),
    "core": MessageLookupByLibrary.simpleMessage("コア"),
    "coreCompatibilityMessage": MessageLookupByLibrary.simpleMessage(
      "サブスクリプションから新しい設定を取得するには、アプリを更新してください。",
    ),
    "coreCompatibilityTitle": MessageLookupByLibrary.simpleMessage(
      "アプリを更新してください",
    ),
    "coreCompatibilityUnknown": MessageLookupByLibrary.simpleMessage(
      "サブスクリプションの互換性を確認できませんでした。もう一度お試しください。",
    ),
    "coreInfo": MessageLookupByLibrary.simpleMessage("コア情報"),
    "coreUpdateAssetNotFound": MessageLookupByLibrary.simpleMessage(
      "このプラットフォーム用のコアはありません。",
    ),
    "country": MessageLookupByLibrary.simpleMessage("国"),
    "crashTest": MessageLookupByLibrary.simpleMessage("クラッシュテスト"),
    "crashlytics": MessageLookupByLibrary.simpleMessage("クラッシュレポート"),
    "crashlyticsDesc": MessageLookupByLibrary.simpleMessage(
      "Firebase Crashlytics でクラッシュログを自動送信します。機密情報は含まれません",
    ),
    "create": MessageLookupByLibrary.simpleMessage("作成"),
    "customLocationsView": MessageLookupByLibrary.simpleMessage(
      "接続先の表示をカスタマイズ",
    ),
    "customLocationsViewDesc": MessageLookupByLibrary.simpleMessage(
      "このサブスクリプション専用です。更新後も保持されます。",
    ),
    "cut": MessageLookupByLibrary.simpleMessage("切り取り"),
    "dark": MessageLookupByLibrary.simpleMessage("ダーク"),
    "dashboard": MessageLookupByLibrary.simpleMessage("ダッシュボード"),
    "days": MessageLookupByLibrary.simpleMessage("日"),
    "daysAgo": m1,
    "defaultNameserver": MessageLookupByLibrary.simpleMessage("デフォルトネームサーバー"),
    "defaultNameserverDesc": MessageLookupByLibrary.simpleMessage(
      "DNSサーバーの解決用",
    ),
    "defaultSort": MessageLookupByLibrary.simpleMessage("デフォルト順"),
    "defaultText": MessageLookupByLibrary.simpleMessage("デフォルト"),
    "delay": MessageLookupByLibrary.simpleMessage("遅延"),
    "delaySort": MessageLookupByLibrary.simpleMessage("遅延順"),
    "delete": MessageLookupByLibrary.simpleMessage("削除"),
    "deleteMultipTip": m2,
    "deleteProfileConfirmation": m3,
    "deleteSelectedColor": MessageLookupByLibrary.simpleMessage("選択した色を削除"),
    "deleteTip": m4,
    "desc": MessageLookupByLibrary.simpleMessage(
      "Mihomo ベースのオープンソースのプロキシクライアントです。",
    ),
    "detectionTip": MessageLookupByLibrary.simpleMessage("サードパーティAPIに依存（参考値）"),
    "determiningIp": MessageLookupByLibrary.simpleMessage("IPを確認中..."),
    "developerMode": MessageLookupByLibrary.simpleMessage("デベロッパーモード"),
    "developerModeEnableTip": MessageLookupByLibrary.simpleMessage(
      "デベロッパーモードが有効になりました。",
    ),
    "direct": MessageLookupByLibrary.simpleMessage("ダイレクト"),
    "disableVpn": MessageLookupByLibrary.simpleMessage("無効にする"),
    "discardChanges": MessageLookupByLibrary.simpleMessage("破棄"),
    "disclaimer": MessageLookupByLibrary.simpleMessage("免責事項"),
    "disclaimerDesc": MessageLookupByLibrary.simpleMessage(
      "本ソフトウェアは学習交流や科学研究などの非営利目的でのみ使用されます。商用利用は厳禁です。いかなる商用活動も本ソフトウェアとは無関係です。",
    ),
    "discoverNewVersion": MessageLookupByLibrary.simpleMessage("新バージョンを発見"),
    "discovery": MessageLookupByLibrary.simpleMessage("新しいバージョンを発見"),
    "dnsDesc": MessageLookupByLibrary.simpleMessage("DNS関連設定の更新"),
    "dnsMode": MessageLookupByLibrary.simpleMessage("DNSモード"),
    "doYouWantToPass": MessageLookupByLibrary.simpleMessage("プロファイルを追加中"),
    "domain": MessageLookupByLibrary.simpleMessage("ドメイン"),
    "download": MessageLookupByLibrary.simpleMessage("ダウンロード"),
    "downloadUpdate": MessageLookupByLibrary.simpleMessage("アップデートをダウンロード"),
    "downloadingAppUpdate": MessageLookupByLibrary.simpleMessage(
      "アップデートをダウンロード中…",
    ),
    "downloadingZashboard": MessageLookupByLibrary.simpleMessage(
      "Zashboard をダウンロード中…",
    ),
    "edit": MessageLookupByLibrary.simpleMessage("編集"),
    "editProfile": MessageLookupByLibrary.simpleMessage("プロファイルを編集"),
    "email": MessageLookupByLibrary.simpleMessage("メール"),
    "emptyTip": m5,
    "en": MessageLookupByLibrary.simpleMessage("英語"),
    "enableOverride": MessageLookupByLibrary.simpleMessage("上書きを有効化"),
    "enableVpn": MessageLookupByLibrary.simpleMessage("有効にする"),
    "entries": MessageLookupByLibrary.simpleMessage(" エントリ"),
    "exclude": MessageLookupByLibrary.simpleMessage("最近のタスクから非表示"),
    "excludeDesc": MessageLookupByLibrary.simpleMessage(
      "アプリがバックグラウンド時に最近のタスクから非表示",
    ),
    "existsTip": m6,
    "exit": MessageLookupByLibrary.simpleMessage("終了"),
    "expand": MessageLookupByLibrary.simpleMessage("標準"),
    "expandNavigationRail": MessageLookupByLibrary.simpleMessage("メニューを展開"),
    "expandProxyGroup": MessageLookupByLibrary.simpleMessage("グループを展開"),
    "expirationTime": MessageLookupByLibrary.simpleMessage("有効期限"),
    "exportFile": MessageLookupByLibrary.simpleMessage("ファイルをエクスポート"),
    "exportLogs": MessageLookupByLibrary.simpleMessage("ログをエクスポート"),
    "exportSuccess": MessageLookupByLibrary.simpleMessage("エクスポート成功"),
    "expressiveScheme": MessageLookupByLibrary.simpleMessage("エクスプレッシブ"),
    "externalController": MessageLookupByLibrary.simpleMessage("外部コントローラー"),
    "externalControllerDesc": MessageLookupByLibrary.simpleMessage(
      "有効化するとClashコアをポート9090で制御可能",
    ),
    "externalLink": MessageLookupByLibrary.simpleMessage("外部リンク"),
    "externalResources": MessageLookupByLibrary.simpleMessage("外部リソース"),
    "fakeipFilter": MessageLookupByLibrary.simpleMessage("Fakeipフィルター"),
    "fakeipRange": MessageLookupByLibrary.simpleMessage("Fakeip範囲"),
    "fallback": MessageLookupByLibrary.simpleMessage("フォールバック"),
    "fallbackDesc": MessageLookupByLibrary.simpleMessage("通常はオフショアDNSを使用"),
    "fallbackFilter": MessageLookupByLibrary.simpleMessage("フォールバックフィルター"),
    "fidelityScheme": MessageLookupByLibrary.simpleMessage("ハイファイデリティー"),
    "file": MessageLookupByLibrary.simpleMessage("ファイル"),
    "fileDesc": MessageLookupByLibrary.simpleMessage("プロファイルを直接アップロード"),
    "fileIsUpdate": MessageLookupByLibrary.simpleMessage(
      "ファイルが変更されました。保存しますか？",
    ),
    "fileTooLarge": MessageLookupByLibrary.simpleMessage("ファイルが大きすぎます"),
    "filterSystemApp": MessageLookupByLibrary.simpleMessage("システムアプリを除外"),
    "findProcessMode": MessageLookupByLibrary.simpleMessage("プロセス検出"),
    "findProcessModeDesc": MessageLookupByLibrary.simpleMessage(
      "有効化するとパフォーマンスが若干低下します",
    ),
    "fontFamily": MessageLookupByLibrary.simpleMessage("フォントファミリー"),
    "fourColumns": MessageLookupByLibrary.simpleMessage("4列"),
    "fruitSaladScheme": MessageLookupByLibrary.simpleMessage("フルーツサラダ"),
    "general": MessageLookupByLibrary.simpleMessage("一般"),
    "generalDesc": MessageLookupByLibrary.simpleMessage("一般設定を変更"),
    "geoData": MessageLookupByLibrary.simpleMessage("地域データ"),
    "geodataLoader": MessageLookupByLibrary.simpleMessage("Geo低メモリモード"),
    "geodataLoaderDesc": MessageLookupByLibrary.simpleMessage(
      "有効化するとGeo低メモリローダーを使用",
    ),
    "geoipCode": MessageLookupByLibrary.simpleMessage("GeoIPコード"),
    "getOriginRules": MessageLookupByLibrary.simpleMessage("元のルールを取得"),
    "global": MessageLookupByLibrary.simpleMessage("グローバル"),
    "globalModeDescription": MessageLookupByLibrary.simpleMessage(
      "すべての VPN 通信が選択した 1 つのロケーションを経由します。プロファイルのルールは適用されません。",
    ),
    "go": MessageLookupByLibrary.simpleMessage("移動"),
    "goDownload": MessageLookupByLibrary.simpleMessage("ダウンロードへ"),
    "gratitude": MessageLookupByLibrary.simpleMessage("感謝"),
    "groupIcons": MessageLookupByLibrary.simpleMessage("グループのアイコン"),
    "groupIconsDesc": MessageLookupByLibrary.simpleMessage(
      "すべてのプロファイルでグループ名のパターンを照合",
    ),
    "hasCacheChange": MessageLookupByLibrary.simpleMessage("変更をキャッシュしますか？"),
    "hostsDesc": MessageLookupByLibrary.simpleMessage("ホストを追加"),
    "hotkeyConflict": MessageLookupByLibrary.simpleMessage("ホットキー競合"),
    "hotkeyManagement": MessageLookupByLibrary.simpleMessage("ホットキー管理"),
    "hotkeyManagementDesc": MessageLookupByLibrary.simpleMessage(
      "キーボードでアプリを制御",
    ),
    "hours": MessageLookupByLibrary.simpleMessage("時間"),
    "hoursAgo": m7,
    "hwidDeviceLimitMessage": MessageLookupByLibrary.simpleMessage(
      "このサブスクリプションのデバイス数が上限に達しました。アカウントで未使用のデバイスを削除するか、サポートにお問い合わせください。",
    ),
    "hwidDeviceLimitTitle": MessageLookupByLibrary.simpleMessage(
      "デバイス数の上限に達しました",
    ),
    "icon": MessageLookupByLibrary.simpleMessage("アイコン"),
    "iconConfiguration": MessageLookupByLibrary.simpleMessage("アイコン設定"),
    "iconStyle": MessageLookupByLibrary.simpleMessage("アイコンスタイル"),
    "import": MessageLookupByLibrary.simpleMessage("インポート"),
    "importFile": MessageLookupByLibrary.simpleMessage("ファイルからインポート"),
    "importFromURL": MessageLookupByLibrary.simpleMessage("URLからインポート"),
    "importUrl": MessageLookupByLibrary.simpleMessage("URLからインポート"),
    "infiniteTime": MessageLookupByLibrary.simpleMessage("長期有効"),
    "init": MessageLookupByLibrary.simpleMessage("初期化"),
    "inputCorrectHotkey": MessageLookupByLibrary.simpleMessage("正しいホットキーを入力"),
    "install": MessageLookupByLibrary.simpleMessage("インストール"),
    "intelligentSelected": MessageLookupByLibrary.simpleMessage("インテリジェント選択"),
    "internet": MessageLookupByLibrary.simpleMessage("インターネット"),
    "interval": MessageLookupByLibrary.simpleMessage("インターバル"),
    "intranetIP": MessageLookupByLibrary.simpleMessage("イントラネットIP"),
    "ipcidr": MessageLookupByLibrary.simpleMessage("IPCIDR"),
    "ipv6Desc": MessageLookupByLibrary.simpleMessage("有効化するとIPv6トラフィックを受信可能"),
    "ipv6InboundDesc": MessageLookupByLibrary.simpleMessage("IPv6インバウンドを許可"),
    "ja": MessageLookupByLibrary.simpleMessage("日本語"),
    "just": MessageLookupByLibrary.simpleMessage("たった今"),
    "keepAliveIntervalDesc": MessageLookupByLibrary.simpleMessage(
      "TCPキープアライブ間隔",
    ),
    "key": MessageLookupByLibrary.simpleMessage("キー"),
    "language": MessageLookupByLibrary.simpleMessage("言語"),
    "layout": MessageLookupByLibrary.simpleMessage("レイアウト"),
    "light": MessageLookupByLibrary.simpleMessage("ライト"),
    "list": MessageLookupByLibrary.simpleMessage("リスト"),
    "listen": MessageLookupByLibrary.simpleMessage("リスン"),
    "local": MessageLookupByLibrary.simpleMessage("ローカル"),
    "localBackupDesc": MessageLookupByLibrary.simpleMessage("ローカルにデータをバックアップ"),
    "localRecoveryDesc": MessageLookupByLibrary.simpleMessage("ファイルからデータを復元"),
    "locationActions": MessageLookupByLibrary.simpleMessage("ロケーションの操作"),
    "locationDensity": MessageLookupByLibrary.simpleMessage("グリッドの密度"),
    "locationGroupView": MessageLookupByLibrary.simpleMessage("グループの表示"),
    "locationRemoved": m8,
    "locationTabs": MessageLookupByLibrary.simpleMessage("タブ"),
    "locations": MessageLookupByLibrary.simpleMessage("ロケーション"),
    "locationsRemoved": MessageLookupByLibrary.simpleMessage(
      "一部のグループで新しい接続先が自動選択されました。",
    ),
    "logLevel": MessageLookupByLibrary.simpleMessage("ログレベル"),
    "logcat": MessageLookupByLibrary.simpleMessage("ログキャット"),
    "logcatDesc": MessageLookupByLibrary.simpleMessage("無効化するとログエントリを非表示"),
    "logs": MessageLookupByLibrary.simpleMessage("ログ"),
    "logsDesc": MessageLookupByLibrary.simpleMessage("ログキャプチャ記録"),
    "logsTest": MessageLookupByLibrary.simpleMessage("ログテスト"),
    "loopback": MessageLookupByLibrary.simpleMessage("ループバック解除ツール"),
    "loopbackDesc": MessageLookupByLibrary.simpleMessage("UWPループバック解除用"),
    "loose": MessageLookupByLibrary.simpleMessage("疎"),
    "manageProfiles": MessageLookupByLibrary.simpleMessage("管理"),
    "managedByProvider": MessageLookupByLibrary.simpleMessage(
      "これらの設定はVPNプロバイダーによって管理されています",
    ),
    "managedByProviderNetwork": MessageLookupByLibrary.simpleMessage(
      "これらのパラメータはVPNプロバイダーによって管理されています",
    ),
    "maximizeWindow": MessageLookupByLibrary.simpleMessage("ウィンドウを最大化"),
    "memoryInfo": MessageLookupByLibrary.simpleMessage("メモリ情報"),
    "messageTest": MessageLookupByLibrary.simpleMessage("メッセージテスト"),
    "messageTestTip": MessageLookupByLibrary.simpleMessage("これはメッセージです。"),
    "min": MessageLookupByLibrary.simpleMessage("最小化"),
    "minimizeOnExit": MessageLookupByLibrary.simpleMessage("終了時に最小化"),
    "minimizeOnExitDesc": MessageLookupByLibrary.simpleMessage(
      "システムの終了イベントを変更",
    ),
    "minimizeWindow": MessageLookupByLibrary.simpleMessage("ウィンドウを最小化"),
    "minutes": MessageLookupByLibrary.simpleMessage("分"),
    "minutesAgo": m9,
    "mixedPort": MessageLookupByLibrary.simpleMessage("混合ポート"),
    "mode": MessageLookupByLibrary.simpleMessage("モード"),
    "monochromeScheme": MessageLookupByLibrary.simpleMessage("モノクローム"),
    "months": MessageLookupByLibrary.simpleMessage("月"),
    "monthsAgo": m10,
    "more": MessageLookupByLibrary.simpleMessage("詳細"),
    "motionAutomatic": MessageLookupByLibrary.simpleMessage("自動"),
    "motionAutomaticDesc": MessageLookupByLibrary.simpleMessage(
      "低性能の端末や描画の遅れが頻発する場合に動きを抑えます。",
    ),
    "motionFull": MessageLookupByLibrary.simpleMessage("通常"),
    "motionReduced": MessageLookupByLibrary.simpleMessage("軽減"),
    "motionTitle": MessageLookupByLibrary.simpleMessage("アニメーション"),
    "name": MessageLookupByLibrary.simpleMessage("名前"),
    "nameSort": MessageLookupByLibrary.simpleMessage("名前順"),
    "nameserver": MessageLookupByLibrary.simpleMessage("ネームサーバー"),
    "nameserverDesc": MessageLookupByLibrary.simpleMessage("ドメイン解決用"),
    "nameserverPolicy": MessageLookupByLibrary.simpleMessage("ネームサーバーポリシー"),
    "nameserverPolicyDesc": MessageLookupByLibrary.simpleMessage(
      "対応するネームサーバーポリシーを指定",
    ),
    "network": MessageLookupByLibrary.simpleMessage("ネットワーク"),
    "networkDesc": MessageLookupByLibrary.simpleMessage("ネットワーク関連設定の変更"),
    "networkDetection": MessageLookupByLibrary.simpleMessage("あなたのIPアドレス"),
    "networkSpeed": MessageLookupByLibrary.simpleMessage("ネットワーク速度"),
    "neutralScheme": MessageLookupByLibrary.simpleMessage("ニュートラル"),
    "news": MessageLookupByLibrary.simpleMessage("ニュース"),
    "newsCached": MessageLookupByLibrary.simpleMessage(
      "保存済みのニュースを表示しています。フィードは一時的に利用できません。",
    ),
    "newsEmpty": MessageLookupByLibrary.simpleMessage("投稿はまだありません"),
    "newsLoadFailed": MessageLookupByLibrary.simpleMessage(
      "ニュースを読み込めませんでした。後でもう一度お試しください。",
    ),
    "newsLoading": MessageLookupByLibrary.simpleMessage("ニュースを読み込み中"),
    "newsOpenFeed": MessageLookupByLibrary.simpleMessage("配信元を開く"),
    "newsPost": MessageLookupByLibrary.simpleMessage("投稿"),
    "newsSource": MessageLookupByLibrary.simpleMessage("元の投稿を開く"),
    "newsSubscribe": MessageLookupByLibrary.simpleMessage("登録する"),
    "noData": MessageLookupByLibrary.simpleMessage("データなし"),
    "noHotKey": MessageLookupByLibrary.simpleMessage("ホットキーなし"),
    "noIcon": MessageLookupByLibrary.simpleMessage("なし"),
    "noInfo": MessageLookupByLibrary.simpleMessage("情報なし"),
    "noMoreInfoDesc": MessageLookupByLibrary.simpleMessage("追加情報なし"),
    "noNetwork": MessageLookupByLibrary.simpleMessage("ネットワークなし"),
    "noNetworkApp": MessageLookupByLibrary.simpleMessage("ネットワークなしアプリ"),
    "noProxy": MessageLookupByLibrary.simpleMessage("プロキシなし"),
    "noProxyDesc": MessageLookupByLibrary.simpleMessage(
      "プロファイルを作成するか、有効なプロファイルを追加してください",
    ),
    "noResolve": MessageLookupByLibrary.simpleMessage("IPを解決しない"),
    "none": MessageLookupByLibrary.simpleMessage("なし"),
    "notSelectedTip": MessageLookupByLibrary.simpleMessage(
      "現在のプロキシグループは選択できません",
    ),
    "notifyBackground": MessageLookupByLibrary.simpleMessage(
      "VPN がオフでもバックグラウンドで確認",
    ),
    "notifyBanners": MessageLookupByLibrary.simpleMessage("ホーム画面のバナー"),
    "notifyCenter": MessageLookupByLibrary.simpleMessage("お知らせ"),
    "notifyCheck": MessageLookupByLibrary.simpleMessage("今すぐ確認"),
    "notifyDenied": MessageLookupByLibrary.simpleMessage("Android で通知が無効です"),
    "notifyEmpty": MessageLookupByLibrary.simpleMessage("新しいお知らせはありません"),
    "notifyEnabled": MessageLookupByLibrary.simpleMessage("お知らせを受け取る"),
    "notifyHide": MessageLookupByLibrary.simpleMessage("非表示"),
    "notifyHint": MessageLookupByLibrary.simpleMessage(
      "サービスのニュースや重要なお知らせ、更新情報を表示します。",
    ),
    "notifyLast": MessageLookupByLibrary.simpleMessage("前回の確認"),
    "notifyMacDenied": MessageLookupByLibrary.simpleMessage(
      "macOSのシステム設定でGektusClashXの通知を許可してください。",
    ),
    "notifyMaintenance": MessageLookupByLibrary.simpleMessage("メンテナンスと警告"),
    "notifyNews": MessageLookupByLibrary.simpleMessage("サービスニュース"),
    "notifyPermission": MessageLookupByLibrary.simpleMessage("Android の通知設定"),
    "notifyPromo": MessageLookupByLibrary.simpleMessage("キャンペーンと特典"),
    "notifyRead": MessageLookupByLibrary.simpleMessage("既読"),
    "notifyReadAll": MessageLookupByLibrary.simpleMessage("すべて既読にする"),
    "notifySummary": m11,
    "notifySystem": MessageLookupByLibrary.simpleMessage("システム通知"),
    "notifyTypes": MessageLookupByLibrary.simpleMessage("カテゴリ"),
    "notifyUnread": MessageLookupByLibrary.simpleMessage("未読"),
    "notifyUnreadCount": m12,
    "notifyUpdates": MessageLookupByLibrary.simpleMessage("アプリの更新"),
    "nullProfileDesc": MessageLookupByLibrary.simpleMessage(
      "プロファイルがありません。追加してください",
    ),
    "nullScriptTip": MessageLookupByLibrary.simpleMessage("スクリプトはありません"),
    "nullTip": m13,
    "numberTip": m14,
    "oneColumn": MessageLookupByLibrary.simpleMessage("1列"),
    "oneline": MessageLookupByLibrary.simpleMessage("オンライン"),
    "onlyIcon": MessageLookupByLibrary.simpleMessage("アイコンのみ"),
    "onlyOtherApps": MessageLookupByLibrary.simpleMessage("サードパーティアプリのみ"),
    "onlyStatisticsProxy": MessageLookupByLibrary.simpleMessage("プロキシのみ統計"),
    "onlyStatisticsProxyDesc": MessageLookupByLibrary.simpleMessage(
      "有効化するとプロキシトラフィックのみ統計",
    ),
    "openLinkFailed": MessageLookupByLibrary.simpleMessage("この端末でリンクを開けませんでした"),
    "openLogsFolder": MessageLookupByLibrary.simpleMessage("ログフォルダを開く"),
    "openMainWindow": MessageLookupByLibrary.simpleMessage("メインウインドウを開く"),
    "openOnPhone": MessageLookupByLibrary.simpleMessage("スマートフォンで開く"),
    "openOnTV": MessageLookupByLibrary.simpleMessage("テレビで開く"),
    "openPanel": MessageLookupByLibrary.simpleMessage("パネルを開く"),
    "options": MessageLookupByLibrary.simpleMessage("オプション"),
    "originalRepository": MessageLookupByLibrary.simpleMessage("オリジナルリポジトリ"),
    "other": MessageLookupByLibrary.simpleMessage("その他"),
    "otherAddMethods": MessageLookupByLibrary.simpleMessage("別の方法"),
    "otherContributors": MessageLookupByLibrary.simpleMessage("貢献者"),
    "outboundMode": MessageLookupByLibrary.simpleMessage("アウトバウンドモード"),
    "override": MessageLookupByLibrary.simpleMessage("上書き"),
    "overrideDesc": MessageLookupByLibrary.simpleMessage("プロキシ関連設定を上書き"),
    "overrideDns": MessageLookupByLibrary.simpleMessage("DNS上書き"),
    "overrideDnsDesc": MessageLookupByLibrary.simpleMessage(
      "有効化するとプロファイルのDNS設定を上書き",
    ),
    "overrideInvalidTip": MessageLookupByLibrary.simpleMessage(
      "スクリプトモードでは有効になりません",
    ),
    "overrideNetworkSettings": MessageLookupByLibrary.simpleMessage(
      "ネットワーク設定を上書き",
    ),
    "overrideNetworkSettingsDesc": MessageLookupByLibrary.simpleMessage(
      "VPNプロバイダー設定のネットワーク設定を無視",
    ),
    "overrideOriginRules": MessageLookupByLibrary.simpleMessage("元のルールを上書き"),
    "overrideProviderSettings": MessageLookupByLibrary.simpleMessage("上書き"),
    "overrideProviderSettingsDesc": MessageLookupByLibrary.simpleMessage(
      "VPNプロバイダーの設定を無視して手動で管理",
    ),
    "palette": MessageLookupByLibrary.simpleMessage("パレット"),
    "password": MessageLookupByLibrary.simpleMessage("パスワード"),
    "paste": MessageLookupByLibrary.simpleMessage("貼り付け"),
    "personalPalette": MessageLookupByLibrary.simpleMessage("自分の配色"),
    "personalPaletteDesc": MessageLookupByLibrary.simpleMessage(
      "更新後もこのサブスクリプションで自分の配色を使用します。",
    ),
    "pinWindow": MessageLookupByLibrary.simpleMessage("ウィンドウを最前面に固定"),
    "plans": MessageLookupByLibrary.simpleMessage("プラン"),
    "pleaseBindWebDAV": MessageLookupByLibrary.simpleMessage(
      "WebDAVをバインドしてください",
    ),
    "pleaseEnterScriptName": MessageLookupByLibrary.simpleMessage(
      "スクリプト名を入力してください",
    ),
    "pleaseInputAdminPassword": MessageLookupByLibrary.simpleMessage(
      "管理者パスワードを入力",
    ),
    "pleaseUploadFile": MessageLookupByLibrary.simpleMessage(
      "ファイルをアップロードしてください",
    ),
    "pleaseUploadValidQrcode": MessageLookupByLibrary.simpleMessage(
      "有効なQRコードをアップロードしてください",
    ),
    "port": MessageLookupByLibrary.simpleMessage("ポート"),
    "portConflictTip": MessageLookupByLibrary.simpleMessage("別のポートを入力してください"),
    "portTip": m15,
    "preferH3Desc": MessageLookupByLibrary.simpleMessage("DOHのHTTP/3を優先使用"),
    "preparingProfile": MessageLookupByLibrary.simpleMessage("プロファイルを準備中"),
    "pressKeyboard": MessageLookupByLibrary.simpleMessage("キーボードを押してください"),
    "preview": MessageLookupByLibrary.simpleMessage("プレビュー"),
    "privacyPolicy": MessageLookupByLibrary.simpleMessage("プライバシーポリシー"),
    "profile": MessageLookupByLibrary.simpleMessage("プロファイル"),
    "profileActions": m16,
    "profileAutoUpdateIntervalInvalidValidationDesc":
        MessageLookupByLibrary.simpleMessage("有効な間隔形式を入力してください"),
    "profileAutoUpdateIntervalNullValidationDesc":
        MessageLookupByLibrary.simpleMessage("自動更新間隔を入力してください"),
    "profileHasUpdate": MessageLookupByLibrary.simpleMessage(
      "プロファイルが変更されました。自動更新を無効化しますか？",
    ),
    "profileImportAccessDenied": MessageLookupByLibrary.simpleMessage(
      "サーバーがサブスクリプションへのアクセスを拒否しました。リンクが有効か確認してください。",
    ),
    "profileImportCheckLink": MessageLookupByLibrary.simpleMessage("リンクを確認"),
    "profileImportErrorTitle": MessageLookupByLibrary.simpleMessage(
      "プロファイルを追加できませんでした",
    ),
    "profileImportInvalidResponse": MessageLookupByLibrary.simpleMessage(
      "サブスクリプションを取得または適用できませんでした。リンクを確認するか、VPNプロバイダーにお問い合わせください。",
    ),
    "profileImportLinkNotFound": MessageLookupByLibrary.simpleMessage(
      "サブスクリプションが見つかりません。リンクを確認して、もう一度お試しください。",
    ),
    "profileImportNetworkError": MessageLookupByLibrary.simpleMessage(
      "サブスクリプションサーバーに接続できませんでした。接続を確認して、もう一度お試しください。",
    ),
    "profileImportServerError": MessageLookupByLibrary.simpleMessage(
      "サブスクリプションサーバーでエラーが発生しました。時間をおいてお試しください。",
    ),
    "profileNameNullValidationDesc": MessageLookupByLibrary.simpleMessage(
      "プロファイル名を入力してください",
    ),
    "profileOnboardingMessage": MessageLookupByLibrary.simpleMessage(
      "プロファイルには、VPN への接続に必要な設定とロケーションが含まれます。",
    ),
    "profileOnboardingTitle": MessageLookupByLibrary.simpleMessage(
      "プロファイルを追加して開始",
    ),
    "profileParseErrorDesc": MessageLookupByLibrary.simpleMessage(
      "プロファイル解析エラー",
    ),
    "profileReceiveFailed": MessageLookupByLibrary.simpleMessage(
      "プロファイルを追加できませんでした",
    ),
    "profileReceived": MessageLookupByLibrary.simpleMessage("プロファイルを追加しました"),
    "profileResourcesUnavailable": MessageLookupByLibrary.simpleMessage(
      "このプロファイルのルールまたはプロキシを読み込めませんでした。接続を確認して、もう一度お試しください。",
    ),
    "profileUrlInvalidValidationDesc": MessageLookupByLibrary.simpleMessage(
      "有効なプロファイルURLを入力してください",
    ),
    "profileUrlNullValidationDesc": MessageLookupByLibrary.simpleMessage(
      "プロファイルURLを入力してください",
    ),
    "profiles": MessageLookupByLibrary.simpleMessage("プロファイル一覧"),
    "profilesSort": MessageLookupByLibrary.simpleMessage("プロファイルの並び替え"),
    "project": MessageLookupByLibrary.simpleMessage("プロジェクト"),
    "providerEntries": m17,
    "providerLayoutDesc": MessageLookupByLibrary.simpleMessage(
      "表示設定はVPNプロバイダーが指定します。",
    ),
    "providerPaletteDesc": MessageLookupByLibrary.simpleMessage(
      "配色はVPNプロバイダーが指定します。",
    ),
    "providers": MessageLookupByLibrary.simpleMessage("ソース"),
    "proxies": MessageLookupByLibrary.simpleMessage("プロキシ"),
    "proxiesSetting": MessageLookupByLibrary.simpleMessage("プロキシ設定"),
    "proxyGroup": MessageLookupByLibrary.simpleMessage("プロキシグループ"),
    "proxyGroupDelay": m18,
    "proxyGroupReadOnly": MessageLookupByLibrary.simpleMessage("グループが選択します"),
    "proxyHoldHint": MessageLookupByLibrary.simpleMessage(
      "カードを長押しすると遅延を測定できます。",
    ),
    "proxyLatencyTimeout": MessageLookupByLibrary.simpleMessage("タイムアウト"),
    "proxyLatencyTimeoutShort": MessageLookupByLibrary.simpleMessage("TO"),
    "proxyLatencyValue": m19,
    "proxyLayoutReset": MessageLookupByLibrary.simpleMessage("表示設定をリセット"),
    "proxyNameserver": MessageLookupByLibrary.simpleMessage("プロキシネームサーバー"),
    "proxyNameserverDesc": MessageLookupByLibrary.simpleMessage(
      "プロキシノード解決用ドメイン",
    ),
    "proxyPinned": MessageLookupByLibrary.simpleMessage("固定"),
    "proxyPort": MessageLookupByLibrary.simpleMessage("プロキシポート"),
    "proxyPortDesc": MessageLookupByLibrary.simpleMessage("Clashのリスニングポートを設定"),
    "proxyProviders": MessageLookupByLibrary.simpleMessage("プロキシソース"),
    "proxyRestoreAuto": MessageLookupByLibrary.simpleMessage("自動選択に戻す"),
    "proxySharedLayout": MessageLookupByLibrary.simpleMessage(
      "個別設定のないプロファイルで共有する表示設定",
    ),
    "pureBlackMode": MessageLookupByLibrary.simpleMessage("純黒モード"),
    "qrcode": MessageLookupByLibrary.simpleMessage("QRコード"),
    "qrcodeDesc": MessageLookupByLibrary.simpleMessage("QRコードをスキャンしてプロファイルを取得"),
    "rainbowScheme": MessageLookupByLibrary.simpleMessage("レインボー"),
    "readNews": MessageLookupByLibrary.simpleMessage("続きを読む"),
    "receiveSubscriptionTitle": MessageLookupByLibrary.simpleMessage(
      "サブスクリプションを受信",
    ),
    "receivingProfile": MessageLookupByLibrary.simpleMessage("プロファイルを受信中…"),
    "recovery": MessageLookupByLibrary.simpleMessage("復元"),
    "recoveryAll": MessageLookupByLibrary.simpleMessage("全データ復元"),
    "recoveryProfiles": MessageLookupByLibrary.simpleMessage("プロファイルのみ復元"),
    "recoveryStrategy": MessageLookupByLibrary.simpleMessage("リカバリー戦略"),
    "recoveryStrategy_compatible": MessageLookupByLibrary.simpleMessage("互換性"),
    "recoveryStrategy_override": MessageLookupByLibrary.simpleMessage(
      "オーバーライド",
    ),
    "recoverySuccess": MessageLookupByLibrary.simpleMessage("復元成功"),
    "redirPort": MessageLookupByLibrary.simpleMessage("Redirポート"),
    "redo": MessageLookupByLibrary.simpleMessage("やり直す"),
    "reduceMotion": MessageLookupByLibrary.simpleMessage("動きを減らす"),
    "reduceMotionDesc": MessageLookupByLibrary.simpleMessage(
      "画面の切り替え、リストの展開、読み込み時の動きを抑えます",
    ),
    "regExp": MessageLookupByLibrary.simpleMessage("正規表現"),
    "remote": MessageLookupByLibrary.simpleMessage("リモート"),
    "remoteBackupDesc": MessageLookupByLibrary.simpleMessage(
      "WebDAVにデータをバックアップ",
    ),
    "remoteRecoveryDesc": MessageLookupByLibrary.simpleMessage(
      "WebDAVからデータを復元",
    ),
    "remove": MessageLookupByLibrary.simpleMessage("削除"),
    "rename": MessageLookupByLibrary.simpleMessage("リネーム"),
    "renew": MessageLookupByLibrary.simpleMessage("更新"),
    "requests": MessageLookupByLibrary.simpleMessage("リクエスト"),
    "requestsDesc": MessageLookupByLibrary.simpleMessage("最近のリクエスト記録を表示"),
    "reset": MessageLookupByLibrary.simpleMessage("リセット"),
    "resetTip": MessageLookupByLibrary.simpleMessage("リセットを確定"),
    "resources": MessageLookupByLibrary.simpleMessage("リソース"),
    "resourcesDesc": MessageLookupByLibrary.simpleMessage("外部リソース関連情報"),
    "respectRules": MessageLookupByLibrary.simpleMessage("ルール尊重"),
    "respectRulesDesc": MessageLookupByLibrary.simpleMessage(
      "DNS接続がルールに従う（proxy-server-nameserverの設定が必要）",
    ),
    "restart": MessageLookupByLibrary.simpleMessage("再起動"),
    "restoreWindow": MessageLookupByLibrary.simpleMessage("ウィンドウのサイズを元に戻す"),
    "retry": MessageLookupByLibrary.simpleMessage("再試行"),
    "routeAddress": MessageLookupByLibrary.simpleMessage("ルートアドレス"),
    "routeAddressDesc": MessageLookupByLibrary.simpleMessage("ルートアドレスを設定"),
    "routeMode": MessageLookupByLibrary.simpleMessage("ルートモード"),
    "routeMode_bypassPrivate": MessageLookupByLibrary.simpleMessage(
      "プライベートルートをバイパス",
    ),
    "routeMode_config": MessageLookupByLibrary.simpleMessage("設定を使用"),
    "routingModeCloseFailed": MessageLookupByLibrary.simpleMessage(
      "モードを変更しました。一部の接続を閉じられませんでした。",
    ),
    "routingModeFailed": MessageLookupByLibrary.simpleMessage(
      "モードを確認できませんでした。接続先を確認してもう一度お試しください。",
    ),
    "ru": MessageLookupByLibrary.simpleMessage("ロシア語"),
    "rule": MessageLookupByLibrary.simpleMessage("ルールに従って"),
    "ruleModeDescription": MessageLookupByLibrary.simpleMessage(
      "プロファイルのルールに従って接続先ごとにロケーションを選びます。",
    ),
    "ruleName": MessageLookupByLibrary.simpleMessage("ルール名"),
    "ruleProviders": MessageLookupByLibrary.simpleMessage("ルールソース"),
    "ruleTarget": MessageLookupByLibrary.simpleMessage("ルール対象"),
    "running": MessageLookupByLibrary.simpleMessage("実行中"),
    "save": MessageLookupByLibrary.simpleMessage("保存"),
    "saveChanges": MessageLookupByLibrary.simpleMessage("変更を保存しますか？"),
    "saveTip": MessageLookupByLibrary.simpleMessage("保存してもよろしいですか？"),
    "scanLinkWithPhone": MessageLookupByLibrary.simpleMessage(
      "スマートフォンのカメラでコードをスキャンしてリンクを開きます。",
    ),
    "scanProfileWithPhone": MessageLookupByLibrary.simpleMessage(
      "スマートフォンのカメラでコードを読み取ってください。両方のデバイスを同じネットワークに接続し、スマートフォンにサブスクリプションのリンクを貼り付けてください。",
    ),
    "script": MessageLookupByLibrary.simpleMessage("スクリプト"),
    "search": MessageLookupByLibrary.simpleMessage("検索"),
    "seconds": MessageLookupByLibrary.simpleMessage("秒"),
    "selectAll": MessageLookupByLibrary.simpleMessage("すべて選択"),
    "selectProfile": MessageLookupByLibrary.simpleMessage("プロファイルを選択"),
    "selected": MessageLookupByLibrary.simpleMessage("選択済み"),
    "selectedCountTitle": m20,
    "serverStatus": MessageLookupByLibrary.simpleMessage("サーバーの状態"),
    "serviceChannel": MessageLookupByLibrary.simpleMessage("チャンネル"),
    "serviceLinks": MessageLookupByLibrary.simpleMessage("リンク"),
    "settings": MessageLookupByLibrary.simpleMessage("設定"),
    "share": MessageLookupByLibrary.simpleMessage("共有"),
    "show": MessageLookupByLibrary.simpleMessage("表示"),
    "showGroupIcons": MessageLookupByLibrary.simpleMessage("グループアイコンを表示"),
    "showProxyDetails": MessageLookupByLibrary.simpleMessage("プロキシの詳細"),
    "showProxyDetailsDesc": MessageLookupByLibrary.simpleMessage(
      "名前の下にプロキシの説明または種類を表示します。",
    ),
    "shrink": MessageLookupByLibrary.simpleMessage("縮小"),
    "silentLaunch": MessageLookupByLibrary.simpleMessage("バックグラウンド起動"),
    "silentLaunchDesc": MessageLookupByLibrary.simpleMessage("バックグラウンドで起動"),
    "size": MessageLookupByLibrary.simpleMessage("サイズ"),
    "socksPort": MessageLookupByLibrary.simpleMessage("Socksポート"),
    "sort": MessageLookupByLibrary.simpleMessage("並び替え"),
    "source": MessageLookupByLibrary.simpleMessage("ソース"),
    "sourceIp": MessageLookupByLibrary.simpleMessage("送信元IP"),
    "stackMode": MessageLookupByLibrary.simpleMessage("スタックモード"),
    "standard": MessageLookupByLibrary.simpleMessage("標準"),
    "start": MessageLookupByLibrary.simpleMessage("開始"),
    "startVpn": MessageLookupByLibrary.simpleMessage("VPNを開始中..."),
    "status": MessageLookupByLibrary.simpleMessage("ステータス"),
    "statusDesc": MessageLookupByLibrary.simpleMessage("無効時はシステムDNSを使用"),
    "stop": MessageLookupByLibrary.simpleMessage("停止"),
    "stopRailVpn": MessageLookupByLibrary.simpleMessage("停止"),
    "stopVpn": MessageLookupByLibrary.simpleMessage("VPNを停止中..."),
    "stopped": MessageLookupByLibrary.simpleMessage("停止中"),
    "style": MessageLookupByLibrary.simpleMessage("スタイル"),
    "subRule": MessageLookupByLibrary.simpleMessage("サブルール"),
    "submit": MessageLookupByLibrary.simpleMessage("送信"),
    "subscriptionDaysLeft": m21,
    "subscriptionEndsToday": MessageLookupByLibrary.simpleMessage("本日まで"),
    "subscriptionExpired": MessageLookupByLibrary.simpleMessage(
      "サブスクリプションが期限切れになりました",
    ),
    "subscriptionExpiresInDays": m22,
    "subscriptionExpiresSoon": MessageLookupByLibrary.simpleMessage(
      "サブスクリプションがまもなく期限切れ",
    ),
    "subscriptionExpiresToday": MessageLookupByLibrary.simpleMessage(
      "サブスクリプションは本日期限切れになります",
    ),
    "subscriptionLifetime": MessageLookupByLibrary.simpleMessage("無期限"),
    "subscriptionLinkCopied": MessageLookupByLibrary.simpleMessage(
      "サブスクリプションリンクをクリップボードにコピーしました",
    ),
    "subscriptionLinkHint": MessageLookupByLibrary.simpleMessage(
      "VPNプロバイダーから受け取ったリンクを貼り付けてください。",
    ),
    "subscriptionLinkInvalid": MessageLookupByLibrary.simpleMessage(
      "https:// または http:// で始まる有効なリンクを入力してください。",
    ),
    "subscriptionLinkLabel": MessageLookupByLibrary.simpleMessage(
      "サブスクリプションのリンク",
    ),
    "subscriptionRefillOn": m23,
    "subscriptionRefillToday": MessageLookupByLibrary.simpleMessage(
      "通信量は本日リセット",
    ),
    "subscriptionRefillTomorrow": MessageLookupByLibrary.simpleMessage(
      "通信量は明日リセット",
    ),
    "subscriptionTrafficLimit": m24,
    "subscriptionUntil": m25,
    "subscriptionValidity": MessageLookupByLibrary.simpleMessage("有効期間"),
    "support": MessageLookupByLibrary.simpleMessage("サポート"),
    "supportMessage": MessageLookupByLibrary.simpleMessage(
      "ご質問がある場合は、サポートまでお問い合わせください。解決をお手伝いします。",
    ),
    "switchProfile": MessageLookupByLibrary.simpleMessage("プロファイルを切り替える"),
    "sync": MessageLookupByLibrary.simpleMessage("同期"),
    "system": MessageLookupByLibrary.simpleMessage("システム"),
    "systemApp": MessageLookupByLibrary.simpleMessage("システムアプリ"),
    "systemFont": MessageLookupByLibrary.simpleMessage("システムフォント"),
    "systemLanguage": MessageLookupByLibrary.simpleMessage("システム設定に従う"),
    "systemProxy": MessageLookupByLibrary.simpleMessage("システムプロキシ"),
    "systemProxyDesc": MessageLookupByLibrary.simpleMessage(
      "HTTPプロキシをVpnServiceに接続",
    ),
    "tab": MessageLookupByLibrary.simpleMessage("タブ"),
    "tcpConcurrent": MessageLookupByLibrary.simpleMessage("TCP並列処理"),
    "tcpConcurrentDesc": MessageLookupByLibrary.simpleMessage("TCP並列処理を許可"),
    "termsOfService": MessageLookupByLibrary.simpleMessage("利用規約"),
    "testAllDelay": MessageLookupByLibrary.simpleMessage("全グループの遅延を測定"),
    "testCurrentGroup": MessageLookupByLibrary.simpleMessage("このグループをテスト"),
    "testProxyLatency": MessageLookupByLibrary.simpleMessage("遅延を測定"),
    "testUrl": MessageLookupByLibrary.simpleMessage("URLテスト"),
    "testingProxyLatency": MessageLookupByLibrary.simpleMessage("遅延を測定中"),
    "textScale": MessageLookupByLibrary.simpleMessage("文字サイズ"),
    "thanks": MessageLookupByLibrary.simpleMessage("貢献に感謝"),
    "theme": MessageLookupByLibrary.simpleMessage("テーマ"),
    "themeColor": MessageLookupByLibrary.simpleMessage("テーマカラー"),
    "themeDesc": MessageLookupByLibrary.simpleMessage("ダークモードの設定、色の調整"),
    "themeMode": MessageLookupByLibrary.simpleMessage("テーマモード"),
    "threeColumns": MessageLookupByLibrary.simpleMessage("3列"),
    "tight": MessageLookupByLibrary.simpleMessage("密"),
    "time": MessageLookupByLibrary.simpleMessage("時間"),
    "tip": MessageLookupByLibrary.simpleMessage("ヒント"),
    "toggle": MessageLookupByLibrary.simpleMessage("トグル"),
    "tonalSpotScheme": MessageLookupByLibrary.simpleMessage("トーンスポット"),
    "tooFrequentOperation": MessageLookupByLibrary.simpleMessage(
      "再度更新する前に15秒お待ちください",
    ),
    "tools": MessageLookupByLibrary.simpleMessage("設定"),
    "tproxyPort": MessageLookupByLibrary.simpleMessage("Tproxyポート"),
    "trafficExhausted": MessageLookupByLibrary.simpleMessage("データ上限に達しました"),
    "trafficUsage": MessageLookupByLibrary.simpleMessage("トラフィック使用量"),
    "tun": MessageLookupByLibrary.simpleMessage("TUN"),
    "tunDesc": MessageLookupByLibrary.simpleMessage("管理者モードでのみ有効"),
    "turnTorchOff": MessageLookupByLibrary.simpleMessage("ライトをオフにする"),
    "turnTorchOn": MessageLookupByLibrary.simpleMessage("ライトをオンにする"),
    "twoColumns": MessageLookupByLibrary.simpleMessage("2列"),
    "unableToUpdateCurrentProfileDesc": MessageLookupByLibrary.simpleMessage(
      "現在のプロファイルを更新できません",
    ),
    "undo": MessageLookupByLibrary.simpleMessage("元に戻す"),
    "unifiedDelay": MessageLookupByLibrary.simpleMessage("統一遅延"),
    "unifiedDelayDesc": MessageLookupByLibrary.simpleMessage(
      "ハンドシェイクなどの余分な遅延を削除",
    ),
    "unknown": MessageLookupByLibrary.simpleMessage("不明"),
    "unnamed": MessageLookupByLibrary.simpleMessage("無題"),
    "unpinWindow": MessageLookupByLibrary.simpleMessage("最前面の固定を解除"),
    "update": MessageLookupByLibrary.simpleMessage("更新"),
    "updateAllGeoData": MessageLookupByLibrary.simpleMessage("すべての地理データを更新"),
    "updateAllProviders": MessageLookupByLibrary.simpleMessage("すべてのソースを更新"),
    "updateChannel": MessageLookupByLibrary.simpleMessage("更新チャンネル"),
    "updateChannelDescription": MessageLookupByLibrary.simpleMessage(
      "新機能を早期に試せます。不具合が含まれる場合があります。",
    ),
    "updateChannelStable": MessageLookupByLibrary.simpleMessage("安定版"),
    "updateChannelStableDescription": MessageLookupByLibrary.simpleMessage(
      "安定版のみ受け取ります。切り替えても現在のバージョンは維持されます。",
    ),
    "updateChannelTesting": MessageLookupByLibrary.simpleMessage("テスト版"),
    "updatingSubscription": MessageLookupByLibrary.simpleMessage(
      "サブスクリプションを更新中",
    ),
    "upload": MessageLookupByLibrary.simpleMessage("アップロード"),
    "url": MessageLookupByLibrary.simpleMessage("URL"),
    "urlDesc": MessageLookupByLibrary.simpleMessage("リンクからプロファイルを読み込む"),
    "urlTip": m26,
    "useHosts": MessageLookupByLibrary.simpleMessage("ホストを使用"),
    "useSystemHosts": MessageLookupByLibrary.simpleMessage("システムホストを使用"),
    "value": MessageLookupByLibrary.simpleMessage("値"),
    "vibrantScheme": MessageLookupByLibrary.simpleMessage("ビブラント"),
    "view": MessageLookupByLibrary.simpleMessage("表示"),
    "vpnConnectionTimeWithDays": m27,
    "vpnDesc": MessageLookupByLibrary.simpleMessage("VPN関連設定の変更"),
    "vpnEnableDesc": MessageLookupByLibrary.simpleMessage(
      "VpnService経由で全システムトラフィックをルーティング",
    ),
    "vpnStartConfig": MessageLookupByLibrary.simpleMessage(
      "コアがプロファイルを読み込めませんでした。サブスクリプションを確認して再試行してください。",
    ),
    "vpnStartFailed": MessageLookupByLibrary.simpleMessage("VPN を開始できません"),
    "vpnStartPort": m28,
    "vpnStartTun": MessageLookupByLibrary.simpleMessage(
      "TUN アダプターを起動できませんでした。アプリの権限と TUN 設定を確認してください。",
    ),
    "vpnStartUnavailable": MessageLookupByLibrary.simpleMessage(
      "コアが応答していません。再試行するとコアが再起動します。",
    ),
    "vpnSystemProxyDesc": MessageLookupByLibrary.simpleMessage(
      "HTTPプロキシをVpnServiceに接続",
    ),
    "vpnTip": MessageLookupByLibrary.simpleMessage("変更はVPN再起動後に有効"),
    "webDAVConfiguration": MessageLookupByLibrary.simpleMessage("WebDAV設定"),
    "webDavReachable": MessageLookupByLibrary.simpleMessage("サーバーに接続できます"),
    "webDavUnreachable": MessageLookupByLibrary.simpleMessage("サーバーに接続できません"),
    "website": MessageLookupByLibrary.simpleMessage("ウェブサイト"),
    "whitelistMode": MessageLookupByLibrary.simpleMessage("ホワイトリストモード"),
    "writeToSupport": MessageLookupByLibrary.simpleMessage("問い合わせる"),
    "years": MessageLookupByLibrary.simpleMessage("年"),
    "yearsAgo": m29,
    "zashboardInApp": MessageLookupByLibrary.simpleMessage(
      "アプリ内で zashboard を開く",
    ),
    "zashboardInAppDesc": MessageLookupByLibrary.simpleMessage(
      "外部ブラウザに切り替えず、内蔵ブラウザでパネルを表示します",
    ),
    "zh_CN": MessageLookupByLibrary.simpleMessage("簡体字中国語"),
  };
}
