## v1.0.0

GektusClashX 1.0 brings the desktop layout to tablets, adds macOS support and makes it easier to manage profiles and connections.

- Switch profiles from the home screen. New profiles become active after import, and a failed switch keeps the working profile in place.
- With Auto close connections enabled, the app closes existing connections only after a successful profile switch.
- See the active server in nested groups, check latency and customize the Locations layout for each subscription.
- Search connections by destination, group or rule and see how each connection is routed.
- On desktop, the pointer now indicates which buttons, list items and shortcuts are clickable, even in narrow windows.
- Read provider messages in the notification center. All categories, including offers, are enabled by default. You can turn them off in Settings.
- On Android, subscriptions can refresh in the background. Turn off the VPN directly from its notification.
- On Android TV, use the remote to switch groups, select a location and control the VPN from the navigation rail.
- On macOS 12 or later, use the desktop window or open Locations from the menu bar. Updates are available through Sparkle.
- The VPN core now uses Mihomo 1.19.34. This release fixes a race when cancelling TCP Fast Open health checks and keeps working rules and geolocation data if a download fails validation.

**macOS users** can download separate disk images for Apple Silicon and Intel. The app is ad hoc signed and has no Apple notarization. When a subscription supports notifications, macOS will ask for permission if you haven't already made a choice.

