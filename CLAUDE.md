# Gymi (Trainings-App) – Regeln für Claude Code

Projektdoku in `docs/`. Zuerst `docs/ROADMAP.md` und das aktuelle Meilenstein-Dokument lesen.

## Installationsprotokoll `docs/INSTALLATIONEN.md` (Pflicht, seit 01.12.2026)
Jede Version, die gebaut wird, bekommt dort eine Zeile (neueste oben). Die Spalten werden **im selben Arbeitsschritt** nachgeführt, in dem das Ereignis passiert:
1. **Erstellt:** sobald `version:` in `app/pubspec.yaml` erhöht und gebaut ist → Zeile anlegen (Version, Build, Datum, Inhalt), übrige Spalten „offen“.
2. **Commit:** Kurz-Hash eintragen. Den Protokolleintrag in denselben Commit nehmen oder direkt im nächsten nachziehen.
3. **Gepusht:** Datum erst eintragen, wenn der Push erfolgreich war.
4. **Installiert:** erst eintragen, wenn die Version vom Handy ausgelesen wurde (z. B. `adb shell dumpsys package com.sutma90.trainingsapp | findstr versionName`) und mit der Zeile übereinstimmt; Sicherung und DB-Umstellung in Klammern vermerken. Nicht installierte Versionen: „–“ mit Grund.
5. **Getestet:** nur nach Rückmeldung des Nutzers: ✅ bestanden · ❌ Befund → Folgeversion · ⏳ offen. Offene Tests beim Start jeder Session ansprechen.

Vor jeder Antwort „fertig/installiert“: prüfen, dass `INSTALLATIONEN.md` dazu passt.
