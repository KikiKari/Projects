# Abstractions Observer

## Dauerhafte Auftragszustände und Fehlerzuordnung

Gateway, Node2 und Node3 speichern neue Versuchsidentitäten und -zustände dauerhaft im OpenClaw-Zustandsverzeichnis. Ein bei Prozessneustart laufender Versuch wird als unbekannt wiederhergestellt und nicht blind erneut gestartet. Bestätigte Kapazitäts- oder Verfügbarkeitsablehnungen werden vor einem Workerstart festgehalten. Bei nicht verfügbarem Modell versucht die Modellkette das nächste geeignete Modell der aktuellen Phase. Modellkennung, Anbieter, Fehlerklasse und HTTP-Status können ohne Anbieterantworttext erfasst werden. Der Observer unterscheidet diese Zustände; ein Katalogeintrag allein führt keine automatische Korrektur aus. Vor der Aktivierung verlorene historische Zustände werden nicht rückwirkend wiederhergestellt. Nachgewiesene Testketten: Gateway: fehlendes Modell → HTTP 404 und DeepCoder-Antwort; Node2: fehlendes Modell → HTTP 404 und nemotron-3-nano:4b-Antwort; Node3: fehlendes OpenRouter-Modell → HTTP 400 und qwen/qwen3-coder-Antwort. Bei allen drei Tests stimmte die Auftragsidentität und der Versuch wurde freigegeben. Node4, Node5 und Node6 arbeiten als reine Worker ohne eigene lokale Modelle. Die eigenständige Windows-Docker-Modellsteuerung ist getrennt zu prüfen. Die unabhängige Windows-Docker-Umgebung besitzt eine eigene Modellsteuerung.


## Betriebsreferenzen und Fehlerkatalog

Die [technische Gesamtbeschreibung](../../abstraction-manager/ARCHITEKTUR-UND-BETRIEB.md) beschreibt Observer, Dispatcher, Modellphasen und Betriebswege. Der [Observer-Fehlerkatalog](../../abstraction-manager/OBSERVER-FEHLERKATALOG.md) führt die in `provider_catalog.py` definierten Fehlerklassen, Prioritäten und Maßnahmenkennungen auf. Ein Katalogeintrag allein belegt keinen aktuellen Befund und führt keine Korrektur aus. Die [Modellreferenz](../../abstraction-manager/MODELLMIGRATION.md) enthält Modellfolgen und Node-Prioritäten.
