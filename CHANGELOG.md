# Hitobito PBS Changelog

## unreleased

*   Neue Rolle "Vorstand" auf Bundesebene hinzugefügt (hitobito_pbs#479)
*   Die PBS Personennummer wird nicht mehr auf dem Personenprofil angezeigt, dort ist neu die Personennummer ersichtlich (hitobito_zss#8)
*   Ab dem 1.1.2027 steht beim J+S-Rahmen von Lagern nur noch "J+S-Lager" (neu standardmässig gesetzt) und "Kein J+S-Lager" zur Auswahl. Noch nicht vergangene Lager mit Kindersport, Jugendsport oder gemischtem Lager werden zu "J+S-Lager" migriert, bei vergangenen Lagern kann der J+S-Rahmen nicht mehr geändert werden (hitobito_pbs#492)
*   Am 1.1.2027 werden die Qualifikationen "J+S Leiter*in LS/T Kinder" und "J+S Leiter*in LS/T Jugendliche" in die neue Qualifikation "J+S-Leiter*in LS/T" überführt. Darüber hinaus gültige Qualifikationen enden am 31.12.2026 und werden ab dem 1.1.2027 mit gleichem Ablaufdatum weitergeführt, abgelaufene erhalten eine Qualifikation an ihrem letzten Gültigkeitstag, damit sie weiterhin verlängert werden können (hitobito_pbs#482)

## Version 2.8

*   Neu können die Pronomen auf Personen erfasst werden, das Geschlecht wurde zu amtliches Geschlecht umbenannt und zwei neue genderneutrale Anreden sind verfügbar (hitobito_pbs#416)

## Version 2.4

*   Das Hinzufügen eines Teilnehmenden via nationale Warteliste, prüft neu korrekt auf die J+S Datenfreigabe und gibt eine sprechende Fehlermeldung (hitobito_pbs#367)

## Version 2.2

*   LKB/Coach in Event-Resource der API aufgenommen (hitobito_pbs#325)
*   Text-Informationen bei Kursempfehlungen werden nach 3 Monaten gelöscht (hitobito#1060)
*   "Ehemalige Einladungsmail ohne Silverscouts" in custom contents umbenannt zu "Ehemalige Einladungsmail: Nur Silverscout-Gruppen" (hitobito_pbs#334)

## Version 2.0

*   Das Feld "Geschwister in der Abteilung" wird neu von eingetragenen Geschwistern abgeleitet und pro Ebene bzw. pro Anlass berechnet und angezeigt. (hitobito#2147)
*   Die automatisierte Minimierung löscht nach Inaktivität einer Person gewisse Benutzerspezifische Daten (hitobito_pbs#300)

## Version 1.30

*   Das Anwesenheiten-Tab bei Kursen im Status "Qualifikationen erfasst" und "Abgeschlossen" wird neu mit einem Ausrufezeichen markiert, wenn die Anwesenheiten noch gespeichert werden müssen. Merci @ewangler! (hitobito/hitobito_pbs#262)
*   Adressverwalter\*innen auf der Abteilungsebene können neu auch für Zugriffsanfragen ausgewählt werden. Merci @philobr! (hitobito/hitobito_pbs#261)
*   Die Gruppenstruktur wurde so angepasst, dass neu Silverscouts und Silverscouts Regionen unter der "Root" Ebene erstellt werden können (hitobito_pbs#271)
*   Neu kann der Hostname auf PBS und SiSc Ebene gesetzt werden (hitobito_pbs#272)

## Version 1.28

*   Bei J+S Kursen/Lager müssen Teilnehmer bei Anmeldung der Datenweitergabe zustimmen (hitobito_pbs#1956)

## Version 1.28

*   Referent*innen eines Kurses werden neu nach Abschluss des Kurses im Tab "Qualifikationen" angezeigt. Dort können ihnen dann die Qualifikation ausgestellt werden (hitobito_pbs#233)
*   Group Health Endpunkt enthält keine Internen Gremien mehr. Neu können auch Regionen und Kantonalverbände in den Group Health Check aufgenommen werden. Zusätzlich gibt es neu den Endpunkt `/group_health/census_evaluations` welcher die Gruppenstatistik für Group Health Gruppen ausgibt. Dafür muss das Service Token aber zusätzlich die Berechtigung Bestandesmeldung Export-Endpunkt besitzen. (hitobito_pbs#232)

## Version 1.27

*   Es können für Abos nur noch Mailadressen mit dem korrekten PBS-Kürzel vergeben werden (siehe https://pfadi.swiss/media/files/0e/betriebshandbuch_v32_20160223_de.pdf#page52R_mcid34 Seite 11, Kapitel 4.2, dritter Punkt).

## Version 1.26

*   Neue Rolle "Verantwortliche*r Nachhaltigkeit und Umwelt" auf dem Kantonalverband hinzugefügt

## Version 1.20

*   Lagerhierarchien hinzugefügt
*   weitere Anmeldeangaben standardmässig als verpflichtend gekennzeichnet.
*   JSON-Export von Lagern erweitert
*   Unterstützung für Pfadifinder hinzugefügt
*   Hilfeseite mit Links zu Leitfäden der PBS hinzugefügt
*   Kursbestätigungen als PDF herunterladen können


## Version 1.19

*   Erweiterterter BSV / LKB Export
*   Statistik auf Ebene Kantonalverband zeigt nun alle Abteilungen des Kantons an.


## Version 1.17

*   Bugfix: Kantonalverband wird wieder gesetzt


## Version 1.16

*   Neuer Gruppentyp Ausbildungskommission auf Ebene Bund.
*   Pro Ebene einstellbar, welche Rollen Benachrichtigungen für Kursempfehlungen erhalten.
*   Neuer Platzhalter für Mail-Texte um die gewählte Anrede zu verwenden.
*   Erfassungsmöglichkeit der BSV Anwesenheitstage für Kurse.
*   Neue Übersicht über alle Empfehlungsdaten für Kursleiter
*   Bereits freigebene Kursteilnehmer werden auf der Anzeige der Kursfreigaben weiterhin angezeigt.
*   Zugehörigkeit zur Abteilung wird auf den Teilnehmerlisten angezeigt
*   Reihenfolge der Kursliste korrigiert
*   Zugriffsberechtigungen von LKB angepasst
*   Neu strukturierte Empfehlungen für Kurse
*   Empfehlungsinstanz kann gewählt werden


## Version 1.15

*   Statistik und Bestandesmeldung mit Total pro Geschlecht
*   Rolle Materialwart und Heimverwaltung aktiviert
*   Bei Kursarten definierbar, ob ein Kurs ebenfalls als Lager angemeldet werden soll.
*   Suche nach PBS Personennummer möglich.


## Version 1.11

*   PBS Branding
*   Lagertage berechnen
*   Lagerleitung nur einer Person zuweisbar
*   Checkboxen für Lagerleitung
*   keine Kontaktperson auf Lager
*   Zusätzliche Validierungen beim Lager einreichen
*   Sichtbarkeit von Lagerfelder für Teilnehmer
*   CSV Export für Lager


## Version 1.10

*   Lagerverwaltung
