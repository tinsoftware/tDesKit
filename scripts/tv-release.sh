#!/usr/bin/env bash
# Chép bản tDesKit cho Android TV mới nhất (kho tTVKit, nơi ký APK) sang Release cố định thẻ "tv" của kho công khai
# tinsoftware/tDesKit-releases. App TV (từ 0.6.1) và nút Cài / Cập nhật app TV trên PC tải ở đó.
# Release này là prerelease + make_latest=false nên không lẫn với "bản mới nhất" của app PC.
# Dùng: tv-release.sh           (GH_TOKEN = RELEASES_TOKEN)
#       DRY=1 tv-release.sh     chỉ tải, kiểm và sửa tệp thông tin trong thư mục OUT, không đăng
set -euo pipefail
SRC=https://github.com/tinsoftware/tTVKit/releases/latest/download
DST=tinsoftware/tDesKit-releases
TAG=tv
OUT=${OUT:-$(mktemp -d)}
mkdir -p "$OUT"
get() { curl -fsSL --retry 3 --max-time 300 -o "$2" "$1"; }
get "$SRC/tDesKit-TV-update.json" "$OUT/src.json"
name=$(jq -r '.assets[0].name' "$OUT/src.json"); ver=$(jq -r .version "$OUT/src.json")
[[ "$name" =~ ^tDesKit-TV-[0-9.]+\.apk$ && "$ver" =~ ^[0-9.]+$ ]] || { echo "::error::Tệp thông tin bản TV không hợp lệ"; exit 1; }
zip="tDesKit-TV-$ver-cai-dat.zip"
get "$(jq -r '.assets[0].url' "$OUT/src.json")" "$OUT/$name"
get "$SRC/$zip" "$OUT/$zip"
echo "$(jq -r '.assets[0].sha256' "$OUT/src.json")  $OUT/$name" | sha256sum -c -
jq --arg u "https://github.com/$DST/releases/download/$TAG/$name" '.assets[0].url=$u' "$OUT/src.json" > "$OUT/tDesKit-TV-update.json"
echo "Bản TV $ver"
[ -n "${DRY:-}" ] && exit 0

notes="tDesKit cho Android TV / Google TV $ver (Android 6 trở lên).

Cài lần đầu: mở tDesKit trên máy tính › tTVKit › **Cài app lên TV** và làm theo hướng dẫn. Đã cài rồi thì TV tự cập nhật.

Tự cài bằng tay: tải \`$name\`, hoặc \`$zip\` cho Windows."
id=$(gh api "repos/$DST/releases/tags/$TAG" --jq .id 2>/dev/null || true)
[[ "$id" =~ ^[0-9]+$ ]] || id=
args=(-f "name=tDesKit cho Android TV $ver" -f "body=$notes" -F prerelease=true -f make_latest=false)
if [ -z "$id" ]; then
  gh api -X POST "repos/$DST/releases" -f "tag_name=$TAG" "${args[@]}" --jq .html_url
else
  old=$(curl -fsSL "https://github.com/$DST/releases/download/$TAG/tDesKit-TV-update.json" | jq -r .version || true)
  [ "$old" = "$ver" ] && { echo "Kho công khai đã có bản $ver"; exit 0; }
fi
# APK lên trước, tệp thông tin sau: lúc nào TV hỏi cũng tải được đúng tệp ghi trong đó
gh release upload "$TAG" "$OUT/$name" "$OUT/$zip" --repo "$DST" --clobber
gh release upload "$TAG" "$OUT/tDesKit-TV-update.json" --repo "$DST" --clobber
[ -n "$id" ] && gh api -X PATCH "repos/$DST/releases/$id" "${args[@]}" --jq .html_url
gh release view "$TAG" --repo "$DST" --json assets -q '.assets[].name' | while read -r f; do
  case "$f" in "$name" | "$zip" | tDesKit-TV-update.json) ;; *) gh release delete-asset "$TAG" "$f" --repo "$DST" -y ;; esac
done
echo "Đã đăng bản TV $ver"
