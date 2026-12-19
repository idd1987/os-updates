# Updates voor Lianux en Lianux Lite (voorheen iDroid)

De updatebron van de eigen besturingssystemen Lianux en Lianux Lite (voorheen iDroid). Computers installeren alleen updates met een geldige ondertekening (`sleutel.asc`, vingerafdruk `7A2A 9075 BB09 3A15 E88C 46D2 9C64 D717 73EB 0CE7`).

Nieuwe installaties vanaf versie 1.1 gebruiken deze bron vanzelf.

## Eenmalig aanzetten op een oudere installatie

Lianux:

    wget https://raw.githubusercontent.com/idd1987/os-updates/main/lianux/lianux-updates-aanzetten.deb
    sudo apt update
    sudo apt install ./lianux-updates-aanzetten.deb

Lianux Lite (map `idroid/`):

    wget https://raw.githubusercontent.com/idd1987/os-updates/main/idroid/idroid-updates-aanzetten.deb
    sudo apt update
    sudo apt install ./idroid-updates-aanzetten.deb

## Updates installeren
Open **Discover** en kies **Updates**, of typ in de terminal:

    sudo apt update && sudo apt full-upgrade

## Beheer
Zet een nieuw pakket in `lianux/pool/` of `idroid/pool/` en push naar `main`. GitHub Actions maakt de inhoudsopgave en ondertekent die met het geheim `ONDERTEKENSLEUTEL`. Pas de gemaakte bestanden niet met de hand aan.
