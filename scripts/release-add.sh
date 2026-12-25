#!/usr/bin/env bash
# Thêm một file (bản Linux / macOS) vào Release <thẻ> do job Windows tạo – kho mã nguồn (GH_TOKEN) và kho công khai
# tinsoftware/tDesKit-releases (RELEASES_TOKEN, nếu có); ghi thêm một dòng vào ghi chú phát hành.
# Dùng: release-add.sh <thẻ> <file> <ghi chú>
set -u
tag=$1 file=$2 note=$3
SRC_TOKEN=${GH_TOKEN:-}
# job Windows (nơi tạo Release) đã hỏng / bị huỷ trong lượt chạy này → thôi chờ (trước đây chờ suông tới 45 phút)
win_dead() {
  local c
  c=$(GH_TOKEN=$SRC_TOKEN gh api "repos/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID/attempts/${GITHUB_RUN_ATTEMPT:-1}/jobs" \
      -q '.jobs[] | select(.name=="windows") | .conclusion' 2>/dev/null)
  [ "$c" = failure ] || [ "$c" = cancelled ]
}
add() {   # $1 = kho
  local repo=$1 i body
  for i in $(seq 1 90); do
    gh release view "$tag" --repo "$repo" >/dev/null 2>&1 && break
    if win_dead; then echo "::error::Job windows hỏng – chưa có Release $tag, chạy lại các job lỗi"; return 1; fi
    sleep 30
  done
  gh release view "$tag" --repo "$repo" >/dev/null 2>&1 || { echo "::warning::Chưa có Release $tag ở $repo"; return 1; }
  gh release upload "$tag" "$file" --repo "$repo" --clobber || return 1
  body=$(gh release view "$tag" --repo "$repo" --json body -q .body)
  case "$body" in *"$file"*) ;; *)
    printf '%s\n\n%s: %s\n' "$body" "$note" "$file" > "$RUNNER_TEMP/notes.md"
    gh release edit "$tag" --repo "$repo" --notes-file "$RUNNER_TEMP/notes.md" >/dev/null ;;
  esac
  echo "Đã thêm $file vào $repo $tag"
}
ok=0
add "$GITHUB_REPOSITORY" || ok=1
if [ -n "${RELEASES_TOKEN:-}" ]; then
  GH_TOKEN=$RELEASES_TOKEN add tinsoftware/tDesKit-releases || ok=1
else
  echo '::warning::Chưa có secret RELEASES_TOKEN – bỏ qua kho tinsoftware/tDesKit-releases'
fi
exit $ok
