## T80 delning till EarMind på next (D353), simulator, inte enhet: röd

```
T80 (simulator, inte enhet), delning till EarMind (D353), x-earmind-test=1

Avsnitt:
OK  Första starten till Start: 14 s
OK  Gammal delning (över 24 h) och halv delning (över 1 h) tas bort när appen tittar: 20 s
FEL Delning från Safari med appen stängd: appen öppnas inte, fältet har sidan sedan: 155 s
FEL Skriven ospelad text, delning i bakgrunden, döda appen: texten under Senaste: 119 s

Fynd:
- FEL: the field does not have the shared page after EarMind was opened
- FEL: the share did not take the field's place when EarMind came back
- FEL: the written, unplayed text is not under Senaste after the app was killed (D353 (4))

Log:
```

Detaljer:
```
T80 (simulator, inte enhet), delning till EarMind (D353), x-earmind-test=1
TAP Fortsätt
T80 plant: ok /Users/runner/Library/Developer/CoreSimulator/Devices/8060E8D6-ADAF-40E7-B4A5-AB3667C76B6F/data/Containers/Shared/AppGroup/95BFA620-9225-45BD-9E47-FF0B58FD7C7C/ShareInbox
T80 the inbox after the app looked: left: new-half
SCREEN t80-01-gammal-delning at   44.7 s — Start after the old shares
SCREEN t80-02-safari-stangd at   55.9 s — Safari with https://example.com
TAP Safari More
TAP Safari More › Share
SCREEN t80-03-delningsblad-stangd at   99.0 s — The share sheet
TAP EarMind
SCREEN t80-04-tillagg-stangd at  120.3 s — The extension
T80 the extension says: It's in EarMind. Open the app and tap Play in AirPods.
T80 inboxes after the share (stangd): 1 inboxes; Shared/AppGroup/95BFA620-9225-45BD-9E47-FF0B58FD7C7C/ShareInbox: 1 folders, 1 item.json;
T80 EarMind's state after the share (app closed): 1
T80 the field after opening: Skriv eller klistra in dina anteckningar
T80 inboxes after EarMind opened (stangd): 1 inboxes; Shared/AppGroup/95BFA620-9225-45BD-9E47-FF0B58FD7C7C/ShareInbox: 1 folders, 1 item.json;
SCREEN t80-05-stangd-oppnad at  200.7 s — EarMind opened after the share
MISS: the field does not have the shared page after EarMind was opened
SCREEN t80-05-fel-3 at  201.7 s — Section failed: Delning från Safari med appen stängd: appen öppnas inte, fältet har sidan sedan
SCREEN t80-06-safari-bakgrund at  222.9 s — Safari with https://example.org
TAP Safari More
TAP Safari More › Share
SCREEN t80-07-delningsblad-bakgrund at  243.4 s — The share sheet
TAP It's in EarMind. Open the app and tap Play in AirPods.
SCREEN t80-08-tillagg-bakgrund at  247.3 s — The extension
T80 the extension says: It's in EarMind. Open the app and tap Play in AirPods.
T80 inboxes after the share (bakgrund): 1 inboxes; Shared/AppGroup/95BFA620-9225-45BD-9E47-FF0B58FD7C7C/ShareInbox: 1 folders, 1 item.json;
T80 EarMind's state after the share (in the background): 3
T80 the field after coming back: Ospelad text T80 649653. Den skrevs men spelades aldrig.; say.share.replaced false
T80 inboxes after EarMind came back (bakgrund): 1 inboxes; Shared/AppGroup/95BFA620-9225-45BD-9E47-FF0B58FD7C7C/ShareInbox: 1 folders, 1 item.json;
SCREEN t80-09-bakgrund-tillbaka at  301.3 s — EarMind back after the share, the written text replaced
MISS: the share did not take the field's place when EarMind came back
T80 after the kill, under Senaste: (not there)
SCREEN t80-10-efter-dodad at  320.9 s — EarMind after it was killed: Senaste
MISS: the written, unplayed text is not under Senaste after the app was killed (D353 (4))
SCREEN t80-10-fel-4 at  322.2 s — Section failed: Skriven ospelad text, delning i bakgrunden, döda appen: texten under Senaste
```

