# edo-dc

Dart-Zähler für das eigene Telefon: tippen, wo der Dart steckt, gerechnet wird von selbst.
Eine App von **edo - create digital**, geschrieben in Flutter/Dart, ohne Konto, ohne Netz,
ohne Werbung. Alle Spiele bleiben auf dem Gerät.

## Was die App kann

| Bereich | Umfang |
| --- | --- |
| X01 | 301, 501, 701; Double Out oder Straight Out (das Bull zählt als Double); Legs und Sätze, der Anwurf wechselt mit jedem Leg; Überwerfen wird erkannt |
| Around the Clock | 1 bis 20 der Reihe nach, dann das Bull |
| Cricket | 20 bis 15 und Bull, Tafel mit Marken und Punkten |
| Killer | ab 2 Spielern: Zahl auswerfen, Killer werden, Leben nehmen |
| Spieler | 1 bis 4, Menschen und Bots gemischt |
| Bots | fünf Stärken (Einsteiger bis Profi), in allen Spielen; sie zielen wie ein Spieler und streuen um den Zielpunkt |
| Eingabe | Tipp auf die Scheibe (Single, Double, Triple, Bull), „Daneben“, „Zurück“ nimmt Darts beliebig weit zurück |
| Checkout | Vorschlag für den Rest, passend zu den Darts, die noch in der Hand sind |
| Statistik | je Person und Spiel: Schnitt, 100+, 140+, 180, höchste Aufnahme, höchstes Finish, Doppelquote, bestes Leg |
| Verlauf | jedes beendete Spiel mit den Zahlen aller Spieler |
| Format | Hoch- und Querformat, Telefon, Tablet, PC |

## Bauen und starten

Gebaut wird mit Flutter 3.50.1 (wie die anderen edo-Apps).

```sh
flutter pub get
flutter analyze
flutter test
flutter run                  # auf dem angeschlossenen Telefon oder als Linux-Fenster
flutter build apk --release  # build/app/outputs/flutter-apk/app-release.apk
```

Die APK ist mit dem Debug-Schlüssel signiert: Sie lässt sich direkt auf dem eigenen
Telefon installieren, ist aber nichts für einen Store.

CI (`.github/workflows/ci.yml`) prüft bei jedem Push auf `main` Analyse und Tests und
baut die APK als Artefakt `edo-dc-apk`. Bei jedem Push auf `main` legt sie die APK
auch als Release „Neueste APK“ ab (Tag `latest`, Datei `edo-dc.apk`). Sie läuft auf den Standard-Runnern von GitHub,
die für öffentliche Repos kostenlos sind. Wird das Repo privat, schaltet die
Repository-Variable `LINUX_RUNNER` (`["self-hosted","Linux","X64"]`) auf den eigenen Runner.

## Aufbau

```text
lib/
  domain/   Regeln ohne Flutter: Scheibe, Spiele, Checkout, Bots, Statistik
  data/     Speichern als JSON-Datei im App-Ordner
  state/    Zustand der App für die Oberfläche
  ui/       Bildschirme, Scheibe zum Tippen, edo-Gestaltung
test/       Tests der Regeln und der Oberfläche
werkzeuge/  logo.py zeichnet das Logo (App-Symbol)
design/     Logo als SVG und Vorschau
```

Ein Spiel ist durch seine Einstellungen und die geworfenen Darts vollständig beschrieben.
„Zurück“ entfernt Darts und spielt den Rest neu ab (`lib/domain/match.dart`), deshalb
stimmt der Stand nach dem Zurücknehmen immer.

Die Bots werfen auf eine Scheibe mit echten Maßen: Zielpunkt plus Streuung
(Normalverteilung). Die Streuung je Stärke ist so gewählt, dass auf 501 Double Out die im
Setup genannten Schnitte herauskommen (simuliert über mehrere hundert Legs).

## Gestaltung

edo-Gestaltung wie im gardening hub: Apricot-Verlauf, Sand-Hintergrund, weiße Kacheln,
Poppins und Inter. Eigenes Logo (nicht im „edo-Horizont“-Stil): Zielscheibe in
Apricot, Sand und Tinte mit einem Dart im Bull, auf dunklem Grund. Neu zeichnen mit
`python3 werkzeuge/logo.py`, einbauen mit `werkzeuge/einbauen.py` aus `edo-brand-assets`
(Aufruf steht oben in `werkzeuge/logo.py`).

## Lizenzen

- Code: proprietär, alle Rechte vorbehalten, siehe `LICENSE` und `legal/EULA_de.md` (Entwurf).
  Fassungen bis 14.12.2026 standen unter MIT.
- Logos „edo-dc“ und „edo - create digital“ (`assets/branding/`, `design/logo/`):
  Marke von edo - create digital.
- Schriften Poppins und Inter: SIL Open Font License 1.1, siehe `assets/licenses/`.
