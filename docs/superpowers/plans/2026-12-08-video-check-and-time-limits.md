# Plan: Video Check and Daily Limits

Status: approved 2026-12-08. The owner chose the recommended answer for every decision (D1 to D11).
Date: 2026-12-08.
Language: ASD-STE100 (Simplified Technical English), about 80%.

---

## 1. Summary

This plan adds two features to Tapout.

1. **Video Check.** The user selects apps. When the user opens one of these apps, a video clip of the user's choice plays. Then a Tapout screen asks: "Is it really worth it?" The user selects Yes or No. Tapout records the results.
2. **Daily Limits.** The user selects apps and a daily time limit for each. When the user reaches the limit, Tapout blocks the app until midnight. Daily Limits have their own emergency passes. Tapout records the time saved and the bypass attempts.

We build Daily Limits first (Phase 15), because it uses only the Screen Time tools that Tapout already uses. We build Video Check second (Phase 16).

---

## 2. What iOS permits

Read this section first. It changes how Video Check works.

### 2.1 Limits for Video Check

1. iOS does not let an app show a video, or any screen of its own, inside a different app.
2. The Screen Time "shield" is the only screen that Tapout can show over a different app. A shield can show only these items:
   - one picture,
   - a title and a subtitle,
   - one or two buttons,
   - a background color.
3. A shield cannot play a video. A shield cannot show a moving picture.
4. A shield button cannot open Tapout directly. It can only close the app, keep the shield, or send a notification.
5. Thus, the exact idea ("the video plays in the app that the user tried to open") is not possible on iOS.

### 2.2 The two methods that iOS permits

**Method A: the Shortcuts automation (recommended).**
1. The user makes one automation in the Shortcuts app for each selected app: "When Instagram is opened, run Tapout's Video Check."
2. When the user opens Instagram, iOS opens Tapout at once. Tapout plays the video full screen.
3. Then Tapout shows "Is it really worth it?"
4. **Yes:** Tapout opens Instagram again and lets it stay open for a set time (for example 10 minutes).
5. **No:** Tapout goes back to the Home Screen.
6. The apps "one sec" and "ScreenZen" use this method. They are on the App Store.
7. Good: the video plays at once, with no extra taps. Tapout knows which app the user tried to open.
8. Bad: the user must make one automation for each app (Tapout shows the steps). The user can turn off an automation in the Shortcuts app.

**Method B: the shield and a notification.**
1. When the user opens Instagram, a Tapout shield shows: "Is it really worth it?" with the buttons "Watch my clip" and "Close".
2. "Watch my clip" sends a notification. The user taps it. Tapout opens and plays the video.
3. After the video, Tapout asks Yes or No. On Yes, Tapout removes the shield for a set time. The user must open Instagram again by hand.
4. Good: no setup in Shortcuts. The user cannot turn it off without turning off Tapout's Screen Time access.
5. Bad: two extra taps before the video. Tapout cannot open Instagram for the user, because Screen Time does not tell Tapout which app it is.

**Recommendation:** use Method A. Method B is a possible later addition, for users who do not want to use Shortcuts.

### 2.3 Limits for Daily Limits

1. iOS lets Tapout count the time that the user spends in selected apps (DeviceActivity "events"). When the count reaches the limit, the background monitor wakes up and blocks the apps. This works when Tapout is closed.
2. Tapout cannot read the exact minutes of use. Apple keeps those numbers private. Tapout can only learn when the use passes a value that Tapout sets (for example 5, 10 or 15 minutes). Thus, Tapout counts use in steps of 5 minutes.
3. Screen Time does not tell Tapout which apps are "essential". The app picker gives Tapout only codes that hide the app's name. Thus, Tapout cannot stop a user who selects an essential app. Section 4.2 tells how Tapout handles this.
4. iOS permits a maximum of 20 background schedules for each app. Tapout uses 2 now, plus 1 for each scheduled mode (maximum 18). Daily Limits need 2 more. Thus, the maximum number of scheduled modes changes from 18 to 16.

---

## 3. Decisions for the owner

Each decision has a recommended answer. Change any of them before we start.

| # | Decision | Recommended answer |
| --- | --- | --- |
| D1 | Video Check method | Method A (Shortcuts). Method B maybe later. |
| D2 | After "Yes", how long the app stays open | The user sets it when they set up Video Check: 5, 10, 15 or 30 minutes. Default 10. |
| D3 | Video length | 5 to 120 seconds. Longer clips are cut to 120 seconds. |
| D4 | Can the user skip the video? | No skip button for the first 5 seconds. Then a "Skip" button shows. |
| D5 | One video for all apps, or one for each app | One video for all apps in version 1. |
| D6 | Daily Limit passes: how many | 3 for each week. They refill each Monday at 00:00. |
| D7 | Daily Limit pass length | The user sets it once, at setup: 5, 10 or 15 minutes. |
| D8 | Does a main emergency pass also open limited apps? | No. Each pass type opens only its own blocks. |
| D9 | "Time saved" | Usual daily time (the user enters it at setup) minus the time used today, on days when the limit blocks the app. Never less than 0. |
| D10 | Video Check and Daily Limits during a tag lock | A tag lock wins. The apps stay Sealed. Video Check does not open them. |
| D11 | Change a limit during the day | A user can make a limit shorter at any time. A longer limit or a removed limit starts the next day. |

