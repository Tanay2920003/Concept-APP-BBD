# BBDU Campus

**An independent, unofficial Flutter concept for a student campus companion.**

This is a portfolio/demo project about Babu Banarasi Das University (BBDU). It is **not affiliated with, approved by, sponsored by, or an official product of BBDU**. It uses the university name only to identify the subject of the concept. No official BBDU logo or seal is included.

The code and original project assets are free for anyone to use, change, and build on under the [MIT License](LICENSE). Details about university marks and public-site material are in [Use, ownership, and independence](#use-ownership-and-independence).

## Screenshots

These are screenshots of the Flutter app running in an Android emulator.

<p align="center">
  <img src="docs/screenshots/home.png" alt="Home with the next class, attendance and tasks due" width="200" />
  <img src="docs/screenshots/study-planner.png" alt="To-do list" width="200" />
  <img src="docs/screenshots/student.png" alt="Student card and records" width="200" />
  <img src="docs/screenshots/student-qr.png" alt="QR code made from the enrolment number" width="200" />
</p>
<p align="center">
  <img src="docs/screenshots/campus.png" alt="Campus guide with places and clubs" width="200" />
  <img src="docs/screenshots/campus-map.png" alt="Campus map with pins" width="200" />
  <img src="docs/screenshots/library.png" alt="Campus library with hours and borrowed books" width="200" />
  <img src="docs/screenshots/academics.png" alt="Course search and filters" width="200" />
</p>

## What you can do

- **See your day at a glance:** Home shows the current or next class, attendance, what is due soon, the fee balance and the latest university notices.
- **Track attendance:** mark each class attended or missed, with undo. The app works out how many classes you need, or can miss, to stay at 75%.
- **Keep a to-do list:** add tasks with a subject and due date and tick them off. It is the centre button in the bottom bar and is saved on the device.
- **Use the campus library page:** check whether the library is open from its published hours, see sample borrowed books and add a return date to your to-do list.
- **Show a student QR code:** each code is made from the student's own enrolment number. The app has one fictional student, and the code is not valid for entry.
- **Find your way around:** browse 12 campus places and student clubs, and open the in-app OpenStreetMap view. Only places found on a public map have a pin.
- **Open your records:** timetable, sample results, fees and receipts, which can be shared as PDFs.
- **Explore courses:** search 44 sample catalogue entries and filter by level or school.
- **Search and save:** search across courses, services, places, clubs and notices, and bookmark anything for later.
- **Make it yours:** light, dark or automatic theme, four accent colours and a choice of start tab. Settings stay after a restart.

Library, Courses and Settings are in the **More** pop-up in the bottom bar. There is no sign-in, real payment or university account connection.

## Quick start (Android)

### You will need

- The [Flutter SDK](https://docs.flutter.dev/get-started/install)
- [Android Studio](https://developer.android.com/studio) with the Android SDK and an emulator, or an Android phone with USB debugging enabled
- Git, if you are cloning the project

Check your setup from a terminal:

```bash
flutter doctor
```

Fix any Android toolchain issues it reports, then open a terminal in this project folder and run:

```bash
flutter pub get
flutter devices
flutter run
```

If you use Android Studio, start a virtual device from **Device Manager** before `flutter run`. To build a debug APK instead:

```bash
flutter build apk --debug
```

The debug APK will be created at `build/app/outputs/flutter-apk/app-debug.apk`. A ready-to-install Android demo APK is included at [`release/BBDU-Campus-Concept.apk`](release/BBDU-Campus-Concept.apk). Install it with Android's package installer, or use `adb install -r release/BBDU-Campus-Concept.apk`.

To rebuild that release APK from source:

```bash
flutter build apk --release
```

Then copy `build/app/outputs/flutter-apk/app-release.apk` to `release/BBDU-Campus-Concept.apk`. This concept build is signed with Flutter's default debug key for convenient local installation; it is not signed for Play Store publication. Create and configure your own private release signing key before distributing a production app.

To run the checks:

```bash
flutter analyze
flutter test
```

## Demo data and network use

The student name, ID, QR code, attendance, grades, balances, dates, library loans, and receipts are fictional. The app does not connect to student accounts, collect university credentials, or process payments. Forms and interest actions are local concept interactions; they are not sent to BBDU.

The app can use an internet connection to refresh public notices and load OpenStreetMap tiles. Those views stay inside the app; the app has no browser, phone, email, or external maps launch actions. Exporting a sample receipt uses Android's native share sheet only when you choose that action. Seven map pins use positions read from Google Maps, and three of them were also checked against OpenStreetMap. The library, gym, AI and robotics labs, student mall, transport and incubation centre could not be confirmed, so they have no pin. The route line shows direction, not a walking path, and this is not an official surveyed map.

Program and university information is a concept snapshot and may become outdated. Check current requirements, dates, and fees with BBDU before relying on them.

## Use, ownership, and independence

This is an **unofficial concept**. It is not made, maintained, or endorsed by BBDU, and it must not be presented as the university's official app. The student profile and payment records are fictional. The campus and student photographs are concept imagery, not proof of a university facility or a real student.

The source code and original project-created assets are released under the MIT License. You may copy, modify, redistribute, or build on them, including for commercial projects. Keep the MIT copyright and license notice when redistributing source code.

The MIT License does **not** grant rights to BBDU's name, trademarks, logo, website text, notices, or other third-party material. Those remain with their respective owners. Do not use official marks or copied materials in a way that suggests BBDU approved or sponsors your project; get permission for any third-party material you plan to reuse.

An unofficial-project disclaimer can reduce confusion, but **it cannot guarantee that no rights holder will object or take legal action**. Indian law addresses registered-mark use and passing off under the [Trade Marks Act](https://ipindia.gov.in/tm-act-1999), and reproduction or adaptation rights under the [Copyright Act](https://ipindia.gov.in/acts/copyright-act-1957/section-14-5). This README is not legal advice. For a public or commercial release, have the branding and included material reviewed by a qualified Indian IP lawyer.

## More detail

See the [product plan](docs/product_plan.md) for the research scope, feature notes, and known limitations.
