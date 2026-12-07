# InactivityKeepAlive für MetaTrader 5

Expert Advisor für Hedging-Konten. Nach sieben Tagen ohne ausgeführten Kauf oder Verkauf auf dem Konto versucht der EA, auf dem Chartsymbol einen Kauf mit dem Broker-Mindestvolumen zu eröffnen. Liegt im Sieben-Tage-Fenster kein Trade, ist der Einstieg sofort fällig. Etwa fünf Sekunden nach Ausführung versucht der EA, seine eigene Position per Ticket zu schließen; gescheiterte Schließversuche werden wiederholt.

## Installation

1. `InactivityKeepAlive.ex5` in den MT5-Datenordner unter `MQL5/Experts` kopieren. Die `.mq5` ist der Quellcode für MetaEditor.
2. Navigator aktualisieren, den EA auf genau einen Chart ziehen und bei `ExpectedLogin` die MT5-Kontonummer einstellen. Der Broker-Server muss nicht eingetragen werden. Die Magic Number muss für diesen EA reserviert sein.
3. Mit `EnableTrading=false` wird keine neue Order eröffnet; die Fälligkeit steht im Chart. Bereits offene eigene Positionen kann der EA weiterhin verwalten, wenn Algo-Handel erlaubt ist.
4. Erst nach einem Demotest und nach Bestätigung der Brokerregeln `EnableTrading=true` und Algo-Handel einschalten. MT5 muss laufen und verbunden bleiben.

`MaxSpreadPoints` und `DeviationPoints` sind in MT5-Punkten angegeben. Nach einem unklaren Orderergebnis bleibt der Einstieg gesperrt: Vor einer Entsperrung über MT5 → Globale Variablen (F3) offene Orders, Positionen und Brokerhistorie abgleichen. Nur die im Chart genannte Variable löschen.

Eine Schließung nach genau fünf Sekunden und die Einhaltung der Brokerfrist sind nicht garantiert. Handelszeiten, Feiertage, Verbindungsprobleme und Orderablehnungen können Einstieg oder Ausstieg verzögern. Gebühren, Spread, Slippage und Kursverluste sind möglich. Der Broker muss bestätigen, dass der Kurztrade als Aktivität zählt und die Automatisierung erlaubt ist.

Build: MetaEditor meldete 0 Fehler und 0 Warnungen. Ausführung im MT5-Tester, auf Demo- oder Livekonto ist nicht nachgewiesen.