Inkorgen före och efter:
```
total 0
drwxr-xr-x  5 runner  staff  160 Dec 19 03:04 .
drwxr-xr-x@ 5 runner  staff  160 Dec 19 03:04 ..
drwxr-xr-x  2 runner  staff   64 Dec 19 03:04 6935A2A7-8423-46D4-BCDB-006F9D0D71C8
drwxr-xr-x  2 runner  staff   64 Dec 19 01:04 9F89A8EF-2F90-4E9C-99DC-A35420353FBD
drwxr-xr-x  3 runner  staff   96 Dec 19 03:04 F528B2B7-84AC-4F64-BEBD-4E33BA476B65
total 0
drwxr-xr-x  3 runner  staff   96 Dec 19 03:04 .
drwxr-xr-x@ 5 runner  staff  160 Dec 19 03:04 ..
drwxr-xr-x  2 runner  staff   64 Dec 19 03:04 6935A2A7-8423-46D4-BCDB-006F9D0D71C8
```

Appens och tilläggets logg (delning):
```
Filtering the log data using "subsystem == "se.earmind.app" OR process == "LumenShare""
2026-12-19 03:04:19.966 I  Lumen[15789:c48f] [se.earmind.app:repetition] Share: nothing waits (0 folders, 0 finished, 0 too old, newest none, 0 swept)
2026-12-19 03:04:21.206 I  Lumen[15789:c48f] [se.earmind.app:repetition] Share: nothing waits (0 folders, 0 finished, 0 too old, newest none, 0 swept)
2026-12-19 03:04:45.147 I  Lumen[16642:cf55] [se.earmind.app:repetition] Share: nothing waits (1 folders, 0 finished, 0 too old, newest none, 2 swept)
2026-12-19 03:04:47.186 I  Lumen[16642:cf55] [se.earmind.app:repetition] Share: nothing waits (1 folders, 0 finished, 0 too old, newest none, 0 swept)
2026-12-19 03:05:50.837 Df LumenShare[18863:e762] [com.apple.extensionkit:default] Extension `/Users/runner/Library/Developer/CoreSimulator/Devices/8060E8D6-ADAF-40E7-B4A5-AB3667C76B6F/data/Containers/Bundle/Application/832F0095-EA37-4372-A7F6-879C765F56AA/Lum
2026-12-19 03:05:50.837 Df LumenShare[18863:e762] [com.apple.PlugInKit:lifecycle] Hello, I'm launching as euid = 501, uid = 501, (persona not available)
2026-12-19 03:05:50.838 I  LumenShare[18863:e762] [com.apple.PlugInKit:lifecycle] setting extensionPointPlatform: 7
2026-12-19 03:05:50.841 Df LumenShare[18863:e762] [com.apple.xpc:connection] [0x1050ccd50] activating connection: mach=true listener=false peer=false name=com.apple.lsd.mapdb
2026-12-19 03:05:50.842 I  LumenShare[18863:e762] [com.apple.launchservices:db] LaunchServices database schema version: 20971544
2026-12-19 03:05:50.844 Df LumenShare[18863:e762] [com.apple.xpc:connection] [0x1050d07f0] activating connection: mach=true listener=false peer=false name=com.apple.cfprefsd.daemon
2026-12-19 03:05:50.846 I  LumenShare[18863:e762] [com.apple.PlugInKit:subsystems] Bootstrapping; Preferred localizations: (
2026-12-19 03:05:50.846 Df LumenShare[18863:e762] [com.apple.runningboard:connection] Initializing connection
2026-12-19 03:05:50.847 Df LumenShare[18863:e762] [com.apple.runningboard:process] Removing all cached process handles
2026-12-19 03:05:50.847 Df LumenShare[18863:e766] [com.apple.runningboard:connection] Sending handshake request attempt #1 to server
2026-12-19 03:05:50.847 Df LumenShare[18863:e766] [com.apple.runningboard:connection] Creating connection to com.apple.runningboard
2026-12-19 03:05:50.847 Df LumenShare[18863:e766] [com.apple.xpc:connection] [0x1050d1e50] activating connection: mach=true listener=false peer=false name=com.apple.runningboard
2026-12-19 03:05:50.848 Df LumenShare[18863:e766] [com.apple.runningboard:connection] Handshake succeeded
2026-12-19 03:05:50.848 Df LumenShare[18863:e766] [com.apple.runningboard:connection] Identity resolved as xpcservice<se.earmind.app.share([app<com.apple.mobilesafari((null))>:17409])>{vt hash: 0}{definition:se.earmind.app.share[extension][client]}
2026-12-19 03:05:50.848 I  LumenShare[18863:e762] [com.apple.PlugInKit:subsystems] Bootstrapping; external subsystem [NSViewService_PKSubsystem] not present, skipping
2026-12-19 03:05:50.848 I  LumenShare[18863:e762] [com.apple.PlugInKit:subsystems] Bootstrapping; external subsystem [UIKit_PKSubsystem] initializing
2026-12-19 03:05:50.848 Df LumenShare[18863:e762] [com.apple.PlugInKit:lifecycle] Bootstrapping; Bootstrap complete. Ready for handshake from host.
2026-12-19 03:05:50.850 Df LumenShare[18863:e762] (libMobileGestalt.dylib) No persisted cache on this platform.
2026-12-19 03:05:50.852 Df LumenShare[18863:e766] [com.apple.UIKit:BackgroundTask] Creating new assertion because there is no existing background assertion.
2026-12-19 03:05:50.852 Df LumenShare[18863:e766] [com.apple.UIKit:BackgroundTask] Creating new background assertion
2026-12-19 03:05:50.852 Df LumenShare[18863:e766] [com.apple.UIKit:BackgroundTask] Created new background assertion <BKSProcessAssertion: 0x1050dbfe0>
2026-12-19 03:05:50.852 I  LumenShare[18863:e766] [com.apple.runningboard:assertion] Acquiring assertion: <RBSAssertionDescriptor| "Shared Background Assertion 0 for se.earmind.app.share" ID:(null) target:18863>
2026-12-19 03:05:50.852 A  LumenShare[18863:e768] (CoreFoundation) Loading Preferences From User Session CFPrefsD
2026-12-19 03:05:50.853 Df LumenShare[18863:e766] [com.apple.UIKit:BackgroundTask] Incrementing reference count for background assertion <BKSProcessAssertion: 0x1050dbfe0>
2026-12-19 03:05:50.853 Df LumenShare[18863:e766] [com.apple.UIKit:BackgroundTask] Created background task <_UIBackgroundTaskInfo: 0x105868f80>: taskID = 1, taskName = Launch Background Task for Coalescing, creationTime = 674 (elapsed = 0).
2026-12-19 03:05:50.853 Df LumenShare[18863:e762] [com.apple.BoardServices:XPCErrors] [C:1] Alloc com.apple.frontboard.systemappservices
2026-12-19 03:05:50.853 Df LumenShare[18863:e766] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UIApplicationSceneKeyboardSettings on FBSSceneSettings
2026-12-19 03:05:50.853 Df LumenShare[18863:e762] [com.apple.xpc:connection] [0x105918500] activating connection: mach=false listener=false peer=false name=(anonymous)
2026-12-19 03:05:50.860 Df LumenShare[18863:e766] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneOcclusionSettings> on FBSSceneSettings
2026-12-19 03:05:50.860 Df LumenShare[18863:e766] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneInterfaceProtectionSettings> on FBSSceneSettings
2026-12-19 03:05:50.861 Df LumenShare[18863:e766] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneLayoutPreferencesHostSettingsExtension on FBSSceneSettings
2026-12-19 03:05:50.861 Df LumenShare[18863:e766] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneSafeAreaSettingsExtension on FBSSceneSettings
2026-12-19 03:05:50.861 Df LumenShare[18863:e766] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneLayoutPreferenceClientSettingsExtension on FBSSceneClientSettings
2026-12-19 03:05:50.861 Df LumenShare[18863:e766] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UIHomeAffordanceHostSceneSettings> on FBSSceneSettings
2026-12-19 03:05:50.862 Df LumenShare[18863:e766] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISystemShellSceneHostingEnvironmentSettings on FBSSceneSettings
2026-12-19 03:05:50.862 Df LumenShare[18863:e766] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneRenderingEnvironmentSettings on FBSSceneSettings
2026-12-19 03:05:50.862 Df LumenShare[18863:e766] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneRenderingEnvironmentClientSettings> on FBSSceneClientSettings
2026-12-19 03:05:50.862 Df LumenShare[18863:e766] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneTransitioningHostSettings> on FBSSceneSettings
2026-12-19 03:05:50.862 Df LumenShare[18863:e766] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneFocusSystemSettings> on FBSSceneSettings
2026-12-19 03:05:50.863 Df LumenShare[18863:e766] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneOrientationSettingsExtension on FBSSceneSettings
2026-12-19 03:05:50.863 Df LumenShare[18863:e766] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneOrientationClientSettingsExtension on FBSSceneClientSettings
2026-12-19 03:05:50.863 Df LumenShare[18863:e766] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneWindowingControlClientSettings on FBSSceneClientSettings
2026-12-19 03:05:50.863 Df LumenShare[18863:e766] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneHostingContentSizePreferenceClientSettings> on FBSSceneClientSettings
2026-12-19 03:05:50.863 Df LumenShare[18863:e766] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneHostingTraitCollectionPropagationSettings on FBSSceneSettings
2026-12-19 03:05:50.864 Df LumenShare[18863:e766] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneHostingSheetPresentationSettings> on FBSSceneSettings
2026-12-19 03:05:50.864 Df LumenShare[18863:e766] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneHostingSheetPresentationClientSettings> on FBSSceneClientSettings
2026-12-19 03:05:50.864 Df LumenShare[18863:e766] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneHostingEventDeferringSettings> on FBSSceneSettings
2026-12-19 03:05:50.864 Df LumenShare[18863:e766] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <UIKit__UITypedKeyValueSceneSettings> on FBSSceneSettings
2026-12-19 03:05:50.864 Df LumenShare[18863:e766] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <UIKit__UITypedKeyValueSceneSettings> on FBSSceneClientSettings
2026-12-19 03:05:50.865 Df LumenShare[18863:e766] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneHostingViewControllerPreferencePropagationClientSettings> on FBSSceneClientSettings
2026-12-19 03:05:50.865 Df LumenShare[18863:e766] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneZoomTransitionSettings> on FBSSceneSettings
2026-12-19 03:05:50.868 Df LumenShare[18863:e762] [com.apple.UIKit:Application] Deactivation reason added: 10; deactivation reasons: 0 -> 1024; animating application lifecycle event: 0
2026-12-19 03:05:50.873 Df LumenShare[18863:e762] [com.apple.BoardServices:Injection] activating monitor for service com.apple.frontboard.open
2026-12-19 03:05:50.873 Df LumenShare[18863:e762] [com.apple.BoardServices:Injection] activating monitor for service com.apple.frontboard.workspace-service
2026-12-19 03:05:50.874 Df LumenShare[18863:e762] [com.apple.FrontBoard:Common] FBSWorkspace registering source: com.apple.frontboard.systemappservices
2026-12-19 03:05:50.875 Df LumenShare[18863:e762] [com.apple.FrontBoard:Common] FBSWorkspace connected to endpoint : <BSServiceConnectionEndpoint: 0x1058b2540; target: com.apple.frontboard.systemappservices; service: com.apple.frontboard.workspace-service>
2026-12-19 03:05:50.875 Df LumenShare[18863:e762] [com.apple.FrontBoard:Common] <FBSWorkspaceScenesClient:0x1058a8c80 com.apple.frontboard.systemappservices> attempting immediate handshake from activate
2026-12-19 03:05:50.875 Df LumenShare[18863:e762] [com.apple.FrontBoard:Common] <FBSWorkspaceScenesClient:0x1058a8c80 com.apple.frontboard.systemappservices> sent handshake
2026-12-19 03:05:50.875 Df LumenShare[18863:e762] [com.apple.runningboard:general] Added observer for process assertions expiration warning: <_RBSExpirationWarningClient: 0x1058b28e0>
2026-12-19 03:05:50.878 Df LumenShare[18863:e762] [com.apple.UIKit:UIScreen] Evaluated capturing state as 0 on <UIScreen: 0x105918780> for initial
2026-12-19 03:05:50.878 Df LumenShare[18863:e762] [com.apple.UIKit:UIScreen] Evaluated capturing state as 0 on <UIScreen: 0x105918780> for CADisplay KVO
2026-12-19 03:05:50.879 Df LumenShare[18863:e762] [com.apple.Accessibility:AXSupportCommon] Read CategoryName: per-app = 1, category name = (null)
2026-12-19 03:05:50.879 Df LumenShare[18863:e762] [com.apple.Accessibility:AXSupportCommon] Read CategoryName: per-app = 0, category name = (null)
2026-12-19 03:05:51.449 I  LumenShare[18863:e762] [com.apple.Accessibility:AXCommon] AX Start server
2026-12-19 03:05:51.449 I  LumenShare[18863:e762] [com.apple.Accessibility:AXCommon] AX Begin loading server
2026-12-19 03:05:51.455 A  LumenShare[18863:e766] (CoreFoundation) Updating Key-Value Observers Of Preferences
2026-12-19 03:05:51.464 I  LumenShare[18863:e762] [com.apple.Accessibility:AXAppAccessibility] Started AXRuntime server. SystemApp=0
2026-12-19 03:05:51.464 Df LumenShare[18863:e762] [com.apple.dt.xctest:Default] Registering for test daemon availability notify post.
2026-12-19 03:05:51.464 Df LumenShare[18863:e762] [com.apple.dt.xctest:Default] notify_get_state check indicated test daemon not ready.
2026-12-19 03:05:51.465 Df LumenShare[18863:e762] [com.apple.dt.xctest:Default] notify_get_state check indicated test daemon not ready.
2026-12-19 03:05:51.465 Df LumenShare[18863:e762] [com.apple.dt.xctest:Default] notify_get_state check indicated test daemon not ready.
2026-12-19 03:05:51.465 Df LumenShare[18863:e762] [com.apple.UIKit:Application] Deactivation reason removed: 10; deactivation reasons: 1024 -> 0; animating application lifecycle event: 0
2026-12-19 03:05:51.466 Df LumenShare[18863:e762] [com.apple.UIKit:EventBus] Event Timing Profile for Touch: not found, path="/System/Library/EventTimingProfiles/Sim.Touch.plist"
2026-12-19 03:05:51.466 Df LumenShare[18863:e762] [com.apple.UIKit:EventBus] Event Timing Profile for Pencil: not found, path="/System/Library/EventTimingProfiles/Sim.Pencil.plist"
2026-12-19 03:05:51.466 Df LumenShare[18863:e762] [com.apple.UIKit:UpdateScheduler] Selected display: name=LCD (PurpleMain), id=1
2026-12-19 03:05:51.466 Df LumenShare[18863:e762] [com.apple.xpc:connection] [0x105918000] activating connection: mach=false listener=true peer=false name=se.earmind.app.share
2026-12-19 03:05:51.562 Df LumenShare[18863:e768] [com.apple.xpc:connection] [0x105aa0000] activating connection: mach=false listener=false peer=true name=se.earmind.app.share.peer[17409].0x105aa0000
2026-12-19 03:05:51.562 I  LumenShare[18863:e762] [com.apple.Accessibility:AXAppAccessibility] Loading settings loader: (system: 0)
2026-12-19 03:05:51.562 I  LumenShare[18863:e768] [com.apple.PlugInKit:lifecycle] se.earmind.app.share: will be managed by runningboard
2026-12-19 03:05:51.563 Df LumenShare[18863:e768] [com.apple.PlugInKit:lifecycle] [u 7E48C404-C0C7-436C-901F-F415F849A46D] [(null)((null))] Prepare received as euid = 501, uid = 501, (persona not available)
2026-12-19 03:05:51.563 Df LumenShare[18863:e768] [com.apple.PlugInKit:lifecycle] [u D08D54F2-BF2E-4ADA-A628-A92C32EB381A] [se.earmind.app.share(1.0.0)] Set sole personality.
2026-12-19 03:05:51.563 Df LumenShare[18863:e768] [com.apple.extensionkit:NSExtension] Class EXGetExtensionClass(void) returning EXConcreteExtension
2026-12-19 03:05:51.564 Df LumenShare[18863:e76b] [com.apple.xpc:connection] [0x105918b40] readying connection: mach=true listener=true peer=false name=se.earmind.app.share.viewservice
2026-12-19 03:05:51.565 Df LumenShare[18863:e76b] [com.apple.UIKit:ViewServiceSessionManager] Starting connection listener with name se.earmind.app.share.viewservice
2026-12-19 03:05:51.565 Df LumenShare[18863:e76b] [com.apple.FrontBoard:ProcessWorkspace] This process will acquire finish-task workspace self-assertions.
2026-12-19 03:05:51.565 Df LumenShare[18863:e768] [com.apple.PlugInKit:lifecycle] [u D08D54F2-BF2E-4ADA-A628-A92C32EB381A] [se.earmind.app.share(1.0.0)] Begin using received as euid = 501, uid = 501, (persona not available)
2026-12-19 03:05:51.565 Df LumenShare[18863:e767] [com.apple.FrontBoard:Common] no previous workspace connections state - initializing
2026-12-19 03:05:51.565 Df LumenShare[18863:e76b] [com.apple.FrontBoard:ProcessWorkspace] Registering Source for 18863 : <FBWorkspaceEventDispatcherSource: 0x105826760>
2026-12-19 03:05:51.565 Df LumenShare[18863:e76b] [com.apple.FrontBoard:ProcessWorkspace] [xpcservice<se.earmind.app.share>:18863] Registering event dispatcher at init
2026-12-19 03:05:51.565 Df LumenShare[18863:e76b] [com.apple.FrontBoard:ProcessWorkspace] Created <FBWorkspace: 0x1058a9040; <FBApplicationProcess: 0x105aa0180; xpcservice<se.earmind.app.share>:18863(v96C0)>>
2026-12-19 03:05:51.566 Df LumenShare[18863:e76b] [com.apple.FrontBoard:Process] Bootstrapping xpcservice<se.earmind.app.share>
2026-12-19 03:05:51.566 Df LumenShare[18863:e76b] [com.apple.FrontBoard:Process] [xpcservice<se.earmind.app.share>:18863] Bootstrap success!
2026-12-19 03:05:51.566 Df LumenShare[18863:e76b] [com.apple.runningboard:connection] Creating side-channel connection to com.apple.runningboard
2026-12-19 03:05:51.566 Df LumenShare[18863:e76b] [com.apple.xpc:connection] [0x1059192c0] activating connection: mach=true listener=false peer=false name=com.apple.runningboard
2026-12-19 03:05:51.567 Df LumenShare[18863:e76b] [com.apple.runningboard:process] Hit the server for a process handle 49ccf62000049af that resolved to: [xpcservice<se.earmind.app.share([app<com.apple.mobilesafari((null))>:17409])>{vt hash: 0}{definition:se.ea
2026-12-19 03:05:51.568 Df LumenShare[18863:e76b] [com.apple.FrontBoard:SceneExtension] Realizing settings extension FBSSceneSettingsCore on FBSSceneSettings
2026-12-19 03:05:51.569 Df LumenShare[18863:e76b] [com.apple.FrontBoard:ProcessWorkspace] [xpcservice<se.earmind.app.share>:18863] Skipping workspace endpoint injector.
2026-12-19 03:05:51.569 Df LumenShare[18863:e776] [com.apple.FrontBoard:Process] [xpcservice<se.earmind.app.share>:18863] Connection to remote process established!
2026-12-19 03:05:51.569 Df LumenShare[18863:e76b] [com.apple.runningboard:process] Starting death monitoring for handle [xpcservice<se.earmind.app.share([app<com.apple.mobilesafari((null))>:17409])>{vt hash: 0}{definition:se.earmind.app.share[extension][client
2026-12-19 03:05:51.569 I  LumenShare[18863:e76b] [com.apple.runningboard:process] Subscribing to death of process 18863
2026-12-19 03:05:51.569 Df LumenShare[18863:e76b] [com.apple.runningboard:monitor] Updating configuration of monitor M18863-1
2026-12-19 03:05:51.570 Df LumenShare[18863:e76b] [com.apple.BoardServices:Bootstrap] initializing view-service domain com.apple.uikit.viewservice
2026-12-19 03:05:51.570 Df LumenShare[18863:e76b] [com.apple.xpc:connection] [0x105918b40] activating connection: mach=true listener=true peer=false name=se.earmind.app.share.viewservice
2026-12-19 03:05:51.570 Df LumenShare[18863:e76b] [com.apple.extensionkit:NSExtension] Class EXGetExtensionContextVendorClass(void) returning EXConcreteExtensionContextVendor
2026-12-19 03:05:51.570 Df LumenShare[18863:e76b] [com.apple.xpc:connection] [0x105919400] activating connection: mach=true listener=true peer=false name=se.earmind.app.share.apple-extension-service
2026-12-19 03:05:51.570 Df LumenShare[18863:e76b] [com.apple.extensionkit:NSExtension] Scheduling launchd after initial event
2026-12-19 03:05:51.571 Df LumenShare[18863:e777] [com.apple.xpc:connection] [0x105aa0480] activating connection: mach=false listener=false peer=true name=se.earmind.app.share.apple-extension-service.peer[17409].0x105aa0480
2026-12-19 03:05:51.572 A  LumenShare[18863:e777] (ExtensionFoundation) beginning extension request
2026-12-19 03:05:51.572 Df LumenShare[18863:e768] [com.apple.extensionkit:NSExtension] Class EXGetExtensionContextInternalClass(void) returning EXExtensionContextImplementation
2026-12-19 03:05:51.572 Df LumenShare[18863:e768] [com.apple.extensionkit:NSExtension] in _willPerformHostCallback: block ( UUID: 10DB34A7-B73F-4706-B5FA-BAC3554D4965 error: (null) )
2026-12-19 03:05:51.587 A  LumenShare[18863:e76b] (RunningBoardServices) didChangeInheritances
2026-12-19 03:05:51.587 Df LumenShare[18863:e76b] [com.apple.BoardServices:XPCErrors] [C:2] Alloc 17409:FBWorkspace-com.apple.mobilesafari
2026-12-19 03:05:51.587 Df LumenShare[18863:e76b] [com.apple.xpc:connection] [0x105918f00] activating connection: mach=false listener=false peer=false name=(anonymous)
2026-12-19 03:05:51.588 Df LumenShare[18863:e76b] [com.apple.FrontBoard:Common] FBSWorkspace registering source: 17409:FBWorkspace-com.apple.mobilesafari
2026-12-19 03:05:51.588 Df LumenShare[18863:e76b] [com.apple.FrontBoard:Common] FBSWorkspace connected to endpoint : <BSServiceConnectionEndpoint: 0x1098bc680; target: 17409:FBWorkspace-com.apple.mobilesafari; service: com.apple.frontboard.workspace-service>
```
