#!/bin/sh
# install.sh — cài bộ skill từ bản clone của repo (macOS/Linux), dành cho người phát triển bộ skill.
# Người dùng thường cài qua `npx skills add sj96/agent-skills -g` rồi chạy setup của skill sj96-workflow-setup (xem README).
# Bản Windows: install.ps1 (cùng hành vi). Mỗi skill trong skills/ được symlink vào thư mục skill của từng tool
# (repo là nguồn duy nhất — sửa trong repo là có hiệu lực ngay); sau đó sinh lại agent cho Cursor/Codex (agents-sync)
# và chạy skills/sj96-workflow-setup/scripts/setup.sh để cài agent + hook. Thêm/sửa skill hoặc agent → chạy lại.
#   sh install.sh                          # cài
#   sh install.sh --uninstall              # gỡ link + agent + hook
#   sh install.sh --targets claude,codex   # chỉ một số tool
set -u
mode=install; targets="claude,codex,cursor"
while [ $# -gt 0 ]; do
    case $1 in
        --uninstall) mode=uninstall ;;
        --targets) targets=${2:-}; shift ;;
    esac
    shift
done

case $(uname -s) in
    MINGW*|MSYS*|CYGWIN*)
        # Git Bash/MSYS: ln -s tạo bản copy chứ không tạo link → skill sẽ lệch khỏi repo.
        echo "Windows: dùng install.ps1 (powershell -ExecutionPolicy Bypass -File install.ps1)" >&2; exit 1 ;;
esac

root=$(cd "$(dirname "$0")" && pwd)
source_dir="$root/skills"

for t in $(printf '%s' "$targets" | tr ',' ' '); do
    case $t in
        claude) dest="$HOME/.claude/skills" ;;
        codex) dest="$HOME/.agents/skills" ;;
        cursor) dest="$HOME/.cursor/skills" ;;
        *) echo "Target '$t' không hợp lệ (dùng claude, codex, cursor)" >&2; continue ;;
    esac
    mkdir -p "$dest"
    # Link hỏng trỏ vào repo này (vd: tên skill cũ trước khi có tiền tố sj96-) → gỡ.
    for link in "$dest"/*; do
        [ -L "$link" ] && [ ! -e "$link" ] || continue
        case $(readlink "$link") in "$source_dir"/*|"$root/.claude/skills"/*) rm "$link" && echo "[$t] removed $(basename "$link") (link hỏng, tên cũ)" ;; esac
    done
    for skill in "$source_dir"/*/; do
        skill=${skill%/}; name=$(basename "$skill"); link="$dest/$name"
        ours=0
        [ -L "$link" ] && [ "$(cd "$link" 2>/dev/null && pwd -P)" = "$(cd "$skill" && pwd -P)" ] && ours=1
        if [ "$mode" = uninstall ]; then
            [ "$ours" = 1 ] && rm "$link" && echo "[$t] removed $name"
            continue
        fi
        if [ "$ours" = 1 ]; then echo "[$t] ok      $name"; continue; fi
        if [ -e "$link" ] || [ -L "$link" ]; then echo "[$t] skip    $name: $link đã tồn tại và không trỏ vào repo này" >&2; continue; fi
        ln -s "$skill" "$link" && echo "[$t] linked  $name"
    done
done

# Agent + hook: sinh lại bản Cursor/Codex từ nguồn rồi giao cho setup của sj96-workflow-setup (cùng đường cài như npx).
if [ "$mode" = install ]; then
    sh "$source_dir/sj96-work-pipeline/scripts/agents-sync.sh" --root "$root" > /dev/null || { echo "agents-sync lỗi: sh $source_dir/sj96-work-pipeline/scripts/agents-sync.sh" >&2; exit 1; }
fi
sh "$source_dir/sj96-workflow-setup/scripts/setup.sh" "--$mode" --targets "$targets"
