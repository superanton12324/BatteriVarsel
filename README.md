# Batteri-varsel

En lille app til menulinjen på Mac. Når Mac'en kører på batteri, viser den en popup, hvor en figur hiver det tabte stykke ud af batteriet. Figuren gør noget forskelligt fra gang til gang.

## Hvornår kommer den

- **Over 20 %:** ved hver 5 %, altså 95, 90, 85 og så videre.

- **Fra 20 % til 10 %:** ved hver 2 %, altså 18, 16, 14, 12 og 10.

- **Under 10 %:** ved hver procent.

Figuren bor i notchen. Ved hvert varsel flyver den ud med sine egne ting og tager stykket med hjem. Ved 5 % og derunder vifter den med et SOS-skilt.

## Notch og opladning

- **Kig ud:** før musen op til notchen, så kigger figuren ud på en af 10 måder.

- **Opladning:** når du sætter strøm til, oplader figuren batteriet på en af 10 måder, fx med et stik fra notchen, en dynamo-cykel eller et lyn.

Er skærmen slukket eller låst, eller har du ikke rørt Mac'en i et minut, venter popup'en, til du er tilbage. Under 20 % og i strømsparetilstand kører animationen med halvt så mange billeder i sekundet.

## Hent

**[Download Batteri-varsel.dmg](https://github.com/superanton12324/BatteriVarsel/releases/latest/download/Batteri-varsel.dmg)** (macOS 13 eller nyere, Intel og Apple Silicon)

1. Åbn DMG'en, og træk Batteri-varsel over på Applications.
2. Åbn appen. macOS blokerer den første gang, fordi den ikke er godkendt af Apple.
3. Gå til Systemindstillinger > Anonymitet & sikkerhed, og klik "Åbn alligevel".

## Menuen

- **Send testnotifikation:** vis en tilfældig animation, eller vælg en bestemt blandt de 50.
- **Test opladning** og **Test notch-kig:** prøv opladnings-animationerne og kiggene ved notchen.
- **Indstillinger:** gør popup'en og figuren mindre eller større (50-150 %). Glasset følger skyderen for Liquid Glass i macOS, eller din egen skyder fra klar til mat.
- **Start ved login:** appen åbner af sig selv, hver gang du logger ind. Slå det fra med fluebenet i menuen.
- **Søg efter opdateringer:** hent og installer den nyeste version herfra. Kræver version 1.2 eller nyere.

## Byg selv

Kræver Apples Command Line Tools 26 eller nyere.

```bash
./build.sh      # bygger BatteriVarsel.app
./make-dmg.sh   # bygger appen og pakker den i en DMG
```

Uofficielt hobbyprojekt. Figuren er tegnet efter maskotten i Claude Code, som tilhører Anthropic.
