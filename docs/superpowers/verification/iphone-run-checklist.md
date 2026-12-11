# Tapout iPhone test guide

Every check that only a real iPhone can prove, written out step by step. There are 199 checks in 22 sections, in the order to do them. Plan on about two days: sections 5 and 9 need waiting, and some checks run overnight.

## How to read this guide

Each check has the same parts:

- **Why:** what the check proves, in one line.
- **Do:** numbered steps. Do them in order and don't skip ahead.
- **Expect:** what you should see, hear or feel. Everything listed must happen for the check to pass.
- **If not:** what to write down, so the problem can be found.

Tick the box when a check passes. When one fails, leave it unticked and write under it: what you did, what you saw, the time, and any Lab log lines (Part A, step A3). A photo or screen recording helps a lot. The tag in brackets at the end of each check, like (4A), says which phase added it.

"Tapout" means the app. "Settings" alone means the iPhone's own Settings app; Tapout's own settings screen is called "Tapout's Settings".

---

## Part A: things you will do again and again

Read this part once. Later checks say "see A5" instead of repeating these steps.

**A1. Install a Debug build from Xcode.**
1. On the Mac, open `~/Documents/tapout/Tapout.xcodeproj` in Xcode.
2. Plug the iPhone into the Mac with a cable and unlock it. Tap **Trust** if it asks.
3. At the top of Xcode, click the device menu next to the scheme name **Tapout** and choose your iPhone.
4. Check the build type: **Product → Scheme → Edit Scheme… → Run → Info → Build Configuration: Debug**. Close the window.
5. Press **⌘R**. Xcode builds, installs and opens Tapout on the phone. The first time, iOS may refuse to open it: go to **Settings → General → VPN & Device Management**, tap your developer account, tap **Trust**, then press ⌘R again.
6. You can unplug the phone once Tapout is open. It keeps working.

**A2. Install a Release build.** Same as A1, but in step 4 choose **Build Configuration: Release**. A Release build has no Developer Lab and always uses the classic look. Set it back to Debug afterwards, or the next A1 install will also be Release.

**A3. Open the Developer Lab (Debug builds only).**
1. On Tapout's Home, tap the gear icon at the top to open Tapout's Settings.
2. Scroll to the very bottom. Under the version number ("Tapout 1.0"), tap **Developer Lab**.
3. The Lab opens as a sheet. Its sections, top to bottom:
   - **Screen Time:** Access (Approved, Denied or Not asked) and App Group (OK or Missing).
   - **Session:** State (Unlocked, "Locked 12:34", or "Open, relocks in 3:21"), Passes left, Relock via (leave it on **Warning**), and **Reset passes**.
   - **Surfaces:** the Widgets and Moments galleries.
   - **Living glass:** **Effects** (holds the look switch), **Preview onboarding**, **Battery and heat**.
   - **Log:** every lock, unlock, pass, schedule and monitor event, newest first, with the time and whether the app or the monitor wrote it. **Clear** empties it.
4. To report log lines, take a screenshot of the Log section.
5. Swipe the sheet down to close it.

**A4. Turn the new look (Living glass) on or off.**
1. Open the Lab (A3) and tap **Effects**.
2. The first row is **Living glass in the app**. Turn it on or off.
3. Close the Lab. The app, the widgets, the Live Activity and the blocked-app screen follow the switch.

**A5. Force quit Tapout.** Swipe up from the bottom edge and pause halfway to open the app switcher. Find Tapout's card and flick it up off the screen.

**A6. Change the clock by hand.**
1. **Settings → General → Date & Time**.
2. Turn **Set Automatically** off.
3. Tap the date and time underneath and pick a new date or time. Tap **Time Zone** to pick another city.
4. **Always turn Set Automatically back on when the check is done.** A wrong clock breaks other checks and other apps.

**A7. Text size and Bold Text.**
- Largest text: **Settings → Accessibility → Display & Text Size → Larger Text**. Turn on **Larger Accessibility Sizes** and drag the slider all the way right.
- Bold Text is on the **Display & Text Size** screen.
- Put the slider back on the middle mark and Bold Text off when done.

**A8. Reduce Motion.** **Settings → Accessibility → Motion → Reduce Motion**. To flip it quickly, add it to Control Center if your iOS offers it (**Settings → Control Center**).

**A9. VoiceOver.**
1. Set a shortcut first: **Settings → Accessibility → Accessibility Shortcut → VoiceOver**. Now three quick presses of the side button turn VoiceOver on or off.
2. With VoiceOver on: one tap selects an item and reads it; a double-tap anywhere activates the selected item; swiping right or left moves to the next or previous item; swiping up or down with one finger steps through the selected item's actions (such as "Start the 10-second countdown").
3. Three presses of the side button turn it off again.

**A10. Light and dark appearance.** Open Control Center (swipe down from the top-right corner), press and hold the brightness slider, and tap **Dark Mode**. Or use **Settings → Display & Brightness → Light / Dark**.

**A11. Low Power Mode.** **Settings → Battery → Low Power Mode**, or the battery button in Control Center.

**A12. Tapout's Screen Time access.** **Settings → Screen Time → Apps With Screen Time Access → Tapout**. If that row isn't on your iOS version, try **Settings → Apps → Tapout**. Turning it off revokes access. Turning it back on, or tapping Allow in Tapout, restores it.

**A13. Notifications.** **Settings → Notifications → Tapout → Allow Notifications**.

**A14. Widgets.**
- Home Screen: press and hold an empty spot on the Home Screen until the icons jiggle, tap **Edit** (or **+**) at the top left, then **Add Widget**, search **Tapout**, swipe to the size you want and tap **Add Widget**. Tap **Done**.
- Lock Screen: wake the phone without unlocking it, press and hold the Lock Screen, tap **Customize**, choose **Lock Screen**, tap the widget row under the clock, and add Tapout's circular or rectangular widget. Tap **Done**.
- Tinted or clear Home Screen: press and hold the Home Screen, tap **Edit → Customize**, then choose **Tinted** or **Clear**. Choose **Default** to go back.

**A15. Live Activities.** Tapout's own switch is the **Live Activity** row in Tapout's Settings. iOS has a second one under **Settings → Apps → Tapout → Live Activities** (or **Settings → Tapout**). The Live Activity shows on the Lock Screen and, on iPhones that have one, in the Dynamic Island (the black pill at the top). Press and hold the island to see the large view.

**A16. StandBy.** Turn on **Settings → StandBy**. Put the phone on a charger, turn it sideways, and lock it. StandBy fills the screen. In a dark room it turns red (night mode).

**A17. Always-On display** (iPhone 14 Pro and later). Turn on **Settings → Display & Brightness → Always On Display**. Lock the phone and wait: the screen dims but stays visible.

**A18. Restart the iPhone.** Hold the side button and either volume button until the slider appears, slide to power off, wait 10 seconds, then hold the side button until the Apple logo shows. Unlock with your passcode.

**A19. Which apps to block.** Pick apps you can live without for a day, plus one category (for example Social or Games). Don't block Phone, Messages, Settings or Maps.

---

## Before you start

- [ ] **Signing is ready.**
  - **Why:** an install fails if any of the four parts of Tapout can't be signed.
  - **Do:** 1. In Xcode, click the blue **Tapout** project at the top of the file list. 2. For each target (**Tapout, TapoutMonitor, TapoutShield, TapoutWidgets**), open **Signing & Capabilities**. 3. Check that **Automatically manage signing** is on and **Team** is your account.
  - **Expect:** no red errors under any of the four.
  - **If not:** copy the red error text.

- [ ] **The App Group is on all four.**
  - **Why:** the app, the background monitor, the blocked-app screen and the widgets share the lock through it.
  - **Do:** on the same tab for each target, look under **App Groups**. TapoutShield gained it most recently, so open its tab and wait a few seconds for Xcode to refresh its profile.
  - **Expect:** `group.com.raphymuthu.tapout` is ticked on all four.

- [ ] **Two NFC tags are ready.**
  - **Why:** one gets paired; the other tests the "not your tag" path.
  - **Do:** have two sticker tags (NTAG213, 215 or 216). Write "PAIR" on one and "UNKNOWN" on the other.
  - **Expect:** both are to hand. Also have one bank, office or transit card ready for section 20.

- [ ] **Screen Time permission is in place.**
  - **Why:** without Apple's Family Controls (Development) permission, nothing can be blocked.
  - **Do:** nothing, if earlier builds already blocked apps on this phone.
  - **Expect:** after onboarding, Lab (A3) → Screen Time → Access reads **Approved**.

- [ ] **A Release build can be signed too.**
  - **Why:** a Release signing problem should show now, not on launch day.
  - **Do:** follow A2 once and let it install, then reinstall Debug with A1.
  - **Expect:** both install and open.

- [ ] **A second iPhone without a Dynamic Island (optional).**
  - **Why:** the Live Activity looks different on those phones.
  - **Expect:** if you have one (an SE, or an iPhone 13 or older), keep it for section 6.

## 1. Setup and signing

