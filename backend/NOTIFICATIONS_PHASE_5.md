# Phase 5: foreground updates and opt-in sound

The app runs one account-keyed foreground poller using the existing authenticated inbox endpoint. It checks every 10 seconds, refreshes the badge, refreshes the inbox on changed first-page IDs/read flags, and displays one generic banner/sound per newly observed unread batch. The first response establishes a silent baseline. No external realtime service or new paid dependency is required.

This is near-realtime polling, not WebSocket delivery. Phase 1's notifications:deliver scheduler must run: total delay can include its one-minute delivery interval plus the poll interval. No closed-app/background push is included.

Polling pauses outside resumed lifecycle state, resumes immediately, avoids overlapping requests and backs off to 60 seconds on errors. Account changes dispose the old poller so late responses cannot update the new account. First-page refresh resets pagination when new data is detected.

Sound is off by default per login/session, with a toggle in the notification center. On web, the toggle primes Web Audio from a user gesture. Native platforms use the system alert sound. Muted tabs, browser restrictions or OS sound settings can suppress audio; visual inbox updates still work. This release does not persist sound preferences or deduplicate sounds across multiple browser tabs.

Verification: foreground_notifications_test.dart and notification_center_test.dart; static analysis and web compilation.
