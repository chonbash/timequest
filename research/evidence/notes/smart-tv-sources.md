# Source notes — Workstream E (Smart TV)

**Access date:** 2026-11-30
**Purpose:** verbatim excerpts behind the load-bearing claims in `08-smart-tv-feasibility.md`.
Excerpts were read in a real browser session; non-English pages are quoted in the original with a
translation note.

---

## EVD-400 — Samsung Product API index

URL: https://developer.samsung.com/smarttv/develop/api-references/samsung-product-api-references.html

> "The Samsung Product API extends the capabilities of your application beyond those provided by the
> Tizen TV Web Device API."
> Table 1 lists 20 APIs: WebApi, AdInfo, AppCommon, ASFService, AvInfo, AVPlay, AVPlayStore, Billing,
> Microphone, Network, Pms, Preview, ProductInfo, Sso, SystemInfo, TvInfo, VoiceInteraction, WidgetData,
> ObjectDetection, PoseEstimation.
> "TvInfo — You can manage the TV settings."

Reading: no app-lifecycle, no parental control, no usage reporting, no per-user data in the index.

## EVD-401 — Tizen Application API (the decisive page)

URL: https://developer.samsung.com/smarttv/develop/api-references/tizen-web-device-api-references/application-api.html

> `ApplicationManager.kill` — "Kills an application with the specified application context ID."
> "Privilege level: partner  Privilege: http://tizen.org/privilege/appmanager.kill"

> `getAppsUsageInfo` — "The method gets the most frequently or recently used applications statistics…"
> "Privilege level: public  Privilege: http://tizen.org/privilege/apphistory.read
> Remark : This method is available only on mobile devices. An attempt to call this method on other
> profile will result in throwing NotSupportedError exception."