- [ ] **Note existing schedules.** (4B)
  - **Why:** schedules start working as soon as Tapout is installed, and could lock you unexpectedly.
  - **Do:** open Tapout → **Modes** tab, open each mode and write down its days and times, if it has any.
  - **Expect:** you know which modes will lock by themselves, and when.

- [ ] **Install a Debug build.** (4A)
  - **Do:** follow A1.
  - **Expect:** Tapout installs and opens.
  - **If not:** copy Xcode's error from the Issue navigator (the warning-triangle icon on the left).

- [ ] **Add the small widget.** (5)
  - **Do:** follow A14 to add Tapout's **small** Home Screen widget, then look at it.
  - **Expect:** it reads **Unlocked**. "0m" today is normal on a fresh install. The real test that widgets share the lock comes with the first lock in section 3.

- [ ] **Reset passes.** (4A)
  - **Do:** open the Lab (A3) and tap **Reset passes** under Session.
  - **Expect:** Passes left reads **5 of 5**, and Tapout's Settings shows 5/5 under Emergency passes.

- [ ] **App icon.** (6)
  - **Do:** look at Tapout's icon on the Home Screen, in **Settings → Apps → Tapout**, and in Spotlight (swipe down on the Home Screen and type "Tapout").
  - **Expect:** an ember (orange-red) orb with a full ring on near-black, sharp, with no see-through corners or odd edges.

## 2. First launch and onboarding

- [ ] **Fresh onboarding.** (4A, 6, 7)
  - **Why:** this is a new user's first five minutes.
  - **Do:**
    1. Delete Tapout: press and hold its icon → **Remove App → Delete App → Delete**.
    2. Reinstall with A1.
    3. **Welcome:** tap the button to continue.
    4. **Screen Time:** tap to allow. iOS asks for permission; tap **Continue** and confirm with Face ID or your passcode.
    5. **Apps:** the app picker opens. Choose a few apps (A19) and tap **Done**.
    6. **Focus time:** pick a time of day, and note it.
    7. **Your interests:** this is a screen of its own. Tap **Continue** with nothing picked to check that works. (Go back first and pick some if you want them; they appear later in Insights.)
    8. **Pair your first tag:** tap to scan and hold the PAIR tag flat against the top of the back of the iPhone until it reads.
    9. Name it and tap **Save place**.
  - **Expect:** the steps appear in that order. When the tag is found, the field above the name says **"Name this Tag"**. After saving, Home opens.
  - **If not:** note which step went wrong.

- [ ] **No Screen Time flash.** (4A, 7)
  - **Why:** an earlier build briefly showed "Allow Screen Time" by mistake.
  - **Do:** 12 times in all, alternating: force quit (A5) and reopen Tapout; or go to the Home Screen and come back.
  - **Expect:** the "Allow Screen Time" page never appears, not even for a moment.
  - **If not:** note which kind of opening caused it, and how often.

- [ ] **Notifications are asked.** (4B)
  - **Do:** watch for iOS's notification prompt (at launch, or during onboarding). Tap **Allow**.
  - **Expect:** the prompt appears once, and A13 shows notifications allowed.

- [ ] **Unknown tag.** (4A, 6)
  - **Do:** on Home, tap **Scan** and hold the UNKNOWN tag to the phone.
  - **Expect:** a screen says **"That's not one of your tags."** and you feel a warning buzz.

## 3. Pairing and locking

- [ ] **Set up a mode.** (4A)
  - **Do:**
    1. **Modes** tab → open the selected mode → **Edit**.
    2. In the block section, open the app picker. Choose a whole category (for example **Social**) and one single app (for example a game). Tap **Done**, then **Save**.
    3. In the same editor, tap the **Always allowed** row and pick one app from inside that category. Tap **Done**, then **Save**.
  - **Expect:** the editor shows the blocked items and "1 app" next to Always allowed.

- [ ] **Lock with the tag.** (4A, 5)
  - **Do:** on Home, tap **Scan** and hold the PAIR tag to the phone. Then go to the Home Screen and look at the small widget.
  - **Expect:** two firm taps a split second apart, the orb seals with an ember ring, and the timer starts at 0:00 and counts up. The widget changes to **Locked** within a few seconds. Note how the lock moment feels next to the system's scanning sheet.
  - **If not:** if the widget still says Unlocked after a minute, the App Group isn't ticked for TapoutWidgets.

- [ ] **The blocked-app screen.** (4A, 7)
  - **Do:** open an app from the blocked category, then the single blocked app.
  - **Expect:** both show the **Sealed** screen: a glass orb in an ember ring with a soft glow, "Sealed", "Tap a tag to open this app.", and an ember **Close** button. Note how big the orb looks, whether its edges are crisp, whether the glow is soft with no visible square around it, and what Close does.

- [ ] **Always allowed still opens.** (4A)
  - **Do:** open the app you put in Always allowed.
  - **Expect:** it opens normally.

- [ ] **Force quit keeps the lock.** (4A)
  - **Do:** force quit Tapout (A5), open a blocked app, then reopen Tapout.
  - **Expect:** the app is still Sealed. Tapout is still locked and its timer kept counting while closed.

- [ ] **Read-only while locked.** (4A)
  - **Do:** while locked, open Tapout's Settings and the Modes tab and try to change things.
  - **Expect:** Settings shows a locked banner and lock symbols, and its controls are greyed out. A mode's Edit button reads **View**, and nothing in it can be changed.

- [ ] **Unlock and the first milestone.** (4A, 7)
  - **Do:**
    1. Tap **Scan** and hold the PAIR tag.
    2. Watch the **First lock** cover that follows your first finished lock.
    3. Tap **Share**, cancel the share sheet, then tap **Done**.
    4. On a later milestone, tap **Done** within the first second.
    5. Once, with Reduce Motion on (A8), watch a milestone cover open.
  - **Expect:** one soft tap, and blocked apps open. On the cover: three rings appear from the outside in and the orb fades up; the seal ring sweeps closed as the ember glow rises; the title and the line under it fade up; one light tap and a faint ripple as the seal closes. Share and Done work. After a quick Done, no tap is felt once the cover is gone. With Reduce Motion it simply fades in.

- [ ] **Screen Time access turned off.** (4A, 7)
  - **Do:**
    1. Lock with the tag.
    2. Turn off Tapout's Screen Time access (A12).
    3. Switch back to Tapout without force quitting, and count about 1.5 seconds.
    4. Try a blocked app and note whether it opened while access was off.
    5. In Tapout, tap **Allow** (or **Open Settings** and turn access back on).
    6. Switch away from Tapout and back, twice.
    7. Repeat steps 2 to 5, but force quit (A5) and reopen Tapout instead of switching back.
  - **Expect:** Home shows briefly, then the Screen Time page appears. After Allow, Home returns and blocked apps are Sealed again. Switching away and back doesn't bring the page back.

## 4. Emergency passes

- [ ] **Use a pass.** (4A)
  - **Do:** lock with the tag. On Home, tap **Emergency pass · 5 left**. Press and hold the big circle; let go at about 5 seconds once, then hold for the full 10 seconds.
  - **Expect:** letting go early resets the count to 10. After a full 10 seconds the ring fills, you feel a tap and blocked apps open. Home shows "Relocks in" with a 5-minute countdown and 4 passes left.

