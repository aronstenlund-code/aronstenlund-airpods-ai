## T80 delning till EarMind på next (D353), simulator, inte enhet: grön

```
T80 (simulator, inte enhet), delning till EarMind (D353), x-earmind-test=1

Avsnitt:
OK  Första starten till Start: 22 s
OK  Gammal delning (över 24 h) och halv delning (över 1 h) tas bort när appen tittar: 26 s
OK  Delning från Safari med appen stängd: appen öppnas inte, fältet har sidan sedan: 104 s
OK  Skriven ospelad text, delning i bakgrunden, döda appen: texten under Senaste: 204 s
OK  Två texter med samma första mening: "Fotosyntesen" och "Fotosyntesen 2" under Senaste (D367): 194 s

Fynd:
(inga)

Log:
```

Detaljer:
```
T80 (simulator, inte enhet), delning till EarMind (D353), x-earmind-test=1
TAP Fortsätt
T80 plant: ok /Users/runner/Library/Developer/CoreSimulator/Devices/8060E8D6-ADAF-40E7-B4A5-AB3667C76B6F/data/Containers/Shared/AppGroup/FB1532B7-822B-4E51-AC4B-F7787CCB3A51/ShareInbox
T80 the inbox after the app looked: left: new-half
SCREEN t80-01-gammal-delning at   78.1 s — Start after the old shares
SCREEN t80-02-safari-stangd at   97.8 s — Safari with https://example.com
TAP Safari More
TAP Safari More › Share
SCREEN t80-03-delningsblad-stangd at  136.1 s — The share sheet
TAP EarMind
SCREEN t80-04-tillagg-stangd at  146.0 s — The extension
T80 the extension says: It's in EarMind. Open the app and tap Play in AirPods.
T80 inboxes after the share (stangd): 1 inboxes; Shared/AppGroup/FB1532B7-822B-4E51-AC4B-F7787CCB3A51/ShareInbox: 1 folders, 1 item.json;
T80 EarMind's state after the share (app closed): 1
T80 the field after opening: This domain is for use in documentation examples without needing permission. This is not a service; avoid relying on it for testing and monitoring purposes.
T80 inboxes after EarMind opened (stangd): 1 inboxes; Shared/AppGroup/FB1532B7-822B-4E51-AC4B-F7787CCB3A51/ShareInbox: 0 folders, 0 item.json;
SCREEN t80-05-stangd-oppnad at  182.8 s — EarMind opened after the share
SCREEN t80-06-safari-bakgrund at  212.6 s — Safari with https://example.org
TAP Safari More
TAP Safari More › Share
SCREEN t80-07-delningsblad-bakgrund at  235.1 s — The share sheet
TAP EarMind
SCREEN t80-08-tillagg-bakgrund at  239.7 s — The extension
T80 the extension says: It's in EarMind. Open the app and tap Play in AirPods.
T80 inboxes after the share (bakgrund): 1 inboxes; Shared/AppGroup/FB1532B7-822B-4E51-AC4B-F7787CCB3A51/ShareInbox: 1 folders, 1 item.json;
T80 EarMind's state after the share (in the background): 3
T80 the field after coming back: This domain is for use in documentation examples without needing permission. This is not a service; avoid relying on it for testing and monitoring purposes.; say.share.replaced true
T80 inboxes after EarMind came back (bakgrund): 1 inboxes; Shared/AppGroup/FB1532B7-822B-4E51-AC4B-F7787CCB3A51/ShareInbox: 0 folders, 0 item.json;
SCREEN t80-09-bakgrund-tillbaka at  328.6 s — EarMind back after the share, the written text replaced
  buttons: Mer | Inställningar | Rensa texten | Klistra in | Fota | Skriv åt mig | Spela i AirPods | Röst, Adam | Ändra | Lägg till en text till | Ospelad text T80 220070…, inte spelad än | Nytt prov | Prov från din skola | Öppna länk
T80 after the kill, under Senaste: Ospelad text T80 220070…, inte spelad än
SCREEN t80-10-efter-dodad at  387.2 s — EarMind after it was killed: Senaste
  buttons: Mer | Inställningar | Klistra in | Fota | Skriv åt mig | Fler sätt, Fil, länk, inspelning eller video. | Ospelad text T80 220070…, inte spelad än | Nytt prov | Prov från din skola | Öppna länk
SCREEN t80-11-safari-lika-1 at  415.6 s — Safari with https://example.com/?lika-1
TAP Safari More
TAP Safari More › Share
SCREEN t80-12-delningsblad-lika-1 at  442.9 s — The share sheet
TAP EarMind
SCREEN t80-13-tillagg-lika-1 at  449.0 s — The extension
T80 the extension says: It's in EarMind. Open the app and tap Play in AirPods.
T80 inboxes after the share (lika-1): 1 inboxes; Shared/AppGroup/FB1532B7-822B-4E51-AC4B-F7787CCB3A51/ShareInbox: 1 folders, 1 item.json;
SCREEN t80-14-safari-lika-2 at  516.9 s — Safari with https://example.com/?lika-2
TAP Safari More
TAP Safari More › Share
SCREEN t80-15-delningsblad-lika-2 at  538.2 s — The share sheet
TAP It's in EarMind. Open the app and tap Play in AirPods.
SCREEN t80-16-tillagg-lika-2 at  543.1 s — The extension
T80 the extension says: It's in EarMind. Open the app and tap Play in AirPods.
T80 inboxes after the share (lika-2): 1 inboxes; Shared/AppGroup/FB1532B7-822B-4E51-AC4B-F7787CCB3A51/ShareInbox: 1 folders, 1 item.json;
T80 labels with Fotosyntesen under Senaste: Fotosyntesen || Fotosyntesen 2 || Fotosyntesen. Syre blir…, inte spelad än || Fotosyntesen. Växter gö…, inte spelad än
SCREEN t80-17-lika-rubriker at  581.4 s — Senaste with two texts that begin alike
  buttons: Mer | Inställningar | Klistra in | Fota | Skriv åt mig | Fler sätt, Fil, länk, inspelning eller video. | Fotosyntesen. Växter gö…, inte spelad än | Fotosyntesen. Syre blir…, inte spelad än | Ospelad text T80 220070…, inte spelad än | Nytt prov | Prov från din skola | Öppna länk
```

