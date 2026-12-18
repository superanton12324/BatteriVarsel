# Batteri-varsel

En lille app til menulinjen på Mac. Hver gang batteriet er faldet 5 %, viser den en popup, hvor en figur hiver det tabte stykke ud af batteriet. Figuren gør noget forskelligt fra gang til gang.

## Hent

**[Download Batteri-varsel.dmg](https://github.com/superanton12324/BatteriVarsel/releases/latest/download/Batteri-varsel.dmg)** (macOS 13 eller nyere, Intel og Apple Silicon)

1. Åbn DMG'en, og træk Batteri-varsel over på Applications.
2. Åbn appen. macOS blokerer den første gang, fordi den ikke er godkendt af Apple.
3. Gå til Systemindstillinger > Anonymitet & sikkerhed, og klik "Åbn alligevel".

## Menuen

- **Send testnotifikation:** vis en tilfældig animation, eller vælg en bestemt.
- **Indstillinger:** gør popup'en og figuren mindre eller større (50-150 %). Glasset følger skyderen for Liquid Glass i macOS, eller din egen skyder fra klar til mat.
- **Søg efter opdateringer:** hent og installer den nyeste version herfra. Kræver version 1.2 eller nyere.

## Byg selv

Kræver Apples Command Line Tools 26 eller nyere.

```bash
./build.sh      # bygger BatteriVarsel.app
./make-dmg.sh   # bygger appen og pakker den i en DMG
```

Uofficielt hobbyprojekt. Figuren er tegnet efter maskotten i Claude Code, som tilhører Anthropic.
