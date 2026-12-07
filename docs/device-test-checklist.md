# Real-device alert checklist

The simulator cannot test sound routing, the silent switch, vibration or locking,
so these checks must be run on your iPhone before you rely on the app in flight.
Nothing below has been run yet. Fill in the Result column (PASS / FAIL plus a note)
yourself.

## How the alert works (so you know what you are testing)

1. **Foreground (the normal case).** The screen stays awake while the app is open.
   At time-up the app plays `alert.wav` on a loop and vibrates about once a second
   until you tap the button. The sound uses the `.playback` audio category, which
   ignores the silent switch and plays through whatever audio output is active:
   your Bluetooth headset if it is connected, the phone speaker if not. It plays
   on top of other apps' audio (it does not stop or lower them). About once a
   second the app checks the alert is really playing and restarts it if not.
2. **Phone locked or app in background.** While a leg is counting down, the app
   plays a *silent* audio loop. Because the app declares background audio, iOS
   keeps an app that is playing audio running, so the app's own timer can still
   start the real alert at the exact end time. Without that silent loop iOS
   suspends the app a few seconds after you lock the phone, and a suspended app
   cannot start sound by itself.
3. **App not running at all** (force-quit, or iOS killed it). Only the scheduled
   local notification is left. It shows "TIME'S UP / Look for: <landmark>" and
   plays the first 28 s of `alert.wav` **once**. A notification sound follows
   the ringer, so **with the silent switch on it is likely to be silent**
   (vibration only, depending on your Sounds & Haptics settings). When you
   open the app after the end time, it shows the time's-up screen and starts
   ringing.

Known limits (not verified on a device):
- A phone call, Siri or another app taking over audio pauses the silent loop.
  The app tries to resume when the interruption ends. If iOS suspends the app
  during a long interruption, only the notification remains.
- iOS may still end a background app under memory pressure. You would then get
  only the notification (see 3).
- Vibration from the background (2) is expected but not guaranteed. Check it in (d).
- **The phone's media volume (and the headset's own volume) decides how loud the
  alert is. The app cannot raise it and does not warn you if it is low.** A
  muted or near-zero media volume means a silent alarm. See the pre-flight step.
- Focus or Do Not Disturb can hide the fallback notification in case 3. The in-app
  alarm in cases 1 and 2 is not a notification and should not be affected.

## Setup

- Install from Xcode onto the iPhone and allow notifications when asked. The
  prompt appears the first time you open the Fly tab. If you missed it, go to
  Settings > Notifications > DR Timer and turn on Allow Notifications and Sounds.
- Create a test flight with leg 1 = 0:15 (landmark: a long name such as
  "Large white barn with a red roof next to the grain elevator by hwy 12"),
  and leg 2 = 0:15 "Tower".
- Media volume up (use the volume buttons while the app is open).

## Pre-flight (every flight, not just testing)

1. Open DR Timer, press the **volume-up** button until the media volume bar is
   high (at least three-quarters). The bar must show while DR Timer is open; the
   ringer volume in Settings is a different setting and does not matter here.
2. Connect the headset, and check its own Bluetooth/music volume knob is up.
   Play a few seconds of any audio from the phone to confirm you hear it in the
   headset.
3. Keep the app open on the Fly tab for the whole flight.

## Checks

| # | Steps | Expected | Result |
|---|-------|----------|--------|
| a | Connect the Bluetooth headset and put it on. Silent switch **off**. Open Fly, pick the test flight, tap START, keep the app open and wait 15 s. | At 0:00 the alert beeps loudly **in the headset** and keeps repeating. The phone vibrates about once a second. Tapping "OVER IT" stops both and starts leg 2. | |
| b | Same as (a), but with the **silent switch on** (or Silent Mode on via the Action button). Repeat once with the headset disconnected. | Sound still plays: in the headset, or on the phone speaker without the headset. Vibration still happens. | |
| c | Start a leg with a longer time (e.g. 5:00, or leave the app on the ready screen) and do not touch the phone for longer than your Auto-Lock setting (Settings > Display & Brightness > Auto-Lock). | The screen never dims or locks while the app is open. After you leave the app, the phone locks normally again. | |
| d | Start a 15 s leg, then **press the side button to lock** the phone right away. Test once with the silent switch off and once with it on. Wait. | At time-up the alert sounds (headset or speaker) and keeps repeating, and the phone vibrates, with no unlocking needed. The "TIME'S UP" notification also appears. After you unlock and open the app, the time's-up screen is showing and tapping the button stops the sound. | |
| e | Start a 15 s leg, then **force-quit** the app (swipe it away in the app switcher). Wait more than 15 s, then open the app. | While the app is closed, the notification appears at time-up with the landmark and its sound plays once (expect no sound with the silent switch on: that is the known limit). When you reopen, the time's-up screen shows straight away and the alert rings until you tap. | |
| f | Let any leg reach time-up and look at the screen at arm's length, ideally in bright light. | The background alternates red and blue about twice a second. The long landmark text is fully readable in both colours, with nothing cut off. | |

