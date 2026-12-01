# Week 7 exercise — malfunction report (no network)

Emulator set to no network (Wi-Fi and mobile data off), then I tapped every row on the Campus links page.

**1. The four website links**

| Link | What happened |
|---|---|
| IIUM portal (my.iium.edu.my) | Chrome opened, showed "No internet connection" and the dino page, ERR_INTERNET_DISCONNECTED |
| IIUM website (www.iium.edu.my) | Chrome opened, same dino page, ERR_INTERNET_DISCONNECTED |
| Library (division.iium.edu.my/lib) | Chrome opened, same dino page, ERR_INTERNET_DISCONNECTED |
| KICT (www.iium.edu.my/kict) | Chrome opened, same dino page, ERR_INTERNET_DISCONNECTED |

No SnackBar in my app, because the launch itself worked. Chrome opened fine, it just could not load the page.

**2. Map, dialer and mail**

| Row | What happened |
|---|---|
| Campus map (geo:) | Google Maps opened with "IIUM Gombak Campus" in the search box. The app works, but the search said "Looks like you're offline". |
| Call university hotline (tel:) | Dialer opened with +60 3-6196 4000 already typed in. Worked normally. |
| Email academic advisor (mailto:) | Gmail opened (it showed its welcome screen because the emulator has no Google account). Worked normally. |

**Why the two groups behave differently**

LinkOpener only asks Android to open another app, and that part does not need the internet, so all seven taps "worked" and none of them showed my SnackBar. The website links hand the job to Chrome, and a web page has to be downloaded, so with no network Chrome can only show its error page. The dialer and mail app are apps on the phone, so they open and work offline (the map app also opens, only its search needs internet). To warn the user myself, I could check the internet in `_open` in `links_screen.dart` (or inside `LinkOpener.open`) before launching an `https:` link, and show a SnackBar like "No internet connection" instead of sending them to Chrome's error page.
