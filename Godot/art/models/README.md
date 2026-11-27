# Level-Baukasten

`scripts/level_kit.gd` ist das zentrale Verzeichnis fuer alle wiederverwendbaren OBJ-Modelle. Spiel-, Puzzle- und Umgebungslogik referenzieren Piece-IDs statt Modelldateien selbst zu laden. Das Kit enthaelt pro Modell Rolle, authored bounds sowie lokale Unter- und Oberkante. `place()` und `place_on_surface()` uebernehmen das Instanziieren und die Positionierung.

## Vorhandene Module

| Rolle | OBJ-Modelle |
| --- | --- |
| Rasterteile: Laufweg, Wand, Ecke, Saeule, Bogen | `stone_walkway`, `stone_wall`, `stone_corner`, `stone_column`, `stone_arch` |
| Laufwege und Hoehenwechsel | `bridge`, `stairs`, `terrace`, `timber_footbridge` |
| Gebaeude und Ruinen | `pavilion`, `coastal_ruin` |
| Mechaniken | `lift`, `lift_piston`, `pallet`, `rails`, `cascade` |
| Umgebung | `tree_blossom`, `tree_sage`, `coastal_grass`, `coastal_daisy`, `meadow_rock` |
| Einsammelbares | `heart`, `star` |
| Wasserflaeche | `lakeshore` |

## Noch fehlende Architekturmodule

- Gebrochene Mauer- und Bogenvarianten
- Doppelbogen mit Mittelstuetze
- Treppenpodest und abgewinkelter Laufweg
- Torhaus und Turm als zusammensetzbare OBJ-Module

Diese Luecken bleiben sichtbar, statt sie mit zur Laufzeit erzeugten Boxen zu kaschieren. Neue OBJ-Dateien kommen zuerst mit Rollen- und Massdaten in `level_kit.gd`; Levelgeneratoren kombinieren danach nur noch Piece-IDs und Transformationen.

## Geometrievertrag fuer neue OBJ-Modelle

- Einheit ist ein Meter; allgemeine Wegmodule beziehen sich auf ein Rasterfeld von `1 x 1`.
- Die begehbare Oberkante liegt lokal bei `y = 0`; abweichende Originalmodelle muessen mit `top_y` im Kit beschrieben werden.
- Module haben einen dokumentierten Ursprung, eine Anschlussseite und eine Rolle (`WALKWAY`, `STRUCTURE`, `MECHANISM`, `ENVIRONMENT`, `PICKUP` oder `WATER`).
- Mesh und Material bleiben in OBJ/MTL; GDScript enthaelt Platzierungs- und Spielregeln, keine Ersatzmodelle fuer Gebaeude.
