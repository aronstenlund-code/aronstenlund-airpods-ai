## T80 delning till EarMind på next (D353), simulator, inte enhet: grön

```
T80 (simulator, inte enhet), delning till EarMind (D353), x-earmind-test=1

Avsnitt:
OK  Första starten till Start: 9 s
OK  Gammal delning (över 24 h) och halv delning (över 1 h) tas bort när appen tittar: 24 s
OK  Delning från Safari med appen stängd: appen öppnas inte, fältet har sidan sedan: 117 s
OK  Skriven ospelad text, delning i bakgrunden, döda appen: texten under Senaste: 101 s

Fynd:
(inga)

Log:
```

Detaljer:
```
T80 (simulator, inte enhet), delning till EarMind (D353), x-earmind-test=1
TAP Fortsätt
T80 plant: ok /Users/runner/Library/Developer/CoreSimulator/Devices/8060E8D6-ADAF-40E7-B4A5-AB3667C76B6F/data/Containers/Shared/AppGroup/0364462C-BF18-4EB5-A59C-4FA5482F0CB2/ShareInbox
T80 the inbox after the app looked: left: new-half
SCREEN t80-01-gammal-delning at   50.7 s — Start after the old shares
SCREEN t80-02-safari-stangd at   72.0 s — Safari with https://example.com
TAP Safari More
TAP Safari Page Menu
TAP Safari More
TAP Safari More › Share
SCREEN t80-03-delningsblad-stangd at  131.1 s — The share sheet
TAP EarMind
SCREEN t80-04-tillagg-stangd at  138.7 s — The extension
T80 the extension says: It's in EarMind. Open the app and tap Play in AirPods.
T80 inboxes after the share (stangd): 1 inboxes; Shared/AppGroup/0364462C-BF18-4EB5-A59C-4FA5482F0CB2/ShareInbox: 1 folders, 1 item.json;
T80 EarMind's state after the share (app closed): 1
T80 the field after opening: This domain is for use in documentation examples without needing permission. This is not a service; avoid relying on it for testing and monitoring purposes.
T80 inboxes after EarMind opened (stangd): 1 inboxes; Shared/AppGroup/0364462C-BF18-4EB5-A59C-4FA5482F0CB2/ShareInbox: 0 folders, 0 item.json;
SCREEN t80-05-stangd-oppnad at  169.5 s — EarMind opened after the share
SCREEN t80-06-safari-bakgrund at  195.4 s — Safari with https://example.org
TAP Safari More
TAP Safari More › Share
SCREEN t80-07-delningsblad-bakgrund at  217.8 s — The share sheet
TAP EarMind
SCREEN t80-08-tillagg-bakgrund at  224.1 s — The extension
T80 the extension says: It's in EarMind. Open the app and tap Play in AirPods.
T80 inboxes after the share (bakgrund): 1 inboxes; Shared/AppGroup/0364462C-BF18-4EB5-A59C-4FA5482F0CB2/ShareInbox: 1 folders, 1 item.json;
T80 EarMind's state after the share (in the background): 3
T80 the field after coming back: This domain is for use in documentation examples without needing permission. This is not a service; avoid relying on it for testing and monitoring purposes.; say.share.replaced true
T80 inboxes after EarMind came back (bakgrund): 1 inboxes; Shared/AppGroup/0364462C-BF18-4EB5-A59C-4FA5482F0CB2/ShareInbox: 0 folders, 0 item.json;
SCREEN t80-09-bakgrund-tillbaka at  248.7 s — EarMind back after the share, the written text replaced
  texts: Prov | Vad vill du höra i örat? | Länken läses av EarMinds server. | Fota | Skriv åt mig | Spela i AirPods | Nu, en gång |  ·  |  ·  | Gratis |  ·  | Lägg till fler | Senaste | Ospelad text T80 651267… | Kom förberedd till provet | Fota ditt material. EarMind gör frågor och svar, eller läser upp texten, i dina AirPods. | Spela in själv | Helt gratis | Skriv frågor och svar och läs in dem med din röst. | Prov från din skola | Öppna länk
  buttons: Mer | Inställningar | Rensa texten | Klistra in | Fota | Skriv åt mig | Spela i AirPods | Röst, Adam | Ändra | Lägg till fler | Ospelad text T80 651267…, inte spelad än | Nytt prov | Spela in själv – helt gratis | Spela in själv, Helt gratis, Skriv frågor och svar och läs in dem med din röst. | Prov från din skola | Öppna länk
T80 after the kill, under Senaste: Ospelad text T80 651267…, inte spelad än
SCREEN t80-10-efter-dodad at  270.9 s — EarMind after it was killed: Senaste
  texts: Prov | Vad vill du höra i örat? | Fota | Skriv åt mig | Spela in | Din egen röst, gratis. | Bifoga en video | Ljudet spelas i dina AirPods. | Fil eller länk | Pdf, Word, bilder eller en webbsida. | Senaste | Ospelad text T80 651267… | Kom förberedd till provet | Fota ditt material. EarMind gör frågor och svar, eller läser upp texten, i dina AirPods. | Spela in själv | Helt gratis | Skriv frågor och svar och läs in dem med din röst. | Prov från din skola | Öppna länk
  buttons: Mer | Inställningar | Klistra in | Fota | Skriv åt mig | Spela in, Din egen röst, gratis. | Bifoga en video, Ljudet spelas i dina AirPods. | Fil eller länk, Pdf, Word, bilder eller en webbsida. | Ospelad text T80 651267…, inte spelad än | Nytt prov | Spela in själv – helt gratis | Spela in själv, Helt gratis, Skriv frågor och svar och läs in dem med din röst. | Prov från din skola | Öppna länk
```

