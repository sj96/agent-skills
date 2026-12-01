#!/bin/sh
# update-check.sh — báo khi bộ skill có bản mới; chạy bởi hook đầu phiên (SessionStart) của Claude Code và Codex.
# Bản Windows: update-check.ps1 (cùng logic, cùng output). Không tự cập nhật — chỉ in thông báo để agent báo user.
# Gọi mạng tối đa 1 lần/ngày (cache), timeout 3 giây; lỗi mạng, thiếu curl/wget, phiên bản lạ → im lặng. Luôn exit 0.
#   sh update-check.sh [--force]                                  kiểm (--force: bỏ qua cache trong ngày)
#   sh update-check.sh --install|--uninstall [--targets claude,codex]   đăng ký/gỡ hook SessionStart
# Tắt: AGENT_SKILLS_NO_UPDATE_CHECK=1. Dùng khi test: AGENT_SKILLS_VERSION_URL (URL hoặc đường dẫn file),
# AGENT_SKILLS_CACHE (thư mục cache), GUARD_HOME (HOME giả khi đăng ký hook).
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
SKILL=$(dirname "$HERE")
mode=check; force=0; targets="claude,codex"
while [ $# -gt 0 ]; do
    case $1 in
        --force) force=1 ;;
        --install) mode=install ;;
        --uninstall) mode=uninstall ;;
        --targets) targets=${2:-}; shift ;;
    esac
    shift
done

conf() {  # $1 = key trong source.conf
    awk -v k="$1" '{ sub(/\r$/, "") } /^[ \t]*#/ { next } { i = index($0, "="); if (!i) next
        key = substr($0, 1, i - 1); gsub(/^[ \t]+|[ \t]+$/, "", key); if (key != k) next
        v = substr($0, i + 1); gsub(/^[ \t]+|[ \t]+$/, "", v); print v; exit }' "$SKILL/source.conf" 2>/dev/null
}

semver() { printf '%s' "$1" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$'; }

# Dòng đầu, bỏ UTF-8 BOM + khoảng trắng/CR (VERSION lưu bằng trình soạn thảo Windows có thể có BOM; bản ps tự bỏ BOM).
firstline() { LC_ALL=C awk 'NR == 1 { if (substr($0, 1, 3) == "\357\273\277") $0 = substr($0, 4); gsub(/[ \t\r]/, ""); printf "%s", $0; exit }'; }

newer() {  # $1 > $2 ?
    awk -v a="$1" -v b="$2" 'BEGIN { split(a, x, "."); split(b, y, ".")
        for (i = 1; i <= 3; i++) { if (x[i] + 0 > y[i] + 0) exit 0; if (x[i] + 0 < y[i] + 0) exit 1 } exit 1 }'
}

check() {
    [ -n "${AGENT_SKILLS_NO_UPDATE_CHECK:-}" ] && return 0
    local_v=$(firstline < "$SKILL/VERSION" 2>/dev/null)
    semver "$local_v" || return 0
    repo=$(conf repo); branch=$(conf branch); [ -n "$branch" ] || branch=main
    url=${AGENT_SKILLS_VERSION_URL:-https://raw.githubusercontent.com/$repo/$branch/skills/sj96-workflow-setup/VERSION}
    cache_dir=${AGENT_SKILLS_CACHE:-$HOME/.cache/agent-skills}; cache="$cache_dir/update-check"
    today=$(date +%Y-%m-%d); remote=""
    if [ "$force" != 1 ] && [ -f "$cache" ]; then
        read -r d v < "$cache" 2>/dev/null || d=""
        [ "$d" = "$today" ] && remote=${v:--}
    fi
    if [ -z "$remote" ]; then
        case $url in
            http://*|https://*)
                if command -v curl >/dev/null 2>&1; then remote=$(curl -fsSL --max-time 3 "$url" 2>/dev/null | head -n 1)
                elif command -v wget >/dev/null 2>&1; then remote=$(wget -qO- --timeout=3 "$url" 2>/dev/null | head -n 1); fi ;;
            file://*) remote=$(head -n 1 "${url#file://}" 2>/dev/null) ;;
            *) remote=$(head -n 1 "$url" 2>/dev/null) ;;
        esac
        remote=$(printf '%s\n' "$remote" | firstline)
        semver "$remote" || remote="-"
        mkdir -p "$cache_dir" 2>/dev/null && printf '%s %s\n' "$today" "$remote" > "$cache" 2>/dev/null
    fi
    [ "$remote" = "-" ] && return 0
    newer "$remote" "$local_v" || return 0
    echo "[agent-skills] Có bản mới $remote (đang dùng $local_v). Báo user và đề nghị cập nhật:"
    echo "- cài qua npx: \`npx skills update\`, rồi chạy setup của skill sj96-workflow-setup (cập nhật agent + hook);"
    echo "- bản clone: \`git pull\` trong thư mục repo, rồi chạy install.ps1 / install.sh."
    echo "Thay đổi: https://github.com/$repo/blob/$branch/CHANGELOG.md"
}

install_hooks() {  # $1 = install|uninstall — dùng lại bộ đọc/ghi JSON cấu hình của guard-acceptance (json_hook, skill
    # sj96-work-pipeline): JSON không hợp lệ → không ghi, ERROR, exit 1; chỉ đụng đúng hook của mình; .bak trước mỗi lần ghi.
    lib="$SKILL/../sj96-work-pipeline/scripts/guard-acceptance.sh"
    [ -f "$lib" ] || { echo "Thiếu skill sj96-work-pipeline cạnh sj96-workflow-setup — cài đủ bộ skill" >&2; return 1; }
    GUARD_LIB=1 . "$lib"
    cmd="sh $(printf '"%s"' "$HERE/update-check.sh")"
    # Lệnh hook của mình: đường dẫn tới update-check.sh|.ps1 trong <tiền tố>workflow-setup/scripts/ (không theo chuỗi con).
    UC_RX="(^|[/\"$Q ])[^/\"$Q ]*workflow-setup/scripts/update-check\\.(sh|ps1)([\"$Q ]|\$)"
    home=${GUARD_HOME:-$HOME}; rc=0
    for t in $(printf '%s' "$targets" | tr ',' ' '); do
        case $t in
            claude) file="$home/.claude/settings.json"; default='{}'; del=0 ;;
            codex) file="$home/.codex/hooks.json"; default='{"hooks": {}}'; del=1 ;;
            cursor) echo "[cursor] bỏ qua: Cursor không có hook đầu phiên — kiểm bản mới bằng \`npx skills check\`"; continue ;;
            *) echo "[$t] bỏ qua: target không hợp lệ"; continue ;;
        esac
        entry=$(printf '\034.matcher\ts\tstartup\n\034.hooks\034#0\034.type\ts\tcommand\n\034.hooks\034#0\034.command\ts\t%s' "$cmd")
        json_hook "[$t]" "$file" "$default" SessionStart "$entry" "$1" "$UC_RX" "$del" || { rc=1; continue; }
        if [ "$1" = uninstall ]; then echo "[$t] removed  update-check  $file"; else echo "[$t] hooked   update-check  $file"; fi
    done
    return $rc
}

case $mode in
    check) check ;;
    *) install_hooks "$mode" || exit 1 ;;
esac
exit 0
