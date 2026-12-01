#!/bin/sh
# setup.sh — cài phần `npx skills` không cài: agent theo vai trò, hook guard-acceptance (khoá acceptance/spec đã
# đóng băng) và hook báo cập nhật. Chạy lại sau mỗi lần cập nhật bộ skill. Bản Windows: setup.ps1.
#   sh setup.sh [--targets claude,cursor,codex,opencode,copilot] [--uninstall]
# Không ghi --targets: tự phát hiện công cụ đã có trên máy (~/.claude, ~/.cursor, ~/.codex, ~/.config/opencode, ~/.copilot).
# Claude Code: link ~/.claude/agents/workflow → agents/ của skill này (Claude quét đệ quy).
# Cursor / Codex / OpenCode / Copilot: copy generated/<công cụ>/* → ~/.cursor/agents, ~/.codex/agents,
#   ~/.config/opencode/agents, ~/.copilot/agents. Hook chỉ có ở Claude Code, Cursor, Codex.
# Công cụ khác (npx skills hỗ trợ ~80 công cụ): không cần cài — dùng chế độ vai trò (sj96-work-pipeline/orchestration.md).
#   (chỉ ghi đè/xoá file có dòng header "Sinh bởi agents-sync" đúng vị trí — file agent của user được giữ).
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
# VERSION: dòng đầu, bỏ UTF-8 BOM + khoảng trắng.
version=$(LC_ALL=C awk 'NR == 1 { if (substr($0, 1, 3) == "\357\273\277") $0 = substr($0, 4); gsub(/[ \t\r]/, ""); printf "%s", $0; exit }' "$SKILL/VERSION")
if [ -z "$targets" ]; then   # tự phát hiện công cụ đã có trên máy
    for pair in claude:.claude cursor:.cursor codex:.codex opencode:.config/opencode copilot:.copilot; do
        [ -d "$home/${pair#*:}" ] && targets="$targets${targets:+,}${pair%%:*}"
    done
    [ -n "$targets" ] || { echo "Không thấy công cụ nào (~/.claude, ~/.cursor, ~/.codex, ~/.config/opencode, ~/.copilot) — dùng --targets"; exit 0; }
fi
# Chuẩn hoá danh sách một lần (trim, bỏ rỗng, bỏ trùng) — agent lẫn hook dùng chung danh sách này.
targets=$(printf '%s' "$targets" | tr ',' '\n' | awk '{ gsub(/^[ \t\r]+|[ \t\r]+$/, "") } $0 != "" && !seen[$0]++' | paste -sd, -)

# Link ~/.claude/agents/workflow là của bộ skill này khi đích (đổi \ → /, bỏ / cuối):
#   - kết thúc bằng workflow-setup/agents (mọi vị trí cài, kể cả tên skill cũ), hoặc
#   - là <repo>/.claude/agents của bản clone bố cục cũ: <repo> có install.sh hoặc install.ps1 VÀ có
#     .claude/skills/*work-pipeline/SKILL.md hoặc skills/*work-pipeline/SKILL.md (thư mục agent nằm cạnh bộ skill), hoặc
#   - link hỏng mà đích kết thúc bằng workflow-setup/agents hoặc /.claude/agents (bản cũ đã chuyển chỗ).
# Còn lại (vd ~/dotfiles/.claude/agents của user, link hỏng trỏ nơi khác) → không đụng.
link_ours() {  # $1 = link
    d=$(readlink "$1" | tr '\\' '/'); d=${d%/}
    case $d in /*|[A-Za-z]:/*) ;; *) d="$(dirname "$1")/$d" ;; esac
    case $d in *workflow-setup/agents) return 0 ;; */.claude/agents) ;; *) return 1 ;; esac
    [ -e "$1" ] || return 0
    r=${d%/.claude/agents}
    [ -f "$r/install.sh" ] || [ -f "$r/install.ps1" ] || return 1
    for s in "$r"/.claude/skills/*work-pipeline/SKILL.md "$r"/skills/*work-pipeline/SKILL.md; do [ -f "$s" ] && return 0; done
    return 1
}

# File agent đích là của bộ skill khi DÒNG HEADER ở đúng vị trí agents-sync ghi (.toml: dòng 1; .md: dòng 2, ngay sau
# "---" mở frontmatter) là "# Sinh bởi agents-sync từ [skills/]<tiền tố>workflow-setup/agents/<tên>.md[ — ...]" với
# <tên> = tên file đích bỏ đuôi (.toml | .agent.md | .md). Marker nằm chỗ khác (file của user chép/sửa) → không phải của mình.
gen_ours() {  # $1 = file
    n=${1##*/}
    case $n in *.toml) n=${n%.toml}; at=1 ;; *.agent.md) n=${n%.agent.md}; at=2 ;; *.md) n=${n%.md}; at=2 ;; *) return 1 ;; esac
    LC_ALL=C awk -v n="$n" -v at="$at" -v mk="$MARKP từ " '
        { sub(/\r$/, "") }
        NR == 1 && at == 2 { if ($0 != "---") { r = 1; exit }; next }
        NR == at {
            done = 1; h = $0; r = 1
            if (index(h, mk) != 1) exit
            h = substr(h, length(mk) + 1); i = index(h, " — "); if (i) h = substr(h, 1, i - 1)
            t = "workflow-setup/agents/" n ".md"
            if (length(h) < length(t) || substr(h, length(h) - length(t) + 1) != t) exit
            r = (substr(h, 1, length(h) - length(t)) ~ /^([A-Za-z0-9_.-]+\/)?[A-Za-z0-9_.-]*$/) ? 0 : 1; exit
        }
        END { exit (done && r == 0) ? 0 : 1 }' "$1"
}

