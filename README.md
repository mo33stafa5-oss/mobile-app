# قباء / Quba (Quba Masjid)

App name: **قباء (Quba)**. Flutter + Firebase (Auth OTP, Firestore). Images are stored as small base64 data inside Firestore (no Firebase Storage / no Blaze plan needed). Package: `com.sharefel5eer.app`.

## Connect Firebase (one time)
1. Firebase Console -> Add project.
2. Add an **Android app** with package `com.sharefel5eer.app`, add your **SHA-1** (Android Studio -> Gradle -> app -> Tasks -> android -> signingReport), download `google-services.json` and put it in `android/app/`. Do NOT commit it.
3. Enable: **Authentication -> Phone** and **Firestore Database**. For testing add test phone numbers + codes under Authentication -> Phone.
4. Publish `firestore.rules` (Console -> Firestore -> Rules tab).
5. Make an admin: sign in once with that phone, then in Firestore `users/{uid}` set `role` = `admin`.
6. Put the real Vodafone Cash / InstaPay numbers in `lib/core/config.dart`.

## Run
`flutter pub get` then `flutter run` on a real phone.

## Structure
- `lib/core` routes, theme, AR/EN strings, router
- `lib/models` AppUser, Campaign, Donation, Expense
- `lib/services` AuthService (OTP) + repositories (the only code touching Firestore)
- `lib/screens/donor` campaigns, details, donate, my donations, transparency
- `lib/screens/admin` dashboard, manage campaigns (add/edit/delete), review donations, add expense

## Rules of the money
Donors create `pending` donations only. Only an admin `confirm()` (one transaction) changes status and `raisedAmount`; `reject()` never touches the total.
