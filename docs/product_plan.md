# BBDU Campus: product plan

## Product direction

Create a useful, welcoming companion for Babu Banarasi Das University. The app serves prospective students comparing programs, enrolled students reaching university services, and visitors finding campus facilities.

The design is made for students: friendly, colourful and quick to read. It uses a warm off-white background, a coral accent, deep teal for identity cards and soft coloured cards for each kind of information. Type is bold and rounded shapes are used throughout. Each subject keeps one colour wherever it appears, and a small face reflects how attendance is going. Light and dark themes and four accent colours are available. Public information stays clearly distinct from fictional demo records, and user-facing journeys stay inside the app.

Home answers what a student needs next: the current or next class, attendance, work due, fees and notices. To-do is the raised centre button in the bottom bar. Library, Courses and Settings open from the More pop-up.

## Public-site research

Research and implementation work was completed on 18 December 2026 using BBDU's public homepage, notices, course pages, academic calendar, examination pages, library, student-community information, support pages and linked documents. The homepage is a Next.js site; account-based work is split across the admissions site, Exam Cell, MyCampus, library services and e-learning.

The app uses this research to build internal concept pages. It does not launch those services, collect credentials or represent itself as a live university account. Public notices and map tiles may be fetched over the network and are displayed inside the app.

## App sections

### Home

- See the current or next class with its room and time, and the rest of today's classes.
- See overall attendance with advice on which classes to attend, the next tasks due, the next exam and the fee balance.
- Tick off a task in place, with undo.
- Open shortcuts to the timetable, results, receipts and map.
- Refresh the latest public notices from BBDU and see when the feed last updated.
- Search programs, notices, campus places, student communities and services.

### Campus

- Search 12 campus places and 14 communities listed in the reviewed student-community page.
- Use an OpenStreetMap view with pan, zoom, 2D/3D markers and device location.
- See seven pins for places found on a public map: the stadium, auditorium, dental building, radio station, bank, girls hostels and boys hostels.
- Places without a confirmed position have no pin, and their details say so.
- Preview the direction to a place from the device position or campus centre. The line is not a walking path.

### To-do

- Add tasks with a subject and due date, tick them off or delete them, with undo for deletions.
- See tasks grouped as overdue, next 7 days, later and done.
- The bottom bar shows how many tasks are open. Tasks are saved on the device.

### Student

- Fictional profile for Aarav Student, B.Tech Computer Science and Engineering, with a sample enrolment number, batch, semester and fee summary.
- A QR code made from the enrolment number, so every student would have a different one. It is labelled as a demo and is not valid for entry.
- Timetable by day, with academic dates.
- Attendance tracker: mark classes attended or missed and see how many are needed, or can be missed, to stay at 75%.
- Sample results, a fee breakdown and two fictional receipts with PDF export and Android share/print.
- Search 24 services grouped by admissions, academics, examinations, library, campus, support, careers, community and help. Most open an in-app page; results, fees and ERP open the matching student record.
- Read public notice details inside the app where the public page provides text, with a saved summary if it is offline.
- No real marks, attendance, identity, balances or student records are presented, and actual payments are never simulated. Interest and grievance forms are illustrative; nothing is submitted.

### Campus library (More)

- Shows whether the library is open, from its published hours: weekdays and the second and fifth Saturdays, 9 AM to 5 PM. University holidays are not checked automatically.
- Shows the published collection figures and the library services.
- Lists three sample loans, and can add a return date to the to-do list.

### Courses (More)

- Browse 44 curated course entries and filter by undergraduate, postgraduate or doctoral level and by school.
- Open in-app details and save a course. Duration and eligibility summaries are shown where available.
- Show two program-specific fees published on their official course pages: BBA Marketing, ₹60,250 per semester; BCA, ₹45,250 per semester. The official current fee brochure and course pages remain authoritative.

### Settings (More)

- Choose light, dark or automatic theme, an accent colour, compact cards and the tab the app opens on.
- Turn notice refresh, Home class and fee cards, sample labels and the 3D map on or off.
- Clear saved items, or reset the to-do list and attendance to the sample data.

