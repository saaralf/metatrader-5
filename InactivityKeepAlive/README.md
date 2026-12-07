# InactivityKeepAlive für MetaTrader 5

Expert Advisor für Hedging-Konten. Nach sieben Tagen ohne ausgeführten Kauf oder Verkauf auf dem Konto versucht der EA, auf dem Chartsymbol einen Kauf mit dem Broker-Mindestvolumen zu eröffnen. Liegt im Sieben-Tage-Fenster kein Trade, ist der Einstieg sofort fällig. Etwa fünf Sekunden nach Ausführung versucht der EA, seine eigene Position per Ticket zu schließen; gescheiterte Schließversuche werden wiederholt.

## Installation

1. `InactivityKeepAlive.ex5` in den MT5-Datenordner unter `MQL5/Experts` kopieren. Die `.mq5` ist der Quellcode für MetaEditor.
2. Navigator aktualisieren und den EA auf genau einen Chart ziehen. Er übernimmt beim Start das aktuell angemeldete Hedging-Konto, ohne Eingabe von Kontonummer oder Broker-Server. Vor einem Kontowechsel den EA abnehmen, wenn er auf dem neuen Konto nicht laufen soll. Die Magic Number muss für diesen EA reserviert sein.
3. Mit `EnableTrading=false` wird keine neue Order eröffnet; die Fälligkeit steht im Chart. Bereits offene eigene Positionen kann der EA weiterhin verwalten, wenn Algo-Handel erlaubt ist.
4. Erst nach einem Demotest und nach Bestätigung der Brokerregeln `EnableTrading=true` und Algo-Handel einschalten. MT5 muss laufen und verbunden bleiben.

## Chart-Anzeige (ab v1.02)

Das Panel links oben zeigt Tage, Stunden und Minuten seit dem letzten ausgeführten Kauf oder Verkauf auf dem gesamten Konto, dessen Zeitpunkt und den nächsten Fälligkeitstermin in Serverzeit. Ab Tag 6 wird die Anzeige gelb, ab Tag 8 rot. Das ist keine Bestätigung der Brokerfrist. Bei fehlender Verbindung oder nicht verfügbarer Historie wird kein erfundener Wert angezeigt. Das Panel prüft maximal 30 Tage Historie, funktioniert auch bei `EnableTrading=false` und lässt sich mit `ShowActivityPanel=false` ausblenden.

`MaxSpreadPoints` und `DeviationPoints` sind in MT5-Punkten angegeben. Nach einem unklaren Orderergebnis bleibt der Einstieg gesperrt: Vor einer Entsperrung über MT5 → Globale Variablen (F3) offene Orders, Positionen und Brokerhistorie abgleichen. Nur die im Chart genannte Variable löschen.

Eine Schließung nach genau fünf Sekunden und die Einhaltung der Brokerfrist sind nicht garantiert. Handelszeiten, Feiertage, Verbindungsprobleme und Orderablehnungen können Einstieg oder Ausstieg verzögern. Gebühren, Spread, Slippage und Kursverluste sind möglich. Der Broker muss bestätigen, dass der Kurztrade als Aktivität zählt und die Automatisierung erlaubt ist.

Build: MetaEditor meldete 0 Fehler und 0 Warnungen. Ausführung im MT5-Tester, auf Demo- oder Livekonto ist nicht nachgewiesen.
