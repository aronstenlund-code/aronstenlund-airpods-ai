## T80 delning till EarMind på next (D353), simulator, inte enhet: röd

```
T80 (simulator, inte enhet), delning till EarMind (D353), x-earmind-test=1

Avsnitt:
OK  Första starten till Start: 9 s
OK  Gammal delning (över 24 h) och halv delning (över 1 h) tas bort när appen tittar: 30 s
FEL Delning från Safari med appen stängd: appen öppnas inte, fältet har sidan sedan: 191 s
FEL Skriven ospelad text, delning i bakgrunden, döda appen: texten under Senaste: 137 s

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
T80 plant: ok /Users/runner/Library/Developer/CoreSimulator/Devices/EDC6EEC2-B004-4673-96EA-C5EA1FF59B25/data/Containers/Shared/AppGroup/3BAE0C00-FE41-4E70-B895-C7CA451EE9AB/ShareInbox
T80 the inbox after the app looked: left: new-half
SCREEN t80-01-gammal-delning at   54.6 s — Start after the old shares
SCREEN t80-02-safari-stangd at   70.7 s — Safari with https://example.com
TAP Safari More
TAP Safari More › Share
SCREEN t80-03-delningsblad-stangd at  109.4 s — The share sheet
TAP EarMind
SCREEN t80-04-tillagg-stangd at  123.1 s — The extension
T80 the extension says: It's in EarMind. Open the app and tap Play in AirPods.
T80 inboxes after the share (stangd): no answer from the runner in 60 s
T80 EarMind's state after the share (app closed): 1
T80 the field after opening: Skriv eller klistra in dina anteckningar
T80 inboxes after EarMind opened (stangd): 1 inboxes; Shared/AppGroup/3BAE0C00-FE41-4E70-B895-C7CA451EE9AB/ShareInbox: 1 folders, 1 item.json;
SCREEN t80-05-stangd-oppnad at  246.7 s — EarMind opened after the share
MISS: the field does not have the shared page after EarMind was opened
SCREEN t80-05-fel-3 at  247.9 s — Section failed: Delning från Safari med appen stängd: appen öppnas inte, fältet har sidan sedan
SCREEN t80-06-safari-bakgrund at  282.4 s — Safari with https://example.org
TAP Safari More
TAP Safari More › Share
SCREEN t80-07-delningsblad-bakgrund at  304.3 s — The share sheet
TAP EarMind
SCREEN t80-08-tillagg-bakgrund at  308.6 s — The extension
T80 the extension says: It's in EarMind. Open the app and tap Play in AirPods.
T80 inboxes after the share (bakgrund): 1 inboxes; Shared/AppGroup/3BAE0C00-FE41-4E70-B895-C7CA451EE9AB/ShareInbox: 1 folders, 1 item.json;
T80 EarMind's state after the share (in the background): 3
T80 the field after coming back: Ospelad text T80 646152. Den skrevs men spelades aldrig.; say.share.replaced false
T80 inboxes after EarMind came back (bakgrund): 1 inboxes; Shared/AppGroup/3BAE0C00-FE41-4E70-B895-C7CA451EE9AB/ShareInbox: 1 folders, 1 item.json;
SCREEN t80-09-bakgrund-tillbaka at  365.8 s — EarMind back after the share, the written text replaced
MISS: the share did not take the field's place when EarMind came back
T80 after the kill, under Senaste: (not there)
SCREEN t80-10-efter-dodad at  386.8 s — EarMind after it was killed: Senaste
MISS: the written, unplayed text is not under Senaste after the app was killed (D353 (4))
SCREEN t80-10-fel-4 at  387.9 s — Section failed: Skriven ospelad text, delning i bakgrunden, döda appen: texten under Senaste
```