### Saved items

- Save programs, notices, campus places, communities and services.
- Store saved IDs in Android SharedPreferences so they persist on the device.
- Include live notices in saved-item results after refresh.

## Data and interaction model

- Curated offline data: 44 program entries, 8 bundled notice entries, 12 campus places, 14 listed communities and 24 service links.
- At startup and on pull-to-refresh, an Android internet-enabled request reads dated notice links from BBDU's public notices page. Up to 12 notices are used. If the request fails or the page format changes, the bundled notices remain available.
- Program fees shown in the app are transcribed from the linked public course pages. Current eligibility, amounts, dates and rules should be checked against official sources.
- Android platform code provides device location, sample PDF receipt export and on-device storage for bookmarks, tasks, attendance and settings. No user-facing action opens a browser, map app, phone dialer or email composer.
- No backend, credentials, real student profile, live fee status, payment processing or protected university data is stored.

## Technical plan

### Current Flutter build

- Flutter and Material 3 Android app.
- Bottom bar with Home, Campus, To-do, Student and a More pop-up. The four tabs use a PageView with smooth transitions; pages from More open above it.
- Shared theme and components in `lib/ui/`, one file per screen in `lib/screens/`, and data and rules in `lib/data/`.
- Search, course filters, detail sheets, save controls, public notice refresh and offline fallback.
- Interactive map, location permission and an animated direction preview.
- QR codes generated in Dart without an extra package.
- Native Android receipt PDF creation and share sheet.
- Tasks, attendance, bookmarks and settings stored through Android preferences; they do not leave the installation.
- Automated tests for attendance, timetable, fees, settings, library hours, QR decoding and map pins, plus layout tests on small screens with large text.
- Original campus hero art and sample avatar under `assets/images/`.

### Limits and next steps

- The notices reader parses public HTML because no public notice API was found in this crawl. A markup change can require parser updates; an official API or feed would be more stable.
- The seven map pins were read from Google Maps on 23 December 2026. The stadium, dental building and radio station were also checked against OpenStreetMap building outlines. They are not surveyed coordinates and should not be used for indoor directions or accessibility routing.
- The library, gym, AI and robotics labs, student mall, transport and incubation centre still need confirmed positions. Ask BBDU for an approved GIS source before publishing campus navigation.
- Settings, tasks, attendance and bookmarks are only saved on Android. The app has not been tested on iOS.
- Course fees and eligibility can change. Displayed course-page values should be checked against the current fee brochure.
- Real grades, attendance, schedules, fees, identity and payments require BBDU authorization, API documentation, university SSO and a secure backend.
- Production distribution still needs university branding approval, accessibility testing, privacy review and release signing.

## Sources reviewed

- [BBDU homepage](https://bbdu.ac.in/)
- [Admissions catalog](https://admissions.bbdu.ac.in/)
- [University notices](https://bbdu.ac.in/category/notices)
- [Academic calendar](https://bbdu.ac.in/category/academic-calendar)
- [Examination notices](https://bbdu.ac.in/category/examination-notices)
- [Examination results](https://bbdu.ac.in/examination/results)
- [Exam Cell downloads](https://bbdu.ac.in/examcell-downloads)
- [BBA Marketing](https://bbdu.ac.in/school-of-management/programs/bba-in-marketing)
- [BCA](https://bbdu.ac.in/school-of-computer-applications/soca-programs/bachelor-in-computer-applications)
- [Fee brochure 2026–27](https://admin.bbdu.ac.in/siteadmin/wp-content/uploads/2026/06/BBD-University-Fee-Brochure-2026-27.pdf)
- [Central Library](https://bbdu.ac.in/library)
- [Student communities](https://bbdu.ac.in/student-communities)
- [Grievances](https://bbdu.ac.in/grievances)
- [Anti-ragging support](https://bbdu.ac.in/anti-ragging)
- [Placements](https://bbdu.ac.in/school-of-engineering/placements)
- [Contact](https://bbdu.ac.in/contact)
- [OpenStreetMap tile usage policy](https://operations.osmfoundation.org/policies/tiles/)