## Extended checks for the locked or background path

These cover the high-risk case where the app is not on screen at time-up. Use a
real leg length unless stated. "Rings" means the looping alert is heard (headset
or speaker) and the phone vibrates, without unlocking.

| # | Steps | Expected | Result |
|---|-------|----------|--------|
| g | Start a leg of **at least 10 minutes** (ideally a real leg length). Lock the phone immediately and leave it. | Rings at time-up. | |
| h | Start a 2-minute leg, switch to **another app** (ForeFlight, or Apple Maps navigating) and stay in it. | Rings at time-up over the other app. The banner appears. | |
| i | Same as (h), but with the other app **playing audio** (Maps voice guidance, or music in Music). | The alert is heard on top of the other audio. The other audio keeps playing. | |
| j | Start a 2-minute leg. Mid-leg, **make or receive a phone call** for about 30 s, hang up, then lock the phone. | Rings at time-up. | |
| k | Start a 1-minute leg and arrange a **phone call to be in progress at time-up** (have someone call you). | Note what happens during the call, and whether it rings once the call ends. | |
| l | Start a 1-minute leg, **hold the side button for Siri** mid-leg and ask something, then lock. Repeat with Siri active right at time-up. | Rings at time-up (or as soon as Siri finishes). | |
| m | Let it ring with the headset connected, then **switch the headset off** while it rings. | Ringing continues on the phone speaker. | |
| n | Start a leg with the headset **off**, then **switch it on** mid-leg, then lock. | Rings in the headset at time-up. | |
| o | With the **real aviation headset**, fly or simulate a long leg (30+ min) with the app counting. | No odd headset behaviour from the silent audio stream: intercom or ATC is not muted, auto-mute or "music priority" does not kick in, nothing is audible. | |
| p | Multi-leg run: legs of 1 min each, at least 3 legs. Lock the phone during leg 1; when it rings, unlock, tap "OVER IT", **lock again** straight away. Repeat for legs 2 and 3. | Rings at the end of every leg, not just the first. | |
| q | Start leg 1 (1 min), tap through to leg 2 (1 min), then **force-quit** during leg 2. | Exactly one notification arrives, at the end of **leg 2**, naming leg 2's landmark (no stale leg-1 notification). | |
| r | In Settings, **turn off notifications** for DR Timer. Repeat (a) and (d). | (a) and (d) still ring: the in-app alert does not depend on notification permission. Only the force-quit fallback (e) is lost. Turn notifications back on afterwards. | |
| s | Turn on a **Focus / Do Not Disturb**. Repeat (d) and (e). | (d) still rings. Note whether the (e) notification is shown or hidden. | |
| t | Turn on **Low Power Mode**. Repeat (d) and (g). | Still rings. | |
| u | Battery: note the battery % at the start of a **1 to 2 h** run (or a ground test with long legs), with the headset connected. | Note the % used per hour: ____ %/h. It must be comfortably affordable for your longest flight. | |
| v | While a leg counts, **pull down Control Center** (or Notification Center) and leave it open for longer than your Auto-Lock time. | The screen does not dim or lock while Control Center is open. | |
| w | Walk through the ready, counting, time's-up and finished screens. | No tab bar is visible on any of them. | |
| x | **While a leg counts**, tap the x at the top right and confirm "End flight". Repeat while **paused**. | The x is visible mid-leg and clear of the countdown and the PAUSE / NEXT LEG buttons. It asks "End this flight?" first; confirming leaves the flight, and reopening the app does not bring the run back. | |

If **(b)** or **(d)** fails, the alert approach must be changed before this app is used
in flight. The same applies to any failure in (g) to (q). Write down exactly what happened (sound? vibration? notification?
headset or speaker?) and report it back.

## Watch

The Watch app is flight mode only: it flies flights planned on the phone and
never edits them. Nothing below has been run on a real Watch yet.

**How it stays awake.** watchOS suspends an ordinary app seconds after the wrist
drops, which would stop both the countdown and the haptics. So picking a flight
starts an `HKWorkoutSession` (activity type "other"), which is the supported way
to keep running with the wrist down; it ends when you leave the run. A local
notification at the leg's end date is the backup for when the app is not running
at all. At time up the Watch vibrates about every 1.5 s until you tap, because a
single buzz with the wrist down is easy to miss.

**Setup.**

1. **Developer Mode on both devices**, once ever. iPhone: Settings > Privacy &
   Security > Developer Mode > on, then reboot. Watch: Settings > Privacy &
   Security > Developer Mode > on, then restart the Watch.
2. `xcodegen generate && open DRTimer.xcodeproj` (the project file is generated,
   so this is the only way to get a current one).
3. In Xcode, Window > Devices and Simulators: the Watch appears under the
   paired iPhone. Wait for "Preparing for development" to finish — the first
   time this can take several minutes, and a run started before it finishes
   fails with a confusing signing or connection error.