Inkorgen före och efter:
```
total 0
drwxr-xr-x  5 runner  staff  160 Dec 19 02:05 .
drwxr-xr-x@ 5 runner  staff  160 Dec 19 02:05 ..
drwxr-xr-x  3 runner  staff   96 Dec 19 02:05 1368AF6F-0AA9-41D5-93E2-3CE2D2BCA7F8
drwxr-xr-x  2 runner  staff   64 Dec 19 02:05 BFDBD15C-932D-4659-8B7F-3B7A630AE073
drwxr-xr-x  2 runner  staff   64 Dec 19 00:05 D8C17700-8F97-4579-BEC8-E6F7BD146C45
total 0
drwxr-xr-x  3 runner  staff   96 Dec 19 02:05 .
drwxr-xr-x@ 5 runner  staff  160 Dec 19 02:05 ..
drwxr-xr-x  2 runner  staff   64 Dec 19 02:05 BFDBD15C-932D-4659-8B7F-3B7A630AE073
```

Appens och tilläggets logg (delning):
```
Filtering the log data using "subsystem == "se.earmind.app" OR process == "LumenShare""
2026-12-19 02:05:13.849 I  Lumen[20027:edaa] [se.earmind.app:repetition] Share: nothing waits (0 folders, 0 finished, 0 too old, 0 swept)
2026-12-19 02:05:15.721 I  Lumen[20027:edaa] [se.earmind.app:repetition] Share: nothing waits (0 folders, 0 finished, 0 too old, 0 swept)
2026-12-19 02:05:39.733 I  Lumen[20735:f5b7] [se.earmind.app:repetition] Share: nothing waits (1 folders, 0 finished, 0 too old, 2 swept)
2026-12-19 02:05:42.006 I  Lumen[20735:f5b7] [se.earmind.app:repetition] Share: nothing waits (1 folders, 0 finished, 0 too old, 0 swept)
2026-12-19 02:06:52.252 Df LumenShare[22670:10bf8] [com.apple.extensionkit:default] Extension `/Users/runner/Library/Developer/CoreSimulator/Devices/EDC6EEC2-B004-4673-96EA-C5EA1FF59B25/data/Containers/Bundle/Application/86065799-95A8-4803-BAD0-1F22C0500F78/Lu
2026-12-19 02:06:52.253 Df LumenShare[22670:10bf8] [com.apple.PlugInKit:lifecycle] Hello, I'm launching as euid = 501, uid = 501, (persona not available)
2026-12-19 02:06:52.256 I  LumenShare[22670:10bf8] [com.apple.PlugInKit:lifecycle] setting extensionPointPlatform: 7
2026-12-19 02:06:52.262 Df LumenShare[22670:10bf8] [com.apple.xpc:connection] [0x100fb7ee0] activating connection: mach=true listener=false peer=false name=com.apple.lsd.mapdb
2026-12-19 02:06:52.270 I  LumenShare[22670:10bf8] [com.apple.launchservices:db] LaunchServices database schema version: 20971544
2026-12-19 02:06:52.273 Df LumenShare[22670:10bf8] [com.apple.xpc:connection] [0x100fb3c30] activating connection: mach=true listener=false peer=false name=com.apple.cfprefsd.daemon
2026-12-19 02:06:52.276 I  LumenShare[22670:10bf8] [com.apple.PlugInKit:subsystems] Bootstrapping; Preferred localizations: (
2026-12-19 02:06:52.276 Df LumenShare[22670:10bf8] [com.apple.runningboard:connection] Initializing connection
2026-12-19 02:06:52.276 Df LumenShare[22670:10bf8] [com.apple.runningboard:process] Removing all cached process handles
2026-12-19 02:06:52.276 Df LumenShare[22670:10c02] [com.apple.runningboard:connection] Sending handshake request attempt #1 to server
2026-12-19 02:06:52.276 Df LumenShare[22670:10c02] [com.apple.runningboard:connection] Creating connection to com.apple.runningboard
2026-12-19 02:06:52.276 Df LumenShare[22670:10c02] [com.apple.xpc:connection] [0x100fbb2d0] activating connection: mach=true listener=false peer=false name=com.apple.runningboard
2026-12-19 02:06:52.278 Df LumenShare[22670:10c02] [com.apple.runningboard:connection] Handshake succeeded
2026-12-19 02:06:52.278 Df LumenShare[22670:10c02] [com.apple.runningboard:connection] Identity resolved as xpcservice<se.earmind.app.share([app<com.apple.mobilesafari((null))>:21526])>{vt hash: 0}{definition:se.earmind.app.share[extension][client]}
2026-12-19 02:06:52.278 I  LumenShare[22670:10bf8] [com.apple.PlugInKit:subsystems] Bootstrapping; external subsystem [NSViewService_PKSubsystem] not present, skipping
2026-12-19 02:06:52.278 I  LumenShare[22670:10bf8] [com.apple.PlugInKit:subsystems] Bootstrapping; external subsystem [UIKit_PKSubsystem] initializing
2026-12-19 02:06:52.278 Df LumenShare[22670:10bf8] [com.apple.PlugInKit:lifecycle] Bootstrapping; Bootstrap complete. Ready for handshake from host.
2026-12-19 02:06:52.280 Df LumenShare[22670:10bf8] (libMobileGestalt.dylib) No persisted cache on this platform.
2026-12-19 02:06:52.280 A  LumenShare[22670:10c02] (CoreFoundation) Loading Preferences From User Session CFPrefsD
2026-12-19 02:06:52.283 Df LumenShare[22670:10c03] [com.apple.UIKit:BackgroundTask] Creating new assertion because there is no existing background assertion.
2026-12-19 02:06:52.283 Df LumenShare[22670:10c03] [com.apple.UIKit:BackgroundTask] Creating new background assertion
2026-12-19 02:06:52.283 Df LumenShare[22670:10c04] [com.apple.BoardServices:XPCErrors] [C:1] Alloc com.apple.frontboard.systemappservices
2026-12-19 02:06:52.283 Df LumenShare[22670:10c03] [com.apple.UIKit:BackgroundTask] Created new background assertion <BKSProcessAssertion: 0x100fc3b20>
2026-12-19 02:06:52.283 I  LumenShare[22670:10c03] [com.apple.runningboard:assertion] Acquiring assertion: <RBSAssertionDescriptor| "Shared Background Assertion 0 for se.earmind.app.share" ID:(null) target:22670>
2026-12-19 02:06:52.284 Df LumenShare[22670:10c04] [com.apple.xpc:connection] [0x101518500] activating connection: mach=false listener=false peer=false name=(anonymous)
2026-12-19 02:06:52.284 Df LumenShare[22670:10c03] [com.apple.UIKit:BackgroundTask] Incrementing reference count for background assertion <BKSProcessAssertion: 0x100fc3b20>
2026-12-19 02:06:52.291 Df LumenShare[22670:10c03] [com.apple.UIKit:BackgroundTask] Created background task <_UIBackgroundTaskInfo: 0x101465180>: taskID = 1, taskName = Launch Background Task for Coalescing, creationTime = 964 (elapsed = 0).
2026-12-19 02:06:52.292 Df LumenShare[22670:10c03] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UIApplicationSceneKeyboardSettings on FBSSceneSettings
2026-12-19 02:06:52.297 Df LumenShare[22670:10c03] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneOcclusionSettings> on FBSSceneSettings
2026-12-19 02:06:52.298 Df LumenShare[22670:10c03] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneInterfaceProtectionSettings> on FBSSceneSettings
2026-12-19 02:06:52.298 Df LumenShare[22670:10c03] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneLayoutPreferencesHostSettingsExtension on FBSSceneSettings
2026-12-19 02:06:52.299 Df LumenShare[22670:10c03] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneSafeAreaSettingsExtension on FBSSceneSettings
2026-12-19 02:06:52.300 Df LumenShare[22670:10c03] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneLayoutPreferenceClientSettingsExtension on FBSSceneClientSettings
2026-12-19 02:06:52.300 Df LumenShare[22670:10c03] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UIHomeAffordanceHostSceneSettings> on FBSSceneSettings
2026-12-19 02:06:52.300 Df LumenShare[22670:10c03] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISystemShellSceneHostingEnvironmentSettings on FBSSceneSettings
2026-12-19 02:06:52.301 Df LumenShare[22670:10c03] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneRenderingEnvironmentSettings on FBSSceneSettings
2026-12-19 02:06:52.301 Df LumenShare[22670:10c03] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneRenderingEnvironmentClientSettings> on FBSSceneClientSettings
2026-12-19 02:06:52.302 Df LumenShare[22670:10c03] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneTransitioningHostSettings> on FBSSceneSettings
2026-12-19 02:06:52.302 Df LumenShare[22670:10c03] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneFocusSystemSettings> on FBSSceneSettings
2026-12-19 02:06:52.302 Df LumenShare[22670:10c03] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneOrientationSettingsExtension on FBSSceneSettings
2026-12-19 02:06:52.302 Df LumenShare[22670:10c03] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneOrientationClientSettingsExtension on FBSSceneClientSettings
2026-12-19 02:06:52.303 Df LumenShare[22670:10c03] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneWindowingControlClientSettings on FBSSceneClientSettings
2026-12-19 02:06:52.303 Df LumenShare[22670:10c03] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneHostingContentSizePreferenceClientSettings> on FBSSceneClientSettings
2026-12-19 02:06:52.303 Df LumenShare[22670:10c03] [com.apple.FrontBoard:SceneExtension] Realizing settings extension _UISceneHostingTraitCollectionPropagationSettings on FBSSceneSettings
2026-12-19 02:06:52.304 Df LumenShare[22670:10c03] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneHostingSheetPresentationSettings> on FBSSceneSettings
2026-12-19 02:06:52.304 Df LumenShare[22670:10c03] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneHostingSheetPresentationClientSettings> on FBSSceneClientSettings
2026-12-19 02:06:52.305 Df LumenShare[22670:10c03] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneHostingEventDeferringSettings> on FBSSceneSettings
2026-12-19 02:06:52.305 Df LumenShare[22670:10c03] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <UIKit__UITypedKeyValueSceneSettings> on FBSSceneSettings
2026-12-19 02:06:52.305 Df LumenShare[22670:10c03] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <UIKit__UITypedKeyValueSceneSettings> on FBSSceneClientSettings
2026-12-19 02:06:52.306 Df LumenShare[22670:10c03] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneHostingViewControllerPreferencePropagationClientSettings> on FBSSceneClientSettings
2026-12-19 02:06:52.306 Df LumenShare[22670:10c03] [com.apple.FrontBoard:SceneExtension] Realizing settings extension <_UISceneZoomTransitionSettings> on FBSSceneSettings
2026-12-19 02:06:52.311 Df LumenShare[22670:10bf8] [com.apple.UIKit:Application] Deactivation reason added: 10; deactivation reasons: 0 -> 1024; animating application lifecycle event: 0
2026-12-19 02:06:52.321 Df LumenShare[22670:10bf8] [com.apple.BoardServices:Injection] activating monitor for service com.apple.frontboard.open
2026-12-19 02:06:52.321 Df LumenShare[22670:10bf8] [com.apple.BoardServices:Injection] activating monitor for service com.apple.frontboard.workspace-service
2026-12-19 02:06:52.322 Df LumenShare[22670:10bf8] [com.apple.FrontBoard:Common] FBSWorkspace registering source: com.apple.frontboard.systemappservices
2026-12-19 02:06:52.323 Df LumenShare[22670:10bf8] [com.apple.FrontBoard:Common] FBSWorkspace connected to endpoint : <BSServiceConnectionEndpoint: 0x1014a6520; target: com.apple.frontboard.systemappservices; service: com.apple.frontboard.workspace-service>
2026-12-19 02:06:52.323 Df LumenShare[22670:10bf8] [com.apple.FrontBoard:Common] <FBSWorkspaceScenesClient:0x101498dc0 com.apple.frontboard.systemappservices> attempting immediate handshake from activate
2026-12-19 02:06:52.323 Df LumenShare[22670:10bf8] [com.apple.FrontBoard:Common] <FBSWorkspaceScenesClient:0x101498dc0 com.apple.frontboard.systemappservices> sent handshake
2026-12-19 02:06:52.324 Df LumenShare[22670:10bf8] [com.apple.runningboard:general] Added observer for process assertions expiration warning: <_RBSExpirationWarningClient: 0x1014a68c0>
2026-12-19 02:06:52.333 Df LumenShare[22670:10bf8] [com.apple.UIKit:UIScreen] Evaluated capturing state as 0 on <UIScreen: 0x101518780> for initial
2026-12-19 02:06:52.334 Df LumenShare[22670:10bf8] [com.apple.UIKit:UIScreen] Evaluated capturing state as 0 on <UIScreen: 0x101518780> for CADisplay KVO
2026-12-19 02:06:52.337 Df LumenShare[22670:10bf8] [com.apple.Accessibility:AXSupportCommon] Read CategoryName: per-app = 1, category name = (null)
2026-12-19 02:06:52.338 Df LumenShare[22670:10bf8] [com.apple.Accessibility:AXSupportCommon] Read CategoryName: per-app = 0, category name = (null)
2026-12-19 02:06:53.292 Df LumenShare[22670:10c03] [com.apple.UIKit:BackgroundTask] Ending background task with UIBackgroundTaskIdentifier: 1
2026-12-19 02:06:53.293 Df LumenShare[22670:10c03] [com.apple.UIKit:BackgroundTask] Ending task with identifier 1 and description: <_UIBackgroundTaskInfo: 0x101465180>: taskID = 1, taskName = Launch Background Task for Coalescing, creationTime = 964 (elapsed =
2026-12-19 02:06:53.294 Df LumenShare[22670:10c03] [com.apple.UIKit:BackgroundTask] Decrementing reference count for assertion <BKSProcessAssertion: 0x100fc3b20> (used by background task with identifier 1: <_UIBackgroundTaskInfo: 0x101465180>: taskID = 1, task
2026-12-19 02:06:53.294 Df LumenShare[22670:10c03] [com.apple.UIKit:BackgroundTask] Will invalidate assertion: <BKSProcessAssertion: 0x100fc3b20> for task identifier: 1
2026-12-19 02:06:53.305 I  LumenShare[22670:10bf8] [com.apple.Accessibility:AXCommon] AX Start server
2026-12-19 02:06:53.305 I  LumenShare[22670:10bf8] [com.apple.Accessibility:AXCommon] AX Begin loading server
2026-12-19 02:06:53.313 A  LumenShare[22670:10c04] (CoreFoundation) Updating Key-Value Observers Of Preferences
2026-12-19 02:06:53.326 I  LumenShare[22670:10bf8] [com.apple.Accessibility:AXAppAccessibility] Started AXRuntime server. SystemApp=0
2026-12-19 02:06:53.326 Df LumenShare[22670:10bf8] [com.apple.dt.xctest:Default] Registering for test daemon availability notify post.
2026-12-19 02:06:53.326 Df LumenShare[22670:10bf8] [com.apple.dt.xctest:Default] notify_get_state check indicated test daemon not ready.
2026-12-19 02:06:53.326 Df LumenShare[22670:10bf8] [com.apple.dt.xctest:Default] notify_get_state check indicated test daemon not ready.
2026-12-19 02:06:53.326 Df LumenShare[22670:10bf8] [com.apple.dt.xctest:Default] notify_get_state check indicated test daemon not ready.
2026-12-19 02:06:53.337 Df LumenShare[22670:10bf8] [com.apple.UIKit:Application] Deactivation reason removed: 10; deactivation reasons: 1024 -> 0; animating application lifecycle event: 0
2026-12-19 02:06:53.409 Df LumenShare[22670:10bf8] [com.apple.UIKit:EventBus] Event Timing Profile for Touch: not found, path="/System/Library/EventTimingProfiles/Sim.Touch.plist"
2026-12-19 02:06:53.409 Df LumenShare[22670:10bf8] [com.apple.UIKit:EventBus] Event Timing Profile for Pencil: not found, path="/System/Library/EventTimingProfiles/Sim.Pencil.plist"
2026-12-19 02:06:53.409 Df LumenShare[22670:10bf8] [com.apple.UIKit:UpdateScheduler] Selected display: name=LCD (PurpleMain), id=1
2026-12-19 02:06:53.409 Df LumenShare[22670:10bf8] [com.apple.xpc:connection] [0x101518000] activating connection: mach=false listener=true peer=false name=se.earmind.app.share
2026-12-19 02:06:53.647 I  LumenShare[22670:10bf8] [com.apple.Accessibility:AXAppAccessibility] Loading settings loader: (system: 0)
2026-12-19 02:06:53.647 Df LumenShare[22670:10c07] [com.apple.xpc:connection] [0x1016a0000] activating connection: mach=false listener=false peer=true name=se.earmind.app.share.peer[21526].0x1016a0000
2026-12-19 02:06:53.649 I  LumenShare[22670:10c07] [com.apple.PlugInKit:lifecycle] se.earmind.app.share: will be managed by runningboard
2026-12-19 02:06:53.649 Df LumenShare[22670:10c07] [com.apple.PlugInKit:lifecycle] [u 763B84A1-F0DC-46C6-A351-DDD8D0A118F7] [(null)((null))] Prepare received as euid = 501, uid = 501, (persona not available)
2026-12-19 02:06:53.651 Df LumenShare[22670:10c07] [com.apple.PlugInKit:lifecycle] [u B266B048-C715-4ED5-A287-9E44099791F6] [se.earmind.app.share(1.0.0)] Set sole personality.
2026-12-19 02:06:53.653 Df LumenShare[22670:10c07] [com.apple.extensionkit:NSExtension] Class EXGetExtensionClass(void) returning EXConcreteExtension
2026-12-19 02:06:53.656 Df LumenShare[22670:10c07] [com.apple.xpc:connection] [0x101518b40] readying connection: mach=true listener=true peer=false name=se.earmind.app.share.viewservice
2026-12-19 02:06:53.656 Df LumenShare[22670:10c04] [com.apple.PlugInKit:lifecycle] [u B266B048-C715-4ED5-A287-9E44099791F6] [se.earmind.app.share(1.0.0)] Begin using received as euid = 501, uid = 501, (persona not available)
2026-12-19 02:06:53.657 Df LumenShare[22670:10c07] [com.apple.UIKit:ViewServiceSessionManager] Starting connection listener with name se.earmind.app.share.viewservice
2026-12-19 02:06:53.659 Df LumenShare[22670:10c07] [com.apple.FrontBoard:ProcessWorkspace] This process will acquire finish-task workspace self-assertions.
2026-12-19 02:06:53.660 Df LumenShare[22670:10c04] [com.apple.FrontBoard:Common] no previous workspace connections state - initializing
2026-12-19 02:06:53.661 Df LumenShare[22670:10c07] [com.apple.FrontBoard:ProcessWorkspace] Registering Source for 22670 : <FBWorkspaceEventDispatcherSource: 0x101427930>
2026-12-19 02:06:53.663 Df LumenShare[22670:10c07] [com.apple.FrontBoard:ProcessWorkspace] [xpcservice<se.earmind.app.share>:22670] Registering event dispatcher at init
2026-12-19 02:06:53.664 Df LumenShare[22670:10c07] [com.apple.FrontBoard:ProcessWorkspace] Created <FBWorkspace: 0x1014990e0; <FBApplicationProcess: 0x1016a0180; xpcservice<se.earmind.app.share>:22670(vB34B)>>
2026-12-19 02:06:53.666 Df LumenShare[22670:10c07] [com.apple.FrontBoard:Process] Bootstrapping xpcservice<se.earmind.app.share>
2026-12-19 02:06:53.667 Df LumenShare[22670:10c07] [com.apple.FrontBoard:Process] [xpcservice<se.earmind.app.share>:22670] Bootstrap success!
2026-12-19 02:06:53.670 Df LumenShare[22670:10c07] [com.apple.runningboard:connection] Creating side-channel connection to com.apple.runningboard
2026-12-19 02:06:53.670 Df LumenShare[22670:10c07] [com.apple.xpc:connection] [0x1015192c0] activating connection: mach=true listener=false peer=false name=com.apple.runningboard
2026-12-19 02:06:53.672 Df LumenShare[22670:10c07] [com.apple.runningboard:process] Hit the server for a process handle 181ea5d30000588e that resolved to: [xpcservice<se.earmind.app.share([app<com.apple.mobilesafari((null))>:21526])>{vt hash: 0}{definition:se.
2026-12-19 02:06:53.674 Df LumenShare[22670:10c07] [com.apple.FrontBoard:SceneExtension] Realizing settings extension FBSSceneSettingsCore on FBSSceneSettings
2026-12-19 02:06:53.679 Df LumenShare[22670:10c02] [com.apple.FrontBoard:Process] [xpcservice<se.earmind.app.share>:22670] Connection to remote process established!
2026-12-19 02:06:53.679 Df LumenShare[22670:10c07] [com.apple.FrontBoard:ProcessWorkspace] [xpcservice<se.earmind.app.share>:22670] Skipping workspace endpoint injector.
2026-12-19 02:06:53.679 Df LumenShare[22670:10c07] [com.apple.runningboard:process] Starting death monitoring for handle [xpcservice<se.earmind.app.share([app<com.apple.mobilesafari((null))>:21526])>{vt hash: 0}{definition:se.earmind.app.share[extension][clien
2026-12-19 02:06:53.679 I  LumenShare[22670:10c07] [com.apple.runningboard:process] Subscribing to death of process 22670
2026-12-19 02:06:53.680 Df LumenShare[22670:10c07] [com.apple.runningboard:monitor] Updating configuration of monitor M22670-1
2026-12-19 02:06:53.681 Df LumenShare[22670:10c07] [com.apple.BoardServices:Bootstrap] initializing view-service domain com.apple.uikit.viewservice
2026-12-19 02:06:53.681 Df LumenShare[22670:10c07] [com.apple.xpc:connection] [0x101518b40] activating connection: mach=true listener=true peer=false name=se.earmind.app.share.viewservice
2026-12-19 02:06:53.681 Df LumenShare[22670:10c07] [com.apple.extensionkit:NSExtension] Class EXGetExtensionContextVendorClass(void) returning EXConcreteExtensionContextVendor
2026-12-19 02:06:53.682 Df LumenShare[22670:10c07] [com.apple.xpc:connection] [0x101519400] activating connection: mach=true listener=true peer=false name=se.earmind.app.share.apple-extension-service
2026-12-19 02:06:53.682 Df LumenShare[22670:10c07] [com.apple.extensionkit:NSExtension] Scheduling launchd after initial event
2026-12-19 02:06:53.685 Df LumenShare[22670:10c03] [com.apple.xpc:connection] [0x1016a0480] activating connection: mach=false listener=false peer=true name=se.earmind.app.share.apple-extension-service.peer[21526].0x1016a0480
2026-12-19 02:06:53.685 A  LumenShare[22670:10c03] (ExtensionFoundation) beginning extension request
2026-12-19 02:06:53.686 Df LumenShare[22670:10c04] [com.apple.extensionkit:NSExtension] Class EXGetExtensionContextInternalClass(void) returning EXExtensionContextImplementation
2026-12-19 02:06:53.686 Df LumenShare[22670:10c04] [com.apple.extensionkit:NSExtension] in _willPerformHostCallback: block ( UUID: E6B513B4-537C-4137-A51B-049CE4F17077 error: (null) )
2026-12-19 02:06:53.710 Df LumenShare[22670:10bf8] [com.apple.Accessibility:AXCommon] Read Per-App on Init: Smart invert = (null)
```
