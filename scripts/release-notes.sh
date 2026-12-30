#!/usr/bin/env bash
# Ghi chú phát hành "Có gì mới" từ tiêu đề commit kể từ thẻ v* trước → stdout (markdown).
# CI (bước GitHub Release) ghi vào Release của kho mã nguồn + tDesKit-releases và tDesKit-update.json;
# app hiện trong khung "Có bản mới" (tdk_dialogs.UpdateDialog). Cần checkout fetch-depth: 0.
# Chỉ ghi TÍNH NĂNG / SỬA LỖI người dùng thấy (tGKIT mục 11 – Ghi chú phát hành): commit chỉ sửa web, CI, tài liệu, kiểm thử không vào.
# Tiêu đề commit chạm src/ nên viết bằng lời người dùng – không tên unit / tệp, không "CI", "i18n", "CLAUDE.md".
# Mốc so sánh: bản cuối đã có trên tDesKit-releases (tham số 2, CI truyền) – lần phát hành hỏng giữa chừng thì
# thay đổi của nó vẫn gộp vào lần sau; không có / không tìm thấy thẻ đó → thẻ v* gần nhất.
# Dùng: scripts/release-notes.sh <thẻ mới, VD v1.0.13> [thẻ của bản phát hành trước]
set -euo pipefail
tag="${1:?thẻ mới}"
prev="${2:-}"
if [ -z "$prev" ] || ! git rev-parse -q --verify "refs/tags/$prev" >/dev/null || [ "$prev" = "$tag" ]; then
  prev="$(git describe --tags --abbrev=0 --match 'v*' HEAD 2>/dev/null || true)"
  [ "$prev" = "$tag" ] && prev="$(git describe --tags --abbrev=0 --match 'v*' HEAD^ 2>/dev/null || true)"
fi
range="${prev:+$prev..}HEAD"
max=40
# chỉ commit chạm mã app (src/, lang/, tệp dự án) – commit chỉ sửa CI, tài liệu, web, kiểm thử, tài nguyên không vào;
# rồi qua bộ lọc chung tKit (scripts/tkit-notes-filter.sh): bỏ dòng hạ tầng / tên tệp mã nguồn / thông tin cá nhân
mapfile -t lines < <(git log "$range" --no-merges --format='%s' -- src lang '*.lpr' '*.lpi' |
  grep -viE '^(merge|gộp |revert "|wip\b|bump|\[skip ci\])' | bash "$(dirname "$0")/tkit-notes-filter.sh" || true)
echo "## Có gì mới trong tDesKit $tag"
echo
if [ "${#lines[@]}" -eq 0 ]; then
  echo "- Sửa lỗi nhỏ và cải thiện độ ổn định."
else
  for ((i = 0; i < ${#lines[@]} && i < max; i++)); do echo "- ${lines[$i]}"; done
  [ "${#lines[@]}" -gt "$max" ] && echo "- … và $(( ${#lines[@]} - max )) thay đổi khác."
fi
echo
echo "---"
echo "Bản Windows 64-bit portable: giải nén, chạy tDesKit.exe; lần đầu app tự tải ffmpeg và các công cụ cần dùng."
exit 0
