# next-pipe-* — fixture + step cho TS-128…TS-149, TS-73, TS-143 (gọi từ conformance.sh khi đã có nx_mk, nx_sed, …)

np_d() { printf '%s/docs/features/%s' "$1" "$2"; }

np_mk() {  # $1=root $2=slug $3=Pipeline (UTF-8)
    d=$(np_d "$1" "$2"); mkdir -p "$d"
    if [ "$2" = np-small ]; then
        printf '%s\n' '# x' '## 2. Phạm vi' '- **Pipeline:** Thay đổi nhỏ' > "$d/analysis.md"
        return 0
    fi
    nx_mk "$1" "$2"
    nx_sed "$d" analysis.md "s/^- \\*\\*Pipeline:\\*\\*.*/- **Pipeline:** $3/"
    nx_sed "$d" analysis.md "s/^- \\*\\*Tính năng:\\*\\* login$/- **Tính năng:** $2/"
}

np_field_kb() {  # $1=dir $2=value (unit test | Gauge)
    nx_sed "$1" analysis.md "/^- \\*\\*Công nghệ mới:\\*\\*/a\\
- **Kiểm bằng:** $2"
}

np_draft_ready() {  # $1=dir — plan-ready: Draft, no acceptance/tasks, handoff 1-2, empty 6.4
    rm -rf "$1/acceptance.md" "$1/tasks.md" "$1/reviews"
    nx_status "$1" Draft
    nx_ho "$1" 1-2-phan-tich
    awk '/^## 7\\./ { s = 0 } !s { print } /^### 6\\.4/ { s = 1 }' "$1/analysis.md" > "$1/a.tmp" && cat "$1/a.tmp" > "$1/analysis.md" && rm -f "$1/a.tmp"
}

np_run() {  # $1=impl $2=root $3=tag $4=slug
    run "$1" pipeline-check next "$(np_d "$2" "$4")" > "$T/np.o" 2>&1
    grep '^NEXT \|^WARN \|^∥ NEXT ' "$T/np.o" | sed "s/^/$3 | /"
    grep '^RESULT next:' "$T/np.o" | sed "s/^/$3 | /"
}

setup_next_pipe() {
    for impl in $IMPLS; do
        r="$T/$impl"; R="$r/docs/features"
        mkdir -p "$R"
        [ -f "$r/docs/pipeline.conf" ] || printf 'lint.mark = touch %s/linted\n' "$r" >> "$r/docs/pipeline.conf"

        np_mk "$r" np-small x

        np_mk "$r" np-bug-b 'Sửa lỗi'
        np_draft_ready "$(np_d "$r" np-bug-b)"
        np_field_kb "$(np_d "$r" np-bug-b)" 'unit test'

        np_mk "$r" np-ref-a Refactor
        np_draft_ready "$(np_d "$r" np-ref-a)"

        np_mk "$r" np-up-a 'Nâng cấp'
        rm -f "$(np_d "$r" np-up-a)/handoff/so-phuong-an.md"

        np_mk "$r" np-mig-b Migration
        nx_sed "$(np_d "$r" np-mig-b)" analysis.md 's/^- \*\*Công nghệ mới:\*\* Không/- **Công nghệ mới:** Có/'

        np_mk "$r" ops-inf-a 'Hạ tầng'
        rd="$(np_d "$r" ops-inf-a)"
        nx_level "$rd" Trung bình
        rm -rf "$rd/acceptance.md" "$rd/tasks.md" "$rd/reviews"
        nx_status "$rd" Draft
        pw_add "$r" ops-inf-a

        np_mk "$r" np-plan-a 'Lập kế hoạch'
        rm -f "$(np_d "$r" np-plan-a)/acceptance.md" "$(np_d "$r" np-plan-a)/tasks.md"
    done
}

s_next_pipes() {
    np_run "$1" "$2" small np-small
    np_run "$1" "$2" bug-b np-bug-b
    np_run "$1" "$2" ref-a np-ref-a
    np_run "$1" "$2" up-a np-up-a
    np_run "$1" "$2" mig-b np-mig-b
    np_run "$1" "$2" inf-a ops-inf-a
    np_run "$1" "$2" plan-a np-plan-a
}

section next_pipe setup_next_pipe
step next_pipes s_next_pipes

expect next_pipes "small | NEXT điều phối viên · làm trực tiếp theo pipelines/small-change.md"
expect next_pipes "small | RESULT next: 1 việc"
expect next_pipes "bug-b | NEXT implementer · 2-tai-hien"
expect next_pipes "bug-b | RESULT next: 1 việc"
expect next_pipes "ref-a | NEXT analyst · 3-cau-truc-base"
expect_not next_pipes "ref-a | trình checkpoint 1"
expect next_pipes "up-a | ∥ NEXT analyst · 1-2-phan-tich"
expect next_pipes "up-a | ∥ NEXT analyst · so-phuong-an"
expect next_pipes "up-a | RESULT next: 2 việc"
expect next_pipes "mig-b | ∥ NEXT analyst · so-phuong-an"
expect next_pipes "inf-a | NEXT điều phối viên · trình checkpoint 1"
expect next_pipes "plan-a | NEXT analyst · 1-3-ke-hoach"