- [ ] **Relock with Tapout closed.** (4A)
  - **Do:** right after using a pass, force quit Tapout (A5). Wait 5½ minutes. Open a blocked app. Then open Tapout and the Lab (A3).
  - **Expect:** the app is Sealed again. Tapout is locked and its timer is about 5 minutes behind the time since you locked (pass time doesn't count). The Lab log shows the monitor's relock lines, for example "intervalWillEndWarning: relocked, 2s after relock time".

- [ ] **Second pass within 10 minutes.** (4A)
  - **Do:** within 10 minutes of the first pass, use another one, and time it.
  - **Expect:** apps stay open the full 5 minutes, not closed at once.

- [ ] **Relock now.** (5)
  - **Do:** during a pass, tap **Relock now** on Home.
  - **Expect:** locked again at once, and the timer carries on.

- [ ] **Pass count survives reinstall.** (4A)
  - **Do:** note the passes left. Unlock with the tag. Delete Tapout, reinstall it (A1) and finish onboarding.
  - **Expect:** the same number of passes. Deleting also removed the widget; section 7 adds it back.

- [ ] **Restart while locked.** (4A)
  - **Do:** lock with the tag, restart the iPhone (A18), then open a blocked app.
  - **Expect:** still Sealed after the restart. Widgets before the first unlock are checked in section 9.

## 5. Schedules (some need waiting)

Do section 3 first. Keep the Lab's log (A3) handy: every schedule event writes a line there. To make a schedule: **Modes** → open a mode → **Edit** → pick the days and the start and end times → **Save**. A schedule must be at least 15 minutes long.

- [ ] **Create a test schedule.** (4B)
  - **Do:** 1. Give a mode at least one app. 2. Give it a schedule for today that starts about 3 minutes from now, lasts at least 15 minutes, and also includes tomorrow. 3. Allow notifications if asked. 4. Force quit Tapout (A5) and lock the phone.
  - **Expect:** saving works and the mode shows its days and times.

- [ ] **The start time.** (4B)
  - **Do:** wait for the start time. Then open a blocked app, open Tapout, and open the Lab.
  - **Expect:** a notification names the mode and says "Locked until you tap a tag." The blocked app is Sealed. Tapout is Locked, the mode pill shows that mode, and the timer counts from the start time, not from when you opened Tapout. The Lab has a "Scheduled lock: <mode>" line with an access readout in brackets.

- [ ] **Unlock inside the window.** (4B)
  - **Do:** during the window, unlock with your tag. Force quit Tapout, wait 2 minutes and reopen it.
  - **Expect:** still unlocked, and no new "Scheduled lock" line in the Lab.

- [ ] **Window end while locked.** (4B)
  - **Do:** lock with your tag before the window ends and let the end time pass.
  - **Expect:** still locked (schedules never unlock), and the Lab shows "Schedule window ended". Then unlock with your tag.

- [ ] **Tapout open at the start.** (4B)
  - **Do:** move a schedule's start to 2 minutes from now (it must be saved outside its own window; see "Edit into a running window" below) and keep Tapout open on Home.
  - **Expect:** within about a second of the start time, Home flips to Locked with the scheduled mode.

- [ ] **A day not in the schedule.** (4B)
  - **Do:** on a day the schedule doesn't include, be around at its start time.
  - **Expect:** nothing locks, and the Lab shows "Schedule skipped: not a scheduled day".

- [ ] **No apps, or no tag.** (4B)
  - **Do:** 1. Make a second mode with a schedule but no apps, and wait for its start. 2. Separately, remove every paired place in **Places** (only for this test), give a schedule a start in 3 minutes, and wait. Re-pair your tag afterwards.
  - **Expect:** 1. A notification: "Didn't lock: no apps chosen." 2. A notification: "Didn't lock: no tag paired."

- [ ] **Edit into a running window.** (4B)
  - **Do:** edit a schedule so its window is already running (for example, start 5 minutes ago, end in an hour) and save.
  - **Expect:** the Lab shows "Schedule started" and then "Schedule skipped: saved during this window". Nothing locks until the next window.

- [ ] **Screen Time off at a window.** (4B)
  - **Do:** turn off Tapout's Screen Time access (A12) a few minutes before a window. Wait for the start. Then, in Tapout, allow access again from its page without force quitting, and wait for the next window.
  - **Expect:** a notification "Didn't lock: Screen Time is off." (note the Lab's access readout). The next window locks normally.

- [ ] **Pass during a scheduled lock.** (4B)
  - **Do:** during a scheduled lock, use a pass, then force quit Tapout.
  - **Expect:** apps relock after 5 minutes, still in the scheduled mode.

- [ ] **Notifications off.** (4B)
  - **Do:** turn Tapout's notifications off (A13) and let a window start.
  - **Expect:** it still locks, just with no notification.

- [ ] **Deleted mode.** (4B)
  - **Do:** delete a scheduled mode (**Modes** → mode → **Edit** → **Delete**) before its window.
  - **Expect:** nothing happens at its start time.

- [ ] **It repeats tomorrow.** (4B)
  - **Do:** leave the first test schedule in place until tomorrow.
  - **Expect:** at the same time tomorrow it locks again, with a notification.

- [ ] **Scheduled lock with Tapout closed: widgets and Live Activity.** (5)
  - **Do:** let a schedule lock while Tapout is closed, look at the widgets, then tap the notification.
  - **Expect:** the widgets change to Locked within a minute or so. Tapping the notification opens Tapout and the Live Activity starts.

## 6. Live Activity

- [ ] **Starts on lock.** (5)
  - **Do:** lock with your tag. Go to the Home Screen, look at the Dynamic Island, press and hold it, then lock the phone and look at the Lock Screen.
  - **Expect:** a small ember orb and a ticking timer in the island (compact). The large view shows the mode and "Sealed at <place>". The Lock Screen shows a card with a ticking timer. If another app also has an activity, Tapout shows as a small dot (minimal).

- [ ] **Timers tick.** (5)
  - **Do:** watch the Lock Screen card with the screen lit, then let it dim.
  - **Expect:** the digits tick while lit. On the dimmed Lock Screen the timer may show dashes; that's iOS, not a bug.

- [ ] **During a pass.** (5)
  - **Do:** use a pass and look at the card; wait for the relock and look again.
  - **Expect:** "Open · Relocks in" and the countdown on one line. After the relock, the locked timer again, without the 5 pass minutes.

- [ ] **Unlock ends it.** (5)
  - **Do:** unlock with your tag.
  - **Expect:** the Live Activity disappears.

- [ ] **Tapout's switch.** (5)
  - **Do:** while locked, turn Live Activity off in Tapout's Settings, then on again.
  - **Expect:** the activity ends, then comes back.

- [ ] **iOS's switch.** (5)
  - **Do:** while locked, turn off Tapout's Live Activities in iOS Settings (A15), then on, then open Tapout.
  - **Expect:** Tapout doesn't crash, and the activity is back after you open Tapout.

- [ ] **Swipe it away.** (5)
  - **Do:** on the Lock Screen, swipe the card left and tap **Clear**. Then open Tapout.
  - **Expect:** it comes back. This is on purpose.

- [ ] **Largest text and Bold Text.** (5)
  - **Do:** set the largest text and Bold Text (A7), then look at the Lock Screen card while locked.
  - **Expect:** everything fits, with nothing cut off or overlapping. Reset the text afterwards.

- [ ] **Light and dark wallpapers.** (5)
  - **Do:** look at the card on a light wallpaper and on a dark one.
  - **Expect:** the text stays readable on both.

- [ ] **Always-On.** (5)
  - **Do:** with Always-On on (A17), lock the phone and wait for it to dim.
  - **Expect:** the card is readable and dimmed properly, not glaring.

- [ ] **Phone without a Dynamic Island.** (5)
  - **Do:** if you have one, install Tapout there and lock.
  - **Expect:** the Lock Screen card and the banner at the top look right.

- [ ] **StandBy.** (5)
  - **Do:** lock with your tag, then put the phone into StandBy (A16). Try it in a dark room too.
  - **Expect:** the Live Activity shows full screen, and in night mode it isn't glaring.

- [ ] **Timers over 1 hour and 10 hours.** (5)
  - **Do:** look at the card, the island and the widgets once a lock passes 1 hour, and again after 10 hours (section 9).
  - **Expect:** "1:02:15" and "10:02:15" fit everywhere, with nothing cut off.

## 7. Widgets

- [ ] **Add all four.** (5)
  - **Do:** add the small and medium widgets to the Home Screen, and the circular and rectangular ones to the Lock Screen (A14).
  - **Expect:** all four appear and read Unlocked with today's time.

- [ ] **Locked.** (5)
  - **Do:** lock with your tag and look at each widget.
  - **Expect:** every one says Locked and its timer ticks.

- [ ] **Pass.** (5)
  - **Do:** use a pass and look; then force quit Tapout and watch the widgets at the relock time.
  - **Expect:** "Open" with a countdown everywhere. At the relock they show the locked timer again, without the 5 minutes.

- [ ] **Unlocked.** (5)
  - **Do:** unlock with your tag.
  - **Expect:** the widgets show today's locked time.

- [ ] **Tinted Home Screen.** (6)
  - **Do:** switch the Home Screen to Tinted (A14).
  - **Expect:** the small and medium widgets show a flat orb with an accented ring and today's bar in the tint. Everything is readable.

- [ ] **Clear Home Screen, and full color.** (6)
  - **Do:** switch to Clear; then back to Default in light and in dark (A10).
  - **Expect:** the same flat orb, readable on the clear background. In full color the glass orb looks unchanged in light and dark.

- [ ] **StandBy small widget.** (5)
  - **Do:** in StandBy (A16), swipe sideways to the widget page that shows Tapout's small widget (add it there if needed by pressing and holding).
  - **Expect:** clearly readable, in night mode too.

- [ ] **Lock Screen widgets.** (5)
  - **Do:** look at the circular and rectangular widgets on a light wallpaper, a dark one, and in Always-On.
  - **Expect:** legible in all three.

## 8. Recap

- [ ] **Share the week.** (5)
  - **Do:** on the **Insights** tab, tap the share button. Share to Photos (and, if you use it, Instagram Stories).
  - **Expect:** the share sheet shows a "Your week" image preview, and sharing works.

- [ ] **Image size.** (5, 6)
  - **Do:** open the saved image in Photos and swipe up (or tap ⓘ) to see its details.
  - **Expect:** 1080 × 1920.

- [ ] **Looks right.** (5)
  - **Do:** compare the saved image with the preview.
  - **Expect:** the same, with the right fonts and nothing cut off.

## 9. Long-running and overnight checks

- [ ] **Lock over 8 hours.** (5)
  - **Do:** lock before bed and leave it locked for over 8 hours. In the morning, open a blocked app, then open Tapout.
  - **Expect:** blocked apps stayed Sealed all night. The timer is right. iOS ends a Live Activity after 8 hours; it comes back once you open Tapout.

- [ ] **Overnight schedule.** (4B)
  - **Do:** together with the check above, give a mode a schedule that crosses midnight, for example 11 PM to 6 AM.
  - **Expect:** it locks at the start and stays locked past the end until you tap your tag.

- [ ] **Timer over 10 hours.** (5)
  - **Do:** once a lock passes 10 hours, look at the Live Activity card, the island and every widget.
  - **Expect:** "10:xx:xx" fits everywhere.

- [ ] **Across midnight.** (5)
  - **Do:** keep a lock running across midnight, then look at the widgets and Insights the next morning.
  - **Expect:** "today" restarted at midnight, and the lock's time is split between the two days.

- [ ] **Restart, then widgets before the first unlock.** (5)
  - **Do:** while locked, restart the iPhone (A18). Before entering your passcode, look at the Lock Screen widgets. Then unlock the phone and look again.
  - **Expect:** before unlocking they show something sensible: no crash, no stale "Open". After unlocking they update.

## 10. Reset

- [ ] **Unlock and tidy up.** (4B)
  - **Do:** unlock with your tag. Delete the test schedules and any test places and modes you added.
  - **Expect:** only the modes and places you really use remain.

- [ ] **Reset passes.** (4A)
  - **Do:** in a Debug build, Lab → **Reset passes**.
  - **Expect:** 5 of 5. This is the only way to refill passes; deleting the app doesn't, on purpose. For a clean start before release, reset in Debug, then install Release.

- [ ] **Release build.** (5, 6)
  - **Do:** install a Release build (A2). Quickly repeat section 3 (lock, Sealed, unlock), section 6 and section 7.
  - **Expect:** everything works the same, and Tapout's Settings has no Developer Lab at the bottom.

- [ ] **Report.** (4A, 4B, 5, 6)
  - **Do:** send every result, plus anything that looked or felt wrong: haptics, the lock moment, the milestone cover.

## 11. Phase 7 extras

Checks for things Phase 7 changed after your first run.

- [ ] **Cold launch after a restart.** (7)
  - **Do:** restart the iPhone (A18), unlock it, wait 10 seconds, then open Tapout. Then force quit (A5) and open it again.
  - **Expect:** the Allow Screen Time page never appears, not even briefly.
  - **If not:** note how long after the restart it flashed.

- [ ] **A dozen ordinary launches.** (7)
  - **Do:** open Tapout twelve times in all, mixing: after a force quit, from the Home Screen, from Control Center (open it, close it), and by tapping a Tapout notification.
  - **Expect:** no flash of the Screen Time page.

- [ ] **Revoke, then scan at once.** (7)
  - **Do:** turn off Tapout's Screen Time access (A12), switch back to Tapout, and within a second tap **Scan** and hold your tag.
  - **Expect:** when the scanning sheet closes, the Screen Time page appears within about 2 seconds.

- [ ] **Cancel the tag sheet in onboarding.** (7)
  - **Do:** use Lab → **Preview onboarding**, or a fresh install. On "Pair your first tag", start a scan and tap **Cancel** on the system sheet.
  - **Expect:** you stay on that step, scanning works again, and **Not now** still finishes onboarding.

- [ ] **Places pairing label.** (7)
  - **Do:** **Places** tab → add a tag → scan a new tag.
  - **Expect:** the field above the name reads "Name this Tag".

- [ ] **Sealed in light and dark.** (7)
  - **Do:** while locked, open a blocked app in light appearance and again in dark (A10). If a mode blocks a website, open it in Safari.
  - **Expect:** always the dark Sealed screen. Safari shows the same screen for a blocked site.

- [ ] **Milestone Close.** (7)
  - **Do:** on a fresh milestone cover: 1. tap the top-right Close quickly, a few times on different milestones; 2. open Share and cancel it; 3. turn on Reduce Motion from Control Center while the cover is open; 4. try the largest text (A7); 5. look at it in light appearance.
  - **Expect:** 1. it closes every time. 2. The sequence doesn't replay. 3. The orb and words stay visible. 4. Share and Done stay on screen. 5. The glow is gentle, not a flat disc.

- [ ] **Release look.** (7)
  - **Do:** in a Release build (A2), open a blocked app, then Tapout's Settings.
  - **Expect:** the Sealed screen shows the glass orb, not flat circles (flat circles would mean its image didn't load). Settings has no Developer Lab.

## 12. Phase 8: timer lock

Needs a mode with apps chosen, and notifications allowed. The first three checks matter most: only an iPhone can prove them.

- [ ] **Start a timer.** (8)
  - **Do:** on Home (unlocked), tap **Timer**. Look at the sheet. Choose 15 min and tap **Start**.
  - **Expect:** the sheet shows a duration, a wheel (or a dial if the new look is on and text is normal size), five quick-pick chips and "Locks <mode>'s apps". After Start: two firm taps, the orb seals, the big number counts **down** from 15:00, the label reads "Locked · timer", and "Ends at" shows the right clock time. No tag needed. Blocked apps are Sealed.

- [ ] **Timer ends with Tapout open.** (8)
  - **Do:** start a 5-minute timer and type something in "What's it for?". Stay in Tapout until it ends. Tap **Done**.
  - **Expect:** at 0:00 one soft tap, a **Time's up** cover ("5 min locked. Your apps are open."), and blocked apps open. After Done, "Did you do it?" asks about what you wrote.

- [ ] **Timer ends with Tapout closed.** (8)
  - **Do:** start a 15-minute timer, force quit Tapout (A5) and lock the phone. Note the exact time it should end. After it ends, open a blocked app, then Tapout, then the Lab.
  - **Expect:** a "Time's up" notification near the end time and the blocked app opens. Tapout shows the Time's up cover once, Home is unlocked, and Insights counts 15 minutes. The Lab has a "timer: finished" line from the monitor. Note how many seconds or minutes late the apps opened.

- [ ] **Short timer with Tapout closed.** (8)
  - **Do:** repeat the check above with 5 minutes.
  - **Expect:** write down which happened: apps opened on time, a few minutes late, or only when you opened Tapout.

- [ ] **End a timer early with your tag.** (8)
  - **Do:** start a 30-minute timer, then tap **Scan** and hold your tag. Wait past the 30 minutes.
  - **Expect:** it unlocks with one soft tap, Home shows Unlocked, no Time's up cover, and nothing happens at the 30-minute mark.

- [ ] **End a timer early with a pass.** (8)
  - **Do:** start a 30-minute timer and use a pass (section 4).
  - **Expect:** apps open for 5 minutes, then relock, and the timer's countdown kept running during the pass (it doesn't pause).

- [ ] **Timer ends during a pass.** (8)
  - **Do:** start a 5-minute timer. After about 4 minutes, use a pass, so the pass is still open when the timer ends.
  - **Expect:** at the timer's end the apps stay open and Home is unlocked.

- [ ] **Quit and restart during a timer.** (8)
  - **Do:** start a 15-minute timer, force quit Tapout, then restart the iPhone (A18). Open a blocked app; open Tapout before the end; wait for the end.
  - **Expect:** Sealed after the restart, the countdown is right in Tapout, and it unlocks at the end.

- [ ] **No apps chosen.** (8)
  - **Do:** select a mode that blocks nothing (mode pill on Home), then tap **Timer**.
  - **Expect:** the sheet says "Choose apps in Modes first" and Start is greyed out.

- [ ] **No tag paired.** (8)
  - **Do:** remove every place in **Places** (only for this test), then open **Timer**. Re-pair afterwards.
  - **Expect:** the sheet says "No tag is paired. Only the timer or an emergency pass will open your apps." Start still works.

- [ ] **Widgets and Live Activity count down.** (8)
  - **Do:** during a timer, look at the Lock Screen card, the island (compact, large and minimal), the Home Screen widgets and the Lock Screen widgets. Look again after the end.
  - **Expect:** all count **down** with "left", not up. After the end they show Unlocked. At 10 hours or more they still fit.

- [ ] **A schedule starts during a timer.** (8)
  - **Do:** give a mode a schedule (for example from 18:00) and start a 1-hour timer half an hour before it (17:30). Close Tapout. Wait for the timer to end inside the window, then open Tapout.
  - **Expect:** nothing changes at 18:00 (Lab: "Schedule skipped: already locked"). When the timer ends at 18:30, the apps stay Sealed, now under the scheduled mode. With Tapout closed, the notification's title is the mode's name and its text is "Timer done. Locked until you tap a tag." The Lab shows "timer: finished, handed over to <mode>". The Time's up cover shows an ember orb with a full ring and "<length> done. <Mode> is locked until you tap a tag." There's no unlock tap. Home shows the scheduled mode locked, and your tag opens it. Insights keeps two separate records, the second starting at the timer's end. (If you had already unlocked with your tag in that window, or the window ended before the timer, the apps open instead.)

- [ ] **Timer ends outside every window.** (8)
  - **Do:** start a timer that ends when no schedule is running.
  - **Expect:** apps open as usual: "Time's up", "<length> locked. Your apps are open." and the unlock tap (or the notification, if Tapout is closed).

- [ ] **Notifications off.** (8)
  - **Do:** turn Tapout's notifications off (A13), start a 5-minute timer and close Tapout.
  - **Expect:** it still ends on time; only the notification is missing.

- [ ] **The wheel and the sheet.** (8)
  - **Do:** in the timer sheet (classic look), scroll the wheel to both ends and tap each chip. Try light appearance and the largest text (A7).
  - **Expect:** the wheel stops at 5 minutes and 12 hours; chips move the wheel; the sheet is usable in light and at the largest text.

## 13. Phase 9: living glass

Lab → Effects should read **Glass shader: In this build**. The glass orb has only been seen on the simulator so far.

- [ ] **Switch on.** (9)
  - **Do:** turn on Living glass (A4) and look at Home.
  - **Expect:** the glass orb: stronger than the classic one, with light moving inside.

- [ ] **Tilt.** (9)
  - **Do:** tilt the phone slowly in every direction, then hold it still.
  - **Expect:** the highlight follows smoothly with no jitter, and settles when you hold still.

- [ ] **Ripple on lock and unlock.** (9)
  - **Do:** lock with your tag, then unlock.
  - **Expect:** a ripple travels out from the orb each time Home shows the new state.

- [ ] **The lock moment.** (9)
  - **Do:** lock with your tag and watch closely.
  - **Expect:** two taps, then a soft swell, in the same order as the classic look, with no stutter.

- [ ] **Haptic patterns.** (9)
  - **Do:** Lab → Effects → Haptics. Play lock, unlock, detent, scrub and paired.
  - **Expect:** each feels different and right for what it means. Note any that don't.

- [ ] **Haptics after the background.** (9)
  - **Do:** play a haptic, go to the Home Screen for a few seconds, come back and play another.
  - **Expect:** no crash, and the haptic plays.

- [ ] **Reduce Motion.** (9)
  - **Do:** turn on Reduce Motion (A8) and look at Home; turn it off.
  - **Expect:** the classic still orb while it's on; the glass orb comes back when off.

- [ ] **Low Power Mode.** (9)
  - **Do:** turn on Low Power Mode (A11), then off.
  - **Expect:** the classic orb while on; glass again when off.

- [ ] **Light appearance.** (9)
  - **Do:** switch to light (A10).
  - **Expect:** the glass orb keeps its slate and ember colors and reads clearly.

- [ ] **Largest text.** (9)
  - **Do:** set the largest text (A7) and look at Home.
  - **Expect:** the orb shrinks and nothing overlaps.

- [ ] **Battery and heat.** (9, 14)
  - **Do:**
    1. Unplug the phone and set a brightness you'll keep for every run.
    2. Lab → **Battery and heat**. Type a label such as "Home, switch on" and tap **Start**.
    3. Close the Lab and leave Home open for about an hour. The screen stays awake by itself.
    4. Open the Lab → Battery and heat → **Stop**.
    5. Do the same with the switch off ("Home, switch off").
  - **Expect:** both reports show a drain rate per hour and the worst heat. Compare them: the glass look should not drain much faster or run hot.

- [ ] **Switch off.** (9)
  - **Do:** turn Living glass off (A4) and look around the app.
  - **Expect:** every screen looks exactly as it did before.

## 14. Phase 10: Home and the lock moment

Living glass on (A4) for all of these.

- [ ] **Timer dial.** (10)
  - **Do:** tap **Timer**. Drag your finger clockwise around the dial, past 12 o'clock, then back.
  - **Expect:** a dial, not the wheel. One small tick per 5 minutes and the outer ring fills. Past 12 o'clock the inner ring starts filling, up to 2 hours, then it stops. Dragging back unwinds it.

- [ ] **Dial precision.** (10)
  - **Do:** set exactly 25 min, then exactly 1 h 35 min.
  - **Expect:** both are easy to land on without fighting the dial.

- [ ] **The dial doesn't move the sheet.** (10)
  - **Do:** drag downward on the lower half of the dial.
  - **Expect:** the value changes; the sheet doesn't move or close.

- [ ] **Longer.** (10)
  - **Do:** tap **Longer**.
  - **Expect:** the wheel appears at 3 hours and goes up to 12 hours. Start works.

- [ ] **Wheel at large text and with VoiceOver.** (10)
  - **Do:** open Timer at an accessibility text size (A7), then separately with VoiceOver on (A9).
  - **Expect:** both times the sheet shows the wheel instead of the dial.

- [ ] **Lock moment.** (10)
  - **Do:** lock with your tag.
  - **Expect:** one orb turns from slate to ember while the ring sweeps closed, one ripple goes out, the background warms. Two taps, then a soft swell.

- [ ] **Unlock haptic.** (10)
  - **Do:** unlock with your tag.
  - **Expect:** one soft tap and a fainter echo.

- [ ] **Warmth and readability.** (10)
  - **Do:** look at Home locked and unlocked, in a dark room and in daylight.
  - **Expect:** the glow is soft and the words stay readable.

- [ ] **Time's up and milestone.** (10)
  - **Do:** let a timer end; earn or preview a milestone (Lab → Moments).
  - **Expect:** both show the glass orb, and Time's up warms in.

- [ ] **Switch off.** (10)
  - **Do:** turn Living glass off (A4), open Timer, lock and unlock.
  - **Expect:** the wheel, the classic lock moment and the old haptics are back.

## 15. Phase 10b: Home boost

Living glass on.

- [ ] **Look.** (10b)
  - **Do:** look at Home.
  - **Expect:** the stronger glass orb with light moving inside, a breathing glow filling the screen, and frosted buttons and tab bar.

- [ ] **Tap the orb.** (10b)
  - **Do:** tap the orb while unlocked; then lock and tap it again.
  - **Expect:** unlocked: a ripple, a little bounce and a tick. Locked: tapping it starts a scan.

- [ ] **Lock bloom.** (10b)
  - **Do:** lock with your tag.
  - **Expect:** ember light spreads from the orb across the screen and settles into the locked glow with no jump.

- [ ] **Smooth and readable.** (10b)
  - **Do:** scroll the intention suggestions, switch tabs, watch the countdown. Read the small text in light and dark, indoors and outdoors.
  - **Expect:** everything stays smooth, and the small text is readable on the glow.

- [ ] **Battery with the boost.** (10b)
  - **Do:** if you ran section 13's battery runs on an older build, run them again on this one.
  - **Expect:** reports from this build.

- [ ] **Switch off.** (10b)
  - **Do:** turn Living glass off.
  - **Expect:** Home looks exactly as before.

## 16. Phase 11: Insights

Living glass on.

- [ ] **Look.** (11)
  - **Do:** open **Insights**.
  - **Expect:** the glow behind it, frosted cards, seven glass columns for the week, a five-week heatmap and a streak tile.

- [ ] **Scrub the chart.** (11)
  - **Do:** drag your finger sideways across the columns and let go. Tap the picked column again. Try to pick a day after today.
  - **Expect:** one column lifts and glows under your thumb, the big number and title follow, one light tick per day. It stays picked when you let go; tapping it again returns to the week. Future days can't be picked.

- [ ] **Scrolling over the charts.** (11)
  - **Do:** start swipes up and down with your finger on the columns, then on the heatmap.
  - **Expect:** the page scrolls every time, and no day gets picked by accident.

- [ ] **Heatmap.** (11)
  - **Do:** tap days, and drag along a week.
  - **Expect:** an outline and the line below follow your finger. Days before your first lock and after today are faint and can't be picked. Darker cells match the days you locked longer.

- [ ] **Streak and tiles.** (11)
  - **Expect:** the streak and every tile match your real history.

- [ ] **Share.** (11)
  - **Do:** share the week to Photos and to Instagram Stories if you use it.
  - **Expect:** the image has the glass columns and looks right in both.

- [ ] **VoiceOver.** (11)
  - **Do:** with VoiceOver on (A9), select the chart and swipe up and down; then explore the heatmap.
  - **Expect:** the chart is read as one adjustable item and up/down moves a day. On the heatmap only days with locked time are read.

- [ ] **Reduce Motion.** (11)
  - **Do:** turn on Reduce Motion (A8) and open Insights.
  - **Expect:** columns appear without rising or lifting; the glow holds still.

- [ ] **Light, large text, daylight.** (11)
  - **Do:** look at Insights in light appearance, at the largest text, and outdoors.
  - **Expect:** everything reads.

- [ ] **Smooth.** (11)
  - **Do:** scroll and scrub quickly.
  - **Expect:** no stutter.

- [ ] **Switch off.** (11)
  - **Do:** turn Living glass off.
  - **Expect:** Insights looks exactly as before.

## 17. Phase 12: Modes, Places and onboarding

Living glass on.

- [ ] **Modes drawers.** (12)
  - **Do:** open **Modes**. Tap another card, then tap the open card.
  - **Expect:** one column of glass cards, the selected mode first and open. Tapping another opens it and closes the last; tapping the open one closes it. One light tick each time.

- [ ] **Use this mode.** (12)
  - **Do:** on another mode's open card, tap **Use this mode**, then look at Home. Then lock and look at Modes again.
  - **Expect:** the ember orb and "Selected" move to that card without the cards jumping, and Home shows the new mode. While locked, the button is dimmed and Edit reads View.

- [ ] **Tilt and scroll.** (12)
  - **Do:** rest a finger on a card and lift it. Start swipes on cards. Tap quickly and slowly.
  - **Expect:** the card leans under your finger and settles. The page scrolls every time and nothing opens by accident. Both kinds of tap work.

- [ ] **Editor.** (12)
  - **Do:** tap **Edit**, then Cancel. Again with Save, and again closing it by swiping down. Delete a test mode. Scroll straight after the editor closes.
  - **Expect:** the editor grows out of its card and shrinks back into it each time. Deleting closes the screen cleanly. Scrolling works at once.

- [ ] **Places.** (12)
  - **Do:** open **Places**. Tilt the phone; tap the big orb; tap the place's name; tap the other tiles.
  - **Expect:** the default place has a live orb that tilts and ripples when tapped. The name opens that place. The other tiles open theirs.

- [ ] **Pair a real tag.** (12)
  - **Do:** add a new tag in Places and scan it. Then try adding your already paired tag.
  - **Expect:** while waiting, the orb ripples and stays visible above the scanning sheet. On a read it turns ember, the ring closes, two taps, and "Name this Tag" appears. The already paired tag shows a still slate orb with "Already paired as <name>."

- [ ] **Preview onboarding.** (12)
  - **Do:** Lab → **Preview onboarding**. Go through all six steps, scan a tag at the end (any new tag) and tap **Save place**. Afterwards check your Modes, Places and schedules.
  - **Expect:** one orb moves through all six steps and its ring grows by a sixth each step. After Save place it turns ember with "Paired" and closes. Your real modes, apps, places and schedules are unchanged.

- [ ] **VoiceOver.** (12)
  - **Do:** with VoiceOver on (A9), go through Modes and Places.
  - **Expect:** a mode card says its name and "Open" or "Closed"; Edit says which mode; the days are read as one item. The default place is read as one button.

- [ ] **Reduce Motion.** (12, 14)
  - **Do:** turn on Reduce Motion (A8) and repeat the drawer, pairing and onboarding preview.
  - **Expect:** the classic still orbs; drawers open at once; onboarding steps crossfade; nothing tilts, slides or changes size.

- [ ] **Light, large text, daylight.** (12)
  - **Do:** look at Modes, Places, pairing and onboarding in light, at the largest text, and outdoors.
  - **Expect:** everything reads.

- [ ] **Smooth and cool.** (12)
  - **Do:** open drawers, scroll, run the onboarding preview; leave Places open for a few minutes.
  - **Expect:** smooth throughout, and the phone doesn't warm up.

- [ ] **Switch off.** (12)
  - **Do:** turn Living glass off.
  - **Expect:** Modes, Places and pairing look exactly as before.

## 18. Phase 13: widgets, Live Activity and blocked-app screen

Living glass on. The blocked-app screen's new look hasn't been seen on any device yet.

- [ ] **Signing.** (13)
  - **Do:** install a signed build (A1) and open a blocked app while locked.
  - **Expect:** the install works with TapoutShield's new App Group, and the Sealed screen still appears.

- [ ] **Turn the switch on, then look.** (13)
  - **Do:** while locked, turn Living glass on (A4), then go to the Home Screen and Lock Screen.
  - **Expect:** within a few seconds the Home Screen widgets turn flat ember (locked) or slate (unlocked), and the running Live Activity changes with them.

- [ ] **Widgets through a day.** (13)
  - **Do:** look at the widgets locked, during a timer, during a pass and unlocked; compare the medium widget's week with Insights.
  - **Expect:** locked counts up; a timer counts down under "Time left"; a pass reads "Relocks in" on slate; unlocked shows today's total. The medium widget's week matches Insights.

- [ ] **Changes while Tapout is closed.** (13)
  - **Do:** let a schedule or a timer lock or unlock while Tapout is closed.
  - **Expect:** the widgets repaint to match.

- [ ] **Lock Screen widgets.** (13)
  - **Do:** look at the circular and rectangular widgets, including during a lock over ten hours.
  - **Expect:** bolder than before, and nothing is cut off.

- [ ] **Live Activity.** (13)
  - **Do:** look at the Lock Screen card through a lock, a pass and a timer's Time's up.
  - **Expect:** flat ember with a big number, fitting without clipping in every state.

- [ ] **Dynamic Island.** (13)
  - **Do:** look at the compact island; press and hold it; start another app's activity (for example a Clock timer) to see the minimal one.
  - **Expect:** compact shows the flat lock disc and the time; the large view shows the ember block; the minimal view shows the disc.

- [ ] **StandBy and tinted.** (13)
  - **Do:** look in StandBy (A16) and on a tinted and a clear Home Screen (A14).
  - **Expect:** every number is readable.

- [ ] **Blocked-app screen.** (13)
  - **Do:** open a blocked app with the switch on, then turn the switch off and open it again.
  - **Expect:** with the switch on, the glass orb. With it off, the classic orb again. iOS may only redraw it after a new lock or a few minutes.

- [ ] **Daylight.** (13)
  - **Do:** look at the widgets and the card outdoors.
  - **Expect:** near-black text on ember and slate reads clearly.

- [ ] **Switch off.** (13)
  - **Do:** turn Living glass off.
  - **Expect:** widgets, the Live Activity and the Sealed screen look exactly as before.

## 19. Phase 14: polish

- [ ] **Battery runs.** (14)
  - **Do:** besides section 13's Home runs, do an hour each with the switch on of: Places left open, and Home while locked (same steps as section 13's battery check). Then Lab → Battery and heat → **Copy report** and paste it to me.
  - **Expect:** a report for every run.

- [ ] **Battery meter.** (14)
  - **Do:** during a run, watch the screen; close the Lab; try charging briefly, turning on Low Power Mode, flipping the look, and leaving Tapout; then force quit and reopen and look at Saved.
  - **Expect:** the screen stays awake, the run keeps going after the Lab closes, and the report notes charging, Low Power Mode, a look change and time away. Saved runs are still there after reopening.

- [ ] **Largest text.** (14)
  - **Do:** set the largest text (A7). With the switch on, then again with it off (this change ships), look at: mode cards, the mode pill, the intention suggestions, Scan, Timer, Save place, Share, Make default, Home, the timer sheet, onboarding (Lab → Preview onboarding), Insights, Tapout's Settings, and the "That's not one of your tags" screen (scan the UNKNOWN tag).
  - **Expect:** the numbers on mode cards grow with the words. Buttons and pills keep space around their labels. Home's "phone-free today" line is complete (the orb gets smaller instead). The timer length, onboarding's time ranges, Insights' tiles and chart labels, and Settings all grow. The week chart stays on screen. "Emergency passes", "Afternoons" and "0 apps" don't break in the middle of a word. Onboarding's first, Screen Time and pairing steps and the not-your-tag screen show their words without scrolling.

- [ ] **VoiceOver walk.** (14)
  - **Do:** with VoiceOver on (A9) and the switch on, swipe through Home, lock and unlock, every tab, a mode's drawer and editor, pairing and the onboarding preview. Double-tap every control once.
  - **Expect:** everything is announced in a sensible order and every control works.

- [ ] **Reduce Motion walk.** (14)
  - **Do:** the same tour with Reduce Motion on (A8) instead.
  - **Expect:** nothing slides, grows or sweeps; the glow and the orbs hold still.

## 20. Security and bug sweep (2026-11-27)

Fixed after the sweep. The clock checks matter most: they are what a determined owner would try, and the simulator can't prove them. For each clock check, use A6, and **turn Set Automatically back on afterwards**. Watch the Lab's log (A3) for "Clock changed: … end moved to …" lines.

- [ ] **Clock forward during a timer.** (sweep)
  - **Why:** setting the clock past a timer's end used to unlock at once.
  - **Do:** 1. Note the real time. 2. Start a 15-minute timer. 3. Set the clock 2 hours ahead (A6). 4. Return to Tapout. 5. Open a blocked app. 6. Force quit Tapout, lock the phone, and wait until 15 real minutes after the start (use another clock, such as a laptop, to time it).
  - **Expect:** after step 4, still locked and the app is Sealed (Home's countdown may read 0:00; that's only the display). The Lab shows "Clock changed: timer end moved to …". The apps open about 15 real minutes after the start, not before.
  - **If not:** note the real time the apps opened.

- [ ] **Clock back during a timer.** (sweep)
  - **Do:** start a 15-minute timer. Set the clock to a time before it started (for example 1 hour back). Return to Tapout. Wait 15 real minutes with Tapout open.
  - **Expect:** still locked after you set the clock back. It ends 15 real minutes after the start.

- [ ] **Clock back during a pass.** (sweep)
  - **Do:** 1. Lock and use a pass. 2. At about 4 minutes into the pass, set the clock back 3 minutes. 3. Stay in Tapout and watch. 4. Repeat with a new pass, but after setting the clock back, force quit Tapout and keep using a blocked app.
  - **Expect:** 3. it relocks at 5 real minutes. 4. the app gets Sealed within a minute or two of 5 real minutes. Note how late.

- [ ] **Time zone during a pass.** (sweep)
  - **Do:** use a pass. Right away, set the time zone to Tokyo (A6), force quit Tapout and use a blocked app. Repeat with a new pass and Honolulu.
  - **Expect:** each time, the apps are Sealed again about 5 real minutes after the pass started. Note how late.

- [ ] **Restart, then clock (known limit).** (sweep)
  - **Do:** start a 30-minute timer, restart the iPhone (A18), then set the clock 1 hour ahead and open Tapout.
  - **Expect:** after a restart, Tapout only has the normal clock to go on, so this one may end the timer early. Write down what happens; it's a known limit, not a failure.

- [ ] **Schedule after a fast clock.** (sweep)
  - **Do:** set the clock a day ahead (A6), lock and unlock with your tag, then turn Set Automatically back on. Wait for the next scheduled window.
  - **Expect:** the window still locks. (The unlock was stamped with tomorrow's date, which used to skip every window until then.)

- [ ] **A card whose ID changes.** (sweep)
  - **Do:** in **Places**, add a tag and hold a bank, office or transit card to the phone.
  - **Expect:** either the scanning sheet says "This tag changes its ID each time. Use a sticker tag." or the sheet shows "This tag changes its ID. Use a sticker tag." Nothing is saved. (Some cards have a fixed ID and will pair; that's fine. Remove it afterwards.)

- [ ] **VoiceOver pass.** (sweep)
  - **Do:** lock, open **Emergency pass**, turn on VoiceOver (A9). Select the ring, swipe down until you hear "Start the 10-second countdown", and double-tap. Listen. When asked "Use an emergency pass?", cancel. Start again and this time choose **Use a pass**.
  - **Expect:** it counts 10 seconds aloud. Cancelling starts the count over. Choosing Use a pass opens the apps. There is no faster way through.

- [ ] **Timer into a schedule: Live Activity.** (sweep)
  - **Do:** start a timer that ends inside a running scheduled window (as in section 12's schedule check), close Tapout, and watch the Lock Screen card and island at the timer's end.
  - **Expect:** it keeps reading locked and counting up. It never says "Time's up" or "Open".

- [ ] **Pass inside a timer: Live Activity.** (sweep)
  - **Do:** start a 30-minute timer, use a pass 10 minutes in, close Tapout, and look at the card after the pass relocks and after the timer's end.
  - **Expect:** after the relock it shows "Ends <time>" (the timer's end), not a countdown that stops at 0:00 while locked.

- [ ] **Widgets after a timer ends with Tapout closed.** (sweep)
  - **Do:** start a 15-minute timer, close Tapout, and look at the medium widget's today and week well after the end.
  - **Expect:** the totals stop growing at the timer's end.

- [ ] **Screen Time revoke.** (sweep)
  - **Do:** turn off Tapout's Screen Time access (A12) and switch straight back to Tapout. Repeat three times.
  - **Expect:** the Screen Time page appears within about 2 seconds, every time.

- [ ] **App Store availability.** (sweep)
  - **Do:** in App Store Connect, open Tapout → **Pricing and Availability** and untick availability on Apple silicon Macs and Apple Vision Pro.
  - **Expect:** Tapout is offered only on iPhone. (The NFC requirement already keeps iPads out.)

## 21. Phase 15: daily limits

Before this section, in Xcode open **Signing & Capabilities** for the new **TapoutShieldAction** target and check that it signs with the App Group ticked (see "Before you start"). Daily limits are on the **Limits** screen of the tab wheel. Use an app you can spare for a day, such as a game or a social app. Keep the Lab's log (A3) handy: limit events start with "limits:" or "limit:".

- [ ] **Add a limit.** (15)
  - **Why:** the setup screen must save a working limit.
  - **Do:** 1. Spin the tab wheel to **Limits** → **Add a limit**. 2. Type a name ("Social"). 3. Tap the apps row and pick one app. Tap **Done**. 4. Set **Daily limit** to 5 min with the minus button. 5. Leave **Usual time** at 30 min and the pass at 10 min. 6. Tap **Save**.
  - **Expect:** the sheet closes. The Daily limits screen shows a "Social" card with "1 app", a bar and "0 of 5 min used today". The Lab log has "limits: schedule set for 1".

- [ ] **The limit blocks the app.** (15)
  - **Do:** use the limited app for 5 minutes in total (keep it open and active). Then try to open it again. Note the time the shield appears.
  - **Expect:** within about 1 to 5 minutes of reaching 5 minutes of use, the app shows **"Limit reached"**, "Social opens again at midnight.", a **Close** button and **"Use a limit pass (3 left)"**. The Daily limits card says "Blocked until midnight." Note how late the block came.

- [ ] **It works with Tapout closed.** (15)
  - **Do:** force quit Tapout (A5) and repeat the check above on another day (or with a second limit on another app).
  - **Expect:** the block still happens.

- [ ] **Close counts as saved.** (15)
  - **Do:** on the "Limit reached" screen, tap **Close**. Do it twice. Then open Tapout → **Insights** and scroll to the bottom.
  - **Expect:** a "Daily limits" card shows "2 times kept out" and the time saved (usual time minus the limit: 25m for this setup).

- [ ] **Use a limit pass.** (15)
  - **Do:** 1. Open the limited app. 2. Tap **"Use a limit pass"**. 3. Tap the notification that appears ("Social: Tap to use a limit pass."). 4. Tapout opens the **Limit pass** screen; hold the circle for 10 seconds. 5. Open the limited app and time how long it stays open.
  - **Expect:** after the hold, the app opens for 10 minutes, then shows "Limit reached" again. The pass screen and the Daily limits screen show 2 of 3 passes left. Insights shows "1 try to get past" and "1 limit pass used".

- [ ] **The lock wins.** (15)
  - **Do:** while the limited app is blocked, lock Tapout with your tag (with that app also in your mode, if you can), then open the app.
  - **Expect:** if the lock also blocks the app, it shows **Sealed**, not "Limit reached", and no limit pass is offered. An emergency pass from Home opens only the lock's apps: the limited app stays on "Limit reached".

- [ ] **Midnight.** (15)
  - **Do:** leave a limit blocked overnight. In the morning, open the app, then the Daily limits screen.
  - **Expect:** the app opens normally after midnight, and the card shows "0 of 5 min used today".

- [ ] **The clock can't end the day.** (15)
  - **Do:** while a limit is blocked, set the clock to tomorrow (A6). Open the limited app. Turn Set Automatically back on.
  - **Expect:** it stays on "Limit reached".

- [ ] **More time starts tomorrow.** (15)
  - **Do:** edit the limit and raise it to 30 min, then tap **Save**. Then edit it again and lower it to 5 min.
  - **Expect:** raising shows "Starts tomorrow" and the card says "Your change starts tomorrow."; today's limit stays 5 min. Lowering saves at once.

- [ ] **Passes refill on Monday.** (15)
  - **Do:** after using passes, check the Daily limits screen on Monday. Also try setting the clock to next Monday (A6) before that; put it back afterwards.
  - **Expect:** on the real Monday, 3 of 3 left. Moving the clock to Monday doesn't refill them.

## 22. Phase 16: Video Check

Video Check is on the **Video Check** screen of the tab wheel. It needs a short video in your Photos library: a 10-second clip and a clip over 2 minutes. Use an app from the list that you have installed (Instagram is used below).

- [ ] **Choose a clip.** (16)
  - **Do:** 1. Tapout's Settings → **Video Check**. 2. Tap **Choose a clip**, pick your 10-second video. 3. Turn **Video Check** on. 4. Turn **Instagram** on. 5. Choose **10 min** under "After Yes, the app stays free for".
  - **Expect:** the clip shows with its length ("10 seconds"). The Settings row reads "On".

- [ ] **Watch it now.** (16)
  - **Do:** tap **Watch it now**. Wait 5 seconds; then let it finish.
  - **Expect:** the clip plays full screen with sound (if the ring/silent switch is on ring). **Skip** shows only after 5 seconds. Then a question ("Is it really worth it?", "Do you really want to see this right now?" or "Back to work?") with "This is a preview. Nothing is counted." Either button closes it, and Insights doesn't change.

- [ ] **A long clip is cut.** (16)
  - **Do:** tap **Choose another clip** and pick the clip over 2 minutes. Wait for "Saving the clip…" to finish.
  - **Expect:** it shows "120 seconds". Pick the 10-second clip again afterwards.

- [ ] **Make the automation.** (16)
  - **Do:** follow the steps on the Video Check page: 1. Open **Shortcuts** → **Automation** → **+**. 2. Choose **App**, pick **Instagram**, tick **Is Opened**, choose **Run Immediately**, tap **Next**. 3. Search **Tapout**, add **Video Check**. 4. Tap the app name in the action and set it to **Instagram**. 5. Tap **Done**.
  - **Expect:** the automation is listed in Shortcuts.

- [ ] **Open Instagram.** (16)
  - **Do:** open Instagram from the Home Screen.
  - **Expect:** Tapout opens at once and the clip plays. Back on the Video Check page, Instagram now has a check mark.

- [ ] **No.** (16)
  - **Do:** at the question, tap **No, take me back**.
  - **Expect:** the question closes and you stay in Tapout (iOS doesn't let an app send you to the Home Screen). Insights' "Video Check" card counts 1 clip watched and 1 turned back.

- [ ] **Yes, and the free minutes.** (16)
  - **Do:** open Instagram again, let the clip play, tap **Yes, open Instagram**. Then leave Instagram and open it again within 10 minutes. Then open it again after 10 minutes.
  - **Expect:** Yes opens Instagram. Within 10 minutes it opens without the clip (Tapout flashes briefly and returns you). After 10 minutes the clip plays again. Insights counts 1 went in.

- [ ] **During a tag lock.** (16)
  - **Do:** lock with your tag, then open Instagram.
  - **Expect:** if Instagram is blocked, Tapout shows "Sealed" and "Tap a tag to open Instagram." with only **Close**. No way in.

- [ ] **The clock can't stretch the free time.** (16)
  - **Do:** say Yes, then set the clock back 30 minutes (A6) and open Instagram after 10 real minutes. Turn Set Automatically back on.
  - **Expect:** the clip plays (the free time ended on real time).

- [ ] **Other apps and sound.** (16)
  - **Do:** make an automation for an app not in the list, using **Other app**. Open it and tap Yes. Also try a 60-second music video as your clip.
  - **Expect:** for Other, Tapout says "Go back to your app" because it can't open that app. The music video plays smoothly with sound.

## 23. Tab wheel and per-mode always-allowed apps (2026-12-08)

- [ ] **The wheel spins and stops.**
  - **Do:** on Home, swipe left on the tab bar, slowly, then fast. Then tap an icon two places from the centre.
  - **Expect:** the six screens pass the centre window in this order: Home, Modes, Places, Limits, Video Check, Insights. You feel a light tick as each passes. The centre one shows its name under the icon. The screen opens a moment after the wheel stops. A tap on an icon turns it to the centre and opens it. The wheel stops at Home and at Insights (it doesn't wrap).
  - **If not:** note if a screen opened while the wheel was still moving, or if it stopped between two icons.

- [ ] **VoiceOver and Settings links.**
  - **Do:** 1. Turn on VoiceOver. Select the tab bar and swipe up, then down. 2. Turn VoiceOver off. Open Home → gear → Settings and tap **Daily limits**, then go back and tap **Video Check**.
  - **Expect:** 1. VoiceOver says "Screens, Home, adjustable" and each swipe opens the next or previous screen. 2. Each row closes Settings and the wheel turns to that screen.

- [ ] **Each mode keeps its own allowed apps.**
  - **Do:** 1. Edit mode A: block a category, and under **Always allowed** pick app X from it. Save. 2. Edit mode B: block the same category, and allow nothing. Save. 3. Select mode A and lock with a tag. Open app X. Unlock. 4. Select mode B and lock. Open app X. Unlock.
  - **Expect:** in mode A, app X opens. In mode B, app X shows **Sealed**. Settings has no "Always allowed" row now.

- [ ] **Timer and schedule use the mode's list.**
  - **Do:** with mode A selected, start a 5-minute timer lock and open app X. Then give mode A a schedule starting in 2 minutes and wait for it.
  - **Expect:** app X opens in both locks.

- [ ] **Each limit keeps its own list.**
  - **Do:** 1. Add a limit with a category and, under **Never limited**, one app from that category. Save. 2. Use that app for more than the limit.
  - **Expect:** that app is not counted and never shows "Limit reached". Adding more apps to **Never limited** later shows "Starts tomorrow"; removing some applies at once.

- [ ] **Old modes keep the onboarding list.**
  - **Do:** on a phone that had Tapout before this change, open a mode you haven't edited since.
  - **Expect:** **Always allowed** shows the apps you chose in onboarding (or in the old Settings row), and locks still let them open.


## 24. A custom time for each app (2026-12-08)

The simulator can't pick apps, so these checks are iPhone only. Use two apps you can spare for a day (called app A and app B below). Keep the Lab's log (A3) handy: an app's own events log "app limit:".

- [ ] **Give one app its own time.**
  - **Do:** 1. Limits → **Add a limit**. Name it, tap the apps row, and pick app A and app B (single apps, not a category). Tap **Done**. 2. In **Time per app**, tap **Set time** next to app A and set it to 5 min with the minus button. Leave app B as **Shared**. 3. Set the **Shared daily limit** to 15 min. Tap **Save**.
  - **Expect:** the card on Limits says "2 apps · 1 with its own time", shows the shared bar ("0 of 15 min used today"), and a row for app A with its own bar and "0 of 5 min".

- [ ] **The app closes on its own time.**
  - **Do:** use app A for a little over 5 minutes. Then open app B.
  - **Expect:** within a few minutes after 5 minutes, app A shows **"Limit reached"** with **Use a limit pass**. App A's row says **Blocked**. App B still opens, and the shared bar has not moved (app A's use is not counted in it). The log has "app limit: reached, blocked until midnight".

- [ ] **The shared apps close on the shared time.**
  - **Do:** use app B for 15 minutes.
  - **Expect:** app B shows "Limit reached". The shared bar is full and says "Blocked until midnight."

- [ ] **A pass opens everything in the limit.**
  - **Do:** with app A blocked (and app B open or blocked), tap **Use a limit pass** on the card and hold.
  - **Expect:** app A (and app B, if blocked) open for the pass length, then both close again.

- [ ] **Edits.**
  - **Do:** 1. Edit the limit and lower app A's time. Save. 2. Edit again and raise it, or tap the **×** to make it share again, or give app B its own time. Save.
  - **Expect:** 1. Applies at once; if app A has already used more than its new time, it closes. 2. Each shows **"Starts tomorrow"**, and the card says "Your change starts tomorrow."

- [ ] **An app in a limited category.**
  - **Do:** make a limit with a whole category (for example Social) and one app from that category, and give that app its own time.
  - **Expect:** when the category's shared time runs out, the category closes but that app stays open until its own time is up. Note: the app's use still counts toward the category's shared time (iOS can't leave one app out of a category's count).

## 25. Live use on the Limits screen (2026-12-08)

The bars on each limit card now come from Apple's own Screen Time count (the new TapoutReport extension), not the 5-minute steps. Blocking still runs on the steps. The simulator has no Screen Time data, so it still shows the step bars. iPhone only.

- [ ] **Signing.** In Xcode, the TapoutReport target shows team HM34P4HC4F, automatic signing, bundle ID com.raphymuthu.tapout.report, with Family Controls and App Groups (group.com.raphymuthu.tapout).

- [ ] **The bar moves by the minute.**
  - **Do:** make a 30 min limit on one app. Use the app for 3 minutes, then open Limits.
  - **Expect:** the bar shows about 3 of 30 min (not 0 or 5). Close and reopen Limits after another 2 minutes: about 5.

- [ ] **Shared and own time.**
  - **Do:** a limit with app A sharing and app B with its own time.
  - **Expect:** one "Shared" bar and one bar with app B's name and icon. Each counts only its own use.

- [ ] **Blocked and passes.**
  - **Do:** let a limit run out, then use a limit pass.
  - **Expect:** at the limit, the bar turns ember and says **Blocked**, with "Blocked until midnight." under it. With the pass open, the bar is not ember and the card says "Open until …".

- [ ] **Size and look.**
  - **Do:** look at the cards in light and dark mode, with Living glass on and off, and at the largest text size.
  - **Expect:** the bars fit their cards with nothing cut off and no box of another colour behind them.

- [ ] **Edits.** Edit a limit's minutes (stricter, so it applies now). **Expect:** the bar's "of N min" changes when the sheet closes.

## 26. Limit warning and custom lock times (2026-12-10)

iPhone only. Turn on notifications for Tapout first.

- [ ] **The warning.**
  - **Do:** make a 10 min limit on one app that you have not used today. Use the app.
  - **Expect:** at about 5 minutes, a notification with the limit's name says "5 minutes left today." It comes once. The app closes at about 10 minutes.

- [ ] **Use earlier today counts.**
  - **Do:** use an app for 6 minutes. Then make a 5 min limit on it.
  - **Expect:** the app closes soon after you save. Before this change, saving a limit started its count again at zero.

- [ ] **Two lock times.**
  - **Do:** in a mode, set two times today: the first starts in 5 minutes, the second starts 30 minutes later. Save. Wait for the first lock, then unlock with a tag.
  - **Expect:** it locks again by itself at the second time.

- [ ] **A day that isn't chosen.**
  - **Do:** set a second time for tomorrow's weekday only.
  - **Expect:** it doesn't lock at that time today.

## 27. Unlock in Living glass, and the mode button's words (2026-12-10)

- [ ] **Unlock with Living glass on.**
  - **Do:** turn on Living glass. Lock with a tag. Tap the orb.
  - **Expect:** the orb bounces and the tag sheet opens. Scan the tag: Tapout unlocks.

- [ ] **The mode button.**
  - **Do:** look at the top left of Home, unlocked and then locked.
  - **Expect:** unlocked, it says "Change mode" above the mode's name. Locked, it shows only the name, because you can't change the mode.
