## 1.0.0

Initial release - functional SCORM 1.2 runtime.

* `ScormPlayer` widget that plays SCORM content in an in-app WebView.
* Package loading from URL, local `.zip`, or extracted folder, with caching.
* `imsmanifest.xml` parsing (version + launch file detection).
* Local HTTP content server (shelf_static, dynamic port).
* SCORM 1.2 runtime API injection with synchronous `LMSGetValue`.
* CMI State Engine with validation and serialization.
* Resume support (restores suspend_data, location, status and scores).
* Progress / completion / score / session-time tracking with callbacks.
* Pluggable `ScormStorageProvider` with a SharedPreferences default.
* Basic debug console and analytics provider interface.
* SCORM 2004 data model scaffolded for v1.5.