Inkorgen före och efter:
```
total 0
drwxr-xr-x  5 runner  staff  160 Dec 19 03:32 .
drwxr-xr-x@ 5 runner  staff  160 Dec 19 03:32 ..
drwxr-xr-x  2 runner  staff   64 Dec 19 03:32 2647E7D3-C90E-4749-9FDE-4C108E7D8D4B
drwxr-xr-x  2 runner  staff   64 Dec 19 01:32 9173A58F-64DB-4777-B519-55A39AC2FF7A
drwxr-xr-x  3 runner  staff   96 Dec 19 03:32 CA59F074-83C6-439D-AC74-DBAB0738E60C
total 0
drwxr-xr-x  3 runner  staff   96 Dec 19 03:32 .
drwxr-xr-x@ 5 runner  staff  160 Dec 19 03:32 ..
drwxr-xr-x  2 runner  staff   64 Dec 19 03:32 2647E7D3-C90E-4749-9FDE-4C108E7D8D4B
```

Appens och tilläggets logg (delning):
```
Filtering the log data using "subsystem == "se.earmind.app" OR process == "LumenShare""
2026-12-19 03:31:51.507 I  Lumen[29496:14999] [se.earmind.app:repetition] Share: nothing waits (0 folders, 0 finished, 0 too old, newest none, 0 swept)
2026-12-19 03:31:53.070 I  Lumen[29496:14999] [se.earmind.app:repetition] Share: nothing waits (0 folders, 0 finished, 0 too old, newest none, 0 swept)
2026-12-19 03:32:10.935 I  Lumen[30721:1562a] [se.earmind.app:repetition] Share: nothing waits (1 folders, 0 finished, 0 too old, newest none, 2 swept)
2026-12-19 03:32:12.793 I  Lumen[30721:1562a] [se.earmind.app:repetition] Share: nothing waits (1 folders, 0 finished, 0 too old, newest none, 0 swept)
2026-12-19 03:33:47.025 Df LumenShare[32837:16e12] [com.apple.extensionkit:default] Extension `/Users/runner/Library/Developer/CoreSimulator/Devices/8060E8D6-ADAF-40E7-B4A5-AB3667C76B6F/data/Containers/Bundle/Application/98ACDB20-BC74-4A33-96FE-167A4A7D968C/Lu
2026-12-19 03:33:47.027 Df LumenShare[32837:16e12] [com.apple.PlugInKit:lifecycle] Hello, I'm launching as euid = 501, uid = 501, (persona not available)
2026-12-19 03:33:47.031 I  LumenShare[32837:16e12] [com.apple.PlugInKit:lifecycle] setting extensionPointPlatform: 7
2026-12-19 03:33:47.036 Df LumenShare[32837:16e12] [com.apple.xpc:connection] [0x102bb80d0] activating connection: mach=true listener=false peer=false name=com.apple.lsd.mapdb
2026-12-19 03:33:47.039 I  LumenShare[32837:16e12] [com.apple.launchservices:db] LaunchServices database schema version: 20971544
2026-12-19 03:33:47.043 Df LumenShare[32837:16e12] [com.apple.xpc:connection] [0x102bb3ba0] activating connection: mach=true listener=false peer=false name=com.apple.cfprefsd.daemon
2026-12-19 03:33:47.046 I  LumenShare[32837:16e12] [com.apple.PlugInKit:subsystems] Bootstrapping; Preferred localizations: (
2026-12-19 03:33:47.046 Df LumenShare[32837:16e12] [com.apple.runningboard:connection] Initializing connection
2026-12-19 03:33:47.046 Df LumenShare[32837:16e12] [com.apple.runningboard:process] Removing all cached process handles
2026-12-19 03:33:47.046 Df LumenShare[32837:16e14] [com.apple.runningboard:connection] Sending handshake request attempt #1 to server
2026-12-19 03:33:47.046 Df LumenShare[32837:16e14] [com.apple.runningboard:connection] Creating connection to com.apple.runningboard
2026-12-19 03:33:47.046 Df LumenShare[32837:16e14] [com.apple.xpc:connection] [0x102bbd180] activating connection: mach=true listener=false peer=false name=com.apple.runningboard
2026-12-19 03:33:47.048 Df LumenShare[32837:16e14] [com.apple.runningboard:connection] Handshake succeeded
2026-12-19 03:33:47.048 Df LumenShare[32837:16e14] [com.apple.runningboard:connection] Identity resolved as xpcservice<se.earmind.app.share([app<com.apple.mobilesafari((null))>:31247])>{vt hash: 0}{definition:se.earmind.app.share[extension][client]}
2026-12-19 03:33:47.049 I  LumenShare[32837:16e12] [com.apple.PlugInKit:subsystems] Bootstrapping; external subsystem [NSViewService_PKSubsystem] not present, skipping
2026-12-19 03:33:47.049 I  LumenShare[32837:16e12] [com.apple.PlugInKit:subsystems] Bootstrapping; external subsystem [UIKit_PKSubsystem] initializing
2026-12-19 03:33:47.049 Df LumenShare[32837:16e12] [com.apple.PlugInKit:lifecycle] Bootstrapping; Bootstrap complete. Ready for handshake from host.
2026-12-19 03:33:47.051 A  LumenShare[32837:16e15] (CoreFoundation) Loading Preferences From User Session CFPrefsD
2026-12-19 03:33:47.051 Df LumenShare[32837:16e12] (libMobileGestalt.dylib) No persisted cache on this platform.
2026-12-19 03:33:47.054 Df LumenShare[32837:16e16] [com.apple.BoardServices:XPCErrors] [C:1] Alloc com.apple.frontboard.systemappservices
2026-12-19 03:33:47.056 Df LumenShare[32837:16e14] [com.apple.UIKit:BackgroundTask] Creating new assertion because there is no existing background assertion.
2026-12-19 03:33:47.056 Df LumenShare[32837:16e16] [com.apple.xpc:connection] [0x103110500] activating connection: mach=false listener=false peer=false name=(anonymous)
2026-12-19 03:33:47.056 Df LumenShare[32837:16e14] [com.apple.UIKit:BackgroundTask] Creating new background assertion
2026-12-19 03:33:47.056 Df LumenShare[32837:16e14] [com.apple.UIKit:BackgroundTask] Created new background assertion <BKSProcessAssertion: 0x102bc19f0>
2026-12-19 03:33:47.057 I  LumenShare[32837:16e14] [com.apple.runningboard:assertion] Acquiring assertion: <RBSAssertionDescriptor| "Shared Background Assertion 0 for se.earmind.app.share" ID:(null) target:32837>
2026-12-19 03:33:47.057 Df LumenShare[32837:16e14] [com.apple.UIKit:BackgroundTask] Incrementing reference count for background assertion <BKSProcessAssertion: 0x102bc19f0>
2026-12-19 03:33:47.063 Df LumenShare[32837:16e14] [com.apple.UIKit:BackgroundTask] Created background task <_UIBackgroundTaskInfo: 0x1030652c0>: taskID = 1, taskName = Launch Background Task for Coalescing, creationTime = 1325 (elapsed = 0).
2026-12-19 03:33:47.064 Df LumenShare[32837:16e14] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UIApplicationSceneKeyboardSettings on FBSSceneSettings
2026-12-19 03:33:47.068 Df LumenShare[32837:16e14] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneOcclusionSettings> on FBSSceneSettings
2026-12-19 03:33:47.069 Df LumenShare[32837:16e14] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneInterfaceProtectionSettings> on FBSSceneSettings
2026-12-19 03:33:47.070 Df LumenShare[32837:16e14] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneLayoutPreferencesHostSettingsExtension on FBSSceneSettings
2026-12-19 03:33:47.071 Df LumenShare[32837:16e14] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneSafeAreaSettingsExtension on FBSSceneSettings
2026-12-19 03:33:47.071 Df LumenShare[32837:16e14] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneLayoutPreferenceClientSettingsExtension on FBSSceneClientSettings
2026-12-19 03:33:47.072 Df LumenShare[32837:16e14] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UIHomeAffordanceHostSceneSettings> on FBSSceneSettings
2026-12-19 03:33:47.072 Df LumenShare[32837:16e14] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISystemShellSceneHostingEnvironmentSettings on FBSSceneSettings
2026-12-19 03:33:47.073 Df LumenShare[32837:16e14] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneRenderingEnvironmentSettings on FBSSceneSettings
2026-12-19 03:33:47.074 Df LumenShare[32837:16e14] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneRenderingEnvironmentClientSettings> on FBSSceneClientSettings
2026-12-19 03:33:47.074 Df LumenShare[32837:16e14] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneTransitioningHostSettings> on FBSSceneSettings
2026-12-19 03:33:47.075 Df LumenShare[32837:16e14] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneFocusSystemSettings> on FBSSceneSettings
2026-12-19 03:33:47.076 Df LumenShare[32837:16e14] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneOrientationSettingsExtension on FBSSceneSettings
2026-12-19 03:33:47.076 Df LumenShare[32837:16e14] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneOrientationClientSettingsExtension on FBSSceneClientSettings
2026-12-19 03:33:47.076 Df LumenShare[32837:16e14] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneWindowingControlClientSettings on FBSSceneClientSettings
2026-12-19 03:33:47.077 Df LumenShare[32837:16e14] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneHostingContentSizePreferenceClientSettings> on FBSSceneClientSettings
2026-12-19 03:33:47.077 Df LumenShare[32837:16e14] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneHostingTraitCollectionPropagationSettings on FBSSceneSettings
2026-12-19 03:33:47.078 Df LumenShare[32837:16e14] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneHostingSheetPresentationSettings> on FBSSceneSettings
2026-12-19 03:33:47.079 Df LumenShare[32837:16e14] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneHostingSheetPresentationClientSettings> on FBSSceneClientSettings
2026-12-19 03:33:47.079 Df LumenShare[32837:16e14] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneHostingEventDeferringSettings> on FBSSceneSettings
2026-12-19 03:33:47.080 Df LumenShare[32837:16e14] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <UIKit__UITypedKeyValueSceneSettings> on FBSSceneSettings
2026-12-19 03:33:47.080 Df LumenShare[32837:16e14] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <UIKit__UITypedKeyValueSceneSettings> on FBSSceneClientSettings
2026-12-19 03:33:47.080 Df LumenShare[32837:16e14] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneHostingViewControllerPreferencePropagationClientSettings> on FBSSceneClientSettings
2026-12-19 03:33:47.081 Df LumenShare[32837:16e14] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneZoomTransitionSettings> on FBSSceneSettings
2026-12-19 03:33:47.087 Df LumenShare[32837:16e12] [com.apple.UIKit:Application] Deactivation reason added: 10; deactivation reasons: 0 -> 1024; animating application lifecycle event: 0
2026-12-19 03:33:47.092 Df LumenShare[32837:16e12] [com.apple.BoardServices:Injection] activating monitor for service com.apple.frontboard.open
2026-12-19 03:33:47.092 Df LumenShare[32837:16e12] [com.apple.BoardServices:Injection] activating monitor for service com.apple.frontboard.workspace-service
2026-12-19 03:33:47.093 Df LumenShare[32837:16e12] [com.apple.FrontBoard:Common] FBSWorkspace registering source: com.apple.frontboard.systemappservices
2026-12-19 03:33:47.094 Df LumenShare[32837:16e12] [com.apple.FrontBoard:Common] FBSWorkspace connected to endpoint : <BSServiceConnectionEndpoint: 0x1030a53c0; target: com.apple.frontboard.systemappservices; service: com.apple.frontboard.workspace-service>
2026-12-19 03:33:47.095 Df LumenShare[32837:16e12] [com.apple.FrontBoard:Common] <FBSWorkspaceScenesClient:0x103098b40 com.apple.frontboard.systemappservices> attempting immediate handshake from activate
2026-12-19 03:33:47.095 Df LumenShare[32837:16e12] [com.apple.FrontBoard:Common] <FBSWorkspaceScenesClient:0x103098b40 com.apple.frontboard.systemappservices> sent handshake
2026-12-19 03:33:47.095 Df LumenShare[32837:16e12] [com.apple.runningboard:general] Added observer for process assertions expiration warning: <_RBSExpirationWarningClient: 0x1030a5900>
2026-12-19 03:33:47.102 Df LumenShare[32837:16e12] [com.apple.UIKit:UIScreen] Evaluated capturing state as 0 on <UIScreen: 0x103110780> for initial
2026-12-19 03:33:47.102 Df LumenShare[32837:16e12] [com.apple.UIKit:UIScreen] Evaluated capturing state as 0 on <UIScreen: 0x103110780> for CADisplay KVO
2026-12-19 03:33:47.104 Df LumenShare[32837:16e12] [com.apple.Accessibility:AXSupportCommon] Read CategoryName: per-app = 1, category name = (null)
2026-12-19 03:33:47.104 Df LumenShare[32837:16e12] [com.apple.Accessibility:AXSupportCommon] Read CategoryName: per-app = 0, category name = (null)
2026-12-19 03:33:48.011 I  LumenShare[32837:16e12] [com.apple.Accessibility:AXCommon] AX Start server
2026-12-19 03:33:48.012 I  LumenShare[32837:16e12] [com.apple.Accessibility:AXCommon] AX Begin loading server
2026-12-19 03:33:48.021 A  LumenShare[32837:16e14] (CoreFoundation) Updating Key-Value Observers Of Preferences
2026-12-19 03:33:48.035 I  LumenShare[32837:16e12] [com.apple.Accessibility:AXAppAccessibility] Started AXRuntime server. SystemApp=0
2026-12-19 03:33:48.036 Df LumenShare[32837:16e12] [com.apple.dt.xctest:Default] Registering for test daemon availability notify post.
2026-12-19 03:33:48.036 Df LumenShare[32837:16e12] [com.apple.dt.xctest:Default] notify_get_state check indicated test daemon not ready.
2026-12-19 03:33:48.036 Df LumenShare[32837:16e12] [com.apple.dt.xctest:Default] notify_get_state check indicated test daemon not ready.
2026-12-19 03:33:48.037 Df LumenShare[32837:16e12] [com.apple.dt.xctest:Default] notify_get_state check indicated test daemon not ready.
2026-12-19 03:33:48.038 Df LumenShare[32837:16e12] [com.apple.UIKit:Application] Deactivation reason removed: 10; deactivation reasons: 1024 -> 0; animating application lifecycle event: 0
2026-12-19 03:33:48.040 Df LumenShare[32837:16e12] [com.apple.UIKit:EventBus] Event Timing Profile for Touch: not found, path="/System/Library/EventTimingProfiles/Sim.Touch.plist"
2026-12-19 03:33:48.040 Df LumenShare[32837:16e12] [com.apple.UIKit:EventBus] Event Timing Profile for Pencil: not found, path="/System/Library/EventTimingProfiles/Sim.Pencil.plist"
2026-12-19 03:33:48.041 Df LumenShare[32837:16e12] [com.apple.UIKit:UpdateScheduler] Selected display: name=LCD (PurpleMain), id=1
2026-12-19 03:33:48.041 Df LumenShare[32837:16e12] [com.apple.xpc:connection] [0x103110000] activating connection: mach=false listener=true peer=false name=se.earmind.app.share
2026-12-19 03:33:48.096 Df LumenShare[32837:16e17] [com.apple.UIKit:BackgroundTask] Ending background task with UIBackgroundTaskIdentifier: 1
2026-12-19 03:33:48.192 Df LumenShare[32837:16e17] [com.apple.UIKit:BackgroundTask] Ending task with identifier 1 and description: <_UIBackgroundTaskInfo: 0x1030652c0>: taskID = 1, taskName = Launch Background Task for Coalescing, creationTime = 1325 (elapsed 
2026-12-19 03:33:48.192 Df LumenShare[32837:16e17] [com.apple.UIKit:BackgroundTask] Decrementing reference count for assertion <BKSProcessAssertion: 0x102bc19f0> (used by background task with identifier 1: <_UIBackgroundTaskInfo: 0x1030652c0>: taskID = 1, task
2026-12-19 03:33:48.192 Df LumenShare[32837:16e17] [com.apple.UIKit:BackgroundTask] Will invalidate assertion: <BKSProcessAssertion: 0x102bc19f0> for task identifier: 1
2026-12-19 03:33:48.338 Df LumenShare[32837:16e15] [com.apple.xpc:connection] [0x103258000] activating connection: mach=false listener=false peer=true name=se.earmind.app.share.peer[31247].0x103258000
2026-12-19 03:33:48.338 I  LumenShare[32837:16e12] [com.apple.Accessibility:AXAppAccessibility] Loading settings loader: (system: 0)
2026-12-19 03:33:48.339 I  LumenShare[32837:16e15] [com.apple.PlugInKit:lifecycle] se.earmind.app.share: will be managed by runningboard
2026-12-19 03:33:48.339 Df LumenShare[32837:16e15] [com.apple.PlugInKit:lifecycle] [u 68753484-DE3C-460C-AAAE-D88545C3BC42] [(null)((null))] Prepare received as euid = 501, uid = 501, (persona not available)
2026-12-19 03:33:48.341 Df LumenShare[32837:16e15] [com.apple.PlugInKit:lifecycle] [u A15FB3EA-A85A-42DA-BB28-2B377DF76AD6] [se.earmind.app.share(1.0.0)] Set sole personality.
2026-12-19 03:33:48.342 Df LumenShare[32837:16e15] [com.apple.extensionkit:NSExtension] Class EXGetExtensionClass(void) returning EXConcreteExtension
2026-12-19 03:33:48.344 Df LumenShare[32837:16e15] [com.apple.PlugInKit:lifecycle] [u A15FB3EA-A85A-42DA-BB28-2B377DF76AD6] [se.earmind.app.share(1.0.0)] Begin using received as euid = 501, uid = 501, (persona not available)
2026-12-19 03:33:48.344 Df LumenShare[32837:16e16] [com.apple.xpc:connection] [0x103110b40] readying connection: mach=true listener=true peer=false name=se.earmind.app.share.viewservice
2026-12-19 03:33:48.344 Df LumenShare[32837:16e16] [com.apple.UIKit:ViewServiceSessionManager] Starting connection listener with name se.earmind.app.share.viewservice
2026-12-19 03:33:48.346 Df LumenShare[32837:16e16] [com.apple.FrontBoard:ProcessWorkspace] This process will acquire finish-task workspace self-assertions.
2026-12-19 03:33:48.347 Df LumenShare[32837:16e15] [com.apple.FrontBoard:Common] no previous workspace connections state - initializing
2026-12-19 03:33:48.347 Df LumenShare[32837:16e16] [com.apple.FrontBoard:ProcessWorkspace] Registering Source for 32837 : <FBWorkspaceEventDispatcherSource: 0x103027d80>
2026-12-19 03:33:48.347 Df LumenShare[32837:16e16] [com.apple.FrontBoard:ProcessWorkspace] [xpcservice<se.earmind.app.share>:32837] Registering event dispatcher at init
2026-12-19 03:33:48.347 Df LumenShare[32837:16e16] [com.apple.FrontBoard:ProcessWorkspace] Created <FBWorkspace: 0x1030990e0; <FBApplicationProcess: 0x103258180; xpcservice<se.earmind.app.share>:32837(v1020D)>>
2026-12-19 03:33:48.348 Df LumenShare[32837:16e16] [com.apple.FrontBoard:Process] Bootstrapping xpcservice<se.earmind.app.share>
2026-12-19 03:33:48.348 Df LumenShare[32837:16e16] [com.apple.FrontBoard:Process] [xpcservice<se.earmind.app.share>:32837] Bootstrap success!
2026-12-19 03:33:48.350 Df LumenShare[32837:16e16] [com.apple.runningboard:connection] Creating side-channel connection to com.apple.runningboard
2026-12-19 03:33:48.350 Df LumenShare[32837:16e16] [com.apple.xpc:connection] [0x1031112c0] activating connection: mach=true listener=false peer=false name=com.apple.runningboard
2026-12-19 03:33:48.352 Df LumenShare[32837:16e16] [com.apple.runningboard:process] Hit the server for a process handle 635f95500008045 that resolved to: [xpcservice<se.earmind.app.share([app<com.apple.mobilesafari((null))>:31247])>{vt hash: 0}{definition:se.e
2026-12-19 03:33:48.352 Df LumenShare[32837:16e16] [com.apple.FrontBoard:SceneExtension] Realizing settings extension FBSSceneSettingsCore on FBSSceneSettings
2026-12-19 03:33:48.353 Df LumenShare[32837:16e16] [com.apple.FrontBoard:ProcessWorkspace] [xpcservice<se.earmind.app.share>:32837] Skipping workspace endpoint injector.
2026-12-19 03:33:48.353 Df LumenShare[32837:16e15] [com.apple.FrontBoard:Process] [xpcservice<se.earmind.app.share>:32837] Connection to remote process established!
2026-12-19 03:33:48.353 Df LumenShare[32837:16e16] [com.apple.runningboard:process] Starting death monitoring for handle [xpcservice<se.earmind.app.share([app<com.apple.mobilesafari((null))>:31247])>{vt hash: 0}{definition:se.earmind.app.share[extension][clien
2026-12-19 03:33:48.353 I  LumenShare[32837:16e16] [com.apple.runningboard:process] Subscribing to death of process 32837
2026-12-19 03:33:48.354 Df LumenShare[32837:16e16] [com.apple.runningboard:monitor] Updating configuration of monitor M32837-1
2026-12-19 03:33:48.355 Df LumenShare[32837:16e16] [com.apple.BoardServices:Bootstrap] initializing view-service domain com.apple.uikit.viewservice
2026-12-19 03:33:48.355 Df LumenShare[32837:16e16] [com.apple.xpc:connection] [0x103110b40] activating connection: mach=true listener=true peer=false name=se.earmind.app.share.viewservice
2026-12-19 03:33:48.356 Df LumenShare[32837:16e16] [com.apple.extensionkit:NSExtension] Class EXGetExtensionContextVendorClass(void) returning EXConcreteExtensionContextVendor
2026-12-19 03:33:48.356 Df LumenShare[32837:16e16] [com.apple.xpc:connection] [0x103111400] activating connection: mach=true listener=true peer=false name=se.earmind.app.share.apple-extension-service
2026-12-19 03:33:48.357 Df LumenShare[32837:16e16] [com.apple.extensionkit:NSExtension] Scheduling launchd after initial event
2026-12-19 03:33:48.360 Df LumenShare[32837:16e62] [com.apple.xpc:connection] [0x103258480] activating connection: mach=false listener=false peer=true name=se.earmind.app.share.apple-extension-service.peer[31247].0x103258480
2026-12-19 03:33:48.363 A  LumenShare[32837:16e62] (ExtensionFoundation) beginning extension request
2026-12-19 03:33:48.363 Df LumenShare[32837:16e62] [com.apple.extensionkit:NSExtension] Class EXGetExtensionContextInternalClass(void) returning EXExtensionContextImplementation
2026-12-19 03:33:48.364 Df LumenShare[32837:16e62] [com.apple.extensionkit:NSExtension] in _willPerformHostCallback: block ( UUID: E01405CF-C1ED-46B1-A087-F041CAD1731D error: (null) )
2026-12-19 03:33:48.398 A  LumenShare[32837:16e14] (RunningBoardServices) didChangeInheritances
```
