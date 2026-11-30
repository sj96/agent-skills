#!/bin/sh
# setup.sh — cài phần `npx skills` không cài: agent theo vai trò, hook guard-acceptance (khoá acceptance/spec đã
# đóng băng) và hook báo cập nhật. Chạy lại sau mỗi lần cập nhật bộ skill. Bản Windows: setup.ps1.
#   sh setup.sh [--targets claude,cursor,codex,opencode,copilot] [--uninstall]
# Không ghi --targets: tự phát hiện công cụ đã có trên máy (~/.claude, ~/.cursor, ~/.codex, ~/.config/opencode, ~/.copilot).
# Claude Code: link ~/.claude/agents/workflow → agents/ của skill này (Claude quét đệ quy).
# Cursor / Codex / OpenCode / Copilot: copy generated/<công cụ>/* → ~/.cursor/agents, ~/.codex/agents,
#   ~/.config/opencode/agents, ~/.copilot/agents. Hook chỉ có ở Claude Code, Cursor, Codex.
# Công cụ khác (npx skills hỗ trợ ~80 công cụ): không cần cài — dùng chế độ vai trò (sj96-work-pipeline/orchestration.md).
#   (chỉ ghi đè/xoá file có dòng "Sinh bởi agents-sync" — file agent của user được giữ).
# GUARD_HOME: HOME giả, chỉ dùng khi test.
set -u
mode=install; targets=""
while [ $# -gt 0 ]; do
    case $1 in
        --uninstall) mode=uninstall ;;
        --targets) targets=${2:-}; shift ;;
    esac
    shift
done
case $(uname -s) in
    MINGW*|MSYS*|CYGWIN*) echo "Windows: dùng setup.ps1 (powershell -ExecutionPolicy Bypass -File setup.ps1)" >&2; exit 1 ;;
esac
HERE=$(cd "$(dirname "$0")" && pwd)
SKILL=$(cd "$HERE/.." && pwd)
WP="$(dirname "$SKILL")/sj96-work-pipeline/scripts"
[ -d "$WP" ] || { echo "Thiếu skill sj96-work-pipeline cạnh sj96-workflow-setup — cài đủ bộ: npx skills add sj96/agent-skills -g --all" >&2; exit 1; }
home=${GUARD_HOME:-$HOME}
MARKP="# Sinh bởi agents-sync"
version=$(tr -d ' \r\n' < "$SKILL/VERSION")
if [ -z "$targets" ]; then   # tự phát hiện công cụ đã có trên máy
    for pair in claude:.claude cursor:.cursor codex:.codex opencode:.config/opencode copilot:.copilot; do
        [ -d "$home/${pair#*:}" ] && targets="$targets${targets:+,}${pair%%:*}"
    done
    [ -n "$targets" ] || { echo "Không thấy công cụ nào (~/.claude, ~/.cursor, ~/.codex, ~/.config/opencode, ~/.copilot) — dùng --targets"; exit 0; }
fi

for t in $(printf '%s' "$targets" | tr ',' ' '); do
    case $t in
        claude)
            link="$home/.claude/agents/workflow"; target="$SKILL/agents"; mkdir -p "$home/.claude/agents"
            ours=0
            if [ -L "$link" ]; then
                # Link của bộ skill này: trỏ vào <tiền tố bất kỳ>workflow-setup/agents hoặc .claude/agents (bản cũ).
                case $(readlink "$link") in *workflow-setup/agents|*/.claude/agents) ours=1 ;; esac
                [ -e "$link" ] || ours=1   # link hỏng (vd: bản cũ trỏ vào .claude/agents đã chuyển chỗ)
            fi
            if [ "$mode" = uninstall ]; then [ "$ours" = 1 ] && rm "$link" && echo "[claude] removed  agents"; continue; fi
            if [ "$ours" = 1 ] && [ "$(cd "$link" 2>/dev/null && pwd -P)" = "$(cd "$target" && pwd -P)" ]; then echo "[claude] ok       agents"; continue; fi
            if [ "$ours" = 1 ]; then rm "$link"
            elif [ -e "$link" ] || [ -L "$link" ]; then echo "[claude] skip     agents: $link đã tồn tại và không do bộ skill này tạo" >&2; continue; fi
            ln -s "$target" "$link" && echo "[claude] linked   agents → $target" ;;
        cursor|codex|opencode|copilot)
            from="$SKILL/generated/$t"; dest="$home/.$t/agents"; [ "$t" = opencode ] && dest="$home/.config/opencode/agents"
            mkdir -p "$dest"
            for f in "$from"/*; do
                [ -f "$f" ] || continue
                name=$(basename "$f"); d="$dest/$name"
                if [ -e "$d" ] && ! grep -qF "$MARKP" "$d"; then echo "[$t] skip     agent $name: $d không do agents-sync sinh" >&2; continue; fi
                if [ "$mode" = uninstall ]; then [ -e "$d" ] && rm "$d" && echo "[$t] removed  agent $name"; continue; fi
                if [ -e "$d" ] && cmp -s "$f" "$d"; then echo "[$t] ok       agent $name"; continue; fi
                cp "$f" "$d" && echo "[$t] copied   agent $name"
            done
            # Agent đã bị bỏ khỏi bộ skill (file của mình nhưng nguồn không còn) → xoá.
            for d in "$dest"/*; do
                [ -f "$d" ] || continue
                [ -f "$from/$(basename "$d")" ] && continue
                grep -qF "$MARKP" "$d" && rm "$d" && echo "[$t] removed  agent $(basename "$d") (không còn trong bộ skill)"
            done ;;
        *) echo "Target '$t' không hợp lệ (claude, cursor, codex, opencode, copilot)" >&2 ;;
    esac
done

# Hook: chỉ công cụ có cơ chế hook (Claude Code, Cursor, Codex).
hooks=$(printf '%s' "$targets" | tr ',' '\n' | grep -xE 'claude|cursor|codex' | paste -sd, -)
if [ -n "$hooks" ]; then
    sh "$WP/guard-acceptance.sh" "--$mode" --targets "$hooks"
    sh "$HERE/update-check.sh" "--$mode" --targets "$hooks"
fi
if [ "$mode" = install ]; then echo "agent-skills $version: đã cài agent + hook cho $targets"; else echo "agent-skills $version: đã gỡ agent + hook cho $targets"; fi
