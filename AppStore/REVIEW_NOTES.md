# App Review Notes

The text below goes in App Store Connect → Distribution → 1.0 → App Review Information → Notes.
It answers Apple's "Guideline 2.1 – Information Needed – New App Submission" request, which asks
new apps for a screen recording, purpose, setup steps, external services, regional differences and
regulatory status. Replace `[iOS version]` with the version the recording was made on.

---

SCREEN RECORDING
A screen recording made on an iPhone Air running iOS [iOS version] is attached in App Review Information. It starts on the Home Screen, launches Just Drink and shows the typical flow: logging finished containers, switching and adding containers, setting a goal, editing the drink log and turning on reminders. Just Drink has no accounts or sign-in, no user-generated content shared with others, and no paid content.

PURPOSE AND AUDIENCE
Just Drink is a water tracker for anyone who wants to drink more water without ads, sign-ups or setup. Most water trackers put accounts, upsells and dashboards between the user and logging their water. In Just Drink, the user taps once each time they finish a cup or bottle, so keeping count takes no effort.

HOW TO USE IT (no login, no sample files needed)
1. Launch the app. It creates a 500 ml Water Bottle container.
2. Each time the user finishes a container (for example, empties their water bottle), they tap the big circle once. That records the container's full amount: one tap is one finished cup or bottle, not one sip. Tapping again within a minute asks for confirmation, so an accidental double tap doesn't count twice.
3. The bottom bar holds everything else:
- Containers: add cups and bottles with a name, a size (oz, ml or L) and an optional photo from the camera or photo library. Tap a container card on the main screen to switch to it.
- Goal: set an optional daily goal. The circle fills toward it.
- Log: every finished container, grouped by day with totals. Tap an entry to edit it, swipe to delete it.
- Reminders: choose start and stop times and how often. Notification permission is requested when reminders are turned on.
4. Tilt the phone and the water in the circle stays level (Core Motion; it stays still when Reduce Motion is on).

EXTERNAL SERVICES
- Apple iCloud (CloudKit private database, through SwiftData) for optional sync between the user's own devices. The app works fully without iCloud.
- Apple Push Notification service, used only by CloudKit to signal sync changes. The app sends no remote notifications of its own; reminders are local notifications scheduled on the device.
No third-party services, SDKs, analytics, advertising, AI services, payment processors or data providers. Data stays on the device and in the user's own private iCloud database; the developer collects nothing. Camera and photo library access are used only when the user adds a container photo.

REGIONAL DIFFERENCES
All features are the same in every region. Only formatting follows the device's region: ounces in the US, liters elsewhere, and numbers in the local format (1.5 L or 1,5 L). The app is in English. It is available in every territory except China mainland.

REGULATED INDUSTRY
Not applicable. Just Drink is a general wellness log. It does not diagnose, treat or monitor any medical condition, gives no medical advice and is not a medical device. It contains no third-party or protected content.

---

## Screen recording checklist

Apple wants the recording made on a physical device running the latest iOS, starting with the
app's launch.

Before recording:
- Settings → General → Software Update shows the iPhone is up to date.
- Turn on Do Not Disturb so no notification banners appear in the video.

Record (about one to two minutes):
1. On the Home Screen, start Screen Recording from Control Center.
2. Tap the Just Drink icon.
3. Tap the circle once. Tap it again and choose Record on the confirmation.
4. Tap a different container card.
5. Containers: add one with a name, a size and a photo, then Save.
6. Goal: set a goal and show the circle filling.
7. Log: tap a drink, change it and Save. Swipe another drink to delete it.
8. Reminders: turn them on, pick times and Save. Allow notifications if asked.
9. Tilt the phone a little to show the water staying level.
10. Go back to the Home Screen and stop the recording.