Inkorgen före och efter:
```
total 0
drwxr-xr-x  5 runner  staff  160 Dec 25 17:32 .
drwxr-xr-x@ 5 runner  staff  160 Dec 25 17:32 ..
drwxr-xr-x  2 runner  staff   64 Dec 25 15:32 162093C4-6C59-4122-BBAB-4BA8F98308A9
drwxr-xr-x  3 runner  staff   96 Dec 25 17:32 5364B510-E102-4ADC-90FC-5B7F2ED3C72E
drwxr-xr-x  2 runner  staff   64 Dec 25 17:32 E7370F3D-742A-4222-9E4F-D3BC255FA161
total 0
drwxr-xr-x  3 runner  staff   96 Dec 25 17:32 .
drwxr-xr-x@ 5 runner  staff  160 Dec 25 17:32 ..
drwxr-xr-x  2 runner  staff   64 Dec 25 17:32 E7370F3D-742A-4222-9E4F-D3BC255FA161
```

Appens och tilläggets logg (delning):
```
Filtering the log data using "subsystem == "se.earmind.app" OR process == "LumenShare""
2026-12-25 17:31:51.466 I  Lumen[15980:ca50] [se.earmind.app:repetition] Share: nothing waits (0 folders, 0 finished, 0 too old, newest none, 0 swept)
2026-12-25 17:31:53.229 I  Lumen[15980:ca50] [se.earmind.app:repetition] Share: nothing waits (0 folders, 0 finished, 0 too old, newest none, 0 swept)
2026-12-25 17:32:31.277 I  Lumen[17478:d8be] [se.earmind.app:repetition] Share: nothing waits (1 folders, 0 finished, 0 too old, newest none, 2 swept)
2026-12-25 17:32:34.032 I  Lumen[17478:d8be] [se.earmind.app:repetition] Share: nothing waits (1 folders, 0 finished, 0 too old, newest none, 0 swept)
2026-12-25 17:33:42.384 Df LumenShare[18180:e3f0] [com.apple.extensionkit:default] Extension `/Users/runner/Library/Developer/CoreSimulator/Devices/8060E8D6-ADAF-40E7-B4A5-AB3667C76B6F/data/Containers/Bundle/Application/9BEF05B2-90CC-4999-BB4D-11A10E3022AF/Lum
2026-12-25 17:33:42.385 Df LumenShare[18180:e3f0] [com.apple.PlugInKit:lifecycle] Hello, I'm launching as euid = 501, uid = 501, (persona not available)
2026-12-25 17:33:42.387 I  LumenShare[18180:e3f0] [com.apple.PlugInKit:lifecycle] setting extensionPointPlatform: 7
2026-12-25 17:33:42.392 Df LumenShare[18180:e3f0] [com.apple.xpc:connection] [0x100fa7830] activating connection: mach=true listener=false peer=false name=com.apple.lsd.mapdb
2026-12-25 17:33:42.395 I  LumenShare[18180:e3f0] [com.apple.launchservices:db] LaunchServices database schema version: 20971544
2026-12-25 17:33:42.402 Df LumenShare[18180:e3f0] [com.apple.xpc:connection] [0x100faa410] activating connection: mach=true listener=false peer=false name=com.apple.cfprefsd.daemon
2026-12-25 17:33:42.408 I  LumenShare[18180:e3f0] [com.apple.PlugInKit:subsystems] Bootstrapping; Preferred localizations: (
2026-12-25 17:33:42.408 Df LumenShare[18180:e3f0] [com.apple.runningboard:connection] Initializing connection
2026-12-25 17:33:42.409 Df LumenShare[18180:e3f0] [com.apple.runningboard:process] Removing all cached process handles
2026-12-25 17:33:42.409 Df LumenShare[18180:e3f2] [com.apple.runningboard:connection] Sending handshake request attempt #1 to server
2026-12-25 17:33:42.409 Df LumenShare[18180:e3f2] [com.apple.runningboard:connection] Creating connection to com.apple.runningboard
2026-12-25 17:33:42.409 Df LumenShare[18180:e3f2] [com.apple.xpc:connection] [0x100fabb50] activating connection: mach=true listener=false peer=false name=com.apple.runningboard
2026-12-25 17:33:42.411 Df LumenShare[18180:e3f2] [com.apple.runningboard:connection] Handshake succeeded
2026-12-25 17:33:42.411 Df LumenShare[18180:e3f2] [com.apple.runningboard:connection] Identity resolved as xpcservice<se.earmind.app.share([app<com.apple.mobilesafari((null))>:17652])>{vt hash: 0}{definition:se.earmind.app.share[extension][client]}
2026-12-25 17:33:42.412 I  LumenShare[18180:e3f0] [com.apple.PlugInKit:subsystems] Bootstrapping; external subsystem [NSViewService_PKSubsystem] not present, skipping
2026-12-25 17:33:42.412 I  LumenShare[18180:e3f0] [com.apple.PlugInKit:subsystems] Bootstrapping; external subsystem [UIKit_PKSubsystem] initializing
2026-12-25 17:33:42.412 Df LumenShare[18180:e3f0] [com.apple.PlugInKit:lifecycle] Bootstrapping; Bootstrap complete. Ready for handshake from host.
2026-12-25 17:33:42.414 Df LumenShare[18180:e3f0] (libMobileGestalt.dylib) No persisted cache on this platform.
2026-12-25 17:33:42.416 Df LumenShare[18180:e3f3] [com.apple.BoardServices:XPCErrors] [C:1] Alloc com.apple.frontboard.systemappservices
2026-12-25 17:33:42.418 Df LumenShare[18180:e3f2] [com.apple.UIKit:BackgroundTask] Creating new assertion because there is no existing background assertion.
2026-12-25 17:33:42.419 Df LumenShare[18180:e3f2] [com.apple.UIKit:BackgroundTask] Creating new background assertion
2026-12-25 17:33:42.419 Df LumenShare[18180:e3f3] [com.apple.xpc:connection] [0x101510140] activating connection: mach=false listener=false peer=false name=(anonymous)
2026-12-25 17:33:42.419 Df LumenShare[18180:e3f2] [com.apple.UIKit:BackgroundTask] Created new background assertion <BKSProcessAssertion: 0x100fb8dd0>
2026-12-25 17:33:42.416 A  LumenShare[18180:e3f4] (CoreFoundation) Loading Preferences From User Session CFPrefsD
2026-12-25 17:33:42.421 I  LumenShare[18180:e3f2] [com.apple.runningboard:assertion] Acquiring assertion: <RBSAssertionDescriptor| "Shared Background Assertion 0 for se.earmind.app.share" ID:(null) target:18180>
2026-12-25 17:33:42.425 Df LumenShare[18180:e3f2] [com.apple.UIKit:BackgroundTask] Incrementing reference count for background assertion <BKSProcessAssertion: 0x100fb8dd0>
2026-12-25 17:33:42.425 Df LumenShare[18180:e3f2] [com.apple.UIKit:BackgroundTask] Created background task <_UIBackgroundTaskInfo: 0x1014692c0>: taskID = 1, taskName = Launch Background Task for Coalescing, creationTime = 1008 (elapsed = 0).
2026-12-25 17:33:42.425 Df LumenShare[18180:e3f2] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UIApplicationSceneKeyboardSettings on FBSSceneSettings
2026-12-25 17:33:42.437 Df LumenShare[18180:e3f2] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneOcclusionSettings> on FBSSceneSettings
2026-12-25 17:33:42.437 Df LumenShare[18180:e3f2] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneInterfaceProtectionSettings> on FBSSceneSettings
2026-12-25 17:33:42.438 Df LumenShare[18180:e3f2] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneLayoutPreferencesHostSettingsExtension on FBSSceneSettings
2026-12-25 17:33:42.438 Df LumenShare[18180:e3f2] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneSafeAreaSettingsExtension on FBSSceneSettings
2026-12-25 17:33:42.441 Df LumenShare[18180:e3f2] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneLayoutPreferenceClientSettingsExtension on FBSSceneClientSettings
2026-12-25 17:33:42.442 Df LumenShare[18180:e3f2] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UIHomeAffordanceHostSceneSettings> on FBSSceneSettings
2026-12-25 17:33:42.443 Df LumenShare[18180:e3f2] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISystemShellSceneHostingEnvironmentSettings on FBSSceneSettings
2026-12-25 17:33:42.443 Df LumenShare[18180:e3f2] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneRenderingEnvironmentSettings on FBSSceneSettings
2026-12-25 17:33:42.444 Df LumenShare[18180:e3f2] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneRenderingEnvironmentClientSettings> on FBSSceneClientSettings
2026-12-25 17:33:42.445 Df LumenShare[18180:e3f2] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneTransitioningHostSettings> on FBSSceneSettings
2026-12-25 17:33:42.445 Df LumenShare[18180:e3f2] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneFocusSystemSettings> on FBSSceneSettings
2026-12-25 17:33:42.446 Df LumenShare[18180:e3f2] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneOrientationSettingsExtension on FBSSceneSettings
2026-12-25 17:33:42.446 Df LumenShare[18180:e3f2] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneOrientationClientSettingsExtension on FBSSceneClientSettings
2026-12-25 17:33:42.446 Df LumenShare[18180:e3f2] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneWindowingControlClientSettings on FBSSceneClientSettings
2026-12-25 17:33:42.447 Df LumenShare[18180:e3f2] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneHostingContentSizePreferenceClientSettings> on FBSSceneClientSettings
2026-12-25 17:33:42.447 Df LumenShare[18180:e3f2] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneHostingTraitCollectionPropagationSettings on FBSSceneSettings
2026-12-25 17:33:42.447 Df LumenShare[18180:e3f0] [com.apple.UIKit:Application] Deactivation reason added: 10; deactivation reasons: 0 -> 1024; animating application lifecycle event: 0
2026-12-25 17:33:42.449 Df LumenShare[18180:e3f0] [com.apple.BoardServices:Injection] activating monitor for service com.apple.frontboard.open
2026-12-25 17:33:42.449 Df LumenShare[18180:e3f2] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneHostingSheetPresentationSettings> on FBSSceneSettings
2026-12-25 17:33:42.450 Df LumenShare[18180:e3f2] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneHostingSheetPresentationClientSettings> on FBSSceneClientSettings
2026-12-25 17:33:42.450 Df LumenShare[18180:e3f0] [com.apple.BoardServices:Injection] activating monitor for service com.apple.frontboard.workspace-service
2026-12-25 17:33:42.450 Df LumenShare[18180:e3f2] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneHostingEventDeferringSettings> on FBSSceneSettings
2026-12-25 17:33:42.451 Df LumenShare[18180:e3f0] [com.apple.FrontBoard:Common] FBSWorkspace registering source: com.apple.frontboard.systemappservices
2026-12-25 17:33:42.451 Df LumenShare[18180:e3f2] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <UIKit__UITypedKeyValueSceneSettings> on FBSSceneSettings
2026-12-25 17:33:42.451 Df LumenShare[18180:e3f2] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <UIKit__UITypedKeyValueSceneSettings> on FBSSceneClientSettings
2026-12-25 17:33:42.452 Df LumenShare[18180:e3f0] [com.apple.FrontBoard:Common] FBSWorkspace connected to endpoint : <BSServiceConnectionEndpoint: 0x1014a9e80; target: com.apple.frontboard.systemappservices; service: com.apple.frontboard.workspace-service>
2026-12-25 17:33:42.452 Df LumenShare[18180:e3f2] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneHostingViewControllerPreferencePropagationClientSettings> on FBSSceneClientSettings
2026-12-25 17:33:42.452 Df LumenShare[18180:e3f0] [com.apple.FrontBoard:Common] <FBSWorkspaceScenesClient:0x1014a0aa0 com.apple.frontboard.systemappservices> attempting immediate handshake from activate
2026-12-25 17:33:42.452 Df LumenShare[18180:e3f0] [com.apple.FrontBoard:Common] <FBSWorkspaceScenesClient:0x1014a0aa0 com.apple.frontboard.systemappservices> sent handshake
2026-12-25 17:33:42.453 Df LumenShare[18180:e3f0] [com.apple.runningboard:general] Added observer for process assertions expiration warning: <_RBSExpirationWarningClient: 0x1014aa360>
2026-12-25 17:33:42.453 Df LumenShare[18180:e3f2] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneZoomTransitionSettings> on FBSSceneSettings
2026-12-25 17:33:42.457 Df LumenShare[18180:e3f0] [com.apple.UIKit:UIScreen] Evaluated capturing state as 0 on <UIScreen: 0x101510780> for initial
2026-12-25 17:33:42.458 Df LumenShare[18180:e3f0] [com.apple.UIKit:UIScreen] Evaluated capturing state as 0 on <UIScreen: 0x101510780> for CADisplay KVO
2026-12-25 17:33:42.461 Df LumenShare[18180:e3f0] [com.apple.Accessibility:AXSupportCommon] Read CategoryName: per-app = 1, category name = (null)
2026-12-25 17:33:42.468 Df LumenShare[18180:e3f0] [com.apple.Accessibility:AXSupportCommon] Read CategoryName: per-app = 0, category name = (null)
2026-12-25 17:33:43.442 Df LumenShare[18180:e3f2] [com.apple.UIKit:BackgroundTask] Ending background task with UIBackgroundTaskIdentifier: 1
2026-12-25 17:33:43.442 Df LumenShare[18180:e3f2] [com.apple.UIKit:BackgroundTask] Ending task with identifier 1 and description: <_UIBackgroundTaskInfo: 0x1014692c0>: taskID = 1, taskName = Launch Background Task for Coalescing, creationTime = 1008 (elapsed =
2026-12-25 17:33:43.442 Df LumenShare[18180:e3f2] [com.apple.UIKit:BackgroundTask] Decrementing reference count for assertion <BKSProcessAssertion: 0x100fb8dd0> (used by background task with identifier 1: <_UIBackgroundTaskInfo: 0x1014692c0>: taskID = 1, taskN
2026-12-25 17:33:43.442 Df LumenShare[18180:e3f2] [com.apple.UIKit:BackgroundTask] Will invalidate assertion: <BKSProcessAssertion: 0x100fb8dd0> for task identifier: 1
2026-12-25 17:33:43.578 I  LumenShare[18180:e3f0] [com.apple.Accessibility:AXCommon] AX Start server
2026-12-25 17:33:43.578 I  LumenShare[18180:e3f0] [com.apple.Accessibility:AXCommon] AX Begin loading server
2026-12-25 17:33:43.602 A  LumenShare[18180:e3f2] (CoreFoundation) Updating Key-Value Observers Of Preferences
2026-12-25 17:33:43.612 I  LumenShare[18180:e3f0] [com.apple.Accessibility:AXAppAccessibility] Started AXRuntime server. SystemApp=0
2026-12-25 17:33:43.613 Df LumenShare[18180:e3f0] [com.apple.dt.xctest:Default] Registering for test daemon availability notify post.
2026-12-25 17:33:43.614 Df LumenShare[18180:e3f0] [com.apple.dt.xctest:Default] notify_get_state check indicated test daemon not ready.
2026-12-25 17:33:43.614 Df LumenShare[18180:e3f0] [com.apple.dt.xctest:Default] notify_get_state check indicated test daemon not ready.
2026-12-25 17:33:43.615 Df LumenShare[18180:e3f0] [com.apple.dt.xctest:Default] notify_get_state check indicated test daemon not ready.
2026-12-25 17:33:43.617 Df LumenShare[18180:e3f0] [com.apple.UIKit:Application] Deactivation reason removed: 10; deactivation reasons: 1024 -> 0; animating application lifecycle event: 0
2026-12-25 17:33:43.620 Df LumenShare[18180:e3f0] [com.apple.UIKit:EventBus] Event Timing Profile for Touch: not found, path="/System/Library/EventTimingProfiles/Sim.Touch.plist"
2026-12-25 17:33:43.621 Df LumenShare[18180:e3f0] [com.apple.UIKit:EventBus] Event Timing Profile for Pencil: not found, path="/System/Library/EventTimingProfiles/Sim.Pencil.plist"
2026-12-25 17:33:43.621 Df LumenShare[18180:e3f0] [com.apple.UIKit:UpdateScheduler] Selected display: name=LCD (PurpleMain), id=1
2026-12-25 17:33:43.621 Df LumenShare[18180:e3f0] [com.apple.xpc:connection] [0x101510000] activating connection: mach=false listener=true peer=false name=se.earmind.app.share
2026-12-25 17:33:43.978 Df LumenShare[18180:e3f6] [com.apple.xpc:connection] [0x1016a4000] activating connection: mach=false listener=false peer=true name=se.earmind.app.share.peer[17652].0x1016a4000
2026-12-25 17:33:43.978 I  LumenShare[18180:e3f0] [com.apple.Accessibility:AXAppAccessibility] Loading settings loader: (system: 0)
2026-12-25 17:33:43.979 I  LumenShare[18180:e3f2] [com.apple.PlugInKit:lifecycle] se.earmind.app.share: will be managed by runningboard
2026-12-25 17:33:43.979 Df LumenShare[18180:e3f2] [com.apple.PlugInKit:lifecycle] [u 163C3BCB-8BC6-4FF7-B7D4-624D1838AA89] [(null)((null))] Prepare received as euid = 501, uid = 501, (persona not available)
2026-12-25 17:33:43.979 Df LumenShare[18180:e3f2] [com.apple.PlugInKit:lifecycle] [u 3DDB79A3-30FE-4304-A121-A5961A9AFAC1] [se.earmind.app.share(1.0.0)] Set sole personality.
2026-12-25 17:33:43.980 Df LumenShare[18180:e3f2] [com.apple.extensionkit:NSExtension] Class EXGetExtensionClass(void) returning EXConcreteExtension
2026-12-25 17:33:43.982 Df LumenShare[18180:e3f2] [com.apple.PlugInKit:lifecycle] [u 3DDB79A3-30FE-4304-A121-A5961A9AFAC1] [se.earmind.app.share(1.0.0)] Begin using received as euid = 501, uid = 501, (persona not available)
2026-12-25 17:33:43.982 Df LumenShare[18180:e3f4] [com.apple.xpc:connection] [0x101510b40] readying connection: mach=true listener=true peer=false name=se.earmind.app.share.viewservice
2026-12-25 17:33:43.983 Df LumenShare[18180:e3f4] [com.apple.UIKit:ViewServiceSessionManager] Starting connection listener with name se.earmind.app.share.viewservice
2026-12-25 17:33:43.984 Df LumenShare[18180:e3f4] [com.apple.FrontBoard:ProcessWorkspace] This process will acquire finish-task workspace self-assertions.
2026-12-25 17:33:43.984 Df LumenShare[18180:e3f2] [com.apple.FrontBoard:Common] no previous workspace connections state - initializing
2026-12-25 17:33:43.985 Df LumenShare[18180:e3f4] [com.apple.FrontBoard:ProcessWorkspace] Registering Source for 18180 : <FBWorkspaceEventDispatcherSource: 0x10142a3a0>
2026-12-25 17:33:43.985 Df LumenShare[18180:e3f4] [com.apple.FrontBoard:ProcessWorkspace] [xpcservice<se.earmind.app.share>:18180] Registering event dispatcher at init
2026-12-25 17:33:43.987 Df LumenShare[18180:e3f4] [com.apple.FrontBoard:ProcessWorkspace] Created <FBWorkspace: 0x1014a0fa0; <FBApplicationProcess: 0x1016a4180; xpcservice<se.earmind.app.share>:18180(v8F16)>>
2026-12-25 17:33:43.987 Df LumenShare[18180:e3f4] [com.apple.FrontBoard:Process] Bootstrapping xpcservice<se.earmind.app.share>
2026-12-25 17:33:43.988 Df LumenShare[18180:e3f4] [com.apple.FrontBoard:Process] [xpcservice<se.earmind.app.share>:18180] Bootstrap success!
2026-12-25 17:33:43.988 Df LumenShare[18180:e3f4] [com.apple.runningboard:connection] Creating side-channel connection to com.apple.runningboard
2026-12-25 17:33:43.989 Df LumenShare[18180:e3f4] [com.apple.xpc:connection] [0x1015112c0] activating connection: mach=true listener=false peer=false name=com.apple.runningboard
2026-12-25 17:33:43.990 Df LumenShare[18180:e3f4] [com.apple.runningboard:process] Hit the server for a process handle 1ae8a08300004704 that resolved to: [xpcservice<se.earmind.app.share([app<com.apple.mobilesafari((null))>:17652])>{vt hash: 0}{definition:se.e
2026-12-25 17:33:43.991 Df LumenShare[18180:e3f4] [com.apple.FrontBoard:SceneExtension] Realizing settings extension FBSSceneSettingsCore on FBSSceneSettings
2026-12-25 17:33:43.993 Df LumenShare[18180:e3f4] [com.apple.FrontBoard:ProcessWorkspace] [xpcservice<se.earmind.app.share>:18180] Skipping workspace endpoint injector.
2026-12-25 17:33:43.993 Df LumenShare[18180:e3f6] [com.apple.FrontBoard:Process] [xpcservice<se.earmind.app.share>:18180] Connection to remote process established!
2026-12-25 17:33:43.994 Df LumenShare[18180:e3f4] [com.apple.runningboard:process] Starting death monitoring for handle [xpcservice<se.earmind.app.share([app<com.apple.mobilesafari((null))>:17652])>{vt hash: 0}{definition:se.earmind.app.share[extension][client
2026-12-25 17:33:43.994 I  LumenShare[18180:e3f4] [com.apple.runningboard:process] Subscribing to death of process 18180
2026-12-25 17:33:43.994 Df LumenShare[18180:e3f4] [com.apple.runningboard:monitor] Updating configuration of monitor M18180-1
2026-12-25 17:33:43.995 Df LumenShare[18180:e3f4] [com.apple.BoardServices:Bootstrap] initializing view-service domain com.apple.uikit.viewservice
2026-12-25 17:33:43.995 Df LumenShare[18180:e3f4] [com.apple.xpc:connection] [0x101510b40] activating connection: mach=true listener=true peer=false name=se.earmind.app.share.viewservice
2026-12-25 17:33:43.995 Df LumenShare[18180:e3f4] [com.apple.extensionkit:NSExtension] Class EXGetExtensionContextVendorClass(void) returning EXConcreteExtensionContextVendor
2026-12-25 17:33:43.996 Df LumenShare[18180:e3f4] [com.apple.xpc:connection] [0x101511400] activating connection: mach=true listener=true peer=false name=se.earmind.app.share.apple-extension-service
2026-12-25 17:33:43.996 Df LumenShare[18180:e3f4] [com.apple.extensionkit:NSExtension] Scheduling launchd after initial event
2026-12-25 17:33:43.997 Df LumenShare[18180:e3f3] [com.apple.xpc:connection] [0x1016a4480] activating connection: mach=false listener=false peer=true name=se.earmind.app.share.apple-extension-service.peer[17652].0x1016a4480
2026-12-25 17:33:44.000 A  LumenShare[18180:e3f3] (ExtensionFoundation) beginning extension request
2026-12-25 17:33:44.000 Df LumenShare[18180:e3f3] [com.apple.extensionkit:NSExtension] Class EXGetExtensionContextInternalClass(void) returning EXExtensionContextImplementation
2026-12-25 17:33:44.001 Df LumenShare[18180:e3f3] [com.apple.extensionkit:NSExtension] in _willPerformHostCallback: block ( UUID: F953E0F8-C10D-4D4D-9A64-3852EE1C885B error: (null) )
2026-12-25 17:33:44.024 A  LumenShare[18180:e3f4] (RunningBoardServices) didChangeInheritances
```