---

## 4. Feature 1: Daily Limits (Phase 15)

### 4.1 What the user sees

1. A new **Limits** item. It goes in Tapout's Settings, under "Always allowed". (Alternative: a fifth tab. We recommend Settings, because the tab bar is full.)
2. **Add a limit:**
   1. Select apps or categories with the Screen Time picker.
   2. Set the daily limit: 5 minutes to 4 hours, in steps of 5 minutes.
   3. Enter the usual daily time for these apps (for D9). Example: 30 minutes.
   4. Set the pass length (D7).
   5. Tap **Save**.
3. A limit card shows: the apps, the limit, the time used today (in 5-minute steps), and "Blocked until midnight" when the limit is reached.
4. **At the limit**, the app shows a shield:
   - Title: "Limit reached"
   - Subtitle: "Instagram opens again at midnight." (Tapout cannot know the app name. It uses the limit's name instead: "Social opens again at midnight.")
   - Buttons: "Close" and "Use a limit pass (2 left)".
5. **Limit pass:** "Use a limit pass" sends a notification. The user taps it. Tapout opens on a hold screen (10 seconds, like the main pass). Then the apps open for the pass length. Then they block again until midnight.
6. **Insights:** a new "Limits" card. It shows, for this week:
   - time saved,
   - times saved (the user closed the shield),
   - bypass attempts (the user tapped "Use a limit pass"),
   - passes used.

### 4.2 Essential apps

1. Tapout cannot see app names (section 2.3). Thus, the setup screen says: "Choose apps you can live without, like social apps. Don't limit Phone, Messages or Maps."
2. The apps in "Always allowed" are never limited. Tapout removes them from each limit.
3. iOS itself never blocks the Phone app or emergency calls.

### 4.3 How it works inside

1. **Storage.** A new `DailyLimit` record in the App Group store: id, name, selected apps, limit minutes, usual minutes, pass minutes.
2. **One daily schedule.** A new DeviceActivity schedule `tapout.limits` repeats each day from 00:00 to 23:59. It holds events for each limit:
   - one event at the limit (for example 15 minutes),
   - one event at each 5-minute step before the limit (5, 10), to count the time used.
   - iOS permits many events in one schedule. We test the maximum on the iPhone.
3. **At the limit.** The monitor gets `eventDidReachThreshold`. It writes "blocked today" for that limit and applies a shield through a new, separate shield store named `limits`. The main lock uses the store named `tapout`. The two stores do not touch each other.
4. **At midnight.** The monitor gets `intervalDidStart` for the new day. It clears the `limits` store and resets the counts.
5. **Clock changes.** A user can set the clock to tomorrow to start a new day early. To stop this, Tapout saves a real-time reading (the existing `ClockAnchor`) when it blocks. At the next `intervalDidStart`, Tapout clears the block only if enough real time has passed to reach midnight. If the phone restarted, Tapout uses the normal clock (the same known limit as the timer lock).
6. **Limit pass.** The pass removes the `limits` shield for the pass length. A second schedule, `tapout.limits.relock`, puts it back. It uses the same relock method as the main pass (`RelockPlan`, warning strategy, and the real-time check). Passes are counted in the Keychain and the App Group, like the main passes, and the lower count wins.
7. **Shield text.** The shield extension must know which store blocked the app. It checks whether the app is in a limit that is blocked today. If yes, it shows the "Limit reached" shield. If no, it shows "Sealed".
8. **Button taps.** A new extension, **TapoutShieldAction**, handles the shield buttons. "Close" records "saved". "Use a limit pass" records "bypass attempt" and sends the notification. This extension needs its own bundle id, App Group, Family Controls permission and privacy file.

### 4.4 Files

New:
- `Shared/DailyLimit.swift`: the record and its rules (pure, so tests can check it).
- `Shared/LimitPlan.swift`: builds the daily schedule and its events.
- `Shared/LimitStats.swift`: counts and "time saved".
- `Shared/LimitPassVault.swift`: the separate pass count (Keychain item `com.raphymuthu.tapout.limitpasses`).
- `TapoutShieldAction/ShieldActionExtension.swift`, its Info.plist, entitlements and privacy file.
- `Tapout/Features/Limits/LimitsView.swift`, `LimitEditor.swift`, `LimitCard.swift`, `LimitPassView.swift`.
- `Tapout/Features/Insights/LimitsInsightsCard.swift`.
- `TapoutTests/DailyLimitTests.swift`, `LimitPlanTests.swift`, `LimitStatsTests.swift`, `LimitPassTests.swift`.

Changed:
- `Shared/SharedStore.swift`: new keys for limits, today's use, blocks, passes and stats.
- `TapoutMonitor/TapoutMonitor.swift`: handle the limit events, midnight and the limit relock.
- `TapoutShield/ShieldConfigurationExtension.swift`: the "Limit reached" shield.
- `Shared/ScheduleActivity.swift`: `ModeActivity.limit` changes from 18 to 16.
- `Tapout/Features/Settings/SettingsView.swift`: the Limits row.
- `Tapout/App/RootView.swift`: open the limit pass screen from the notification.
- `project.yml`: the new extension target.

### 4.5 Tests

Unit tests (simulator):
1. The schedule has the right events for each limit, and the 5-minute steps.
2. "Always allowed" apps are taken out of each limit.
3. The limit event blocks only that limit. Midnight clears all limits.
4. A clock set forward does not clear a block early (same boot).
5. Time saved is never negative. It counts only days when the limit blocked the app.
6. Passes: the lower of the two counts wins; the weekly refill happens once each Monday; a failed relock schedule does not spend a pass.
7. A shorter limit applies at once. A longer limit waits for the next day.
8. A main emergency pass does not open limited apps (D8).

iPhone checks (new section 21 in the test guide):
1. Set a 5-minute limit. Use the app for 5 minutes. The shield shows within about 1 minute of the limit.
2. With Tapout closed, the block still happens.
3. At midnight the app opens again.
4. Set the clock to tomorrow. The block stays.
5. Use a limit pass. The app opens for the pass length, then blocks again.
6. Insights shows the right counts.
7. Battery: the 5-minute steps do not use much battery. (Use the Lab battery meter for one day.)

### 4.6 Risks

1. iOS can be late with usage events (some users report 1 to 5 minutes). We record how late on the iPhone.
2. The number of events in one schedule has an unknown maximum. If it is low, we use fewer 5-minute steps.
3. The new shield-action extension needs Apple's Family Controls distribution permission too. Ask Apple early.

---

## 5. Feature 2: Video Check (Phase 16)

### 5.1 What the user sees

1. A new **Video Check** item in Tapout's Settings.
2. **Choose a clip.** A field opens the photo library (the system picker; no full photo access is needed). The user selects one video. Tapout copies it into its own storage. Tapout shows the length and a preview. A clip longer than 120 seconds is cut to 120 seconds (D3).
3. **Choose the apps.** For Method A, the user picks each app from a list of common apps (Instagram, TikTok, Snapchat, YouTube, X, Reddit, Facebook, and "Other"). Shortcuts tells Tapout which app the user opened.
4. **Set up the automation.** Tapout shows the steps with pictures:
   1. Open the Shortcuts app. Tap **Automation**, then **+**.
   2. Select **App**, then select the app (for example Instagram). Select **Is Opened** and **Run Immediately**.
   3. Select the action **Tapout → Video Check**, and set the app to Instagram.
   4. Tap **Done**.
   - Tapout shows a check mark next to an app after its automation runs for the first time.
5. **When the user opens a selected app:**
   1. Tapout opens. The video plays full screen, with sound (it follows the ring/silent switch).
   2. For the first 5 seconds there is no Skip button (D4).
   3. When the video ends, a Tapout screen shows: "Is it really worth it?" (Alternative lines, picked at random: "Do you really want to see this right now?", "Back to work?")
   4. **No, take me back:** Tapout goes to the Home Screen. Tapout records "turned back".
   5. **Yes, open it:** Tapout opens the app. The app stays free for the set time (D2). Tapout records "went in".
6. **Insights:** a new "Video Check" card. It shows, for this week:
   - videos watched,
   - times turned back,
   - times went in,
   - the share of times turned back (for example "7 of 10").

### 5.2 How it works inside

1. **App Intent.** A new App Intent, `VideoCheckIntent`, with one setting: the app. Shortcuts runs it when the app opens. It opens Tapout on the Video Check screen.
2. **No loop.** When the user selects Yes, Tapout opens the app with its web link (for example `instagram://`). This opens the app again, and the automation runs again. To stop a loop, Tapout saves "free until 10:40" for that app. When the intent runs inside that time, Tapout returns to the app at once and plays nothing.
3. **Apps with no link.** For "Other", Tapout cannot open the app. After Yes, Tapout says "Go back to your app" and goes to the Home Screen.
4. **The clip.** It is stored in Tapout's own files (Application Support), not in the photo library and not online. File protection: "complete until first unlock". One clip only. A new clip replaces the old one. Maximum size: 200 MB.
5. **Playback.** AVKit `AVPlayer`, full screen, no controls except Skip after 5 seconds. If the clip cannot play, Tapout shows the question at once.
6. **During a tag lock** (D10), Shortcuts still opens Tapout. Tapout shows "Sealed. Tap a tag to open this app." and the Yes button is not shown.
7. **Statistics.** A new `VideoCheckStats` record in the App Group store: date, app, result (turned back, went in, skipped, could not play).

### 5.3 Files

New:
- `Tapout/Engine/VideoCheckIntent.swift` (App Intent and the app list).
- `Tapout/Model/VideoClipStore.swift` (copy, cut, replace and delete the clip).
- `Shared/VideoCheckStats.swift`.
- `Tapout/Features/VideoCheck/VideoCheckSetupView.swift`, `VideoCheckPlayerView.swift`, `WorthItView.swift`, `AutomationStepsView.swift`.
- `Tapout/Features/Insights/VideoCheckInsightsCard.swift`.
- `TapoutTests/VideoCheckTests.swift`, `VideoClipStoreTests.swift`, `VideoCheckStatsTests.swift`.

Changed:
- `Shared/SharedStore.swift`: settings, free-until times and stats.
- `Tapout/App/RootView.swift` and `TapoutApp.swift`: open the Video Check screen from the intent.
- `Tapout/Features/Settings/SettingsView.swift`: the Video Check row.
- `Tapout/Info.plist` (through `project.yml`): `LSApplicationQueriesSchemes` for the app links.
- `Tapout/PrivacyInfo.xcprivacy`: check whether new reasons are needed (file timestamps).

### 5.4 Tests

Unit tests:
1. The free-until time stops the loop, and it ends at the right time.
2. A tag lock hides the Yes button.
3. Stats count each result once.
4. A clip over 120 seconds is cut. A clip that cannot play goes straight to the question.
5. A new clip replaces the old file and deletes it.

iPhone checks (new section 22 in the test guide):
1. Make the automation for one app. Open the app. The video plays at once.
2. Skip shows only after 5 seconds.
3. "No" goes to the Home Screen. "Yes" opens the app, and the video does not play again for the set time.
4. During a tag lock, the app stays Sealed.
5. Insights shows the right counts.
6. A 60-second music video plays with sound and does not stutter.

### 5.5 Risks

1. A user can turn off the automation. Tapout cannot stop this. Tapout can only show "Video Check didn't run today" when no check ran on a day with app use. (Tapout cannot see app use for Method A, so this is a soft hint only.)
2. Some apps have no public link. For those, Tapout cannot open the app after Yes.
3. Apple can change how Shortcuts automations run. We check this on each new iOS version.

---

## 6. Order of work

| Step | Work | Who |
| --- | --- | --- |
| 1 | The owner approves or changes D1 to D11. | Owner |
| 2 | Ask Apple for Family Controls distribution permission for the new shield-action extension. | Owner |
| 3 | Write the Phase 15 spec and plan. Build Daily Limits. Unit tests. | Claude |
| 4 | Daily Limits checks on the iPhone (section 21). | Owner |
| 5 | Fix what the checks find. | Claude |
| 6 | Write the Phase 16 spec and plan. Build Video Check. Unit tests. | Claude |
| 7 | Video Check checks on the iPhone (section 22). | Owner |
| 8 | Update the App Store text, the privacy policy and the review video for both features. | Owner and Claude |

Both features use the classic look and the new look. Both features apply to the Release build when they are complete.

---

## 7. Privacy

1. The video stays on the phone. Tapout does not send it anywhere.
2. All statistics stay on the phone, in the App Group store.
3. The App Store privacy label stays "Data Not Collected".
4. The privacy policy gets one new line: "Your Video Check clip is stored only on your iPhone."

---

## 8. Progress

- 2026-12-08: Phase 15 (Daily Limits) built. 645 tests pass; Debug and Release device builds pass. New target `TapoutShieldAction` (bundle `com.raphymuthu.tapout.shieldaction`). The limits screen is under Tapout's Settings → Daily limits. The iPhone checks are section 21 of the test guide. Not yet checked on an iPhone.
- Implementation notes: the daily schedule restarts only when the limits change (not on every launch), so iOS's count for the day is not reset by a normal launch. Whether a restart in the middle of a day resets iOS's count is a device check.
- 2026-12-08: Phase 16 (Video Check) built. 660 tests pass; Debug and Release device builds pass. Settings → Video Check: clip, apps, free minutes, the Shortcuts steps and a "Watch it now" preview that records nothing. Seen working on the simulator with a test clip: import, full-screen playback, the question, No. The iPhone checks are section 22.
- Change from section 5: after "No", Tapout stays open instead of going to the Home Screen, because iOS has no public way for an app to do that.
- Next: the owner runs sections 21 and 22.
