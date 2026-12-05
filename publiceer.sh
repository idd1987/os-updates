#!/usr/bin/env bash
# Maakt de inhoudsopgave van de updatebron en ondertekent die. Draait op GitHub Actions;
# de geheime sleutel komt uit het repository-geheim ONDERTEKENSLEUTEL.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

if [ -z "${ONDERTEKENSLEUTEL:-}" ]; then
    echo "::error::Het geheim ONDERTEKENSLEUTEL ontbreekt (Settings > Secrets and variables > Actions)."
    exit 1
fi
T="$(mktemp -d)"
trap 'gpgconf --homedir "$T/gnupg" --kill all >/dev/null 2>&1 || true; rm -rf --one-file-system "${T:?}"' EXIT
mkdir -m 700 "$T/gnupg"
export GNUPGHOME="$T/gnupg"
if ! printf '%s\n' "$ONDERTEKENSLEUTEL" | gpg --batch --quiet --import; then
    echo "::error::ONDERTEKENSLEUTEL is geen geldige sleutel. Plak de hele inhoud, met de BEGIN- en END-regel."
    exit 1
fi
gpg --batch --dearmor < sleutel.asc > "$T/openbaar.gpg"

for d in lianux idroid; do
    [ -n "$(find "$d/pool" -name "$d-systeem_*_all.deb" 2>/dev/null)" ] || continue
    (
        cd "$d"
        rm -f Packages Packages.gz Release InRelease Release.gpg
        apt-ftparchive packages pool > Packages
        gzip -9 -n -k Packages
        apt-ftparchive \
            -o APT::FTPArchive::Release::Origin="$d" \
            -o APT::FTPArchive::Release::Label="$d" \
            -o APT::FTPArchive::Release::Acquire-By-Hash=yes \
            -o APT::FTPArchive::MD5=false \
            -o APT::FTPArchive::SHA1=false \
            -o APT::FTPArchive::SHA512=false \
            release . > "$T/Release"
        mv "$T/Release" Release
        # Oude kopieën blijven staan, zodat een computer die net de vorige lijst las niet vastloopt
        mkdir -p by-hash/SHA256
        for f in Packages Packages.gz; do
            cp "$f" "by-hash/SHA256/$(sha256sum "$f" | cut -d' ' -f1)"
        done
        gpg --batch --clearsign -o InRelease Release
        gpg --batch --armor --detach-sign -o Release.gpg Release
        # Controle met de openbare sleutel die op de computers staat
        gpgv --keyring "$T/openbaar.gpg" InRelease 2>/dev/null \
            || { echo "::error::ONDERTEKENSLEUTEL hoort niet bij sleutel.asc."; exit 1; }
        gpgv --keyring "$T/openbaar.gpg" Release.gpg Release 2>/dev/null
        # Vaste naam om de updates eenmalig aan te zetten op een bestaande installatie
        cp "$(find pool -name "$d-systeem_*_all.deb" | sort -V | tail -1)" "$d-updates-aanzetten.deb"
        echo "$d: ondertekend ($(grep -c '^Package:' Packages) pakket(ten))"
    )
done