for t in $(printf '%s' "$targets" | tr ',' ' '); do
    case $t in
        claude)
            link="$home/.claude/agents/workflow"; target="$SKILL/agents"
            [ "$mode" = install ] && mkdir -p "$home/.claude/agents"
            ours=0; [ -L "$link" ] && link_ours "$link" && ours=1
            if [ "$mode" = uninstall ]; then [ "$ours" = 1 ] && rm "$link" && echo "[claude] removed  agents"; continue; fi
            if [ "$ours" = 1 ] && [ "$(cd "$link" 2>/dev/null && pwd -P)" = "$(cd "$target" && pwd -P)" ]; then echo "[claude] ok       agents"; continue; fi
            if [ "$ours" = 1 ]; then rm "$link"
            elif [ -e "$link" ] || [ -L "$link" ]; then echo "[claude] skip     agents: $link đã tồn tại và không do bộ skill này tạo" >&2; continue; fi
            ln -s "$target" "$link" && echo "[claude] linked   agents → $target" ;;
        cursor|codex|opencode|copilot)
            from="$SKILL/generated/$t"; dest="$home/.$t/agents"; [ "$t" = opencode ] && dest="$home/.config/opencode/agents"
            [ "$mode" = install ] && mkdir -p "$dest"
            for f in "$from"/*; do
                [ -f "$f" ] || continue
                name=$(basename "$f"); d="$dest/$name"
                if [ -e "$d" ] && ! gen_ours "$d"; then echo "[$t] skip     agent $name: $d không do agents-sync sinh" >&2; continue; fi
                if [ "$mode" = uninstall ]; then [ -e "$d" ] && rm "$d" && echo "[$t] removed  agent $name"; continue; fi
                if [ -e "$d" ] && cmp -s "$f" "$d"; then echo "[$t] ok       agent $name"; continue; fi
                cp "$f" "$d" && echo "[$t] copied   agent $name"
            done
            # Agent đã bị bỏ khỏi bộ skill (file của mình nhưng nguồn không còn) → xoá.
            for d in "$dest"/*; do
                [ -f "$d" ] || continue
                [ -f "$from/$(basename "$d")" ] && continue
                gen_ours "$d" && rm "$d" && echo "[$t] removed  agent $(basename "$d") (không còn trong bộ skill)"
            done ;;
        *) echo "Target '$t' không hợp lệ (claude, cursor, codex, opencode, copilot)" >&2 ;;
    esac
done

# Hook: chỉ công cụ có cơ chế hook (Claude Code, Cursor, Codex). Lỗi (vd file cấu hình không phải JSON hợp lệ) → exit 1.
rc=0
hooks=$(printf '%s' "$targets" | tr ',' '\n' | grep -xE 'claude|cursor|codex' | paste -sd, -)
if [ -n "$hooks" ]; then
    sh "$WP/guard-acceptance.sh" "--$mode" --targets "$hooks" || rc=1
    sh "$HERE/update-check.sh" "--$mode" --targets "$hooks" || rc=1
fi
if [ "$rc" != 0 ]; then echo "agent-skills $version: chưa xong — sửa lỗi ERROR ở trên rồi chạy lại" >&2; exit 1; fi
if [ "$mode" = install ]; then echo "agent-skills $version: đã cài agent + hook cho $targets"; else echo "agent-skills $version: đã gỡ agent + hook cho $targets"; fi
