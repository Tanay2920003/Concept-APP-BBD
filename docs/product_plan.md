# BBDU One — product plan

## Product direction

Create a useful, welcoming companion for Babu Banarasi Das University. The app serves prospective students comparing programs, enrolled students reaching university services, and visitors finding campus facilities.

The current design direction is an editorial campus journal using botanical green, chalk and citron accents, campus photography, expressive serif headlines and lightweight rows. Custom SVG navigation icons and animated tab movement support the student journeys, while public information stays clearly distinct from fictional demo records. User-facing journeys stay inside BBDU One.

Home leads with campus photography, three practical shortcuts and a compact public notice feed. Student space surfaces a fictional profile, fee balance and academic shortcuts; Campus guide previews a route and opens the interactive in-app map.

## Public-site research

Research and implementation work was completed on 18 December 2026 using BBDU's public homepage, notices, course pages, academic calendar, examination pages, library, student-community information, support pages and linked documents. The homepage is a Next.js site; account-based work is split across the admissions site, Exam Cell, MyCampus, library services and e-learning.

The app uses this research to build internal concept pages. It does not launch those services, collect credentials or represent itself as a live university account. Public notices and map tiles may be fetched over the network and are displayed inside the app.

## App sections

### Home

- Search programs, notices, campus places, student communities and services.
- Open quick routes to programs, notices, examination results and the campus guide.
- Refresh the latest public notices from BBDU and see when the feed last updated.
- Read a concise campus overview based on BBDU's public homepage.

### Explore

- Browse 44 curated course entries.
- Filter by undergraduate, postgraduate or doctoral level and by school.
- Open in-app details, save a course and save a local interest draft.
- Show duration and eligibility summaries where available.
- Show two program-specific fees published on their official course pages: BBA Marketing, ₹60,250 per semester; BCA, ₹45,250 per semester. The official current fee brochure and course pages remain authoritative.

### Campus

- Search 12 campus places and 14 communities listed in the reviewed student-community page.
- Read the library information in a dedicated summary.
- Use an OpenStreetMap view with pan, zoom, 2D/3D markers, approximate campus place pins and device location.
- Preview an approximate route from the device position or campus centre without leaving the app.
- Read map attribution and the approximate-pin caveat in the app.

### Student hub

- Search 24 services grouped by admissions, academics, examinations, library, campus, support, careers, community and help.
- Open an in-app workspace for results, Exam Cell, MyCampus, fee planning, notices, calendars, forms, grievance support, anti-ragging help, placements and library resources.
- Read public notice details inside the app where the public page provides text; keep a saved summary if it is offline.
- Use the fictional student demo for profile details, a fee breakdown and sample receipts.

### Student demo

- Fictional profile for Aarav Student, B.Tech Computer Science and Engineering.
- Sample enrollment ID, batch, year, semester, fee summary, amount paid, balance due and due date.
- Two fictional receipts with PDF export and Android share/print.
- Persistent DEMO and fictional-data labels. Actual payments are never simulated.
- No real marks, attendance, identity, balances or student records are presented.
- Results, application interest and grievance drafts are illustrative and local; no submission is sent.
- Student shortcuts open matching sections: timetable, grades or planner in Academics; fees and receipts in the fee ledger.
- Study planner supports locally saved tasks with a subject, due date, completion toggle and delete action.

### Saved items

- Save programs, notices, campus places, communities and services.
- Store saved IDs in Android SharedPreferences so they persist on the device.
- Include live notices in saved-item results after refresh.

## Data and interaction model

- Curated offline data: 44 program entries, 8 bundled notice entries, 12 campus places, 14 listed communities and 24 service links.
- At startup and on pull-to-refresh, an Android internet-enabled request reads dated notice links from BBDU's public notices page. Up to 12 notices are used. If the request fails or the page format changes, the bundled notices remain available.
- Program fees shown in the app are transcribed from the linked public course pages. Current eligibility, amounts, dates and rules should be checked against official sources.
- Android platform code provides device location, local bookmarks and sample PDF receipt export. No user-facing action opens a browser, map app, phone dialer or email composer.
- No backend, credentials, real student profile, live fee status, payment processing or protected university data is stored.

## Technical plan

### Current Flutter build

- Flutter and Material 3 Android app.
- Four-tab navigation: Home, Explore, Campus and Student hub, with smooth PageView tab transitions and custom SVG icons; student Academics has its own Timetable, Grades and Planner switcher.
- Search, course filters, detail sheets, save controls, public notice refresh and offline fallback.
- Interactive map, approximate place markers, location permission and animated in-app walking-route preview.
- Native Android receipt PDF creation and share sheet.
- On-device study task storage through Android preferences; task details do not leave the installation.
- Original campus hero art and app concept image under assets/images/.

### Limits and next steps

- The notices reader parses public HTML because no public notice API was found in this crawl. A markup change can require parser updates; an official API or feed would be more stable.
- The 12 map markers are approximate campus-guide locations. Do not use them as surveyed coordinates, indoor directions or accessibility routing. Ask BBDU for an approved GIS source before publishing campus navigation.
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
