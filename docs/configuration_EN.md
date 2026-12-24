# Configuring GektusClashX

[← README](../README_EN.md) · [Русский](configuration.md)

A reference for subscription providers and users who need additional client settings.

- [Subscription HTTP headers](#subscription-http-headers)
- [YAML keys in the config](#yaml-keys-in-the-config)
- [Configuration settings override](#configuration-settings-override)
- [Application usage](#application-usage)

## Subscription HTTP headers

Providers supply these headers in the HTTP response when the client downloads a subscription.

Header names are case insensitive. The client ignores `flclashx-*` on
import and refresh, including the minimum core version requirement. Use the
names below for supported features. Servers can temporarily send both sets
for older clients. Previously stored values can remain effective until the
profile refreshes successfully. Check `gektusclashx-min-core-version`,
`gektusclashx-android-secure`, `gektusclashx-apply` and `gektusclashx-settings`
first when migrating.

Unprefixed subscription headers still work. These include `support-url` and
`support-email` for support contacts, `subscription-userinfo` for usage and
expiration, `subscription-refill-date` for the Unix refill time in seconds
and `profile-update-interval` for the refresh interval in whole hours.
The client also uses `announce` for device limit messages.

### Migrating earlier GektusClashX headers

The table omits the `gektusclashx-` prefix. A new field takes precedence even if empty or invalid. `branding` replaces all three older fields together. Saved profiles can still use the older names.

| Previous | Current |
| --- | --- |
| `custom: add` / `custom: update` | `apply: once` / `apply: managed` |
| `hex` | `palette` |
| `servicename` | `service-name` |
| `servicelogo` | `service-logo-url` |
| `buyplan` | `buy-plan-url` |
| `buytraffic` | `buy-traffic-url` |
| `globalmode` | `global-mode` |
| `showconfig` | `show-config` |
| `androidsecure` | `android-secure` |
| `newdomain` | `new-domain` |
| `gh-proxy` | `github-proxy` |
| `servicelogo-direction`, `servicelogo-shape`, `servicename-style` | `branding` |

**For mixed client versions**, retain the comma-separated `settings` list or serve different responses by client version. Older clients with `custom: update` may turn off all seven options if given `key:value` pairs. Send each header only once.

### Minimum core version

In Remnawave, add this custom **subscription HTTP response header**:

```http
gektusclashx-min-core-version: 1.19.30
```

This is a GektusClashX extension, not a Mihomo YAML setting. The header is optional.
Use a stable `major.minor.patch` version, optionally prefixed with `v` and surrounded
by whitespace. Missing, empty, or malformed values impose no restriction; malformed
values are logged. A successful refresh without a requirement removes the old one.

If the running core is too old, the app asks the user to update the app. It does not
save the new configuration, preserving the previous working one. `announce` is not
used. An unknown running version stops the operation and asks the user to retry.
The requirement is also checked before connecting and during Android headless start.
Compatibility refusals do not trigger the fallback subscription domain.


### `gektusclashx-announce-show`

Controls the announcement on Home. `false`
hides it; `true` or an omitted header shows it.

### Home announcement card

Set the subscription response header `gektusclashx-announce` to show one
announcement on Home. If the text is missing, blank or incorrectly encoded
with `base64:`, the app falls back to the legacy `announce` without the other
fields. Send both headers to support older clients.
`gektusclashx-announce-show: false` hides both versions.

| Header | Value |
| --- | --- |
| `gektusclashx-announce` | Body with inline formatting and links |
| `gektusclashx-announce-title` | Optional plain title with emoji support |
| `gektusclashx-announce-color` | `secondary` by default, `primary`, `tertiary` or `#RRGGBB` |
| `gektusclashx-announce-animation` | `aurora` enables a moving gradient. The default is a solid background |
| `gektusclashx-announce-button` | Optional button label |
| `gektusclashx-announce-button-url` | Button destination. The button requires both a label and a valid URL |

Color roles follow the active palette. A hex value is harmonized with the
primary color and adapted to light or dark mode. Invalid colors use `secondary`.

For special announcements such as a year in review, set
`gektusclashx-announce-animation: aurora` in plain text. The gradient uses
the card color and current theme. It loops every 12 seconds and pauses when
the card scrolls out of view, the user changes tabs or the app is minimized.
It resumes from the same point when the card returns. Reduced motion keeps
the gradient still and high contrast uses the solid background.

The body accepts `**bold**`, `*italics*`, `_italics_`, `***both***` and
`[link text](example.org/page)`. Bare domains such as `gektus.com` or
`t.me/gektusvpn` are clickable. Links and buttons accept HTTP(S) URLs
with a domain name and default to HTTPS when the scheme is omitted.
HTML is treated as plain text.

```http
gektusclashx-announce-title: Your year in review
gektusclashx-announce: Your **2026** recap is ready. See [how it works](example.org/faq).
gektusclashx-announce-color: tertiary
gektusclashx-announce-animation: aurora
gektusclashx-announce-button: View my year
gektusclashx-announce-button-url: https://example.org/2026
```

For non-ASCII text, emoji or line breaks, encode each text field separately
as UTF-8 followed by single-line Base64 with the `base64:` prefix. Keep the
color and button URL unencoded. See the [Python example](configuration.md#карточка-анонса-на-главной).

### `gektusclashx-view`

Configures the appearance of the proxy page obtained from the subscription.

|  Value   | Description                   | Possible values                   |
| :------: | ----------------------------- | --------------------------------- |
|  `type`  | Display mode                  | `list`,`tab`                      |
|  `sort`  | Sorting type                  | `none`,`delay`,`name`             |
| `layout` | Layout                        | `loose`,`standard`,`tight`        |
|  `icon`  | Icon style (for list display) | `none`,`icon`          |
|  `card`  | Card size                     | `expand`,`shrink`,`min`,`oneline` |

On Android TV, only `card` is applied from this header. The `type`, `layout`,
`icon` and `sort` parameters do not change the TV tabs, three-column grid or sorting.

Usage:

```http
gektusclashx-view: type:list; sort:delay; layout:tight; icon:icon; card:shrink
```

### `gektusclashx-apply`

Controls only `gektusclashx-view`, `gektusclashx-palette` and `gektusclashx-settings`. Use `profile-update-interval` to schedule refreshes.

| Value | Behavior |
| --- | --- |
| `once` | Writes shared defaults on import, including when adding a second profile. Refreshing or selecting the profile never reapplies them. |
| `managed` | Applies to the active subscription. Changing profiles or removing a field restores personal values unless the new profile supplies its own. |
| Missing or unknown | The client ignores these three fields. |

“Custom location layout” and “Personal palette” let users keep personal choices for a specific profile. Group icon rules remain shared.

```http
gektusclashx-apply: managed
gektusclashx-view: type:list; sort:delay; layout:tight; icon:icon; card:shrink
gektusclashx-palette: color:#AECC8B; variant:tonalSpot; pure-black:false
gektusclashx-settings: minimize-on-exit:true; close-connections:true
```

### `gektusclashx-service-name`

Service name on Home and in Android notifications. Send ASCII as plain text. For non-ASCII names and emoji, use `base64:` followed by single-line Base64 of UTF-8. The new name and logo headers decode only explicitly prefixed values.

```http
gektusclashx-service-name: Gektus VPN
```

### `gektusclashx-service-logo-url` and `profile-logo`

Home and the Android TV profile picker use the service logo. The client checks `gektusclashx-service-logo-url` first, then its legacy name `gektusclashx-servicelogo`. If no dedicated logo is set, it uses `profile-logo`. Phone and desktop profile avatars stay unchanged.

Provide a direct link to a PNG, WebP, or SVG file up to 5 MiB. Animated WebP and APNG logos follow the loop settings in the file. When the app or system reduces motion, only the first frame is shown. Choose a first frame that shows the complete logo on its own.

```http
profile-logo: https://example.com/logo.png
```

Use the following header for a dedicated GektusClashX logo.

```http
gektusclashx-service-logo-url: https://cdn.jsdelivr.net/gh/homarr-labs/dashboard-icons/svg/remnawave.svg
```

### `gektusclashx-branding`

| Parameter | Values | Default |
| --- | --- | --- |
| `shape` | `squircle`, `circle`, `rounded`, `slanted` | `squircle` |
| `direction` | `row` (name beside the logo), `column` (name below) | `column` |
| `name-style` | `normal`, `slanted` | `normal` |

Logo shape and name slant are independent. Missing or unknown parameters use the defaults.

```http
gektusclashx-branding: direction:row; shape:squircle; name-style:slanted
```

### `gektusclashx-background`

Settings and profile management always use the theme surface without this image.

Sets a custom background image for the application. Provide a direct link to an image. Optionally append a comma and a transparency (visibility) value from 1 to 100 (higher = more visible image; omit it for the default dimmed look).

**Image recommendations:**

- Format: PNG, JPG, or WebP
- Resolution: 1920x1080 or higher for desktop, 1080x1920 for mobile
- File size: Keep under 2MB for better performance
- Content: Use images with subtle patterns or gradients; avoid too bright or busy images
- Contrast: Ensure good readability of text over the background

Usage:

```http
gektusclashx-background: https://example.com/background.jpg
# with transparency (1-100, higher = more visible background):
gektusclashx-background: https://example.com/background.jpg,30
```

### `gektusclashx-settings`

Requires `gektusclashx-apply`. Set only the options you need using `true` or `false`. In `managed` mode only explicitly supplied switches are locked. Other switches keep personal values. The global provider settings override disables this header for all subscriptions, including `once` imports.

| Parameter | Legacy token | Action |
| --- | --- | --- |
| `minimize-on-exit` | `minimize` | Minimize to the tray on close |
| `auto-launch` | `autorun` | Launch the app at login |
| `silent-launch` | `shadowstart` | Launch minimized |
| `auto-run` | `autostart` | Start the VPN when the app launches |
| `auto-check-update` | `autoupdate` | Check for app updates |
| `open-logs` | `openlogs` | Enable core logs |
| `close-connections` | `closeconnections` | Close connections when switching proxies or modes |

The legacy comma-separated list sets all seven options. With at least one recognized token, omitted options turn off. Empty or completely unknown lists are ignored. New desktop installations minimize to the tray on close by default.

On Android, automatic update checks are enabled by default unless the provider manages this setting. An available update is downloaded from GitHub Releases inside the app. The client verifies its SHA-256, package version, and signing certificate before opening the Android system installer.

On Windows and Linux, the update prompt downloads the matching GitHub Release asset for the current operating system and CPU architecture. On Linux it also distinguishes between AppImage, DEB, and RPM packages.

```http
gektusclashx-settings: minimize-on-exit:true; auto-launch:false; auto-run:true
```

### `gektusclashx-github-proxy`

Base HTTPS proxy URL for GitHub access. The client appends the complete source URL in the format used by `gh-proxy`. It applies to the app's own update checks and downloads, APKs, checksums, and Zashboard. URLs inside the YAML configuration are left unchanged.

Usage:

```http
gektusclashx-github-proxy: https://proxy.example.com/gh-proxy/TOKEN
```

### `gektusclashx-global-mode`

Setting this to `false` hides mode switching in Locations, the tray and widgets.
If global mode is active, the app returns to rule mode. Switching is available by default.

Usage:

```http
gektusclashx-global-mode: false
```

### `gektusclashx-show-config`

The current configuration is hidden by default. Send the following response header to show a read-only YAML page with search in Settings for this profile. Omitting the header or sending `false` hides it again. This controls UI visibility only. The YAML may contain credentials.

```http
gektusclashx-show-config: true
```

### `gektusclashx-palette`

Requires `gektusclashx-apply`. Set `color` to `#RRGGBB` and `pure-black` to `true` or `false`. Missing or invalid parameters inherit personal values. Theme brightness and text size remain independent.

Supported values of `variant` include `tonalSpot`, `fidelity`, `monochrome`, `neutral`, `vibrant`, `expressive`, `content`, `rainbow`, `fruitSalad`.

```http
gektusclashx-palette: color:#AECC8B; variant:tonalSpot; pure-black:false
```

Default theme colors:

| HEX | Color |
| :---: | --- |
| `795548` | Brown |
| `AECC8B` | Light green — default |
| `FFFF00` | Yellow |
| `BBC9CC` | Light blue grey |
| `ABD397` | Light green |
| `D8C0C3` | Light pink |
| `665390` | Deep purple |

### `gektusclashx-android-secure`

Forces `mixed-port: 0` on Android devices only, even when a port (e.g. 7890) is active in the config.

Usage:

```http
gektusclashx-android-secure: true
```

### `gektusclashx-new-domain`

Both `new-domain` and `fallback` take an ASCII host only. Omit the scheme, port, path, query and fragment. Use Punycode for internationalized names.

Subscription domain migration. If the value differs from the current host of the profile link, on the next update the client automatically replaces the host in the subscription URL with the given one (path and query are preserved). Useful for moving the subscription page to a new domain without users reinstalling the profile.

Usage:

```http
gektusclashx-new-domain: new.example.com
```

### `gektusclashx-fallback`

Optional fallback domain used when a request to the profile's primary URL fails. The client replaces only the domain for that request, preserving the original scheme, path, token, and query parameters. The primary profile URL remains unchanged. A fallback learned from an earlier successful response is retained when the fallback endpoint omits this header.

Usage:

```http
gektusclashx-fallback: fallback.example.com
```

### `gektusclashx-buy-plan-url`

In Android expiry notifications, Renew opens this HTTP(S) link. If the link is missing or invalid, Support opens `support-url`. With neither link, the notification has no action.

URL for renewals or plan selection on lifetime subscriptions. The action
appears when a link is available. The `gektusclashx-buy-traffic-url` action can
take its place when traffic is low.

Usage:

```http
gektusclashx-buy-plan-url: https://example.com/pay
```

### `gektusclashx-buy-traffic-url`

Extra traffic purchase URL. This action replaces renewal when the subscription
has not expired and less than 10% of the traffic limit remains.

Usage:

```http
gektusclashx-buy-traffic-url: https://example.com/buy-traffic
```

### `gektusclashx-notifications-url`

Selects a shared public HTTPS feed for the active subscription. The build must allow the exact subscription origin and feed URL pair. Requires a verified direct subscription response. See the [sample GektusNotify feed](../test/fixtures/notify/latest.json).

```http
gektusclashx-notifications-url: https://notify.example.org/v1/latest.json
```

For GitHub Actions builds, open **Settings → Secrets and variables → Actions → Variables** and create a repository variable named `GEKTUS_NOTIFY_SOURCES`. The following value matches the sample header above.

```text
https://sub.example.org|https://notify.example.org/v1/latest.json
```

Use the HTTPS origin of the subscription server without a path or trailing slash on the left and the exact shared feed URL on the right. Separate multiple pairs with `;`. Both addresses ship in the app, so use only public values without tokens. The app skips feed requests when the variable is unset. Rebuild the app after changing the variable.

When composing a post in the bot, follow the [Android notification guidelines](https://developer.android.com/design/ui/mobile/guides/home-screen/notifications).
Aim for a `title` of up to 30 characters and put the key information in the first 40 characters of `message`. Android already shows the app name.
Expanding the notification reveals more text. The notification center shows the full message.
The format still accepts up to 120 and 4000 characters respectively.

### `gektusclashx-news-url`

RSS 2.0, Atom or JSON Feed 1/1.1 URL. The Home card opens the latest
article. “All news” opens the feed. TV supports remote control navigation.
Omit the header to hide the card. Example URL: `https://rss.example.org/`.

Cards include the cover image, title and first sentence after the heading.
The image sits beside the text on wide screens and above it on narrow screens.
Publication dates appear in the feed list and full post. The feed page shows the
source name and avatar, with its username and a Subscribe action for Telegram.
Trailing hashtags are hidden while reading but remain available for filtering.
The article shows a rounded cover before the body text. Emoji use the bundled Twemoji font.
A self-hosted RSSHub, RSS-Bridge or any reachable feed server can be used. Feeds refresh every
15 minutes while displayed and can be refreshed manually from the list. Cached
posts appear before network requests, with expired data refreshed in the background.
A skeleton appears only when there is no cached feed. Posts remain available
offline, isolated by feed URL. Up to 100 entries from a
response of at most 2 MB are shown; this is not a full Telegram archive. HTML is
rendered as native widgets without JavaScript or embedded video players.

### `gektusclashx-news-tag`

Optional post filter, for example `GektusClashX`.
Home and "All news" then show only posts containing `#GektusClashX` in their text
or feed categories/tags. Matching is case-insensitive, with or without a leading
`#` in the header. Omit the header to show all posts. No matches shows an empty state.

### `gektusclashx-channel-url`

Service channel URL. Adds a "Channel" action to the Links card on Home.

### `gektusclashx-status-url`

Server status page URL. Adds a "Server status" action.

### `gektusclashx-terms-url`

Terms of service URL. Adds a "Terms of service" action.

### `gektusclashx-privacy-url`

Privacy policy URL. Adds a "Privacy policy" action.

The Links card is hidden when none of these headers are present.

Usage:

```http
gektusclashx-channel-url: https://t.me/example
gektusclashx-status-url: https://status.example.com
gektusclashx-terms-url: https://example.com/terms
gektusclashx-privacy-url: https://example.com/privacy
```

## YAML keys in the config

These keys are set directly in the subscription's YAML config (in the `proxy-groups` section), not in HTTP response headers.

### `gektusclashx-override` (inside the GLOBAL group)

Set inside the `GLOBAL` proxy-group. With `gektusclashx-override: true` the client uses this group's proxy list and order as a "curated GLOBAL": in Global mode the Proxies screen shows only the `GLOBAL` group with exactly these entries in this order, and the service groups (used by rule mode) are hidden. Without the flag the behavior is unchanged — `GLOBAL` is auto-built by the core from all groups.

Usage:

```yaml
proxy-groups:
  - name: GLOBAL
    gektusclashx-override: true
    type: select
    proxies:
      - 🎲 Any available
      - 🔓 No VPN
      - 🌍 Main VPN
      - 🇩🇪 Germany
      - 🇫🇮 Finland
```

### `serverDescription` (on an individual proxy)

An entry in the main YAML `proxies` list can set `serverDescription: "For video and streaming"`. This text appears below the location name instead of the protocol type (for example, `Vless`). Empty descriptions fall back to the protocol type. The existing `server-description` alias remains supported; a nonempty `serverDescription` takes precedence. The `description` field is not used for individual servers.

### `description` (on any proxy-group)

A custom subtitle for the group on the Proxies screen. By default the group's type (Selector/URLTest/Fallback…) or the currently selected node is shown under its name; setting `description` displays the given text instead. Handy for clearer labels on nested groups.

Usage:

```yaml
proxy-groups:
  - name: 🌍 Main VPN
    type: select
    description: Auto-pick the best location
    proxies:
      - 🇩🇪 Germany
      - 🇫🇮 Finland
```

## Configuration settings override

By default, the following configuration parameters received from the subscription are **not overridden** by the client:

- `allow-lan` - Allow LAN connections
- `ipv6` - Enable IPv6 support
- `find-process-mode` - Process search mode
- `tun-stack` - TUN mode network stack
- `mixed-port` - Mixed port for HTTP/SOCKS proxy

**Client-side override:** Users can enable "Override provider settings" or "Override network settings" in Application Settings to apply their local configuration instead of subscription settings. This is useful when you need custom network settings.

## Application usage

### Linux

⚠️ Before use, ensure the following dependencies are installed:

```bash
 sudo apt-get install libayatana-appindicator3-dev
 sudo apt-get install libkeybinder-3.0-dev
```

### Android

The following actions are supported:

```bash
 com.gektus.clashx.action.START

 com.gektus.clashx.action.STOP

 com.gektus.clashx.action.CHANGE
```