4. Pick the **DRTimerWatch** scheme and the Watch as the destination, then Run.
   The first install goes over the air and is slow; keep the Watch on its
   charger, unlocked and awake. Signing is automatic: Xcode registers
   `com.spartatechnology.drtimer.watchkitapp` against team 675JQKFZ8G.
   If instead you run the **DRTimer** scheme on the iPhone, the Watch app rides
   along embedded and shows up in the iPhone's Watch app under Available Apps.
5. Open the **phone** app once, so it sends the flight list, then open the Watch
   app. Allow notifications at launch; the Health prompt comes when you tap a
   flight, not at launch.

Save a test flight on the phone with leg 1 = 1:00 and leg 2 = 1:00, plus one
longer flight with a 15-minute leg.

| # | Steps | Expected | Result |
|---|-------|----------|--------|
| a | Save a flight on the phone with the Watch app closed, then open the Watch app. Then turn **Bluetooth off on the phone** (or leave the phone behind) and open the Watch app again. | The flight is listed, with its leg count and total time, and a "Synced …" line. It is still listed with the phone away: the Watch keeps its own copy. | |
| b | Start a 1-minute leg, then **lower your wrist** and wait. | At time up the Watch vibrates repeatedly. Raising your wrist shows the time-up screen with the landmark and the overdue count already running. | |
| c | Start a **15-minute** leg and keep the wrist down for the whole leg. | Vibrates at the end. This is the check that the workout session really holds the app awake for a realistic leg. | |
| d | Start a 1-minute leg, then **force-quit the app** (or let the Watch suspend it). Wait past the end. | One notification buzz arrives, titled "Time's up" with the landmark. Reopening shows the time-up screen. | |
| e | At time up, tap **Next leg**. | The vibration stops immediately and does not resume, and the next leg starts counting. On the last leg the button reads **Finish**. | |
| f | While a leg counts, **tap once**. Then **long-press** and choose "Skip to next leg", and confirm. | A single tap does nothing. The long press opens the menu; skipping asks "Skip leg?" first, and only then moves to the next leg. | |
| g | Long-press mid-leg, choose **Pause**, wait, then long-press and choose **Resume**. | The clock freezes and the screen says paused; resuming continues from the frozen time, not from where it would have been. | |
| h | Relaunch the app mid-leg. Then relaunch it **after** the end time has passed. | Mid-leg it comes back counting with the right time left. After the end time it comes back on the time-up screen, vibrating, with the overdue count measured from the leg's own end — not from when you reopened it. | |
| i | First run on a clean install. | Health permission is asked for once; after allowing, the green workout indicator shows while a flight is open. Declining Health still lets you fly, with the app awake only while it is frontmost. | |
| j | Note the Watch battery % at the start of a 1–2 h run. | Note the % used per hour: ____ %/h. It must be affordable for your longest flight. | |
| k | Start a run on the Watch, then **delete or edit that flight on the phone** mid-run. | The run on the Watch carries on unchanged with its own copy; the list updates only once you leave the run. | |
| l | Delete every flight on the phone, then open the Watch app. | The Watch shows "No flights" and "Send flights from the iPhone." rather than a blank screen. | |
| m | Tap a flight by mistake, then **long-press** the ready screen and confirm "End flight". Repeat from a time-up screen, and **repeat mid-leg** (long-press while counting, choose "End flight", confirm). | You get back out of the flight without flying it. Mid-leg the menu's third item is **End flight** and it asks "End this flight?" first. Force-quitting instead should bring the run back, so this gesture is the only way out. | |
| n | In the Watch's Settings, turn **off** Health access (or notifications) for Pilot Timer, then open the flight list. | An orange line warns that the timer only runs while the app is open (or that there is no backup buzz). It disappears when access is restored, without relaunching. | |
| o | Long-press mid-leg to open the menu, then let the leg reach **time up** with the menu still open. Try each of Pause, Skip and **End flight**. | Note what happens. Pause and Skip do nothing once the leg has ended. End flight is the unknown one: the screen that owns its confirmation is torn down the moment the leg ends, so the dialog may never appear — record what it actually does. Known rough edge. | |
| p | Look at the bottom line of each run screen: ready, counting, counting on the **last leg** (no "next:" line), paused, and time up. | Every one carries a small grey hint — "hold for options" while counting or paused, "hold to end flight" on ready and time up. It is on one line and legible, and the big clock is still full size. (It sits slightly higher than before — the hint takes its row from the flexible spacers — which is expected.) | |
| q | Start a **2-minute** leg, long-press, end the flight, then lower your wrist and wait past where that leg would have ended. | No buzz and no notification arrive for the abandoned leg: the pending alert goes with the run. Relaunching the app does not bring the run back. | |

If **(c)** fails, the workout session is not holding the app awake and the Watch
app must not be relied on with the wrist down. If **(b)** or **(e)** fails, the
repeating alert is not working and the whole point of the Watch app is lost.
