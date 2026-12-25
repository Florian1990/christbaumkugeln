#!/bin/bash
# Packs dist/linux as Flatpak and writes the website with the package repository and the game for
# browsers (dist/web) to dist/pages. Run after tools/build.sh.
# Needs:
#   Ubuntu: apt-get install flatpak ostree appstream appstream-compose desktop-file-utils gnupg
#   Fedora: dnf install flatpak ostree appstream appstream-compose desktop-file-utils gnupg2
#
# FLATPAK_GPG_KEY: private key (gpg --export-secret-keys --armor) that signs the packages.
#   Without it a throwaway key is used, which is good for trying things out only.
# PAGES_URL: where the website will be.
set -euo pipefail
cd "$(dirname "$0")/.."
id=io.github.florian1990.Christbaumkugeln
url=${PAGES_URL:-https://florian1990.github.io/christbaumkugeln}
version=$(sed -n 's/^config\/version="\(.*\)"$/\1/p' project.godot)
app=dist/flatpak pages=dist/pages
share=$app/files/share

rm -rf "$app" "$pages"
mkdir -p "$app/files/bin" "$app/files/lib" "$pages"
cp -r dist/linux "$app/files/lib/christbaumkugeln"
ln -s ../lib/christbaumkugeln/christbaumkugeln.x86_64 "$app/files/bin/christbaumkugeln"
install -Dm644 "flatpak/$id.desktop" "$share/applications/$id.desktop"
install -Dm644 assets/icon.png "$share/icons/hicolor/256x256/apps/$id.png"
mkdir -p "$share/metainfo"
sed "s/@VERSION@/$version/; s/@DATE@/$(date -u +%F)/" "flatpak/$id.metainfo.xml" > "$share/metainfo/$id.metainfo.xml"
desktop-file-validate "$share/applications/$id.desktop"
appstreamcli validate --no-net "$share/metainfo/$id.metainfo.xml"
# What GNOME Software shows.
appstreamcli compose --prefix=/ --origin="$id" --components="$id" --result-root="$app/files" \
  --data-dir="$share/app-info/xmls" --icons-dir="$share/app-info/icons/flatpak" "$app/files"
cp flatpak/metadata "$app/metadata"
# Everything the desktop may see outside of the sandbox. Flatpak itself puts "flatpak run"
# into the Exec line when installing, so the desktop file must stay as it is.
for part in applications icons metainfo; do
  mkdir -p "$app/export/share"
  cp -r "$share/$part" "$app/export/share/"
done

GNUPGHOME=$(mktemp -d)
export GNUPGHOME
trap 'gpgconf --kill gpg-agent; rm -rf "$GNUPGHOME"' EXIT
if [ -n "${FLATPAK_GPG_KEY:-}" ]; then
  gpg --batch --quiet --import <<< "$FLATPAK_GPG_KEY"
else
  echo "Note: signed with a throwaway key, do not publish."
  gpg --batch --quiet --passphrase '' --quick-generate-key "Test" default default never
fi
key=$(gpg --list-secret-keys --with-colons | awk -F: '$1 == "fpr" {print $10; exit}')

flatpak build-export --gpg-sign="$key" --gpg-homedir="$GNUPGHOME" --disable-sandbox \
  --subject="Christbaumkugeln $version" "$pages/repo" "$app" stable
flatpak build-update-repo --gpg-sign="$key" --gpg-homedir="$GNUPGHOME" --title=Christbaumkugeln "$pages/repo"
cp flatpak/index.html "$pages/"
# Never rename this folder: installed web apps look for their updates there.
cp -r dist/web "$pages/spielen"
cat > "$pages/Christbaumkugeln.flatpakref" <<R
[Flatpak Ref]
Title=Christbaumkugeln
Name=$id
Branch=stable
Url=$url/repo/
SuggestRemoteName=christbaumkugeln
Homepage=https://github.com/Florian1990/christbaumkugeln
IsRuntime=false
RuntimeRepo=https://dl.flathub.org/repo/flathub.flatpakrepo
GPGKey=$(gpg --export "$key" | base64 -w0)
R
du -sh "$pages"
