#!/bin/sh
set -eu
arch=$1
test "$(uname -m)" = "$arch"
root=$(pwd)
version=7.993
apk add --no-cache build-base linux-headers curl openssl-dev openssl-libs-static zlib-dev zlib-static binutils gnupg python3
test "$(apk info -v | grep -Ec '^(musl-dev-1\.2\.5-r24|openssl-libs-static-3\.5\.10-r0|zlib-static-1\.4-r0)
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
mkdir "$work/package/licenses"
fetch_notice() {
    filename=$1
    digest=$2
    member=$3
    output=$4
    curl -fLsS "https://distfiles.alpinelinux.org/distfiles/v3.23/$filename" -o "$work/$filename"
    printf '%s  %s\n' "$digest" "$work/$filename" | sha256sum -c
    tar -xOzf "$work/$filename" "$member" > "$work/package/licenses/$output"
}
fetch_notice musl-1.2.5.tar.gz a9a118bbe84d8764da0ea0d28b3ab3fae8477fc7e4085d90102b8596fc7c75e4 musl-1.2.5/COPYRIGHT musl.txt
fetch_notice openssl-3.5.10.tar.gz 809c73022dfbda5dc7c6c6908cb838d59cbbace61c02f4e6b5cbf0b3c456ca03 openssl-3.5.10/LICENSE.txt openssl.txt
fetch_notice zlib-1.4.tar.gz 02dd159783677a749c04adbdd02b55b8a2bcc7e054f51b76b549199a916ad584 zlib-1.4/LICENSE zlib.txt
cat >"$work/package/run-nmap" <<'EOF'
#!/bin/sh
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
exec "$here/usr/bin/nmap" --datadir "$here/usr/share/nmap" "$@"
EOF
chmod +x "$work/package/run-nmap"
test -s "$work/package/usr/share/nmap/nmap-service-probes"
mkdir "$work/www"
echo fixture > "$work/www/index.html"
python3 -m http.server 18444 --bind 127.0.0.1 --directory "$work/www" &
fixture_pid=$!
trap 'kill "$fixture_pid" 2>/dev/null || true' EXIT
sleep 1
cd "$work"
./package/run-nmap -n -sT -p 18444 127.0.0.1 > nmap-smoke.log
grep -Eq '18444/tcp +open' nmap-smoke.log
printf 'GET / HTTP/1.0\r\n\r\n' | ./package/usr/bin/ncat -w 5 127.0.0.1 18444 > ncat-smoke.log
grep -q fixture ncat-smoke.log
./package/usr/bin/nping --tcp-connect -c 1 -p 18444 127.0.0.1 > nping-smoke.log
grep -q 'Successful connections: 1' nping-smoke.log
mkdir "$root/dist"
bundle="nmap-$version-$arch-linux-musl"
apk info -v > "$work/package/build-packages.txt"
mv "$work/package" "$work/$bundle"
tar -czf "$root/dist/$bundle.tar.gz" -C "$work" "$bundle"
cp "$work/$archive" "$root/dist/nmap-$version-$arch-source.tar.bz2"
cd "$root/dist"
sha256sum ./*.tar.* > SHA256SUMS
)" -eq 3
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
mkdir "$work/package/licenses"
fetch_notice() {
    filename=$1
    digest=$2
    member=$3
    output=$4
    curl -fLsS "https://distfiles.alpinelinux.org/distfiles/v3.23/$filename" -o "$work/$filename"
    printf '%s  %s\n' "$digest" "$work/$filename" | sha256sum -c
    tar -xOzf "$work/$filename" "$member" > "$work/package/licenses/$output"
}
fetch_notice musl-1.2.5.tar.gz a9a118bbe84d8764da0ea0d28b3ab3fae8477fc7e4085d90102b8596fc7c75e4 musl-1.2.5/COPYRIGHT musl.txt
fetch_notice openssl-3.5.10.tar.gz 809c73022dfbda5dc7c6c6908cb838d59cbbace61c02f4e6b5cbf0b3c456ca03 openssl-3.5.10/LICENSE.txt openssl.txt
fetch_notice zlib-1.4.tar.gz 02dd159783677a749c04adbdd02b55b8a2bcc7e054f51b76b549199a916ad584 zlib-1.4/LICENSE zlib.txt
cat >"$work/package/run-nmap" <<'EOF'
#!/bin/sh
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
exec "$here/usr/bin/nmap" --datadir "$here/usr/share/nmap" "$@"
EOF
chmod +x "$work/package/run-nmap"
test -s "$work/package/usr/share/nmap/nmap-service-probes"
mkdir "$work/www"
echo fixture > "$work/www/index.html"
python3 -m http.server 18444 --bind 127.0.0.1 --directory "$work/www" &
fixture_pid=$!
trap 'kill "$fixture_pid" 2>/dev/null || true' EXIT
sleep 1
cd "$work"
./package/run-nmap -n -sT -p 18444 127.0.0.1 > nmap-smoke.log
grep -Eq '18444/tcp +open' nmap-smoke.log
printf 'GET / HTTP/1.0\r\n\r\n' | ./package/usr/bin/ncat -w 5 127.0.0.1 18444 > ncat-smoke.log
grep -q fixture ncat-smoke.log
./package/usr/bin/nping --tcp-connect -c 1 -p 18444 127.0.0.1 > nping-smoke.log
grep -q 'Successful connections: 1' nping-smoke.log
mkdir "$root/dist"
bundle="nmap-$version-$arch-linux-musl"
apk info -v > "$work/package/build-packages.txt"
mv "$work/package" "$work/$bundle"
tar -czf "$root/dist/$bundle.tar.gz" -C "$work" "$bundle"
cp "$work/$archive" "$root/dist/nmap-$version-$arch-source.tar.bz2"
cd "$root/dist"
sha256sum ./*.tar.* > SHA256SUMS
