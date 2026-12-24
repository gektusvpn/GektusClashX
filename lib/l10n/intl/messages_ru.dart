// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a ru locale. All the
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
  String get localeName => 'ru';

  static String m0(error) => "${error}. Показать подробности";

  static String m1(count) =>
      "${Intl.plural(count, one: '${count} день назад', few: '${count} дня назад', other: '${count} дней назад')}";

  static String m2(label) =>
      "Вы уверены, что хотите удалить выбранные ${label}?";

  static String m3(name) => "Удалить профиль «${name}»?";

  static String m4(label) => "Вы уверены, что хотите удалить текущий ${label}?";

  static String m5(label) => "${label} не может быть пустым";

  static String m6(label) => "Текущий ${label} уже существует";

  static String m7(count) =>
      "${Intl.plural(count, one: '${count} час назад', few: '${count} часа назад', other: '${count} часов назад')}";

  static String m8(group, current) =>
      "В группе «${group}» автоматически выбрано «${current}».";

  static String m9(count) =>
      "${Intl.plural(count, one: '${count} минуту назад', few: '${count} минуты назад', other: '${count} минут назад')}";

  static String m10(count) =>
      "${Intl.plural(count, one: '${count} месяц назад', few: '${count} месяца назад', other: '${count} месяцев назад')}";

  static String m11(count) =>
      "${Intl.plural(count, one: '${count} новое уведомление', few: '${count} новых уведомления', other: '${count} новых уведомлений')}";

  static String m12(count) =>
      "${Intl.plural(count, zero: 'Всё прочитано', one: '${count} непрочитанное', other: '${count} непрочитанных')}";

  static String m13(label) => "Сейчас ${label} нет";

  static String m14(label) => "${label} должно быть числом";

  static String m15(label) => "${label} должен быть числом от 1024 до 49151";

  static String m16(name) => "Действия с профилем «${name}»";

  static String m17(count) =>
      "${Intl.plural(count, one: '${count} запись', few: '${count} записи', other: '${count} записей')}";

  static String m18(group) => "Проверить задержку в группе «${group}»";

  static String m19(milliseconds) => "${milliseconds} мс";

  static String m20(count) => "Выбрано ${count} элементов";

  static String m21(days) => "Осталось ${days} дн.";

  static String m22(days) => "Ваша подписка истекает через ${days} дн.";

  static String m23(date) => "Сброс трафика ${date}";

  static String m24(total) => "из ${total}";

  static String m25(date) => "до ${date}";

  static String m26(label) => "${label} должен быть URL";

  static String m27(days, time) => "${days} д. ${time}";

  static String m28(port) =>
      "Не удалось открыть локальный порт ${port}. Проверьте, не использует ли его другое приложение.";

  static String m29(count) =>
      "${Intl.plural(count, one: '${count} год назад', few: '${count} года назад', other: '${count} лет назад')}";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "about": MessageLookupByLibrary.simpleMessage("О приложении"),
    "aboutLinks": MessageLookupByLibrary.simpleMessage("Ссылки"),
    "aboutUpdates": MessageLookupByLibrary.simpleMessage("Обновления"),
    "accessControl": MessageLookupByLibrary.simpleMessage("Контроль доступа"),
    "accessControlAllowDesc": MessageLookupByLibrary.simpleMessage(
      "Только выбранные приложения будут использовать VPN",
    ),
    "accessControlDesc": MessageLookupByLibrary.simpleMessage(
      "Управление доступом приложений к прокси",
    ),
    "accessControlNotAllowDesc": MessageLookupByLibrary.simpleMessage(
      "Выбранные приложения не будут использовать VPN",
    ),
    "account": MessageLookupByLibrary.simpleMessage("Аккаунт"),
    "action": MessageLookupByLibrary.simpleMessage("Действие"),
    "action_mode": MessageLookupByLibrary.simpleMessage("Переключить режим"),
    "action_proxy": MessageLookupByLibrary.simpleMessage("Системный прокси"),
    "action_start": MessageLookupByLibrary.simpleMessage("Старт/Стоп"),
    "action_tun": MessageLookupByLibrary.simpleMessage("TUN"),
    "action_view": MessageLookupByLibrary.simpleMessage("Показать/Скрыть"),
    "add": MessageLookupByLibrary.simpleMessage("Добавить"),
    "addFromPhoneSubtitle": MessageLookupByLibrary.simpleMessage(
      "Сканировать QR-код телефоном",
    ),
    "addFromPhoneTitle": MessageLookupByLibrary.simpleMessage(
      "Добавить с телефона",
    ),
    "addProfile": MessageLookupByLibrary.simpleMessage("Добавить профиль"),
    "addRule": MessageLookupByLibrary.simpleMessage("Добавить правило"),
    "addedOriginRules": MessageLookupByLibrary.simpleMessage(
      "Добавить к оригинальным правилам",
    ),
    "address": MessageLookupByLibrary.simpleMessage("Адрес"),
    "addressHelp": MessageLookupByLibrary.simpleMessage("Адрес сервера WebDAV"),
    "addressTip": MessageLookupByLibrary.simpleMessage(
      "Пожалуйста, введите действительный адрес WebDAV",
    ),
    "adminAutoLaunch": MessageLookupByLibrary.simpleMessage(
      "Автозапуск от имени администратора",
    ),
    "adminAutoLaunchDesc": MessageLookupByLibrary.simpleMessage(
      "Запускать с правами администратора при старте системы",
    ),
    "ago": MessageLookupByLibrary.simpleMessage(" назад"),
    "agree": MessageLookupByLibrary.simpleMessage("Согласен"),
    "allApps": MessageLookupByLibrary.simpleMessage("Все приложения"),
    "allNews": MessageLookupByLibrary.simpleMessage("Все новости"),
    "allProxyGroups": MessageLookupByLibrary.simpleMessage("Все группы"),
    "allowBypass": MessageLookupByLibrary.simpleMessage("Разрешить обход VPN"),
    "allowBypassDesc": MessageLookupByLibrary.simpleMessage(
      "Некоторые приложения смогут обходить VPN",
    ),
    "allowLan": MessageLookupByLibrary.simpleMessage("Разрешить LAN"),
    "allowLanDesc": MessageLookupByLibrary.simpleMessage(
      "Разрешить доступ к прокси из локальной сети",
    ),
    "announcement": MessageLookupByLibrary.simpleMessage("Объявление"),
    "app": MessageLookupByLibrary.simpleMessage("Приложение"),
    "appAccessControl": MessageLookupByLibrary.simpleMessage(
      "Контроль доступа приложений",
    ),
    "appDesc": MessageLookupByLibrary.simpleMessage(
      "Обработка настроек, связанных с приложением",
    ),
    "appUpdateAssetNotFound": MessageLookupByLibrary.simpleMessage(
      "В выпуске GitHub не найден APK для этого устройства.",
    ),
    "appUpdateAvailable": MessageLookupByLibrary.simpleMessage(
      "Доступна новая версия:",
    ),
    "appUpdateCheckFailed": MessageLookupByLibrary.simpleMessage(
      "Не удалось проверить обновления. Попробуйте ещё раз.",
    ),
    "appUpdateDownloadError": MessageLookupByLibrary.simpleMessage(
      "Ошибка загрузки",
    ),
    "appUpdateDownloadFailed": MessageLookupByLibrary.simpleMessage(
      "Не удалось загрузить обновление.",
    ),
    "appUpdateErrorDetails": m0,
    "appUpdateInstallError": MessageLookupByLibrary.simpleMessage(
      "Ошибка установки",
    ),
    "appUpdateInstallFailed": MessageLookupByLibrary.simpleMessage(
      "Не удалось открыть установщик обновления.",
    ),
    "appUpdateInstallPermissionDenied": MessageLookupByLibrary.simpleMessage(
      "Разрешение на установку приложений из GektusClashX не предоставлено.",
    ),
    "appUpdateInvalidPackage": MessageLookupByLibrary.simpleMessage(
      "Это обновление нельзя установить поверх текущей сборки. Один раз переустановите приложение — следующие обновления будут устанавливаться обычно.",
    ),
    "appUpdateLater": MessageLookupByLibrary.simpleMessage("Позже"),
    "appUpdateNewVersion": MessageLookupByLibrary.simpleMessage("Новая версия"),
    "appUpdatePromptDescription": MessageLookupByLibrary.simpleMessage(
      "Во время загрузки можно продолжать пользоваться приложением.",
    ),
    "appUpdatePromptDesktopDescription": MessageLookupByLibrary.simpleMessage(
      "Загрузка новой версии откроется в браузере.",
    ),
    "appUpdatePromptTitle": MessageLookupByLibrary.simpleMessage(
      "Доступно обновление",
    ),
    "appUpdateReady": MessageLookupByLibrary.simpleMessage(
      "Обновление готово к установке.",
    ),
    "appUpdateVerificationFailed": MessageLookupByLibrary.simpleMessage(
      "Не удалось проверить целостность обновления.",
    ),
    "application": MessageLookupByLibrary.simpleMessage("Настройки приложения"),
    "applicationDesc": MessageLookupByLibrary.simpleMessage(
      "Стандартные настройки приложения",
    ),
    "auto": MessageLookupByLibrary.simpleMessage("Авто"),
    "autoCheckUpdate": MessageLookupByLibrary.simpleMessage(
      "Автопроверка обновлений",
    ),
    "autoCheckUpdateDesc": MessageLookupByLibrary.simpleMessage(
      "Проверять обновления при запуске",
    ),
    "autoCloseConnections": MessageLookupByLibrary.simpleMessage(
      "Автозакрытие соединений",
    ),
    "autoCloseConnectionsDesc": MessageLookupByLibrary.simpleMessage(
      "Закрывать старые соединения после смены сервера, профиля или режима",
    ),
    "autoLaunch": MessageLookupByLibrary.simpleMessage("Автозапуск приложения"),
    "autoLaunchDesc": MessageLookupByLibrary.simpleMessage(
      "Запускать вместе с системой",
    ),
    "autoRun": MessageLookupByLibrary.simpleMessage("Автозапуск прокси"),
    "autoRunDesc": MessageLookupByLibrary.simpleMessage(
      "Автоматически запускать прокси при открытии приложения",
    ),
    "autoSetSystemDns": MessageLookupByLibrary.simpleMessage(
      "Автоматическая настройка системного DNS",
    ),
    "autoStart": MessageLookupByLibrary.simpleMessage("Автозапуск"),
    "autoStartDesc": MessageLookupByLibrary.simpleMessage(
      "Разрешить автозапуск в фоне, чтобы VPN переживал перезагрузки и обновления (MIUI/EMUI и др.)",
    ),
    "autoUpdate": MessageLookupByLibrary.simpleMessage("Автообновление"),
    "autoUpdateInterval": MessageLookupByLibrary.simpleMessage(
      "Интервал автообновления (минуты)",
    ),
    "backup": MessageLookupByLibrary.simpleMessage("Резервное копирование"),
    "backupAndRecovery": MessageLookupByLibrary.simpleMessage(
      "Резервное копирование и восстановление",
    ),
    "backupAndRecoveryDesc": MessageLookupByLibrary.simpleMessage(
      "Синхронизация данных через WebDAV или файл",
    ),
    "backupSuccess": MessageLookupByLibrary.simpleMessage(
      "Резервное копирование успешно",
    ),
    "basicConfig": MessageLookupByLibrary.simpleMessage("Конфигурация ядра"),
    "basicConfigDesc": MessageLookupByLibrary.simpleMessage(
      "Переопределение конфигурации ядра",
    ),
    "batteryExempt": MessageLookupByLibrary.simpleMessage(
      "Ограничения энергосбережения для приложения сняты.",
    ),
    "batteryOptimization": MessageLookupByLibrary.simpleMessage(
      "Работа VPN в фоне",
    ),
    "batteryOptimizationDesc": MessageLookupByLibrary.simpleMessage(
      "Разрешить VPN работать без ограничений энергосбережения. Расход заряда может увеличиться.",
    ),
    "batteryPromptBody": MessageLookupByLibrary.simpleMessage(
      "Чтобы VPN реже отключался при заблокированном экране, разрешите приложению работать без ограничений энергосбережения. Это может увеличить расход заряда.",
    ),
    "batteryPromptNever": MessageLookupByLibrary.simpleMessage(
      "Больше не напоминать",
    ),
    "batteryPromptSetup": MessageLookupByLibrary.simpleMessage("Настроить"),
    "batteryPromptTitle": MessageLookupByLibrary.simpleMessage(
      "Работа VPN в фоне",
    ),
    "bind": MessageLookupByLibrary.simpleMessage("Привязать"),
    "blacklistMode": MessageLookupByLibrary.simpleMessage(
      "Режим черного списка",
    ),
    "blacklistModeDesc": MessageLookupByLibrary.simpleMessage(
      "Выбранные приложения идут напрямую; остальные — через VPN.",
    ),
    "buyMoreTraffic": MessageLookupByLibrary.simpleMessage("Докупить трафик"),
    "bypassDomain": MessageLookupByLibrary.simpleMessage("Обход домена"),
    "bypassDomainDesc": MessageLookupByLibrary.simpleMessage(
      "Действует только при включенном системном прокси",
    ),
    "byteUnit": MessageLookupByLibrary.simpleMessage("Б"),
    "cacheCorrupt": MessageLookupByLibrary.simpleMessage(
      "Кэш повреждён. Очистить его?",
    ),
    "cancel": MessageLookupByLibrary.simpleMessage("Отмена"),
    "cancelFilterSystemApp": MessageLookupByLibrary.simpleMessage(
      "Отменить фильтрацию системных приложений",
    ),
    "cancelSelectAll": MessageLookupByLibrary.simpleMessage(
      "Отменить выбор всего",
    ),
    "change": MessageLookupByLibrary.simpleMessage("Сменить"),
    "changeServer": MessageLookupByLibrary.simpleMessage("Изменить сервер"),
    "checkError": MessageLookupByLibrary.simpleMessage("Ошибка проверки"),
    "checkUpdate": MessageLookupByLibrary.simpleMessage("Проверить обновления"),
    "checkUpdateError": MessageLookupByLibrary.simpleMessage("Обновлений нет"),
    "checking": MessageLookupByLibrary.simpleMessage("Проверка..."),
    "chooseGlobalLocation": MessageLookupByLibrary.simpleMessage(
      "Выберите локацию для глобального режима",
    ),
    "chooseQrImage": MessageLookupByLibrary.simpleMessage(
      "Выбрать изображение с QR-кодом",
    ),
    "clearData": MessageLookupByLibrary.simpleMessage("Очистить данные"),
    "clearDataTip": MessageLookupByLibrary.simpleMessage(
      "Это удалит все данные приложения и перезапустит его. Вы уверены?",
    ),
    "clipboardExport": MessageLookupByLibrary.simpleMessage(
      "Экспорт в буфер обмена",
    ),
    "clipboardImport": MessageLookupByLibrary.simpleMessage(
      "Импорт из буфера обмена",
    ),
    "closeAllConnections": MessageLookupByLibrary.simpleMessage(
      "Закрыть все подключения",
    ),
    "collapseAll": MessageLookupByLibrary.simpleMessage("Свернуть всё"),
    "collapseNavigationRail": MessageLookupByLibrary.simpleMessage(
      "Свернуть меню",
    ),
    "collapseProxyGroup": MessageLookupByLibrary.simpleMessage(
      "Свернуть группу",
    ),
    "color": MessageLookupByLibrary.simpleMessage("Цвет"),
    "colorSchemes": MessageLookupByLibrary.simpleMessage("Цветовые схемы"),
    "columns": MessageLookupByLibrary.simpleMessage("Столбцы"),
    "compatible": MessageLookupByLibrary.simpleMessage("Режим совместимости"),
    "compatibleDesc": MessageLookupByLibrary.simpleMessage(
      "Включение приведет к потере части функциональности, но обеспечит полную совместимость с Clash",
    ),
    "confirm": MessageLookupByLibrary.simpleMessage("Подтвердить"),
    "connectionClose": MessageLookupByLibrary.simpleMessage(
      "Закрыть подключение",
    ),
    "connectionCloseConfirm": MessageLookupByLibrary.simpleMessage(
      "Закрыть все",
    ),
    "connectionCloseFailed": MessageLookupByLibrary.simpleMessage(
      "Не удалось закрыть подключение",
    ),
    "connectionCloseWarning": MessageLookupByLibrary.simpleMessage(
      "Загрузки и звонки могут прерваться. Закроются и подключения, скрытые фильтрами.",
    ),
    "connectionDestination": MessageLookupByLibrary.simpleMessage(
      "Адрес назначения",
    ),
    "connectionDetails": MessageLookupByLibrary.simpleMessage("Подключение"),
    "connectionDirect": MessageLookupByLibrary.simpleMessage("Напрямую"),
    "connectionFilter": MessageLookupByLibrary.simpleMessage(
      "Показать только эти подключения",
    ),
    "connectionGroups": MessageLookupByLibrary.simpleMessage("Группы прокси"),
    "connectionOutbound": MessageLookupByLibrary.simpleMessage("Выход"),
    "connectionProcess": MessageLookupByLibrary.simpleMessage("Приложение"),
    "connectionRoute": MessageLookupByLibrary.simpleMessage("Маршрут"),
    "connectionRouteUnknown": MessageLookupByLibrary.simpleMessage(
      "Маршрут неизвестен",
    ),
    "connectionRule": MessageLookupByLibrary.simpleMessage(
      "Сработавшее правило",
    ),
    "connections": MessageLookupByLibrary.simpleMessage("Подключения"),
    "connectionsActive": MessageLookupByLibrary.simpleMessage("Активные"),
    "connectionsCloseFailed": MessageLookupByLibrary.simpleMessage(
      "Не удалось закрыть все подключения",
    ),
    "connectionsDesc": MessageLookupByLibrary.simpleMessage(
      "Адреса, приложения и маршруты трафика",
    ),
    "connectionsEmpty": MessageLookupByLibrary.simpleMessage(
      "Нет активных подключений",
    ),
    "connectionsLoadFailed": MessageLookupByLibrary.simpleMessage(
      "Не удалось получить список подключений",
    ),
    "connectionsLog": MessageLookupByLibrary.simpleMessage("Журнал"),
    "connectionsLogEmpty": MessageLookupByLibrary.simpleMessage(
      "Журнал подключений пока пуст",
    ),
    "connectionsNotFound": MessageLookupByLibrary.simpleMessage(
      "Подключений по этому запросу нет",
    ),
    "connectivity": MessageLookupByLibrary.simpleMessage("Связь："),
    "contactMe": MessageLookupByLibrary.simpleMessage("Свяжитесь со мной"),
    "content": MessageLookupByLibrary.simpleMessage("Содержание"),
    "contentScheme": MessageLookupByLibrary.simpleMessage("Контентная тема"),
    "copy": MessageLookupByLibrary.simpleMessage("Копировать"),
    "copyEnvVar": MessageLookupByLibrary.simpleMessage(
      "Копирование переменных окружения",
    ),
    "copyLink": MessageLookupByLibrary.simpleMessage("Копировать ссылку"),
    "copySuccess": MessageLookupByLibrary.simpleMessage("Копирование успешно"),
    "core": MessageLookupByLibrary.simpleMessage("Ядро"),
    "coreCompatibilityMessage": MessageLookupByLibrary.simpleMessage(
      "Обновите приложение для получения новой конфигурации из подписки.",
    ),
    "coreCompatibilityTitle": MessageLookupByLibrary.simpleMessage(
      "Обновите приложение",
    ),
    "coreCompatibilityUnknown": MessageLookupByLibrary.simpleMessage(
      "Не удалось проверить совместимость подписки. Попробуйте ещё раз.",
    ),
    "coreInfo": MessageLookupByLibrary.simpleMessage("Информация о ядре"),
    "coreStatusRestarting": MessageLookupByLibrary.simpleMessage("Перезапуск"),
    "coreStatusRunning": MessageLookupByLibrary.simpleMessage("Запущено"),
    "coreStatusStopped": MessageLookupByLibrary.simpleMessage("Остановлено"),
    "coreUpdate": MessageLookupByLibrary.simpleMessage("Обновление ядра"),
    "coreUpdateAssetNotFound": MessageLookupByLibrary.simpleMessage(
      "Нет сборки ядра для этой платформы.",
    ),
    "coreUpdateAvailable": MessageLookupByLibrary.simpleMessage(
      "Доступно обновление ядра",
    ),
    "coreUpdateChecking": MessageLookupByLibrary.simpleMessage(
      "Проверка обновлений...",
    ),
    "coreUpdateDownloading": MessageLookupByLibrary.simpleMessage(
      "Загрузка...",
    ),
    "coreUpdateFailed": MessageLookupByLibrary.simpleMessage(
      "Не удалось обновить",
    ),
    "coreUpdateSuccess": MessageLookupByLibrary.simpleMessage("Ядро обновлено"),
    "country": MessageLookupByLibrary.simpleMessage("Страна"),
    "crashTest": MessageLookupByLibrary.simpleMessage("Тест на сбои"),
    "crashlytics": MessageLookupByLibrary.simpleMessage("Отчёты о сбоях"),
    "crashlyticsDesc": MessageLookupByLibrary.simpleMessage(
      "Автоматически отправлять журналы сбоев через Firebase Crashlytics; конфиденциальные данные не передаются",
    ),
    "create": MessageLookupByLibrary.simpleMessage("Создать"),
    "customLocationsView": MessageLookupByLibrary.simpleMessage(
      "Свой вид локаций",
    ),
    "customLocationsViewDesc": MessageLookupByLibrary.simpleMessage(
      "Только для этой подписки. Сохранится при обновлении.",
    ),
    "cut": MessageLookupByLibrary.simpleMessage("Вырезать"),
    "dark": MessageLookupByLibrary.simpleMessage("Темный"),
    "dashboard": MessageLookupByLibrary.simpleMessage("Главная"),
    "day": MessageLookupByLibrary.simpleMessage("день"),
    "days": MessageLookupByLibrary.simpleMessage("дней"),
    "daysAgo": m1,
    "daysGenitive": MessageLookupByLibrary.simpleMessage("дня"),
    "defaultNameserver": MessageLookupByLibrary.simpleMessage(
      "Сервер имен по умолчанию",
    ),
    "defaultNameserverDesc": MessageLookupByLibrary.simpleMessage(
      "Для разрешения DNS-сервера",
    ),
    "defaultSort": MessageLookupByLibrary.simpleMessage(
      "Сортировка по умолчанию",
    ),
    "defaultText": MessageLookupByLibrary.simpleMessage("По умолчанию"),
    "delay": MessageLookupByLibrary.simpleMessage("Задержка"),
    "delaySort": MessageLookupByLibrary.simpleMessage("Сортировка по задержке"),
    "delete": MessageLookupByLibrary.simpleMessage("Удалить"),
    "deleteMultipTip": m2,
    "deleteProfileConfirmation": m3,
    "deleteSelectedColor": MessageLookupByLibrary.simpleMessage(
      "Удалить выбранный цвет",
    ),
    "deleteTip": m4,
    "desc": MessageLookupByLibrary.simpleMessage(
      "Прокси-клиент на базе Mihomo с открытым исходным кодом.",
    ),
    "detectionTip": MessageLookupByLibrary.simpleMessage(
      "Использует сторонний API. Только для справки",
    ),
    "determiningIp": MessageLookupByLibrary.simpleMessage("Определяю IP.."),
    "developerMode": MessageLookupByLibrary.simpleMessage("Режим разработчика"),
    "developerModeEnableTip": MessageLookupByLibrary.simpleMessage(
      "Режим разработчика активирован.",
    ),
    "direct": MessageLookupByLibrary.simpleMessage("Прямой"),
    "disableVpn": MessageLookupByLibrary.simpleMessage("Выключить"),
    "discardChanges": MessageLookupByLibrary.simpleMessage("Не сохранять"),
    "disclaimer": MessageLookupByLibrary.simpleMessage(
      "Отказ от ответственности",
    ),
    "disclaimerDesc": MessageLookupByLibrary.simpleMessage(
      "Данное программное обеспечение предназначено исключительно для некоммерческого использования в образовательных и исследовательских целях. Коммерческое использование запрещено. Разработчики не несут ответственности за любую коммерческую деятельность с использованием данного ПО.",
    ),
    "discoverNewVersion": MessageLookupByLibrary.simpleMessage(
      "Обнаружена новая версия",
    ),
    "discovery": MessageLookupByLibrary.simpleMessage(
      "Обнаружена новая версия",
    ),
    "dnsDesc": MessageLookupByLibrary.simpleMessage(
      "Обновление настроек, связанных с DNS",
    ),
    "dnsMode": MessageLookupByLibrary.simpleMessage("Режим DNS"),
    "doYouWantToPass": MessageLookupByLibrary.simpleMessage(
      "Добавляем профиль по адресу",
    ),
    "domain": MessageLookupByLibrary.simpleMessage("Домен"),
    "download": MessageLookupByLibrary.simpleMessage("Загрузка"),
    "downloadUpdate": MessageLookupByLibrary.simpleMessage("Скачать"),
    "downloadingAppUpdate": MessageLookupByLibrary.simpleMessage(
      "Загрузка обновления…",
    ),
    "downloadingZashboard": MessageLookupByLibrary.simpleMessage(
      "Качаю Zashboard…",
    ),
    "edit": MessageLookupByLibrary.simpleMessage("Редактировать"),
    "editProfile": MessageLookupByLibrary.simpleMessage(
      "Редактировать профиль",
    ),
    "email": MessageLookupByLibrary.simpleMessage("Почта"),
    "emptyTip": m5,
    "en": MessageLookupByLibrary.simpleMessage("Английский"),
    "enableOverride": MessageLookupByLibrary.simpleMessage(
      "Включить переопределение",
    ),
    "enableVpn": MessageLookupByLibrary.simpleMessage("Включить"),
    "entries": MessageLookupByLibrary.simpleMessage(" записей"),
    "errorTitle": MessageLookupByLibrary.simpleMessage("Ошибка"),
    "exclude": MessageLookupByLibrary.simpleMessage("Скрыть из списка задач"),
    "excludeDesc": MessageLookupByLibrary.simpleMessage(
      "Скрывать приложение из списка последних задач в фоновом режиме",
    ),
    "excludeFromVpn": MessageLookupByLibrary.simpleMessage("Исключить из VPN"),
    "existsTip": m6,
    "exit": MessageLookupByLibrary.simpleMessage("Выход"),
    "expand": MessageLookupByLibrary.simpleMessage("Стандартный"),
    "expandAll": MessageLookupByLibrary.simpleMessage("Развернуть всё"),
    "expandNavigationRail": MessageLookupByLibrary.simpleMessage(
      "Развернуть меню",
    ),
    "expandProxyGroup": MessageLookupByLibrary.simpleMessage(
      "Развернуть группу",
    ),
    "expirationTime": MessageLookupByLibrary.simpleMessage("Время истечения"),
    "expiresOn": MessageLookupByLibrary.simpleMessage("Истекает"),
    "exportFile": MessageLookupByLibrary.simpleMessage("Экспорт файла"),
    "exportLogs": MessageLookupByLibrary.simpleMessage("Экспорт логов"),
    "exportSuccess": MessageLookupByLibrary.simpleMessage("Экспорт успешен"),
    "expressiveScheme": MessageLookupByLibrary.simpleMessage("Экспрессивные"),
    "externalController": MessageLookupByLibrary.simpleMessage(
      "Внешний контроллер",
    ),
    "externalControllerDesc": MessageLookupByLibrary.simpleMessage(
      "Включить управление ядром через API на порту 9090",
    ),
    "externalLink": MessageLookupByLibrary.simpleMessage("Внешняя ссылка"),
    "externalResources": MessageLookupByLibrary.simpleMessage(
      "Внешние ресурсы",
    ),
    "fakeipFilter": MessageLookupByLibrary.simpleMessage("Фильтр Fakeip"),
    "fakeipRange": MessageLookupByLibrary.simpleMessage("Диапазон Fakeip"),
    "fallback": MessageLookupByLibrary.simpleMessage("Резервный"),
    "fallbackDesc": MessageLookupByLibrary.simpleMessage(
      "Обычно используется оффшорный DNS",
    ),
    "fallbackFilter": MessageLookupByLibrary.simpleMessage(
      "Фильтр резервного DNS",
    ),
    "fidelityScheme": MessageLookupByLibrary.simpleMessage("Точная передача"),
    "file": MessageLookupByLibrary.simpleMessage("Файл"),
    "fileDesc": MessageLookupByLibrary.simpleMessage(
      "Загрузить профиль из файла",
    ),
    "fileIsUpdate": MessageLookupByLibrary.simpleMessage(
      "Файл был изменён. Сохранить изменения?",
    ),
    "fileTooLarge": MessageLookupByLibrary.simpleMessage(
      "Файл слишком большой",
    ),
    "filterSystemApp": MessageLookupByLibrary.simpleMessage(
      "Фильтровать системные приложения",
    ),
    "findProcessMode": MessageLookupByLibrary.simpleMessage(
      "Режим поиска процесса",
    ),
    "findProcessModeDesc": MessageLookupByLibrary.simpleMessage(
      "Может незначительно снизить производительность",
    ),
    "fontFamily": MessageLookupByLibrary.simpleMessage("Семейство шрифтов"),
    "fourColumns": MessageLookupByLibrary.simpleMessage("Четыре столбца"),
    "fruitSaladScheme": MessageLookupByLibrary.simpleMessage("Фруктовый микс"),
    "general": MessageLookupByLibrary.simpleMessage("Общие"),
    "generalDesc": MessageLookupByLibrary.simpleMessage(
      "Изменение общих настроек",
    ),
    "geoData": MessageLookupByLibrary.simpleMessage("Геоданные"),
    "geodataLoader": MessageLookupByLibrary.simpleMessage(
      "Экономия памяти для геоданных",
    ),
    "geodataLoaderDesc": MessageLookupByLibrary.simpleMessage(
      "Использовать режим загрузки геоданных с низким потреблением памяти",
    ),
    "geoipCode": MessageLookupByLibrary.simpleMessage("Код Geoip"),
    "getOriginRules": MessageLookupByLibrary.simpleMessage(
      "Получить оригинальные правила",
    ),
    "gigabyteUnit": MessageLookupByLibrary.simpleMessage("ГБ"),
    "global": MessageLookupByLibrary.simpleMessage("Глобальный"),
    "globalModeDescription": MessageLookupByLibrary.simpleMessage(
      "Одна локация для всего трафика VPN. Правила профиля не действуют.",
    ),
    "go": MessageLookupByLibrary.simpleMessage("Перейти"),
    "goDownload": MessageLookupByLibrary.simpleMessage("Перейти к загрузке"),
    "goToSelected": MessageLookupByLibrary.simpleMessage("К выбранному"),
    "gratitude": MessageLookupByLibrary.simpleMessage("Благодарность"),
    "groupIcons": MessageLookupByLibrary.simpleMessage("Иконки групп"),
    "groupIconsDesc": MessageLookupByLibrary.simpleMessage(
      "По шаблонам названий во всех профилях",
    ),
    "hasCacheChange": MessageLookupByLibrary.simpleMessage(
      "Сохранить изменения в кэше?",
    ),
    "hostsDesc": MessageLookupByLibrary.simpleMessage("Добавить Hosts"),
    "hotkeyConflict": MessageLookupByLibrary.simpleMessage(
      "Конфликт горячих клавиш",
    ),
    "hotkeyManagement": MessageLookupByLibrary.simpleMessage("Горячие клавиши"),
    "hotkeyManagementDesc": MessageLookupByLibrary.simpleMessage(
      "Управление приложением с помощью клавиатуры",
    ),
    "hour": MessageLookupByLibrary.simpleMessage("час"),
    "hours": MessageLookupByLibrary.simpleMessage("Часов"),
    "hoursAgo": m7,
    "hoursGenitive": MessageLookupByLibrary.simpleMessage("часов"),
    "hoursPlural": MessageLookupByLibrary.simpleMessage("часа"),
    "hwidDeviceLimitMessage": MessageLookupByLibrary.simpleMessage(
      "Достигнут лимит устройств для этой подписки. Удалите неиспользуемое устройство в личном кабинете или обратитесь в поддержку.",
    ),
    "hwidDeviceLimitTitle": MessageLookupByLibrary.simpleMessage(
      "Достигнут лимит устройств",
    ),
    "hwidNotSupported": MessageLookupByLibrary.simpleMessage(
      "Привязка по HWID не поддерживается на этой платформе.",
    ),
    "icon": MessageLookupByLibrary.simpleMessage("Иконка"),
    "iconConfiguration": MessageLookupByLibrary.simpleMessage(
      "Конфигурация иконки",
    ),
    "iconStyle": MessageLookupByLibrary.simpleMessage("Стиль иконки"),
    "import": MessageLookupByLibrary.simpleMessage("Импорт"),
    "importFile": MessageLookupByLibrary.simpleMessage("Импорт из файла"),
    "importFromURL": MessageLookupByLibrary.simpleMessage("Импорт из URL"),
    "importUrl": MessageLookupByLibrary.simpleMessage("Импорт по URL"),
    "includeInVpn": MessageLookupByLibrary.simpleMessage("Включить в VPN"),
    "infiniteTime": MessageLookupByLibrary.simpleMessage(
      "Долгосрочное действие",
    ),
    "init": MessageLookupByLibrary.simpleMessage("Инициализация"),
    "inputCorrectHotkey": MessageLookupByLibrary.simpleMessage(
      "Введите корректную комбинацию клавиш",
    ),
    "install": MessageLookupByLibrary.simpleMessage("Установить"),
    "intelligentSelected": MessageLookupByLibrary.simpleMessage(
      "Интеллектуальный выбор",
    ),
    "internet": MessageLookupByLibrary.simpleMessage("Интернет"),
    "interval": MessageLookupByLibrary.simpleMessage("Интервал"),
    "intranetIP": MessageLookupByLibrary.simpleMessage("Внутренний IP"),
    "invalidQrMessage": MessageLookupByLibrary.simpleMessage("Неверный QR-код"),
    "ipcidr": MessageLookupByLibrary.simpleMessage("IPCIDR"),
    "ipv6Desc": MessageLookupByLibrary.simpleMessage(
      "При включении будет возможно получать IPv6 трафик",
    ),
    "ipv6InboundDesc": MessageLookupByLibrary.simpleMessage(
      "Разрешить входящий IPv6",
    ),
    "ja": MessageLookupByLibrary.simpleMessage("Японский"),
    "just": MessageLookupByLibrary.simpleMessage("Только что"),
    "keepAliveIntervalDesc": MessageLookupByLibrary.simpleMessage(
      "Интервал поддержания TCP-соединения",
    ),
    "key": MessageLookupByLibrary.simpleMessage("Ключ"),
    "kilobyteUnit": MessageLookupByLibrary.simpleMessage("КБ"),
    "language": MessageLookupByLibrary.simpleMessage("Язык"),
    "layout": MessageLookupByLibrary.simpleMessage("Макет"),
    "light": MessageLookupByLibrary.simpleMessage("Светлый"),
    "list": MessageLookupByLibrary.simpleMessage("Список"),
    "listen": MessageLookupByLibrary.simpleMessage("Слушать"),
    "local": MessageLookupByLibrary.simpleMessage("Локальный"),
    "localBackupDesc": MessageLookupByLibrary.simpleMessage(
      "Резервное копирование локальных данных на локальный диск",
    ),
    "localRecoveryDesc": MessageLookupByLibrary.simpleMessage(
      "Восстановление данных из файла",
    ),
    "locationActions": MessageLookupByLibrary.simpleMessage(
      "Действия с локациями",
    ),
    "locationDensity": MessageLookupByLibrary.simpleMessage("Плотность сетки"),
    "locationGroupView": MessageLookupByLibrary.simpleMessage("Вид групп"),
    "locationRemoved": m8,
    "locationTabs": MessageLookupByLibrary.simpleMessage("Вкладки"),
    "locations": MessageLookupByLibrary.simpleMessage("Локации"),
    "locationsRemoved": MessageLookupByLibrary.simpleMessage(
      "Для нескольких групп автоматически выбраны новые локации.",
    ),
    "logLevel": MessageLookupByLibrary.simpleMessage("Уровень логов"),
    "logcat": MessageLookupByLibrary.simpleMessage("Журналирование"),
    "logcatDesc": MessageLookupByLibrary.simpleMessage(
      "Вести журнал событий приложения",
    ),
    "logs": MessageLookupByLibrary.simpleMessage("Логи"),
    "logsDesc": MessageLookupByLibrary.simpleMessage("Записи журнала событий"),
    "logsTest": MessageLookupByLibrary.simpleMessage("Тест журналов"),
    "loopback": MessageLookupByLibrary.simpleMessage("Разблокировка Loopback"),
    "loopbackDesc": MessageLookupByLibrary.simpleMessage(
      "Разблокировать Loopback для UWP-приложений",
    ),
    "loose": MessageLookupByLibrary.simpleMessage("Редкая"),
    "manageProfiles": MessageLookupByLibrary.simpleMessage("Управление"),
    "managedByProvider": MessageLookupByLibrary.simpleMessage(
      "Заблокированные настройки задаёт VPN-провайдер",
    ),
    "managedByProviderNetwork": MessageLookupByLibrary.simpleMessage(
      "Эти параметры задаёт VPN-провайдер",
    ),
    "maximizeWindow": MessageLookupByLibrary.simpleMessage("Развернуть окно"),
    "megabyteUnit": MessageLookupByLibrary.simpleMessage("МБ"),
    "memoryInfo": MessageLookupByLibrary.simpleMessage("Информация о памяти"),
    "messageTest": MessageLookupByLibrary.simpleMessage(
      "Тестирование сообщения",
    ),
    "messageTestTip": MessageLookupByLibrary.simpleMessage("Это сообщение."),
    "min": MessageLookupByLibrary.simpleMessage("Мин"),
    "minimizeOnExit": MessageLookupByLibrary.simpleMessage(
      "Сворачивать при выходе",
    ),
    "minimizeOnExitDesc": MessageLookupByLibrary.simpleMessage(
      "Сворачивать приложение в трей вместо закрытия",
    ),
    "minimizeWindow": MessageLookupByLibrary.simpleMessage("Свернуть окно"),
    "minutes": MessageLookupByLibrary.simpleMessage("Минут"),
    "minutesAgo": m9,
    "mixedPort": MessageLookupByLibrary.simpleMessage("Смешанный порт"),
    "mode": MessageLookupByLibrary.simpleMessage("Режим"),
    "monochromeScheme": MessageLookupByLibrary.simpleMessage("Монохром"),
    "months": MessageLookupByLibrary.simpleMessage("Месяцев"),
    "monthsAgo": m10,
    "more": MessageLookupByLibrary.simpleMessage("Еще"),
    "motionAutomatic": MessageLookupByLibrary.simpleMessage("Автоматически"),
    "motionAutomaticDesc": MessageLookupByLibrary.simpleMessage(
      "Сокращать анимации на слабых устройствах и при частых задержках отрисовки.",
    ),
    "motionFull": MessageLookupByLibrary.simpleMessage("Полные"),
    "motionReduced": MessageLookupByLibrary.simpleMessage("Упрощённые"),
    "motionTitle": MessageLookupByLibrary.simpleMessage("Анимации"),
    "name": MessageLookupByLibrary.simpleMessage("Имя"),
    "nameSort": MessageLookupByLibrary.simpleMessage("Сортировка по имени"),
    "nameserver": MessageLookupByLibrary.simpleMessage("Сервер имен"),
    "nameserverDesc": MessageLookupByLibrary.simpleMessage(
      "Для разрешения домена",
    ),
    "nameserverPolicy": MessageLookupByLibrary.simpleMessage(
      "Политика сервера имен",
    ),
    "nameserverPolicyDesc": MessageLookupByLibrary.simpleMessage(
      "Указать соответствующую политику сервера имен",
    ),
    "network": MessageLookupByLibrary.simpleMessage("Сеть"),
    "networkDesc": MessageLookupByLibrary.simpleMessage(
      "Изменение настроек, связанных с сетью",
    ),
    "networkDetection": MessageLookupByLibrary.simpleMessage("Ваш IP-адрес"),
    "networkSpeed": MessageLookupByLibrary.simpleMessage("Скорость сети"),
    "neutralScheme": MessageLookupByLibrary.simpleMessage("Нейтральные"),
    "news": MessageLookupByLibrary.simpleMessage("Новости"),
    "newsCached": MessageLookupByLibrary.simpleMessage(
      "Показаны сохранённые новости. Лента временно недоступна.",
    ),
    "newsEmpty": MessageLookupByLibrary.simpleMessage("Публикаций пока нет"),
    "newsLoadFailed": MessageLookupByLibrary.simpleMessage(
      "Не удалось загрузить новости. Попробуйте позже.",
    ),
    "newsLoading": MessageLookupByLibrary.simpleMessage("Загрузка новостей"),
    "newsOpenFeed": MessageLookupByLibrary.simpleMessage("Открыть источник"),
    "newsPost": MessageLookupByLibrary.simpleMessage("Публикация"),
    "newsSource": MessageLookupByLibrary.simpleMessage("Открыть оригинал"),
    "newsSubscribe": MessageLookupByLibrary.simpleMessage("Подписаться"),
    "noData": MessageLookupByLibrary.simpleMessage("Нет данных"),
    "noHotKey": MessageLookupByLibrary.simpleMessage("Нет горячей клавиши"),
    "noIcon": MessageLookupByLibrary.simpleMessage("Нет иконки"),
    "noInfo": MessageLookupByLibrary.simpleMessage("Нет информации"),
    "noMoreInfoDesc": MessageLookupByLibrary.simpleMessage(
      "Дополнительная информация отсутствует",
    ),
    "noNetwork": MessageLookupByLibrary.simpleMessage("Нет сети"),
    "noNetworkApp": MessageLookupByLibrary.simpleMessage("Приложение без сети"),
    "noProxy": MessageLookupByLibrary.simpleMessage("Нет прокси"),
    "noProxyDesc": MessageLookupByLibrary.simpleMessage(
      "Пожалуйста, создайте профиль или добавьте действительный профиль",
    ),
    "noResolve": MessageLookupByLibrary.simpleMessage("Не разрешать IP"),
    "none": MessageLookupByLibrary.simpleMessage("Нет"),
    "notSelectedTip": MessageLookupByLibrary.simpleMessage(
      "Текущая группа прокси недоступна для выбора",
    ),
    "notifyBackground": MessageLookupByLibrary.simpleMessage(
      "Проверять в фоне при выключенном VPN",
    ),
    "notifyBanners": MessageLookupByLibrary.simpleMessage("Баннеры на главной"),
    "notifyCenter": MessageLookupByLibrary.simpleMessage("Уведомления"),
    "notifyCheck": MessageLookupByLibrary.simpleMessage("Проверить сейчас"),
    "notifyDenied": MessageLookupByLibrary.simpleMessage(
      "Уведомления отключены в Android",
    ),
    "notifyEmpty": MessageLookupByLibrary.simpleMessage("Пока ничего нового"),
    "notifyEnabled": MessageLookupByLibrary.simpleMessage(
      "Получать уведомления",
    ),
    "notifyHide": MessageLookupByLibrary.simpleMessage("Скрыть"),
    "notifyHint": MessageLookupByLibrary.simpleMessage(
      "Здесь появятся новости сервиса, важные сообщения и информация об обновлениях.",
    ),
    "notifyLast": MessageLookupByLibrary.simpleMessage(
      "Последняя успешная проверка",
    ),
    "notifyMacDenied": MessageLookupByLibrary.simpleMessage(
      "Разрешите уведомления для GektusClashX в системных настройках macOS.",
    ),
    "notifyMaintenance": MessageLookupByLibrary.simpleMessage(
      "Технические работы и предупреждения",
    ),
    "notifyNews": MessageLookupByLibrary.simpleMessage("Новости сервиса"),
    "notifyPermission": MessageLookupByLibrary.simpleMessage(
      "Настройки уведомлений Android",
    ),
    "notifyPromo": MessageLookupByLibrary.simpleMessage("Акции и предложения"),
    "notifyRead": MessageLookupByLibrary.simpleMessage("Прочитано"),
    "notifyReadAll": MessageLookupByLibrary.simpleMessage("Прочитать все"),
    "notifySummary": m11,
    "notifySystem": MessageLookupByLibrary.simpleMessage(
      "Системные уведомления",
    ),
    "notifyTypes": MessageLookupByLibrary.simpleMessage("Категории"),
    "notifyUnread": MessageLookupByLibrary.simpleMessage("Не прочитано"),
    "notifyUnreadCount": m12,
    "notifyUpdates": MessageLookupByLibrary.simpleMessage(
      "Обновления приложения",
    ),
    "nullProfileDesc": MessageLookupByLibrary.simpleMessage(
      "Профиль отсутствует. Пожалуйста, добавьте профиль",
    ),
    "nullScriptTip": MessageLookupByLibrary.simpleMessage(
      "Скрипты отсутствуют",
    ),
    "nullTip": m13,
    "numberTip": m14,
    "oneColumn": MessageLookupByLibrary.simpleMessage("Один столбец"),
    "oneline": MessageLookupByLibrary.simpleMessage("Линия"),
    "onlyIcon": MessageLookupByLibrary.simpleMessage("Только иконка"),
    "onlyOtherApps": MessageLookupByLibrary.simpleMessage(
      "Только сторонние приложения",
    ),
    "onlyStatisticsProxy": MessageLookupByLibrary.simpleMessage(
      "Учитывать только прокси-трафик",
    ),
    "onlyStatisticsProxyDesc": MessageLookupByLibrary.simpleMessage(
      "Учитывать в статистике только трафик через прокси",
    ),
    "openLinkFailed": MessageLookupByLibrary.simpleMessage(
      "Не удалось открыть ссылку на этом устройстве",
    ),
    "openLogsFolder": MessageLookupByLibrary.simpleMessage(
      "Открыть папку логов",
    ),
    "openMainWindow": MessageLookupByLibrary.simpleMessage(
      "Открыть приложение",
    ),
    "openOnPhone": MessageLookupByLibrary.simpleMessage("Открыть на телефоне"),
    "openOnTV": MessageLookupByLibrary.simpleMessage("Открыть на ТВ"),
    "openPanel": MessageLookupByLibrary.simpleMessage("Открыть панель"),
    "options": MessageLookupByLibrary.simpleMessage("Опции"),
    "originalRepository": MessageLookupByLibrary.simpleMessage(
      "Оригинальный репозиторий",
    ),
    "other": MessageLookupByLibrary.simpleMessage("Другое"),
    "otherAddMethods": MessageLookupByLibrary.simpleMessage("Другой способ"),
    "otherContributors": MessageLookupByLibrary.simpleMessage("Контрибьюторы"),
    "outboundMode": MessageLookupByLibrary.simpleMessage(
      "Режим исходящих подключений",
    ),
    "override": MessageLookupByLibrary.simpleMessage("Переопределение"),
    "overrideDesc": MessageLookupByLibrary.simpleMessage(
      "Переопределение конфигурации прокси",
    ),
    "overrideDns": MessageLookupByLibrary.simpleMessage("Переопределить DNS"),
    "overrideDnsDesc": MessageLookupByLibrary.simpleMessage(
      "Переопределить настройки DNS из профиля",
    ),
    "overrideInvalidTip": MessageLookupByLibrary.simpleMessage(
      "В скриптовом режиме не действует",
    ),
    "overrideNetworkSettings": MessageLookupByLibrary.simpleMessage(
      "Переопределение сетевых настроек",
    ),
    "overrideNetworkSettingsDesc": MessageLookupByLibrary.simpleMessage(
      "Игнорировать сетевые настройки VPN-провайдера",
    ),
    "overrideOriginRules": MessageLookupByLibrary.simpleMessage(
      "Переопределить оригинальное правило",
    ),
    "overrideProviderSettings": MessageLookupByLibrary.simpleMessage(
      "Переопределение",
    ),
    "overrideProviderSettingsDesc": MessageLookupByLibrary.simpleMessage(
      "Использовать свои настройки вместо настроек VPN-провайдера",
    ),
    "palette": MessageLookupByLibrary.simpleMessage("Палитра"),
    "password": MessageLookupByLibrary.simpleMessage("Пароль"),
    "paste": MessageLookupByLibrary.simpleMessage("Вставить"),
    "pasteFromClipboard": MessageLookupByLibrary.simpleMessage("Вставить"),
    "personalPalette": MessageLookupByLibrary.simpleMessage("Своя палитра"),
    "personalPaletteDesc": MessageLookupByLibrary.simpleMessage(
      "Мои цвета сохранятся при обновлении подписки.",
    ),
    "pinWindow": MessageLookupByLibrary.simpleMessage("Закрепить окно"),
    "plans": MessageLookupByLibrary.simpleMessage("Тарифы"),
    "pleaseBindWebDAV": MessageLookupByLibrary.simpleMessage(
      "Пожалуйста, привяжите WebDAV",
    ),
    "pleaseEnterScriptName": MessageLookupByLibrary.simpleMessage(
      "Пожалуйста, введите название скрипта",
    ),
    "pleaseInputAdminPassword": MessageLookupByLibrary.simpleMessage(
      "Пожалуйста, введите пароль администратора",
    ),
    "pleaseUploadFile": MessageLookupByLibrary.simpleMessage(
      "Пожалуйста, загрузите файл",
    ),
    "pleaseUploadValidQrcode": MessageLookupByLibrary.simpleMessage(
      "Пожалуйста, загрузите действительный QR-код",
    ),
    "port": MessageLookupByLibrary.simpleMessage("Порт"),
    "portConflictTip": MessageLookupByLibrary.simpleMessage(
      "Введите другой порт",
    ),
    "portTip": m15,
    "preferH3Desc": MessageLookupByLibrary.simpleMessage(
      "Использовать HTTP/3 для DOH (если доступно)",
    ),
    "preparingProfile": MessageLookupByLibrary.simpleMessage(
      "Подготовка профиля",
    ),
    "pressKeyboard": MessageLookupByLibrary.simpleMessage("Нажмите клавишу"),
    "preview": MessageLookupByLibrary.simpleMessage("Предпросмотр"),
    "privacyPolicy": MessageLookupByLibrary.simpleMessage(
      "Политика конфиденциальности",
    ),
    "profile": MessageLookupByLibrary.simpleMessage("Профиль"),
    "profileActions": m16,
    "profileAutoUpdateIntervalInvalidValidationDesc":
        MessageLookupByLibrary.simpleMessage(
          "Пожалуйста, введите действительный формат интервала времени",
        ),
    "profileAutoUpdateIntervalNullValidationDesc":
        MessageLookupByLibrary.simpleMessage(
          "Пожалуйста, введите интервал времени для автообновления",
        ),
    "profileHasUpdate": MessageLookupByLibrary.simpleMessage(
      "Профиль был изменён. Отключить автообновление?",
    ),
    "profileImportAccessDenied": MessageLookupByLibrary.simpleMessage(
      "Сервер отказал в доступе к подписке. Проверьте, что ссылка ещё действительна.",
    ),
    "profileImportCheckLink": MessageLookupByLibrary.simpleMessage(
      "Проверить ссылку",
    ),
    "profileImportErrorTitle": MessageLookupByLibrary.simpleMessage(
      "Не удалось добавить профиль",
    ),
    "profileImportInvalidResponse": MessageLookupByLibrary.simpleMessage(
      "Не удалось загрузить или применить подписку. Проверьте ссылку или обратитесь к VPN-провайдеру.",
    ),
    "profileImportLinkNotFound": MessageLookupByLibrary.simpleMessage(
      "Подписка по этой ссылке не найдена. Проверьте ссылку и попробуйте ещё раз.",
    ),
    "profileImportNetworkError": MessageLookupByLibrary.simpleMessage(
      "Не удалось связаться с сервером подписки. Проверьте подключение и попробуйте ещё раз.",
    ),
    "profileImportServerError": MessageLookupByLibrary.simpleMessage(
      "Сервер подписки вернул ошибку. Попробуйте ещё раз позже.",
    ),
    "profileNameNullValidationDesc": MessageLookupByLibrary.simpleMessage(
      "Пожалуйста, введите имя профиля",
    ),
    "profileOnboardingMessage": MessageLookupByLibrary.simpleMessage(
      "Профиль содержит настройки подключения и доступные локации для работы VPN.",
    ),
    "profileOnboardingTitle": MessageLookupByLibrary.simpleMessage(
      "Начните с профиля",
    ),
    "profileParseErrorDesc": MessageLookupByLibrary.simpleMessage(
      "Ошибка парсинга профиля",
    ),
    "profileReceiveFailed": MessageLookupByLibrary.simpleMessage(
      "Не удалось добавить профиль",
    ),
    "profileReceived": MessageLookupByLibrary.simpleMessage("Профиль добавлен"),
    "profileResourcesUnavailable": MessageLookupByLibrary.simpleMessage(
      "Не удалось загрузить правила или прокси для этого профиля. Проверьте подключение и попробуйте ещё раз.",
    ),
    "profileUrlInvalidValidationDesc": MessageLookupByLibrary.simpleMessage(
      "Пожалуйста, введите действительный URL профиля",
    ),
    "profileUrlNullValidationDesc": MessageLookupByLibrary.simpleMessage(
      "Пожалуйста, введите URL профиля",
    ),
    "profiles": MessageLookupByLibrary.simpleMessage("Профили"),
    "profilesSort": MessageLookupByLibrary.simpleMessage("Сортировка профилей"),
    "project": MessageLookupByLibrary.simpleMessage("Проект"),
    "providerEntries": m17,
    "providerLayoutDesc": MessageLookupByLibrary.simpleMessage(
      "Вид задаёт VPN-провайдер.",
    ),
    "providerPaletteDesc": MessageLookupByLibrary.simpleMessage(
      "Цвета задаёт VPN-провайдер.",
    ),
    "providers": MessageLookupByLibrary.simpleMessage("Источники"),
    "proxies": MessageLookupByLibrary.simpleMessage("Прокси"),
    "proxiesSetting": MessageLookupByLibrary.simpleMessage("Настройка прокси"),
    "proxyGroup": MessageLookupByLibrary.simpleMessage("Группа прокси"),
    "proxyGroupDelay": m18,
    "proxyGroupReadOnly": MessageLookupByLibrary.simpleMessage(
      "Выбор задаёт группа",
    ),
    "proxyHoldHint": MessageLookupByLibrary.simpleMessage(
      "Удерживайте карточку, чтобы проверить задержку локации.",
    ),
    "proxyLatencyTimeout": MessageLookupByLibrary.simpleMessage("Таймаут"),
    "proxyLatencyTimeoutShort": MessageLookupByLibrary.simpleMessage("т/а"),
    "proxyLatencyValue": m19,
    "proxyLayoutReset": MessageLookupByLibrary.simpleMessage("Сбросить вид"),
    "proxyNameserver": MessageLookupByLibrary.simpleMessage(
      "Прокси-сервер имен",
    ),
    "proxyNameserverDesc": MessageLookupByLibrary.simpleMessage(
      "Домен для разрешения прокси-узлов",
    ),
    "proxyPinned": MessageLookupByLibrary.simpleMessage("Закреплено"),
    "proxyPort": MessageLookupByLibrary.simpleMessage("Порт прокси"),
    "proxyPortDesc": MessageLookupByLibrary.simpleMessage(
      "Установить порт прослушивания прокси-сервера",
    ),
    "proxyProviders": MessageLookupByLibrary.simpleMessage("Источники прокси"),
    "proxyRestoreAuto": MessageLookupByLibrary.simpleMessage(
      "Вернуть автовыбор",
    ),
    "proxySharedLayout": MessageLookupByLibrary.simpleMessage(
      "Общий вид для профилей без своих настроек",
    ),
    "pureBlackMode": MessageLookupByLibrary.simpleMessage("Чисто черный режим"),
    "qrNotFound": MessageLookupByLibrary.simpleMessage("QR-код не найден"),
    "qrcode": MessageLookupByLibrary.simpleMessage("QR-код"),
    "qrcodeDesc": MessageLookupByLibrary.simpleMessage(
      "Сканировать QR-код для получения профиля",
    ),
    "rainbowScheme": MessageLookupByLibrary.simpleMessage("Радужные"),
    "readNews": MessageLookupByLibrary.simpleMessage("Читать"),
    "receiveSubscriptionTitle": MessageLookupByLibrary.simpleMessage(
      "Получение подписки",
    ),
    "receivingProfile": MessageLookupByLibrary.simpleMessage(
      "Получаю профиль…",
    ),
    "recovery": MessageLookupByLibrary.simpleMessage("Восстановление"),
    "recoveryAll": MessageLookupByLibrary.simpleMessage(
      "Восстановить все данные",
    ),
    "recoveryProfiles": MessageLookupByLibrary.simpleMessage(
      "Только восстановление профилей",
    ),
    "recoveryStrategy": MessageLookupByLibrary.simpleMessage(
      "Стратегия восстановления",
    ),
    "recoveryStrategy_compatible": MessageLookupByLibrary.simpleMessage(
      "Совместимый",
    ),
    "recoveryStrategy_override": MessageLookupByLibrary.simpleMessage(
      "Переопределение",
    ),
    "recoverySuccess": MessageLookupByLibrary.simpleMessage(
      "Восстановление успешно",
    ),
    "redirPort": MessageLookupByLibrary.simpleMessage("Redir-порт"),
    "redo": MessageLookupByLibrary.simpleMessage("Повторить"),
    "reduceMotion": MessageLookupByLibrary.simpleMessage("Упрощённые анимации"),
    "reduceMotionDesc": MessageLookupByLibrary.simpleMessage(
      "Меньше движения при смене разделов, раскрытии списков и загрузке",
    ),
    "regExp": MessageLookupByLibrary.simpleMessage("Регулярное выражение"),
    "remaining": MessageLookupByLibrary.simpleMessage("Осталось"),
    "remainingPlural": MessageLookupByLibrary.simpleMessage("Осталось"),
    "remainingSingular": MessageLookupByLibrary.simpleMessage("Остался"),
    "remote": MessageLookupByLibrary.simpleMessage("Удаленный"),
    "remoteBackupDesc": MessageLookupByLibrary.simpleMessage(
      "Резервное копирование локальных данных на WebDAV",
    ),
    "remoteRecoveryDesc": MessageLookupByLibrary.simpleMessage(
      "Восстановление данных с WebDAV",
    ),
    "remove": MessageLookupByLibrary.simpleMessage("Удалить"),
    "rename": MessageLookupByLibrary.simpleMessage("Переименовать"),
    "renew": MessageLookupByLibrary.simpleMessage("Продлить"),
    "requests": MessageLookupByLibrary.simpleMessage("Запросы"),
    "requestsDesc": MessageLookupByLibrary.simpleMessage(
      "Просмотр последних записей запросов",
    ),
    "reset": MessageLookupByLibrary.simpleMessage("Сброс"),
    "resetTip": MessageLookupByLibrary.simpleMessage(
      "Убедитесь, что хотите сбросить",
    ),
    "resources": MessageLookupByLibrary.simpleMessage("Ресурсы"),
    "resourcesDesc": MessageLookupByLibrary.simpleMessage(
      "Управление внешними ресурсами",
    ),
    "respectRules": MessageLookupByLibrary.simpleMessage("Соблюдать правила"),
    "respectRulesDesc": MessageLookupByLibrary.simpleMessage(
      "DNS-запросы следуют правилам маршрутизации (требуется настройка proxy-server-nameserver)",
    ),
    "restart": MessageLookupByLibrary.simpleMessage("Перезапустить"),
    "restartCore": MessageLookupByLibrary.simpleMessage("Перезапустить ядро"),
    "restoreWindow": MessageLookupByLibrary.simpleMessage(
      "Восстановить размер окна",
    ),
    "retry": MessageLookupByLibrary.simpleMessage("Повторить"),
    "routeAddress": MessageLookupByLibrary.simpleMessage("Адрес маршрутизации"),
    "routeAddressDesc": MessageLookupByLibrary.simpleMessage(
      "Настройка адреса прослушивания маршрутизации",
    ),
    "routeMode": MessageLookupByLibrary.simpleMessage("Режим маршрутизации"),
    "routeMode_bypassPrivate": MessageLookupByLibrary.simpleMessage(
      "Обход частных адресов маршрутизации",
    ),
    "routeMode_config": MessageLookupByLibrary.simpleMessage(
      "Использовать конфигурацию",
    ),
    "routingModeCloseFailed": MessageLookupByLibrary.simpleMessage(
      "Режим изменён. Часть соединений не удалось закрыть.",
    ),
    "routingModeFailed": MessageLookupByLibrary.simpleMessage(
      "Не удалось подтвердить режим. Проверьте локации и повторите попытку.",
    ),
    "ru": MessageLookupByLibrary.simpleMessage("Русский"),
    "rule": MessageLookupByLibrary.simpleMessage("По правилам"),
    "ruleModeDescription": MessageLookupByLibrary.simpleMessage(
      "Маршрут задают правила профиля.",
    ),
    "ruleName": MessageLookupByLibrary.simpleMessage("Название правила"),
    "ruleProviders": MessageLookupByLibrary.simpleMessage("Источники правил"),
    "ruleTarget": MessageLookupByLibrary.simpleMessage("Цель правила"),
    "running": MessageLookupByLibrary.simpleMessage("Запущено"),
    "runtimeConfig": MessageLookupByLibrary.simpleMessage(
      "Текущая конфигурация",
    ),
    "runtimeConfigNotAvailable": MessageLookupByLibrary.simpleMessage(
      "Конфигурация недоступна",
    ),
    "save": MessageLookupByLibrary.simpleMessage("Сохранить"),
    "saveChanges": MessageLookupByLibrary.simpleMessage("Сохранить изменения?"),
    "saveTip": MessageLookupByLibrary.simpleMessage("Сохранить изменения?"),
    "scanLinkWithPhone": MessageLookupByLibrary.simpleMessage(
      "Наведите камеру телефона на код, чтобы открыть ссылку.",
    ),
    "scanProfileWithPhone": MessageLookupByLibrary.simpleMessage(
      "Отсканируйте код камерой телефона. Подключите оба устройства к одной сети и вставьте ссылку на подписку на телефоне.",
    ),
    "script": MessageLookupByLibrary.simpleMessage("Скрипт"),
    "search": MessageLookupByLibrary.simpleMessage("Поиск"),
    "seconds": MessageLookupByLibrary.simpleMessage("Секунд"),
    "selectAll": MessageLookupByLibrary.simpleMessage("Выбрать все"),
    "selectProfile": MessageLookupByLibrary.simpleMessage("Выбрать профиль"),
    "selected": MessageLookupByLibrary.simpleMessage("Выбрано"),
    "selectedCountTitle": m20,
    "sendToTv": MessageLookupByLibrary.simpleMessage("Отправить на ТВ"),
    "sendToTvTitle": MessageLookupByLibrary.simpleMessage("Отправить на ТВ"),
    "sentSuccessfullyMessage": MessageLookupByLibrary.simpleMessage(
      "Отправлено успешно",
    ),
    "serverStatus": MessageLookupByLibrary.simpleMessage("Статус серверов"),
    "serviceChannel": MessageLookupByLibrary.simpleMessage("Канал"),
    "serviceLinks": MessageLookupByLibrary.simpleMessage("Ссылки"),
    "settings": MessageLookupByLibrary.simpleMessage("Настройки"),
    "settingsSendDeviceDataSubtitle": MessageLookupByLibrary.simpleMessage(
      "Отправлять идентификатор устройства, версию приложения и название устройства на сервер VPN-провайдера",
    ),
    "settingsSendDeviceDataTitle": MessageLookupByLibrary.simpleMessage(
      "Отправлять HWID",
    ),
    "share": MessageLookupByLibrary.simpleMessage("Поделиться"),
    "show": MessageLookupByLibrary.simpleMessage("Показать"),
    "showGroupIcons": MessageLookupByLibrary.simpleMessage(
      "Показывать иконки групп",
    ),
    "showProxyDetails": MessageLookupByLibrary.simpleMessage("Описание прокси"),
    "showProxyDetailsDesc": MessageLookupByLibrary.simpleMessage(
      "Под названием показывается описание или тип прокси.",
    ),
    "shrink": MessageLookupByLibrary.simpleMessage("Сжать"),
    "silentLaunch": MessageLookupByLibrary.simpleMessage("Скрытый запуск"),
    "silentLaunchDesc": MessageLookupByLibrary.simpleMessage(
      "Запускать в свернутом виде",
    ),
    "size": MessageLookupByLibrary.simpleMessage("Размер"),
    "socksPort": MessageLookupByLibrary.simpleMessage("Socks-порт"),
    "sort": MessageLookupByLibrary.simpleMessage("Сортировка"),
    "source": MessageLookupByLibrary.simpleMessage("Источник"),
    "sourceIp": MessageLookupByLibrary.simpleMessage("Исходный IP"),
    "stackMode": MessageLookupByLibrary.simpleMessage("Режим стека"),
    "standard": MessageLookupByLibrary.simpleMessage("Обычная"),
    "start": MessageLookupByLibrary.simpleMessage("Старт"),
    "startVpn": MessageLookupByLibrary.simpleMessage("Запуск VPN..."),
    "status": MessageLookupByLibrary.simpleMessage("Статус"),
    "statusDesc": MessageLookupByLibrary.simpleMessage(
      "При выключении будет использоваться системный DNS",
    ),
    "stop": MessageLookupByLibrary.simpleMessage("Стоп"),
    "stopRailVpn": MessageLookupByLibrary.simpleMessage("Остановить"),
    "stopVpn": MessageLookupByLibrary.simpleMessage("Остановка VPN..."),
    "stopped": MessageLookupByLibrary.simpleMessage("Остановлено"),
    "style": MessageLookupByLibrary.simpleMessage("Стиль"),
    "subRule": MessageLookupByLibrary.simpleMessage("Подправило"),
    "submit": MessageLookupByLibrary.simpleMessage("Отправить"),
    "subscription": MessageLookupByLibrary.simpleMessage("Подписка"),
    "subscriptionActive": MessageLookupByLibrary.simpleMessage("Активна"),
    "subscriptionDaysLeft": m21,
    "subscriptionEndsToday": MessageLookupByLibrary.simpleMessage(
      "Истекает сегодня",
    ),
    "subscriptionEternal": MessageLookupByLibrary.simpleMessage(
      "Бессрочная подписка",
    ),
    "subscriptionExpired": MessageLookupByLibrary.simpleMessage(
      "Ваша подписка истекла",
    ),
    "subscriptionExpiredStatus": MessageLookupByLibrary.simpleMessage(
      "Истекла",
    ),
    "subscriptionExpiresInDays": m22,
    "subscriptionExpiresSoon": MessageLookupByLibrary.simpleMessage(
      "Подписка скоро истекает",
    ),
    "subscriptionExpiresToday": MessageLookupByLibrary.simpleMessage(
      "Ваша подписка истекает сегодня",
    ),
    "subscriptionLifetime": MessageLookupByLibrary.simpleMessage("Бессрочно"),
    "subscriptionLinkCopied": MessageLookupByLibrary.simpleMessage(
      "Ссылка подписки скопирована в буфер обмена",
    ),
    "subscriptionLinkHint": MessageLookupByLibrary.simpleMessage(
      "Вставьте ссылку от VPN-провайдера.",
    ),
    "subscriptionLinkInvalid": MessageLookupByLibrary.simpleMessage(
      "Проверьте ссылку. Она должна начинаться с https:// или http://.",
    ),
    "subscriptionLinkLabel": MessageLookupByLibrary.simpleMessage(
      "Ссылка на подписку",
    ),
    "subscriptionRefillOn": m23,
    "subscriptionRefillToday": MessageLookupByLibrary.simpleMessage(
      "Сброс трафика сегодня",
    ),
    "subscriptionRefillTomorrow": MessageLookupByLibrary.simpleMessage(
      "Сброс трафика завтра",
    ),
    "subscriptionTrafficLimit": m24,
    "subscriptionUnlimited": MessageLookupByLibrary.simpleMessage(
      "Бессрочная подписка",
    ),
    "subscriptionUntil": m25,
    "subscriptionValidity": MessageLookupByLibrary.simpleMessage(
      "Срок действия",
    ),
    "successTitle": MessageLookupByLibrary.simpleMessage("Успешно"),
    "support": MessageLookupByLibrary.simpleMessage("Поддержка"),
    "supportMessage": MessageLookupByLibrary.simpleMessage(
      "Возникли вопросы? Обратитесь в поддержку и решение обязательно найдётся.",
    ),
    "switchProfile": MessageLookupByLibrary.simpleMessage(
      "Переключить профиль",
    ),
    "sync": MessageLookupByLibrary.simpleMessage("Обновление"),
    "system": MessageLookupByLibrary.simpleMessage("Система"),
    "systemApp": MessageLookupByLibrary.simpleMessage("Системное приложение"),
    "systemFont": MessageLookupByLibrary.simpleMessage("Системный шрифт"),
    "systemLanguage": MessageLookupByLibrary.simpleMessage("Как в системе"),
    "systemProxy": MessageLookupByLibrary.simpleMessage("Системный прокси"),
    "systemProxyDesc": MessageLookupByLibrary.simpleMessage(
      "Использовать HTTP-прокси через VPN",
    ),
    "tab": MessageLookupByLibrary.simpleMessage("Вкладка"),
    "tcpConcurrent": MessageLookupByLibrary.simpleMessage("Параллельный TCP"),
    "tcpConcurrentDesc": MessageLookupByLibrary.simpleMessage(
      "Использовать параллельные TCP-соединения",
    ),
    "terabyteUnit": MessageLookupByLibrary.simpleMessage("ТБ"),
    "termsOfService": MessageLookupByLibrary.simpleMessage(
      "Пользовательское соглашение",
    ),
    "testAllDelay": MessageLookupByLibrary.simpleMessage(
      "Проверить все группы",
    ),
    "testCurrentGroup": MessageLookupByLibrary.simpleMessage(
      "Проверить эту группу",
    ),
    "testProxyLatency": MessageLookupByLibrary.simpleMessage(
      "Проверить задержку",
    ),
    "testUrl": MessageLookupByLibrary.simpleMessage("Тест URL"),
    "testingProxyLatency": MessageLookupByLibrary.simpleMessage(
      "Проверяем задержку",
    ),
    "textScale": MessageLookupByLibrary.simpleMessage("Размер текста"),
    "thanks": MessageLookupByLibrary.simpleMessage("Спасибо за вклад"),
    "theme": MessageLookupByLibrary.simpleMessage("Тема"),
    "themeColor": MessageLookupByLibrary.simpleMessage("Цвет темы"),
    "themeDesc": MessageLookupByLibrary.simpleMessage(
      "Установить темный режим, настроить цвет",
    ),
    "themeMode": MessageLookupByLibrary.simpleMessage("Режим темы"),
    "threeColumns": MessageLookupByLibrary.simpleMessage("Три столбца"),
    "tight": MessageLookupByLibrary.simpleMessage("Плотная"),
    "time": MessageLookupByLibrary.simpleMessage("Время"),
    "tip": MessageLookupByLibrary.simpleMessage("Подсказка"),
    "toggle": MessageLookupByLibrary.simpleMessage("Переключить"),
    "tonalSpotScheme": MessageLookupByLibrary.simpleMessage("Тональный акцент"),
    "tooFrequentOperation": MessageLookupByLibrary.simpleMessage(
      "Пожалуйста, подождите 15 секунд перед повторным обновлением",
    ),
    "tools": MessageLookupByLibrary.simpleMessage("Настройки"),
    "tproxyPort": MessageLookupByLibrary.simpleMessage("Tproxy-порт"),
    "traffic": MessageLookupByLibrary.simpleMessage("Трафик"),
    "trafficExhausted": MessageLookupByLibrary.simpleMessage(
      "Трафик закончился",
    ),
    "trafficUnlimited": MessageLookupByLibrary.simpleMessage(
      "Безлимитный трафик",
    ),
    "trafficUsage": MessageLookupByLibrary.simpleMessage(
      "Использование трафика",
    ),
    "tun": MessageLookupByLibrary.simpleMessage("TUN"),
    "tunDesc": MessageLookupByLibrary.simpleMessage(
      "Доступно только в режиме администратора",
    ),
    "turnTorchOff": MessageLookupByLibrary.simpleMessage("Выключить вспышку"),
    "turnTorchOn": MessageLookupByLibrary.simpleMessage("Включить вспышку"),
    "twoColumns": MessageLookupByLibrary.simpleMessage("Два столбца"),
    "unableToUpdateCurrentProfileDesc": MessageLookupByLibrary.simpleMessage(
      "Невозможно обновить текущий профиль",
    ),
    "undo": MessageLookupByLibrary.simpleMessage("Отменить"),
    "unifiedDelay": MessageLookupByLibrary.simpleMessage(
      "Унифицированная задержка",
    ),
    "unifiedDelayDesc": MessageLookupByLibrary.simpleMessage(
      "Не учитывать дополнительные задержки (например, рукопожатие)",
    ),
    "unknown": MessageLookupByLibrary.simpleMessage("Неизвестно"),
    "unnamed": MessageLookupByLibrary.simpleMessage("Без имени"),
    "unpinWindow": MessageLookupByLibrary.simpleMessage("Открепить окно"),
    "untilDate": MessageLookupByLibrary.simpleMessage("до"),
    "update": MessageLookupByLibrary.simpleMessage("Обновить"),
    "updateAllGeoData": MessageLookupByLibrary.simpleMessage(
      "Обновить все геофайлы",
    ),
    "updateAllProviders": MessageLookupByLibrary.simpleMessage(
      "Обновить все источники",
    ),
    "updateChannel": MessageLookupByLibrary.simpleMessage("Ветка обновлений"),
    "updateChannelDescription": MessageLookupByLibrary.simpleMessage(
      "Ранние сборки с новыми функциями. Возможны ошибки.",
    ),
    "updateChannelStable": MessageLookupByLibrary.simpleMessage("Стабильная"),
    "updateChannelStableDescription": MessageLookupByLibrary.simpleMessage(
      "При переходе на эту ветку текущая версия сохранится.",
    ),
    "updateChannelTesting": MessageLookupByLibrary.simpleMessage("Тестовая"),
    "updated": MessageLookupByLibrary.simpleMessage("Обновлено"),
    "updatingSubscription": MessageLookupByLibrary.simpleMessage(
      "Обновление подписки",
    ),
    "upload": MessageLookupByLibrary.simpleMessage("Отправка"),
    "url": MessageLookupByLibrary.simpleMessage("URL"),
    "urlDesc": MessageLookupByLibrary.simpleMessage(
      "Загрузить профиль по ссылке",
    ),
    "urlTip": m26,
    "useHosts": MessageLookupByLibrary.simpleMessage("Использовать hosts"),
    "useSystemHosts": MessageLookupByLibrary.simpleMessage(
      "Использовать системные hosts",
    ),
    "value": MessageLookupByLibrary.simpleMessage("Значение"),
    "vibrantScheme": MessageLookupByLibrary.simpleMessage("Яркие"),
    "view": MessageLookupByLibrary.simpleMessage("Просмотр"),
    "vpnConnectionTimeWithDays": m27,
    "vpnDesc": MessageLookupByLibrary.simpleMessage(
      "Изменение настроек, связанных с VPN",
    ),
    "vpnEnableDesc": MessageLookupByLibrary.simpleMessage(
      "Автоматически направляет весь системный трафик через VpnService",
    ),
    "vpnStartConfig": MessageLookupByLibrary.simpleMessage(
      "Ядро не загрузило профиль. Проверьте подписку и повторите попытку.",
    ),
    "vpnStartFailed": MessageLookupByLibrary.simpleMessage(
      "Не удалось включить VPN",
    ),
    "vpnStartPort": m28,
    "vpnStartTun": MessageLookupByLibrary.simpleMessage(
      "Не удалось запустить адаптер TUN. Проверьте права приложения и настройки TUN.",
    ),
    "vpnStartUnavailable": MessageLookupByLibrary.simpleMessage(
      "Ядро не отвечает. При повторной попытке приложение перезапустит ядро.",
    ),
    "vpnSystemProxyDesc": MessageLookupByLibrary.simpleMessage(
      "Использовать HTTP-прокси через VPN",
    ),
    "vpnTip": MessageLookupByLibrary.simpleMessage(
      "Изменения вступят в силу после перезапуска VPN",
    ),
    "webDAVConfiguration": MessageLookupByLibrary.simpleMessage(
      "Конфигурация WebDAV",
    ),
    "webDavReachable": MessageLookupByLibrary.simpleMessage("Сервер доступен"),
    "webDavUnreachable": MessageLookupByLibrary.simpleMessage(
      "Сервер недоступен",
    ),
    "website": MessageLookupByLibrary.simpleMessage("Сайт"),
    "whitelistMode": MessageLookupByLibrary.simpleMessage(
      "Режим белого списка",
    ),
    "whitelistModeDesc": MessageLookupByLibrary.simpleMessage(
      "Через VPN идут только выбранные приложения; остальные — напрямую.",
    ),
    "writeToSupport": MessageLookupByLibrary.simpleMessage("Написать"),
    "years": MessageLookupByLibrary.simpleMessage("Лет"),
    "yearsAgo": m29,
    "zashboardInApp": MessageLookupByLibrary.simpleMessage(
      "Открывать zashboard в приложении",
    ),
    "zashboardInAppDesc": MessageLookupByLibrary.simpleMessage(
      "Показывать панель во встроенном браузере, не переключаясь на внешний",
    ),
    "zh_CN": MessageLookupByLibrary.simpleMessage("Упрощенный китайский"),
  };
}