**Subscription providers** should migrate `flclashx-*` headers to `gektusclashx-*`. Version 1.0.0 ignores the old prefix on import and refresh. See the [header migration guide](https://github.com/gektusvpn/GektusClashX/blob/v1.0.0/docs/subscription-headers-review.md#переход).

## v1.0.0-pre.3

This preview makes profile switching more reliable, adds provider notifications
and updates navigation on macOS and Android TV. Choose **Testing** in **About**
to receive previews.

- **Profiles** activate automatically after import. If the core rejects a
  switch, the previous profile stays active. With **Auto close connections**
  enabled, old connections close only after a successful switch. Refreshing
  the same profile keeps them open.
- **Locations** lets you save a personal layout for any subscription. New
  layouts use two-line proxy cards with latency beside the description.
- The **notification center** collects messages from supported providers.
  Choose categories, control system alerts and dismiss home screen banners.
- **Android** shows the active profile and connection status in the VPN
  notification. You can turn off the VPN directly from that notification.
- **Android TV** puts the VPN control in the navigation rail and makes it
  easier to move between groups and servers with the remote.
- **macOS** opens in a desktop window. Click the menu bar icon for quick
  access to Locations and the VPN switch. You can install a downloaded
  update from the app.

## v1.0.0-pre.2

This second preview adds macOS support and updates how you manage locations,
profiles and connections. Choose **Testing** in **About** to receive previews.

- **macOS 12 or later** now has separate DMGs for Apple Silicon and Intel.
  Open the menu bar icon to control the VPN. A checkmark shows when it is on.
  Sparkle can download updates in the background and install them when you
  quit, or you can restart immediately. The app is ad hoc signed and not
  notarized.
- **Locations** now shows the active server behind nested groups and flags
  selections removed by a profile refresh. Review routing mode changes before
  applying them to a live connection.
- **Connections** lets you search by destination, routing group or matched
  rule, inspect the route and confirm before closing multiple connections.
- **Profiles and settings** show update status and warnings, keep personal
  colors when a provider applies a theme, and let you reduce animations.
- **Android** remembers the confirmed routing mode in the home screen widget.
  You can dismiss the battery optimization reminder permanently.

**For subscription providers** — This version ignores `flclashx-*` headers on
import and refresh. Migrate to `gektusclashx-*` using the
[header migration guide](https://github.com/gektusvpn/GektusClashX/blob/v1.0.0-pre.2/docs/subscription-headers-review.md#переход).

## v1.0.0-pre.1

This is the first preview of GektusClashX 1.0.0. To try it, choose the
Testing update channel in About or download a build below.

- On desktop and tablets, use the new navigation rail and switch profiles
  from the dashboard header. Resize the window to return to the compact layout.
- See your traffic usage, quota and next reset date when your
  provider supplies it. Renewal and top-up actions appear on the same card.
- Browse news in an adaptive feed and open articles in a dedicated reading view.
- Check a single location's latency with a swipe, long press or right-click.
  Proxy selections now respond immediately, and fallback checks follow
  changes to the active server.
- Customize the Locations layout per profile and keep your preferences
  when a subscription refreshes.
- Keep the last working configuration when an update fails validation.
  Due subscriptions refresh on resume, with scheduled background checks
  on Android and retries for temporary network failures.
- Improved desktop VPN startup checks and recovery after an administrator
  prompt. Windows now reports port and TUN startup failures.
- Improved keyboard and TV remote navigation, text scaling, reduced motion
  support and progress feedback.
- Updated Mihomo to 1.19.34 and improved Android routing, DNS handling
  and recovery from invalid rule and geolocation database updates.

## v0.5.7

- Improved Windows window restoration across monitors with different DPI,
  disconnected displays, and changed work areas. Added startup diagnostics.
- Show the Windows interface while the VPN core initializes, preserving silent
  launch and preventing connection changes until startup state is ready.
- Added Stable and Testing update channels in About, with correct prerelease
  version ordering and protection against stale update requests.
- Preserve the existing subscription when a provider requires a newer core or
  reports a device limit; show actionable compatibility and support messages.
- Improved keyboard and remote focus in popup menus and marked selected actions.
- Expand proxy groups during latency tests and normalize server descriptions.
- Moved provider support to dashboard header actions and aligned news,
  subscription, and links card spacing and outlines.
- Show the Support button label on mobile screens, retaining the compact icon
  when space is limited or text is enlarged.
- Open email links directly in the mail application without an external-link
  confirmation dialog.
- Copy subscription links to the clipboard when sharing from desktop.

## v0.5.7-pre.3

- Keep Android builds on JDK 17 without invoking the Flutter-generated Gradle
  wrapper before it exists. Includes the application changes in pre.1.

## v0.5.7-pre.2

- Pin Android CI to JDK 17 for compatibility with the existing Gradle 8.11.1
  and Android Gradle Plugin 8.9.2. The first preview did not publish because
  its Android build failed while starting Gradle.
- Includes all application changes described under v0.5.7-pre.1 below.

## v0.5.7-pre.1

This is a testing release. Install it manually to try the changes below;
stable installations continue to receive stable updates only.

- Improved Windows window restoration across monitors with different DPI,
  disconnected displays, and changed work areas. Added startup diagnostics.
- Show the Windows interface while the VPN core initializes, preserving silent
  launch and preventing connection changes until startup state is ready.
- Added Stable and Testing update channels in About, with correct prerelease
  version ordering and protection against stale update requests.
- Preserve the existing subscription when a provider requires a newer core or
  reports a device limit; show actionable compatibility and support messages.
- Improved keyboard and remote focus in popup menus and marked selected actions.
- Expand proxy groups during latency tests and normalize server descriptions.
- Moved provider support to dashboard header actions and aligned news,
  subscription, and links card spacing and outlines.
- Copy subscription links to the clipboard when sharing from desktop.

Please test Windows startup on one and multiple monitors, mixed scaling,
opening from the tray, repeated launches, and silent launch. Automated tests
cannot establish whether the originally reported intermittent issue is resolved.

## v0.5.6

- Added service news from provider-configured RSS, Atom, and JSON feeds, with
  cover images, optional hashtag filtering, and a latest-post card on Home.

- Added a dedicated News page with publication dates and source identity,
  including Telegram channel avatars, usernames, and subscription actions.
  Full articles open in an adaptive native reader with bundled emoji rendering.

- Cached news and images across launches. Saved posts appear immediately and
  refresh in the background; an initial skeleton is shown only without a cache.

- Updated progress indicators to Material 3, with theme-aware colors, accessible
  labels, and bounded progress for traffic usage and downloads.

- Unified bottom and side sheets around opaque Material surfaces while keeping
  the existing modal background dimming.

- Added Android predictive back for nested pages and coordinated scale/fade
  transitions for desktop back navigation. Preserved editor confirmations and
  updated back handling when profile files have unsaved changes.

## v0.5.5

- Added a dedicated Android TV interface with an overlay navigation drawer,
  remote-friendly focus, profile switching, and an expressive Home layout.

- Adapted routing-group tabs and location cards for D-pad navigation, with
  immediate tab selection and a labeled latency test action.

- Added QR onboarding when no profiles exist, phone-based subscription import,
  and QR codes for opening external links on a phone.

- Improved TV profile deletion and return to onboarding after deleting the last
  profile. Prevented overlapping phone imports and preserved completion status.

- Isolated provider settings during profile switches and limited TV location
  overrides to card layout and size.

- Made desktop windows minimize to the tray by default and removed stale tray
  icons when the application actually exits.

- Added a dismissible update reminder for phones, desktop, and TV. Reminders
  appear at most once per session and once a day for the same version; Android
  downloads and installation continue through the existing Home update card.

## v0.5.4

- Completed the Material 3 Expressive refresh across Home, Locations, Profiles,
  profile setup, support actions, and Settings, including animated location
  expansion and scrolled-under app bars.

- Added provider-configurable service branding and a conditional Links card for
  the channel, server status, terms of service, and privacy policy, with logo
  caching to prevent startup flicker.

- Redesigned the empty-profile experience and fixed it remaining visible after
  a profile is added. Profile import methods now prioritize URL, QR code, then
  file.

- Improved application updates with a clearer fixed-height status card,
  resumable Android APK downloads, automatic installer-file cleanup, and update
  availability before a profile is configured.

- Fixed Home actions and provider links after changing the application language
  without restarting or switching tabs.

- Replaced the in-app Linux administrator-password prompt with the native
  Polkit authentication dialog and added the required package dependencies.

## v0.5.3

- Added an expressive Home identity with a slanted provider logo, a responsive
  Google Sans Flex wordmark, stronger section titles, and consistent tonal
  header actions.

- Added the optional `gektusclashx-fallback` subscription domain. The client
  retries a failed primary request against that domain while preserving the
  original scheme, port, path, token, and query parameters.

- Prevented the Linux tray icon from blinking during window and theme state
  changes, and added localized application descriptions for Linux launchers.

- Limited generated release notes to the current version and simplified
  Telegram release notifications to one configured chat, group, or channel.

## v0.5.2

- Reworked popup menus and profile creation around Material 3 components,
  including an anchored Locations menu and a bottom sheet for choosing how to
  add a profile.

- Replaced the subscription actions with a full-width Material 3 button group
  for sharing, refreshing, and renewing a profile.

- Moved update notifications into the Home screen on every platform. Android
  downloads, verifies, and installs the universal APK from the block, while
  desktop platforms open the matching release package directly.

- Enabled automatic update checks by default on desktop platforms and replaced
  update dialogs with inline progress, failure states, and non-blocking status
  messages.

- Improved Android package-installer compatibility and added a branded animated
  splash screen with independent logo-ring rotation.

## v0.5.1

- Restored the branded subscription User-Agent and allowed debug Android builds
  to be installed alongside release builds.

- Fixed Android native library loading after the application ID migration and
  added 16 KB page-size support for 64-bit devices.

- Replaced the legacy Quick Settings tile artwork, corrected the adaptive icon
  background, and aligned the tile icon with Android system icon sizing.

- Removed the startup disclaimer and the Scripts action from Profiles.

- Refined the fixed Home connection control with an opaque Material 3 button,
  consistent disconnect colors, and a gradient over scrolling content.

## v0.5.0

- Core updated to mihomo 1.19.30.

- Rebranded the application and platform identifiers as GektusClashX.

- Changed the default theme to `#AECC8B` with the `tonalSpot` scheme.

- Updated application, launcher, tray, widget, and notification icons.

- Preserved support for legacy FlClashX subscription headers after the rebrand.

- Restored green and red tray icons for connected and disconnected states.

- Made the hero dashboard permanent, restored the classic navigation bar, moved
  settings to the Home app bar, renamed Proxies to Locations, and removed search
  from Locations.

- Aligned the Home content spacing with Locations and balanced the connect
  button's top and bottom margins.

- Removed the current-location card from the Home screen.

- Added a compact subscription summary to Home with status, expiry, localized
  traffic usage, and profile refresh.

- Made subscription renewal always available from its Home card and removed
  the outbound-mode control from Home.

- Added a provider-configurable support card to Home and migrated its actions,
  subscription controls, and connect control to Material 3 buttons.

- Added provider control over the Home announcement, aligned Home scrolling
  with Locations, and added explicit enable/disable labels to Home and tray.

- Added in-app Android updates from GitHub Releases using a single universal APK,
  with download progress, SHA-256 verification, signing-certificate validation,
  and automatic update checks enabled by default when the provider does not
  manage this setting.

- Linked desktop update prompts directly to the matching GitHub Release asset
  for the operating system, CPU architecture, and Linux package family.

- Added the `gektusclashx-gh-proxy` subscription header for routing GitHub
  release downloads and other app-managed GitHub requests through a provider
  proxy without modifying URLs inside the YAML configuration.

- Removed navigation tooltips, simplified the tray menu, and removed
  contributor and acknowledgement sections from About.

- Fixed KDE tray initialization and Linux builds with recent Clang versions.

- Fixed stale subscription metadata after a provider removes an HTTP header,
  prevented duplicate VPN state changes, and stopped unused public-IP lookups.

- Added SHA-256 verification for standalone core updates and restricted app
  update assets to this repository's trusted GitHub Release URLs.

- Completed dashboard localization and synchronized the provider-header
  documentation with the permanent Home layout.

- Limited automated application releases to Android, Windows, and Linux until
  signed macOS distribution is configured, and made AUR and Telegram publishing
  opt-in release steps.

- Required a persistent release signing key for Android release builds.

- Hardened Zashboard archive extraction against path traversal and oversized
  archives.

## v0.4.2

- release 0.4.2

- bump 0.4.2

- fix macos zashboard webview lingering after close

- macos config editor close without prompt when unchanged

- fix macos editor window engine leak on close

- macos config editor auto-update prompt

- macos config editor in native window

- macos zashboard in native webview window

- fix server card and hero location display

- fix file_picker oom, remove file upload buttons, local zashboard, fix fgs startForeground crash

- fix macos zashboard, tv proxy dpad nav, zashboard auto controller, linux journal icons

- Update changelog

## v0.4.1

- Merge branch 'dev'

- in-app zashboard webview (variable), proxy folded-group ping and tv focus, accesscontrol app list, global override order, group name in server card, app and core version in UA, bump 0.4.1

- add AUR publish workflow

- thanks @prettyleaf

- add firebase crashlytics

- drop server from notification, wildcard rule types, mihomo core link

## v0.4.0

### New home screen

- A new home screen look (enabled in theme settings or via a subscription header): service logo and name, a traffic & expiry card, an active-server panel with country flag, IP and ping, a large connect button and new bottom navigation.

- "Renew subscription" and "Buy more traffic" buttons — appear automatically when the plan is running out and the links are provided in the subscription headers.

- Rule/Global mode switch right on the home screen.

### Connections

- The page is fully reworked: "Active" and "Log" tabs in one place.

- Every connection shows the app icon, destination country flag, traffic and the proxy chain.

- Any connection can be closed individually; tapping the app icon filters by that app.

- zashboard button — the web control panel in one click.

### Android

- Noticeably lower background battery drain: the app no longer keeps the device awake, the notification was slimmed down, and background checks don't wake the phone while the screen is off.

- VPN reliability: autostart after reboot, Always-on VPN support, self-recovery after aggressive battery optimizers (MIUI, Samsung, etc.), reconnection on network change.

- Home screen widgets: a VPN toggle and a mode switcher.

- "Start" and "Stop" shortcuts on long-press of the app icon.

- Haptic feedback on the start/stop button.

- Smoother UI: fixed jank on Pixel devices, 120 Hz support.

- Send a subscription from any phone to a TV via QR — the code is now readable by a regular QR scanner.

### Windows / macOS / Linux

- Core updates right from the app: check, download with progress and install without restarting the app — on Windows it works even for Program Files installs, with no UAC prompts.

- If the core crashes, the app restarts it and restores the connection automatically.

- The tray icon now follows the system theme.

- macOS: fixed system DNS issues.

- Linux: native .deb, .rpm and AppImage packages; new Windows ARM and Linux ARM builds.

### Core & network

- Core updated to mihomo 1.19.28 — switched from a fork to the original core.

- Fresh browser TLS fingerprints (client-fingerprint: firefox / safari).

- Faster startup, instant ping of the active server, more accurate delay testing through the core.

- Switching and updating a profile on a running VPN — without restarting the tunnel.

- Config editor: syntax highlighting, search and line numbers.

### For providers

- Automatic subscription migration to a new domain — no profile reinstall needed.

- More customization via subscription headers: logo, service name, theme, background, payment buttons and more — full list at https://github.com/gektusvpn/GektusClashX

## v0.8.86

- Fix windows tun issues

- Optimize android get system dns

- Optimize more details

- Update changelog

## v0.8.85

- Support override script

- Support proxies search

- Support svg display

- Optimize config persistence

- Add some scenes auto close connections

- Update core

- Optimize more details

## v0.8.84

- Fix windows service verify issues

- Update changelog

## v0.8.83

- Add windows server mode start process verify

- Add linux deb dependencies

- Add backup recovery strategy select

- Support custom text scaling

- Optimize the display of different text scale

- Optimize windows setup experience

- Optimize startTun performance

- Optimize android tv experience

- Optimize default option

- Optimize computed text size

- Optimize hyperOS freeform window

- Add developer mode

- Update core

- Optimize more details

- Add issues template

- Update changelog

## v0.8.82

- Optimize android vpn performance

- Add custom primary color and color scheme

- Add linux nad windows arm release

- Optimize requests and logs page

- Fix map input page delete issues

- Update changelog

## v0.8.81

- Add rule override

- Update core

- Optimize more details

- Update changelog

## v0.8.80

- Optimize dashboard performance

- Fix some issues

- Fix unselected proxy group delay issues

- Fix asn url issues

- Update changelog

## v0.8.79

- Fix tab delay view issues

- Fix tray action issues

- Fix get profile redirect client ua issues

- Fix proxy card delay view issues

- Add Russian, Japanese adaptation

- Fix some issues

- Update changelog

## v0.8.78

- Fix list form input view issues

- Fix traffic view issues

- Update changelog

## v0.8.77

- Optimize performance

- Update core

- Optimize core stability

- Fix linux tun authority check error

- Fix some issues

- Fix scroll physics error

- Update changelog

## v0.8.75

- Add windows storage corruption detection

- Fix core crash caused by windows resource manager restart

- Optimize logs, requests, access to pages

- Fix macos bypass domain issues

- Update changelog

## v0.8.74

- Fix some issues

- Update changelog

## v0.8.73

- Update popup menu

- Add file editor

- Fix android service issues

- Optimize desktop background performance

- Optimize android main process performance

- Optimize delay test

- Optimize vpn protect

- Update changelog

## v0.8.72

- Update core

- Fix some issues

- Update changelog

## v0.8.71

- Remake dashboard

- Optimize theme

- Optimize more details

- Update flutter version

- Update changelog

## v0.8.70

- Support better window position memory

- Add windows arm64 and linux arm64 build script

- Optimize some details

## v0.8.69

- Remake desktop

- Optimize change proxy

- Optimize network check

- Fix fallback issues

- Optimize lots of details

- Update change.yaml

- Fix android tile issues

- Fix windows tray issues

- Support setting bypassDomain

- Update flutter version

- Fix android service issues

- Fix macos dock exit button issues

- Add route address setting

- Optimize provider view

- Update changelog

- Update CHANGELOG.md

## v0.8.67

- Add android shortcuts

- Fix init params issues

- Fix dynamic color issues

- Optimize navigator animate

- Optimize window init

- Optimize fab

- Optimize save

## v0.8.66

- Fix the collapse issues

- Add fontFamily options

## v0.8.65

- Update core version

- Update flutter version

- Optimize ip check

- Optimize url-test

## v0.8.64

- Update release message

- Init auto gen changelog

- Fix windows tray issues

- Fix urltest issues

- Add auto changelog

- Fix windows admin auto launch issues

- Add android vpn options

- Support proxies icon configuration

- Optimize android immersion display

- Fix some issues

- Optimize ip detection

- Support android vpn ipv6 inbound switch

- Support log export

- Optimize more details

- Fix android system dns issues

- Optimize dns default option

- Fix some issues

- Update readme

## v0.8.60

- Fix build error2

- Fix build error

- Support desktop hotkey

- Support android ipv6 inbound

- Support android system dns

- fix some bugs

## v0.8.59

- Fix delete profile error

## v0.8.58

- Fix submit error 2

- Fix submit error

- Optimize DNS strategy

- Fix the problem that the tray is not displayed in some cases

- Optimize tray

- Update core

- Fix some error

## v0.8.57

- Fix tun update issues

- Add DNS override
- Fixed some bugs
- Optimize more detail

- Add Hosts override

## v0.8.56

- fix android tip error
- fix windows auto launch error

## v0.8.55

- Fix windows tray issues

- Optimize windows logic

- Optimize app logic

- Support windows administrator auto launch

- Support android close vpn

## v0.8.53

- Change flutter version

- Support profiles sort

- Support windows country flags display

- Optimize proxies page and profiles page columns

## v0.8.52

- Update flutter version

- Update version

- Update timeout time

- Update access control page

- Fix bug

## v0.8.51

- Optimize provider page

- Optimize delay test

- Support local backup and recovery

- Fix android tile service issues

## v0.8.49

- Fix linux core build error

- Add proxy-only traffic statistics

- Update core

- Optimize more details

- Merge pull request #140 from txyyh/main

- 添加自建 F-Droid 仓库相关 workflow
- Rename readme fingerprint

- Rename workflow deploy repo name

- Add download guide to README

- Add push release files to fdroid-repo

## v0.8.48

- Optimize proxies page

- Fix ua issues

- Optimize more details

## v0.8.47

- Fix windows build error

## v0.8.46

- Update app icon

- Fix desktop backup error

- Optimize request ua

- Change android icon

- Optimize dashboard

## v0.8.44

- Remove request validate certificate

- Sync core

## v0.8.43

- Fix windows error

## v0.8.42

- Fix setup.dart error

- Fix android system proxy not effective

- Add macos arm64

## v0.8.41

- Optimize proxies page

- Support mouse drag scroll

- Adjust desktop ui

- Revert "Fix android vpn issues"

- This reverts commit 891977408e6938e2acd74e9b9adb959c48c79988.

## v0.8.40

- Fix android vpn issues

- Fix android vpn issues

- Rollback partial modification

## v0.8.39

- Fix the problem that ui can't be synchronized when android vpn is occupied by an external

- Override default socksPort,port

## v0.8.38

- Fix fab issues

## v0.8.37

- Update version

- Fix the problem that vpn cannot be started in some cases

- Fix the problem that geodata url does not take effect

## v0.8.36

- Update ua

- Fix change outbound mode without check ip issues

- Separate android ui and vpn

- Fix url validate issues 2

- Add android hidden from the recent task

- Add geoip file

- Support modify geoData URL

## v0.8.35

- Fix url validate issues

- Fix check ip performance problem

- Optimize resources page

## v0.8.34

- Add ua selector

- Support modify test url

- Optimize android proxy

- Fix the error that async proxy provider could not selected the proxy

## v0.8.33

- Fix android proxy error

- Fix submit error

- Add windows tun

- Optimize android proxy

- Optimize change profile

- Update application ua

- Optimize delay test

## v0.8.32

- Fix android repeated request notification issues

## v0.8.31

- Fix memory overflow issues

## v0.8.30

- Optimize proxies expansion panel 2

- Fix android scan qrcode error

## v0.8.29

- Optimize proxies expansion panel

- Fix text error

## v0.8.28

- Optimize proxy

- Optimize delayed sorting performance

- Add expansion panel proxies page

- Support to adjust the proxy card size

- Support to adjust proxies columns number

- Fix autoRun show issues

- Fix Android 10 issues

- Optimize ip show

## v0.8.26

- Add intranet IP display

- Add connections page

- Add search in connections, requests

- Add keyword search in connections, requests, logs

- Add basic viewing editing capabilities

- Optimize update profile

## v0.8.25

- Update version

- Fix the problem of excessive memory usage in traffic usage.

- Add lightBlue theme color

- Fix start unable to update profile issues

- Fix flashback caused by process

## v0.8.23

- Add build version

- Optimize quick start

- Update system default option

## v0.8.22

- Update build.yml

- Fix android vpn close issues

- Add requests page

- Fix checkUpdate dark mode style error

- Fix quickStart error open app

- Add memory proxies tab index

- Support hidden group

- Optimize logs

- Fix externalController hot load error

## v0.8.21

- Add tcp concurrent switch

- Add system proxy switch

- Add geodata loader switch

- Add external controller switch

- Add auto gc on trim memory

- Fix android notification error

## v0.8.20

- Fix ipv6 error

- Fix android udp direct error

- Add ipv6 switch

- Add access all selected button

- Remove android low version splash

## v0.8.19

- Update version

- Add allowBypass

- Fix Android only pick .text file issues

## v0.8.18

- Fix search issues

## v0.8.17

- Fix LoadBalance, Relay load error

- Fix build.yml4

- Fix build.yml3

- Fix build.yml2

- Fix build.yml

- Add search function at access control

- Fix the issues with the profile add button to cover the edit button

- Adapt LoadBalance and Relay

- Add arm

- Fix android notification icon error

## v0.8.16

- Add one-click update all profiles
- Add expire show

## v0.8.15

- Temp remove tun mode

- Remove macos in workflow

- Change go version

## v0.8.14

- Update Version

- Fix tun unable to open

## v0.8.13

- Optimize delay test2

- Optimize delay test

- Add check ip

- add check ip request

## v0.8.12

- Fix the problem that the download of remote resources failed after GeodataMode was turned on, which caused the
  application to flash back.

- Fix edit profile error

- Fix quickStart change proxy error

- Fix core version

## v0.8.10

- Fix core version

## v0.8.9

- Update file_picker

- Add resources page

- Optimize more detail

- Add access selected sorted

- Fix notification duplicate creation issue

- Fix AccessControl click issue

## v0.8.7

- Fix Workflow

- Fix Linux unable to open

- Update README.md 3

- Create LICENSE
- Update README.md 2

- Update README.md

- Optimize workFlow

## v0.8.6

- optimize checkUpdate

## v0.8.5

- Fix submit error

## v0.8.4

- add WebDAV

- add Auto check updates

- Optimize more details

- optimize delayTest

## v0.8.2

- upgrade flutter version

## v0.8.1

- Update kernel
- Add import profile via QR code image

## v0.8.0

- Add compatibility mode and adapt clash scheme.

## v0.7.14

- update Version

- Reconstruction application proxy logic

## v0.7.13

- Fix Tab destroy error

## v0.7.12

- Optimize repeat healthcheck

## v0.7.11

- Optimize Direct mode ui

## v0.7.10

- Optimize Healthcheck

- Remove proxies position animation, improve performance
- Add Telegram Link

- Update healthcheck policy

- New Check URLTest

- Fix the problem of invalid auto-selection

## v0.7.8

- New Async UpdateConfig

- add changeProfileDebounce

- Update Workflow

- Fix ChangeProfile block

- Fix Release Message Error

## v0.7.7

- Update Selector 2

## v0.7.6

- Update Version

- Fix Proxies Select Error

## v0.7.5

- Fix the problem that the proxy group is empty in global mode.

- Fix the problem that the proxy group is empty in global mode.

## v0.7.4

- Add ProxyProvider2

## v0.7.3

- Add ProxyProvider

- Update Version

- Update ProxyGroup Sort

- Fix Android quickStart VpnService some problems

## v0.7.1

- Update version

- Set Android notification low importance

- Fix the issue that VpnService can't be closed correctly in special cases

- Fix the problem that TileService is not destroyed correctly in some cases

- Adjust tab animation defaults

- Add Telegram in README_zh_CN.md

- Add Telegram

## v0.7.0

- update mobile_scanner

- Initial commit