> `ApplicationUsage`: `appId`, `totalCount` ("total number of times the application was in the
> foreground"), `totalDuration` ("total time of application usage in seconds"), `lastTime`.

> `getAppsInfo` / `getAppInfo` — "Privilege level: public  Privilege: http://tizen.org/privilege/application.info"

> `launchAppControl(ApplicationControl …)` — documented; no privilege line is printed in the reference.

Reading: enumeration is public; **kill is partner-only**; **duration statistics do not exist on TV**;
launch is documented for an on-device app.

## EVD-403 / EVD-404 — webOS

URL: https://webostv.developer.lge.com/develop/references/application-manager
> "Service URI - luna://com.webos.applicationManager… The Application Manager provides the `launch`
> method to launch a specified application."
> Methods table: `launch`, `getAppLoadStatus`. (No `close`.)

URL: https://webosose.org/docs/reference/ls2-api/com-webos-service-applicationmanager
> `close` — "**Don't use this API in TV and signage. The API is deprecated in the platforms.**"
> `closeByAppId` — "**Available only in developer mode (devmode)**"

## EVD-405 / EVD-406 — LG native parental controls

URL: https://lg.com/ca_en/support/product-support/troubleshoot/help-library/cs-CT20098005-1399376138525
> "**Application Locks** - The app lock feature enables you to restrict the usage of specific apps…
> The lock function is not immediately available for the currently running application."
> "**Input Locks** - You can lock or unlock the Inputs."
> Path: "All Settings → General → Safety → Application Lock" (webOS 5.0+).

URL: https://lg.com/ca_en/support/product-support/troubleshoot/help-library/cs-CT52001643-1437129808411OLT
> "**Lock Apps** … **Lock does not immediately apply to the app currently running.**"
> Path: "All Settings → General → System → Safety → Application Locks".
> "Select [Enable] to open the window where you can set a password… The default password is in the user manual."

## EVD-412 / EVD-413 / EVD-414 — Google TV

URL: https://support.google.com/families/answer/10491112?hl=en
> "**Set a downtime and daily limits:** You can choose a downtime and daily time limit for your child on
> Google TV. **You can only set these limits on Google TV and can't set them through Family Link.**"
> "**Monitor app activity:** You can monitor your child's app activity with Family Link."
> "**Add and manage apps:** … You can block and unblock apps for your child through Family Link."
> "Important: A kids profile may not be available in some regions or on some Google TV devices."
> "To monitor parental controls, use Family Link. Not all of Family Link's parental controls are available
> for a kids profile."

URL: https://support.google.com/googletv/answer/10070481?hl=en
> "Set a daily screen time limit … Choose how many hours your kid can watch TV each day. You can set
> limits in intervals of 15 minutes, up to 8 hours."

URL: https://support.google.com/googletv/answer/15330528?hl=en
> "With profile lock, you need a PIN to access your profile's content on Google TV and when switching profiles."
> "With device lock, you need a PIN to access content on the TV and when switching inputs." (basic TV mode)

## EVD-415 / EVD-416 / EVD-417 — Android

URL: https://developer.android.com/reference/android/app/usage/UsageStatsManager
> "Most methods on this API require the permission android.permission.PACKAGE_USAGE_STATS. However,
> declaring the permission implies intention to use the API and the user of the device still needs to
> grant permission through the Settings application. See Settings.ACTION_USAGE_ACCESS_SETTINGS."

URL: https://developer.android.com/reference/android/media/tv/TvInputManager
> Public methods: `getBlockedRatings()`, `isParentalControlsEnabled()`, `isRatingBlocked()`,
> `getInputState()`, `getTvInputInfo()`, `getTvInputList()`, `registerCallback()`, `unregisterCallback()`,
> `updateTvInputInfo()`. No setter for blocked ratings is exposed.

URL: https://developer.android.com/reference/android/app/ActivityManager
> `killBackgroundProcesses` — "Have the system immediately kill all **background** processes associated
> with the given package."

## EVD-419 — Apple TV Restrictions

URL: https://support.apple.com/guide/tv/atvbbaf126df/tvos (served as ru-ru locale; translated)
> "На Apple TV 4K можно настроить родительский контроль — ограничения на устройстве…"
> "Включите ограничения и введите код-пароль из 4 цифр."
> "**Примечание. Ограничения могут не применяться к приложениям, загруженным из App Store.** Чтобы
> ограничить доступ к контенту не из приложения Apple TV, необходимо задать ограничения для каждого из
> приложений отдельно в самом приложении…"
> (EN: "Restrictions may not apply to apps you download from the App Store. To restrict content outside
> of the Apple TV app, adjust the settings for the individual apps…")

## EVD-421 / EVD-422 / EVD-423 — Apple platform facts

URL: https://developer.apple.com/documentation/familycontrols
> "Framework — Family Controls — Authorize your app to provide parental controls on a device.
> iOS 15.0+  iPadOS 15.0+  Mac Catalyst 15.0+"  (no tvOS)

URL: https://support.apple.com/guide/deployment/dep80a981/web
> "Use the App Lock payload to specify a single app for use on a device. This payload forces the selected
> app to open on the device and prevents the use of other apps."
> "Supported operating systems and channels: iOS, iPadOS, Shared iPad device, tvOS."
> "Supported enrollment methods: Automated Device Enrollment."

URL: https://github.com/apple/device-management/blob/release/mdm/profiles/com.apple.applicationaccess.yaml
> `tvOS: introduced: '9.0'` … `allowAppInstallation:` `tvOS: introduced: n/a`

## Home Assistant (EVD-407…411)

- webostv: "The media player … launch a specific app installed on your LG TV" via `select_source`;
  `source_list` example contains apps and `HDMI 1`; requires "LG Connect Apps"; ports 3000/3001.
- webostv.command: "send a generic command… open an app or call a specific endpoint… full list of known
  endpoints is available in the aiowebostv endpoints reference" (third party).
- samsungtv: "Some older models also expose the installed applications through the WebSocket, in which
  case the source list is adjusted accordingly"; "Samsung Smart TVs do not allow WebSocket connections
  across different subnets or VLANs".
- androidtv: titled "Android Debug Bridge"; requires ADB debugging enabled.
- apple_tv: "This entity will display the active app and playback controls"; apps launched via
  `media_player.select_source` or deep links.

## Deliberate non-claims

- No claim that SmartThings can launch TV apps (EVD-426 fetch was a client-rendered shell; community
  reports are UNOFFICIAL and were not promoted).
- No claim about SSDP/DIAL being a supported control surface; DIAL was not used as evidence.
- No claim that any TV supports per-user viewing time — none of the five platforms documents it.
