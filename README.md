# BBDU One

BBDU One is a Flutter campus companion concept for Babu Banarasi Das University. Its program, service, notice, campus and student journeys stay inside the app. Public information can refresh in-app; private university systems are represented with clearly marked demo screens until an authorized connection exists.

## What is inside

- Home with a searchable shortcut area and latest notices fetched from BBDU's public notices page. Pull to refresh; a bundled snapshot remains available offline.
- Explore with 44 curated programs, level and school filters, in-app program summaries and a local interest draft. Published fee details are included where available.
- Campus guide with 12 tagged places, 14 listed communities, library information, a pan-and-zoom OpenStreetMap view, 2D/3D markers, device location and an animated in-app route preview.
- Student hub with 24 university resources grouped by admissions, academics, exams, library, campus, support, careers and community. Each opens an in-app workspace.
- Fictional student profile and fee ledger, two sample receipts, receipt PDF export and Android share/print. The demo never takes a payment.
- Search across programs, services, places, communities and current notices; save items on the device. Public notice text is previewed in-app when available.
- Custom SVG navigation and map icons, animated tab transitions, and Android location and sample receipt file support.

The current visual direction is an editorial campus journal: botanical green, chalk, citron accents, expressive serif headlines, campus photography and lightweight lists. Public material on the university homepage also supplies campus facts shown in the app.

## Run on Android

From the project folder:

    flutter pub get
    flutter run

Build a debug APK:

    flutter build apk --debug

The debug APK is at build/app/outputs/flutter-apk/app-debug.apk.

## Data and trust

Notice refresh reads the public HTML at [bbdu.ac.in/category/notices](https://bbdu.ac.in/category/notices). It does not use a private API or login. The parser depends on the public page's markup, so if BBDU changes the page structure the app keeps its saved snapshot and can retry on refresh.

Program titles are a curated public-page catalog. The [BBA Marketing page](https://bbdu.ac.in/school-of-management/programs/bba-in-marketing) publishes ₹60,250 per semester and the [BCA page](https://bbdu.ac.in/school-of-computer-applications/soca-programs/bachelor-in-computer-applications) publishes ₹45,250 per semester. Confirm current amounts, eligibility and dates in BBDU's [2026–27 fee brochure](https://admin.bbdu.ac.in/siteadmin/wp-content/uploads/2026/06/BBD-University-Fee-Brochure-2026-27.pdf) and official course pages before making decisions.

The student name, enrollment number, fee amounts, due date, results and receipt records are fictional. The app does not connect to student records, process payments, or collect university credentials. Forms and interest actions are local concept drafts and are not submitted. No page or navigation action launches an external website or maps app; secure university systems need an authorized BBDU integration before they can provide live records or submissions.

The campus pins are approximate guide locations, not an official surveyed campus map. OpenStreetMap contributors are credited on the map. Exact building coordinates, accessible routes and indoor navigation would need an approved university source.

See [the product plan](docs/product_plan.md) for the crawl scope, feature details, sources and limitations.
