#!/bin/sh
set -eu
arch=$1
test "$(uname -m)" = "$arch"
root=$(pwd)
version=7.993
apk add --no-cache build-base linux-headers curl openssl-dev openssl-libs-static zlib-dev zlib-static binutils gnupg
work=$(mktemp -d)
archive=nmap-$version.tar.bz2
curl -fLsS "https://nmap.org/dist/$archive" -o "$work/$archive"
cd "$work"
printf '%s  %s\n' 270e55f04915bfcecb5db8feb959d4c5ba86a48c094520a4f1c07571e1c79c59 "$archive" | sha256sum -c
export GNUPGHOME="$work/gnupg"
mkdir -m 700 "$GNUPGHOME"
curl -fLsS https://svn.nmap.org/nmap/docs/nmap_gpgkeys.txt -o nmap-keys.asc
gpg --batch --import nmap-keys.asc
curl -fLsS "https://nmap.org/dist/sigs/$archive.asc" -o "$archive.asc"
gpg --batch --status-fd 1 --verify "$archive.asc" "$archive" > signature.txt
grep -q '^\[GNUPG:\] VALIDSIG 436D66AB9A798425FDA0E3F801AF9F036B9355D0 ' signature.txt
tar -xjf "$archive"
cd "nmap-$version"
./configure --prefix=/usr --without-zenmap --without-ndiff
make -j2 static
make -C ncat -W ncat_main.o LDFLAGS="-static -L../libpcap" ncat
make STATIC=-static DESTDIR="$work/package" install
for binary in nmap ncat nping; do
    file="$work/package/usr/bin/$binary"
    readelf -h "$file" >/dev/null
    if readelf -l "$file" | grep -q INTERP; then echo "Unexpected dynamic linkage in $binary" >&2; exit 1; fi
    if readelf -d "$file" | grep -q NEEDED; then echo "Unexpected dynamic linkage in $binary" >&2; exit 1; fi
    "$file" --version
done
cp LICENSE docs/3rd-party-licenses.txt "$work/package/"
cat >"$work/package/run-nmap" <<'EOF'
#!/bin/sh
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
exec "$here/usr/bin/nmap" --datadir "$here/usr/share/nmap" "$@"
EOF
chmod +x "$work/package/run-nmap"
mkdir "$root/dist"
bundle="nmap-$version-$arch-linux-musl"
apk info -v > "$work/package/build-packages.txt"
mv "$work/package" "$work/$bundle"
tar -czf "$root/dist/$bundle.tar.gz" -C "$work" "$bundle"
cp "$work/$archive" "$root/dist/nmap-$version-$arch-source.tar.bz2"
cd "$root/dist"
sha256sum ./*.tar.* > SHA256SUMS
