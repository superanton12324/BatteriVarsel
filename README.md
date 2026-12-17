# Batteri-varsel

En lille macOS-menulinje-app. Den læser batteriniveauet hvert 20. sekund og viser en popup med en animation, hver gang batteriet er faldet 5 % mens Mac'en kører på batteri.

## Byg

```bash
./build.sh
```

Appen bliver til `BatteriVarsel.app`. Kopiér den til `~/Applications` for at installere den.

Menuen har "Send testnotifikation", som viser popup'en uden et rigtigt fald.
