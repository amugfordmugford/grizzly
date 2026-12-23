# Grizzly Help

Grizzly is a companion app for [TrackBear](https://trackbear.app) — it lets you log your writing progress and check leaderboards without opening a browser.

## Getting Started

Grizzly doesn't have its own account system. It connects directly to your existing TrackBear account using an **API key**.

No account yet, or just want to look around first? Tap **Try the Demo** on the setup screen to explore every tab with sample data — no token required. You can exit the demo and connect your real account at any time from **More > Settings**.

### Getting your API key

1. [Log in to your TrackBear account](https://trackbear.app).
2. Tap your name in the top right corner and select **API Keys** from the menu.
3. Tap **New**.
4. Give your key a name, and choose how long it should stay valid. If it expires, you'll need to create a new one to keep Grizzly connected.
5. Tap **Create**.
6. Copy the API key it shows you — it usually starts with `tb.`
7. Open Grizzly, paste the key into the **API Token** field in **More > Settings** (or the setup screen on first launch).
8. Tap **Connect** (or **Test Connection & Save**). You should see a green checkmark that says "Connected."

Your key is stored securely in the device Keychain — it's never sent anywhere except directly to TrackBear.

## Daily Word Goal

The first time you use Grizzly, it asks how many words you'd like to write each day. Tap **Not Now** to skip it; you won't be asked again. You can set or change your goal at any time in **More > Settings**.

## Log

The **Log** tab is for quickly recording a writing session:

- **Project** — pick which TrackBear project you're logging progress for.
- **Measure** — words, time, pages, chapters, scenes, or lines.
- The count field — how much you're adding. Toggle **"This is my new total, not an addition"** if you'd rather set an absolute total instead of adding to your existing one (useful if you're catching up on progress you tracked elsewhere). Grizzly remembers this setting until you change it.
- **Date** — defaults to today, but you can log for a past day too.
- **Note** — optional, for context on the entry.

Tap **Log Progress** to submit — successful logs get a little confetti celebration. If your device keyboard is covering the tab bar, tap **Done** above the keyboard, or swipe down on the form to dismiss it.

## Projects

Lists all your TrackBear projects with a quick summary of total progress per measure (words, pages, etc. logged so far).

Tap a project to see:
- A graph of your running total over time (if you track more than one measure, choose which to show)
- A full totals breakdown
- Its complete entry history, with swipe-to-delete for corrections

Two buttons at the top right:
- **Log Progress** (pencil) — log to this project without leaving the screen.
- **Open in TrackBear** (compass) — open the project on the TrackBear website. Not shown in the demo.

Grizzly refreshes when you come back to it from another app. You can also pull down to refresh.

## History

Find this under **More**.

Every entry you've logged, grouped into **Today**, **Yesterday**, **This Week**, and **Earlier**. Swipe left on an entry to delete it.

## Leaderboards

Shows leaderboards you're already part of.

- Tap **Join** (top right) and enter a join code to find and join a new leaderboard.
- Tap a leaderboard to see:
  - **Progress** — a chart of everyone's cumulative progress over time. Each participant gets a consistent color, matched to their entry in Standings below. If the board covers more than two weeks, drag the chart left/right to scroll through it.
  - **Standings** — everyone's progress toward their goal, ranked, with gold/silver/bronze badges for the top 3.
- **Rotate your device to landscape** while viewing a leaderboard to expand the chart to fill the screen.

## Reminders

Find this under **More**.

Get a daily nudge to write.

- Turn on **Daily writing reminder** and pick a time with **Remind me at**.
- The first time you turn it on, iOS will ask permission to send notifications — allow it, or the reminder won't show up.
- Every day at that time you'll get a notification: *"This is a gentle reminder to write today!"*
- If you change your mind about permissions later, Grizzly will show a button to jump straight to its notification settings.

## Lock Screen Widget

See today's words on your Lock Screen, as a gauge that fills up as you near your daily goal.

1. In Grizzly, go to **More > Settings** and enter a **Daily Word Goal**. Without one, the widget shows only your word count.
2. Touch and hold your Lock Screen, then tap **Customize** and choose the Lock Screen.
3. Tap the widget area, choose **Grizzly**, and add **Words Today**.

The count starts over at midnight. Words you log on the TrackBear website appear the next time you open Grizzly.

## Settings

Find this under **More**.

- Set your **Daily Word Goal** for the Lock Screen widget.
- Update or replace your API key here at any time.
- **Sign Out** removes your key from this device (you'll need to paste it back in to reconnect).

## Troubleshooting

**"Add your TrackBear API token in Settings first."**
You haven't entered a key yet, or it was removed. Go to **More > Settings** and follow the steps above.

**Connecting fails / no green checkmark.**
Double-check you copied the whole key (it should start with `tb.`), and that it hasn't expired — expired keys need to be replaced with a new one from TrackBear.

**"TrackBear returned an error (400)..." or similar.**
This means TrackBear rejected the request — usually a sign something about the data doesn't match what's expected (for example, an invalid or expired join code when joining a leaderboard). The message after the error code describes what specifically was rejected.

**A project or leaderboard I expect to see isn't listed.**
Pull down on the list to refresh. If it's still missing, confirm it actually exists on your TrackBear account at [trackbear.app](https://trackbear.app).

## Privacy

Grizzly has no servers or analytics of its own. It only talks directly to TrackBear's API using the key you provide, which is stored in your device's Keychain.

## Contact

Made by Andrew. Questions or feedback: [jointcommand@icloud.com](mailto:jointcommand@icloud.com)
