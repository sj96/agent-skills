# Review — technical-consultant — rust-toolkit (so sánh phương án)

- **Giai đoạn:** so sánh phương án công nghệ (trước kế hoạch). Quyết định gốc của user (2026-12-01): port toàn bộ script `.ps1`/`.sh` sang **một** binary Rust, thêm tool mới, binary prebuilt **nằm sẵn trong skill** cho từng OS/arch.
- **Đã review:** `skills/sj96-work-pipeline/scripts/*` + `skills/sj96-workflow-setup/scripts/*` (11 file, 7.601 dòng, HEAD `2c38f07`), `tests/conformance.sh` (80 bước, `IMPLS="sh ps"`), `.gitattributes`, `README.md`; mã nguồn `vercel-labs/skills` commit [`6de9f49`](https://github.com/vercel-labs/skills/tree/6de9f49a6025650df82d05dabae7a0a5c3f254ad) (main, 2026-12-01) và lịch sử tag tới `v1.9.1` (bản npm mới nhất, 2026-11-27). Chưa có `analysis.md` của feature.
- **Kết luận:** Không áp dụng (chưa có kế hoạch để chấm ĐẠT/CHƯA ĐẠT). Đây là file so sánh phương án. Review kế hoạch ghi vào `reviews/technical-consultant.md` khi đã có `analysis.md`; mục "Điều kiện cho kế hoạch" ở cuối file là đầu vào cho lần review đó.

## Tóm tắt

Phân phối binary qua `npx skills` **khả thi**. Mã nguồn `skills` (mọi bản ≥ 1.5.25) giữ nguyên byte và bit +x khi cài từ GitHub, **với điều kiện** file được commit với mode `100755`. Máy này có `core.fileMode=false`, nên commit từ Windows sẽ ra `100644` và mất +x. Git LFS **không dùng được**: `skills` tắt hẳn LFS khi clone. Khởi động binary Rust đo được **≈9 ms**, so với **343 ms** của `guard-acceptance.ps1` và **141 ms** của `guard-acceptance.sh` trên cùng máy, tức nhanh hơn khoảng 15–37 lần.

Ba rủi ro lớn nhất:
1. **Fail-open khi hook không chạy được.** Binary bị Defender cách ly, thiếu file hoặc mất +x thì Claude Code coi đó là lỗi không chặn, và tool call vẫn chạy.
2. **Lộ đường dẫn máy build.** Build local nhúng `C:\Users\<tên>\.cargo\...` vào binary và đẩy lên repo công khai.
3. **Lịch sử git phình to.** Mỗi lần cập nhật đủ bộ 6 binary thêm khoảng 6 MB vào lịch sử git.

Mỗi rủi ro đều có biện pháp cụ thể ở các mục dưới.

---

## 0. Câu hỏi quyết định và ràng buộc cứng

**Câu hỏi:** đóng gói, build và kiểm tương đương một binary Rust thay 11 script như thế nào, để `npx skills add sj96/agent-skills -g --all` cài xong là hook chạy đúng trên Windows, macOS và Linux?

**Ràng buộc cứng:**

| Ràng buộc | Nguồn |
|---|---|
| Giấy phép project MIT: crate phải MIT/Apache-2.0/BSD/Unlicense; khi phân phối binary phải kèm notice của crate | `LICENSE` |
| Hook PreToolUse chạy trên **mọi** tool call. Hook phải **fail-closed**: exit 2 mới chặn; exit khác 2 hoặc "không khởi động được" thì tool **vẫn chạy** | [Claude Code hooks](https://code.claude.com/docs/en/hooks): *"exits with any other code, or fails in some other way, such as not starting … The action goes ahead"*; *"If your hook is meant to enforce a policy, use `exit 2`"* |
| Windows: Claude Code chạy hook frontmatter bằng Git Bash; Cursor/Codex hiện gọi `powershell -File` | `guard-scope.sh:4`, `guard-acceptance.ps1:792` |
| Người dùng chỉ có Node ≥ 22.20 và Git (Windows: Git for Windows), không có Rust | `README.md:9` |
| Output tiếng Việt, phải tương đương từng dòng với bản sh/ps hiện có (conformance) | `tests/conformance.sh:2-3` |

---

## 1. `npx skills` chép file: binary, +x, kích thước

### 1.1 Kết quả đọc mã nguồn (vercel-labs/skills @ `6de9f49`)

| Câu hỏi | Kết luận | Bằng chứng |
|---|---|---|
| Nguồn GitHub (`owner/repo`) đi đường nào? | Thử **blob fast path** trước (snapshot JSON từ skills.sh). Thất bại thì `git clone --depth 1` | [`src/commands/add/pipeline.ts#L277-L342`](https://github.com/vercel-labs/skills/blob/6de9f49a6025650df82d05dabae7a0a5c3f254ad/src/commands/add/pipeline.ts#L277-L342) |
| Snapshot skills.sh có chứa binary không? | **Không.** Snapshot chỉ có `contents: string`, và skills.sh **bỏ** file binary. Đo thật với `anthropics/skills` `canvas-design`: tree có 83 blob, snapshot có 29 file, toàn bộ `.ttf` bị thiếu | [`src/sources/blob.ts#L27-L30`](https://github.com/vercel-labs/skills/blob/6de9f49a6025650df82d05dabae7a0a5c3f254ad/src/sources/blob.ts#L27-L30); lệnh: `curl https://skills.sh/api/download/anthropics/skills/canvas-design` so với `api.github.com/repos/anthropics/skills/git/trees/main?recursive=1` |
| Snapshot thiếu file thì sao? | Từ **v1.5.25**: thiếu blob của tree thì **fallback clone** cho **mọi** skill của repo (`allCurrent = every`). Từ **v1.8.0**: còn so SHA1 blob từng file với tree | commit [`3dba29a`](https://github.com/vercel-labs/skills/commit/3dba29a) "fall back when skill snapshots omit files" (tag đầu: v1.5.25); [`c413b44`](https://github.com/vercel-labs/skills/commit/c413b44) "verify blob snapshot contents against the GitHub tree" (v1.8.0); [`blob.ts#L568-L597`](https://github.com/vercel-labs/skills/blob/6de9f49a6025650df82d05dabae7a0a5c3f254ad/src/sources/blob.ts#L568-L597), [`#L780-L786`](https://github.com/vercel-labs/skills/blob/6de9f49a6025650df82d05dabae7a0a5c3f254ad/src/sources/blob.ts#L780-L786) |
| Đường clone có giữ byte và +x không? | **Có.** `copyDirectory` dùng `cp(..., {dereference:true})` rồi `chmod(dest, srcStat.mode & 0o777)`. Git checkout trên macOS/Linux đặt 755 cho entry `100755`. Có unit test riêng | [`src/agents/installer.ts#L631-L635`](https://github.com/vercel-labs/skills/blob/6de9f49a6025650df82d05dabae7a0a5c3f254ad/src/agents/installer.ts#L631-L635); test [`tests/installer-copy.test.ts#L48-L76`](https://github.com/vercel-labs/skills/blob/6de9f49a6025650df82d05dabae7a0a5c3f254ad/tests/installer-copy.test.ts#L48-L76); commit [`8e78a84`](https://github.com/vercel-labs/skills/commit/8e78a84) "preserve copy modes" (tag đầu: **v1.5.16**, 2026-07-10) |
| Đường snapshot có giữ +x không? | Chỉ trên `main` chưa phát hành: lấy mode `100755` từ tree. **v1.9.1 (npm hiện tại) chưa có.** Với repo có binary thì không ảnh hưởng, vì luôn fallback clone | commit [`ec6a6ef`](https://github.com/vercel-labs/skills/commit/ec6a6ef) (2026-11-30, chưa có tag); [`blob.ts#L756-L761`](https://github.com/vercel-labs/skills/blob/6de9f49a6025650df82d05dabae7a0a5c3f254ad/src/sources/blob.ts#L756-L761) |
| Giới hạn kích thước? | Nguồn GitHub: **không có giới hạn byte**, chỉ có timeout clone 300 s (`SKILLS_CLONE_TIMEOUT_MS`). Giới hạn 10 MB tải / 25 MB giải nén / 1.000 file chỉ áp cho nguồn well-known/URL, không áp cho GitHub. Phía GitHub: chặn file > 100 MiB, cảnh báo > 50 MiB, khuyến nghị repo < 1 GB | [`src/sources/git.ts#L10-L16`](https://github.com/vercel-labs/skills/blob/6de9f49a6025650df82d05dabae7a0a5c3f254ad/src/sources/git.ts#L10-L16); [`src/sources/download.ts#L12-L14`](https://github.com/vercel-labs/skills/blob/6de9f49a6025650df82d05dabae7a0a5c3f254ad/src/sources/download.ts#L12-L14); [GitHub — About large files](https://docs.github.com/en/repositories/working-with-files/managing-large-files/about-large-files-on-github) |
| Git LFS? | **Không dùng được.** Khi clone, `skills` đặt `GIT_LFS_SKIP_SMUDGE=1` và xoá `filter.lfs.*`, nên người dùng nhận pointer khoảng 130 byte thay cho binary | [`src/sources/git.ts#L156-L195`](https://github.com/vercel-labs/skills/blob/6de9f49a6025650df82d05dabae7a0a5c3f254ad/src/sources/git.ts#L156-L195) (comment: *"LFS-tracked files are left as ~130-byte pointers"*) |
| File bị bỏ qua khi chép | Tên `metadata.json` (mọi cấp) và thư mục `.git`, `__pycache__`, `__pypackages__`. **Không** đặt tên file binary hay manifest là `metadata.json` | [`src/skills/hash.ts#L11-L19`](https://github.com/vercel-labs/skills/blob/6de9f49a6025650df82d05dabae7a0a5c3f254ad/src/skills/hash.ts#L11-L19) |
| Cài `-g --all` có nhân bản binary không? | Mode mặc định `symlink`: một bản canonical `~/.agents/skills/<skill>`, thư mục agent là symlink (Windows: junction). Mode `copy`: mỗi agent một bản | [`installer.ts#L40-L44`](https://github.com/vercel-labs/skills/blob/6de9f49a6025650df82d05dabae7a0a5c3f254ad/src/agents/installer.ts#L40-L44), [`#L292-L295`](https://github.com/vercel-labs/skills/blob/6de9f49a6025650df82d05dabae7a0a5c3f254ad/src/agents/installer.ts#L292-L295) |
| Lockfile/`update` với binary | Hash lock v2 không đổi CRLF với file có byte NUL (binary), nên ổn định | [`hash.ts`](https://github.com/vercel-labs/skills/blob/6de9f49a6025650df82d05dabae7a0a5c3f254ad/src/skills/hash.ts) `normalizeLineEndings`; README "Lock file content hash" bước 3 |

**Hệ quả theo phiên bản `skills` của người dùng** (`npx skills` có thể dùng bản đã cache):

| Bản `skills` | Binary | +x (macOS/Linux) |
|---|---|---|
| ≥ 1.5.25 (từ 2026-08-27) | đủ, đúng byte (luôn fallback clone) | giữ, **nếu** commit `100755` |
| 1.5.16 – 1.5.24 | **có thể thiếu**: blob path cài snapshot không có binary | giữ (đường clone) |
| < 1.5.16 | có thể thiếu | **mất** |

**Phát hiện trên repo này:**
- `git config core.fileMode` trả `false` (đã chạy). Commit binary từ máy Windows này sẽ ra `100644`, nên mọi người dùng macOS/Linux **mất +x**. Phải dùng `git add --chmod=+x` hoặc để CI chạy Linux commit.
- `.gitattributes` có `* text=auto eol=lf`. Git nhận binary qua byte NUL nên hiện vẫn an toàn, nhưng nên khai báo tường minh `skills/**/bin/** binary`.

### 1.2 Phương án khi +x hoặc binary có thể mất

| Tiêu chí | **A. Launcher sh không fork + chmod + fail-closed** (khuyến nghị) | B. Setup `chmod +x` một lần | C. Chỉ dựa vào `npx skills` |
|---|---|---|---|
| Cách làm | Lệnh hook (sinh bởi `agents-sync`/setup) chọn binary theo `$OS`/`$PROCESSOR_ARCHITECTURE` (Windows, không fork) hoặc `uname -sm` (Unix). Nếu `[ -x ]` sai thì `chmod +x`. Thiếu file thì `exit 2` kèm hướng dẫn `npx skills@latest add …` | `setup.sh` chạy `chmod +x bin/*/sj96` và kiểm `SHA256SUMS` | Commit `100755`, không làm gì thêm |
| Che bản `skills` cũ / mất +x | Có (tự chữa mỗi lần gọi) | Chỉ khi chạy lại setup sau mỗi `update` | Không |
| Thiếu binary (skills < 1.5.25, Defender cách ly) | Chặn kèm thông báo rõ (exit 2) | Phát hiện lúc setup, giữa hai lần setup thì fail-open | Fail-open (hook "không khởi động" là lỗi không chặn) |
| Chi phí mỗi tool call | Bằng sàn `sh` (đo ≈ 28–46 ms trên Git Bash, ≈ 1–3 ms trên Unix) + binary. **0 process thêm** nếu nhúng thẳng vào chuỗi lệnh hook (Claude Code đã chạy hook qua sh) | 0 | 0 |
| Công sức | ≈ 30 dòng sh + 1 bước conformance | ≈ 10 dòng | 0 |

**Khuyến nghị A + B + commit `100755`** (phòng thủ nhiều lớp), thêm `"onFailure": "block"` cho hook nếu Claude Code ≥ v2.1.295 ([hooks docs](https://code.claude.com/docs/en/hooks)).
- **Đổi sang C khi:** `skills` ≥ 1.5.25 đủ phổ biến **và** Claude Code cho phép `onFailure: block` trên mọi bản người dùng dùng.
- Launcher không gọi `dirname`/`$(...)`: dùng `${0%/*}`, vì mỗi lần fork trên MSYS tốn khoảng 15–20 ms.
- Cursor/Codex: setup ghi **đường dẫn tuyệt đối tới `.exe`/binary đúng target** vào `hooks.json`, không cần launcher.

---

## 2. Target và cách build

### 2.1 Target

| Target Rust | Tier ([platform support](https://doc.rust-lang.org/nightly/rustc/platform-support.html)) | OS tối thiểu | Runner GitHub (repo public, miễn phí) | Đề xuất |
|---|---|---|---|---|
| `x86_64-pc-windows-msvc` | 1 | Win 10 / Server 2016 | `windows-latest` | **Có** |
| `aarch64-pc-windows-msvc` | 1 | — | `windows-11-arm` ([GA 2025-08](https://github.blog/changelog/2025-08-07-arm64-hosted-runners-for-public-repositories-are-now-generally-available/)) | **Có** (bản x64 vẫn chạy qua giả lập nhưng chậm hơn; runner miễn phí) |
| `x86_64-unknown-linux-musl` | 2 (host tools) | không phụ thuộc glibc | `ubuntu-latest` | **Có** (static, chạy trên mọi distro kể cả Alpine) |
| `aarch64-unknown-linux-musl` | 2 (host tools) | như trên | `ubuntu-24.04-arm` | **Có** |
| `x86_64-unknown-linux-gnu` / `aarch64-…-gnu` | 1 | glibc ≥ 2.17 | — | Không (musl tránh lệch glibc; CLI không cần cấp phát nhanh) |
| `aarch64-apple-darwin` | 1 | macOS 11 | `macos-latest` (M1) | **Có** |
| `x86_64-apple-darwin` | **2** (đã hạ tier) | macOS 10.12 | `macos-15-intel` ([danh sách runner](https://docs.github.com/en/actions/reference/runners/github-hosted-runners)) | Có, **tách file**. Không dùng universal: tổng byte như nhau, lại bỏ được x64 sau này mà không phải `lipo` |

Tổng cộng **6 binary**.

### 2.2 Cách build

| Tiêu chí | **A. GitHub Actions matrix, runner native** (khuyến nghị) | B. `cargo-zigbuild` từ Windows | C. `cross` (Docker) |
|---|---|---|---|
| Phủ target | Cả 6, build native | Chỉ Linux + macOS (*"Currently only Linux and macOS targets are supported"*); Windows vẫn cần MSVC local | Chỉ Linux |
| Chạy test ngay trên OS đích | **Có** (conformance chạy trên từng runner) | Không (Windows không chạy được ELF/Mach-O) | Linux qua QEMU |
| Ký ad-hoc macOS arm64 | Linker Apple tự ký | Phải xử lý thêm, không kiểm được trên Windows | — |
| Chi phí | 0 (repo public: runner chuẩn *"free and unlimited"*) | 0 + cài Zig | 0 + Docker |
| Giấy phép công cụ | — | MIT ([repo](https://github.com/rust-cross/cargo-zigbuild)) | MIT/Apache |
| Đường thoát | Workflow YAML thuần | — | — |

### 2.3 Đưa binary vào repo

| Tiêu chí | **A. CI build, mở PR commit `bin/` + `SHA256SUMS`** (khuyến nghị) | B. CI build, maintainer tải artifact rồi commit tay | C. Build local rồi commit |
|---|---|---|---|
| +x đúng (`100755`) | CI chạy Linux nên có | Dễ sai (Windows `core.fileMode=false`) | Sai trên máy này |
| Tái lập / không lộ thông tin máy | Có | Có | **Lộ** `C:\Users\<tên>\.cargo\…` nếu quên remap (đo ở 2.4) |
| Review được | PR hiển thị checksum và kết quả conformance từng OS | Một phần | Không |
| Nguồn gốc | [`actions/attest-build-provenance`](https://github.com/actions/attest-build-provenance), miễn phí cho repo public | Có (artifact) | Không |

### 2.4 Tái lập: đo thật trên máy này

Spike crate tạm (`serde_json`, `regex`, `sha2`, `walkdir`, chỉ dùng crate đã có trong cache, `cargo build --offline`), build cùng nguồn ở 2 thư mục khác nhau:

| Cấu hình | SHA-256 hai lần build | Chuỗi `C:\Users\…` trong `.exe` |
|---|---|---|
| `strip=true`, không thêm cờ | **khác nhau** (`6fbdb910…` vs `d650697b…`, lệch 23 byte) | **có**: `C:\Users\<user>\.cargo\registry\src\…\regex-automata-0.4.18\src\util\iter.rs` (strip không xoá đường dẫn trong panic location) |
| `RUSTFLAGS="--remap-path-prefix=<src>=/src --remap-path-prefix=<cargo-registry>=/cargo -C link-arg=/Brepro"` | **giống nhau** (`eb03c8d1…`) | 0 |

**Bắt buộc trong kế hoạch:**
- `rust-toolchain.toml` ghim bản Rust (máy này: 1.95.0).
- `cargo build --locked`.
- Remap path, và `/Brepro` cho MSVC.
- Commit `SHA256SUMS` cùng binary.
- CI build lại từ tag rồi so checksum với bản đã commit.

---

## 3. Kích thước binary và dung lượng repo

### 3.1 Đo (spike, `x86_64-pc-windows-msvc`)

| Profile | `full.exe` (4 crate) | gzip -9 (xấp xỉ object git) | `stdonly.exe` |
|---|---|---|---|
| `release` (opt 3, mặc định) | 1.839.104 B | — | 134.144 B |
| `opt-level=3, lto=true, codegen-units=1, panic="abort", strip=true` | **1.424.384 B** | 571.244 B (40%) | 116.224 B |
| như trên nhưng `opt-level="z"` | 1.138.176 B (−20%) | 449.534 B | 112.640 B |

Khởi động giữa `opt 3` và `opt z` khác nhau trong mức nhiễu (9,4 vs 9,1 ms, mục 4.3). `z` có thể chậm hơn ở đường nóng (regex trên toàn repo khi `lint`) nhưng chưa đo, nên đề xuất đo khi đã có code thật. **Khuyến nghị bắt đầu với `opt 3 + lto + cu=1 + strip + panic=abort`** (kèm điều kiện ở 4.4 cho panic). Đổi sang `"s"`/`"z"` nếu benchmark `lint` cho thấy chậm không quá 10%.

### 3.2 Ước lượng cho toolkit thật

| Mục | Ước lượng |
|---|---|
| Mỗi binary (khoảng 8–12 nghìn dòng Rust + `ignore`/`globset` + `regex` + `serde_json` + `sha2` + `lexopt`) | 2–3 MB |
| Working tree (6 target) | 12–18 MB |
| Mỗi lần cập nhật **đủ 6 binary**, lịch sử git (nén ≈ 40%, binary hầu như không delta được) | ≈ 5–7 MB |
| 30 lần cập nhật/năm | ≈ 150–210 MB/năm, chạm ngưỡng 1 GB khuyến nghị sau khoảng 5 năm |
| Người dùng `npx skills add` | clone `--depth 1`, chỉ tải bản hiện tại (≈ 6 MB nén). **Lịch sử không ảnh hưởng người dùng**, chỉ ảnh hưởng người clone đầy đủ |
| Cài mode `copy` cho 5 agent | 5 × 12–18 MB. Để binary **chỉ trong `sj96-work-pipeline`**, không nhân sang skill khác |

### 3.3 Phương án giữ lịch sử gọn

| Tiêu chí | **A. Chỉ rebuild khi mã Rust đổi** (khuyến nghị) | B. Rebuild mỗi patch | C. Nhánh `dist` force-push (`npx skills add sj96/agent-skills#dist`) | D. Git LFS |
|---|---|---|---|---|
| Lịch sử/năm | Theo số lần đổi Rust (ước tính ≤ 50 MB) | ≈ 200 MB | ≈ 0 (một commit) | — |
| Tương thích `npx skills` | Có | Có | Có (`#ref` hoặc `/tree/<ref>` được hỗ trợ, [`parser.ts#L246-L278`](https://github.com/vercel-labs/skills/blob/6de9f49a6025650df82d05dabae7a0a5c3f254ad/src/sources/parser.ts#L246-L278)), nhưng đổi lệnh cài trong README và người đã cài | **Không** (mục 1.1) |
| Rủi ro | Binary lệch nguồn: thêm conformance kiểm `SHA256SUMS` + hash nguồn Rust ghi trong `bin/BUILD-INFO` | Phình | Phức tạp, mất lịch sử binary | Hỏng cài đặt |

Cách thực thi A: trong `bin/` ghi tên file `BUILD-INFO` (**không** đặt `metadata.json`, vì bị bỏ khi chép), chứa hash cây `crates/` lúc build. Conformance FAIL nếu hash cây hiện tại khác hash trong `BUILD-INFO`.

**Đổi lựa chọn:** lịch sử repo > 500 MB, hoặc người dùng cần cài offline/ghim bản. Khi đó cân nhắc C, hoặc setup tải binary từ GitHub Releases. Cách sau trái với quyết định "nằm sẵn trong skill" nên cần user quyết lại.

---

## 4. Chọn crate và thời gian khởi động

### 4.1 Crate

| Nhu cầu | Khuyến nghị | Phương án khác | Số liệu / lý do | Giấy phép |
|---|---|---|---|---|
| CLI | **`lexopt`** | `clap` (derive), `argh`, `pico-args` | Overhead release ([argparse-rosetta-rs](https://github.com/rosetta-rs/argparse-rosetta-rs), rustc 1.94): lexopt **37 KiB**, argh 38 KiB, pico-args 24 KiB, clap 574 KiB, clap_derive 596 KiB. Chọn lexopt vì: thông báo lỗi và `--help` phải bằng tiếng Việt và khớp từng dòng với sh/ps (clap sinh tiếng Anh, phải tắt và ghi đè); script hiện tự parse `case $1`; tổng tiết kiệm khoảng 0,55 MB × 6 target | lexopt MIT; clap MIT/Apache-2.0 |
| Regex | **`regex`** (tắt feature `unicode-*` không cần) | `regex-lite` | `regex` là chuẩn, thời gian tuyến tính, tắt `unicode` giảm vài trăm KB. `regex-lite` nhỏ hơn nhưng chậm hơn và không có lớp Unicode. Lưu ý bản sh dùng awk với `LC_ALL=C` (theo byte), bản ps dùng .NET (Unicode): chọn ngữ nghĩa theo conformance | MIT/Apache-2.0 |
| Duyệt cây + glob | **`ignore`** (kèm `globset`, `walkdir`) | `walkdir` + `glob` | `ignore` đọc `.gitignore` và duyệt song song, cần cho tool mới (tìm phụ thuộc, bảng ảnh hưởng, dọn dẹp). Lệnh port cần đúng tập file như cũ thì đặt cờ tắt ignore | Unlicense/MIT |
| JSON | **`serde_json`** (`preserve_order` khi ghi `settings.json`/`hooks.json`) | tự viết | Hook đọc JSON stdin; setup sửa file cấu hình của người dùng nên phải giữ thứ tự khoá. Nếu gặp JSONC (có comment) thì dùng `jsonc-parser` | MIT/Apache-2.0 |
| SHA-256 (freeze) | **`sha2`** (RustCrypto) | gọi `sha256sum` | Bỏ được chuỗi `sha256sum`/`shasum`/`openssl` (`pipeline-check.sh:45-47`) và `Get-FileHash` (`pipeline-check.ps1:43`). Phải giữ đúng ngữ nghĩa băm hiện tại (byte thô hay đã chuẩn hoá CRLF/BOM) bằng golden test với `freeze.ini` cũ | MIT/Apache-2.0 |
| UTF-8 BOM | **tự viết** (≈ 10 dòng: bỏ `EF BB BF` khi đọc, thêm khi ghi `.ps1`) | `encoding_rs` | Chỉ cần `encoding_rs` nếu gặp đầu vào UTF-16 (PowerShell 5.1 `>` mặc định). Đưa vào khi conformance có ca thật | MIT/Apache-2.0 (encoding_rs: (Apache-2.0 OR MIT) AND BSD-3) |
| Kiểm giấy phép + notice | **`cargo-deny`** (CI) + **`cargo-about`** (sinh `THIRD-PARTY-NOTICES`) | — | MIT/Apache yêu cầu kèm notice khi phân phối binary | MIT/Apache-2.0 |
| Golden test | **`insta`** (dev-dependency) | file `.out` tự so | Snapshot output 80 bước conformance | Apache-2.0 |

Không cần crate đường dẫn MSYS: tự chuyển `/d/...` ↔ `D:\...`. Hiện `guard-scope.sh` gọi `cygpath` (fork). Port sang Rust bỏ được fork này, nhưng đây là **điểm dễ lệch hành vi**: cần nhóm ca conformance riêng cho đường dẫn Windows, UNC, tên có dấu tiếng Việt, `[ ]` và dấu cách.

### 4.2 Khởi động: đo thật trên máy này

Máy AMD Ryzen 7 7800X3D, Windows 11, Git Bash. Script đo đặt trong thư mục tạm của hệ thống (không nằm trong project): `bench.ps1` dùng `System.Diagnostics.Process`, chạy xen kẽ, N = 15, đưa JSON tool call `Bash` (`cat README.md | grep foo > out.txt`) vào stdin, cwd là repo.

| Lệnh | Median | Min | Ghi chú |
|---|---|---|---|
| Rust `full.exe` (opt 3 + lto + strip) | **9,4 ms** | 7,2 | parse JSON + regex + sha256 README + duyệt `docs/` sâu 2 |
| Rust `full.exe` (opt z) | 9,1 ms | 7,8 | |
| Rust `stdonly.exe` (sàn process) | 6,6 ms | 5,4 | |
| `sh guard-scope.sh --agent technical-consultant` | 55,2 ms | 51,6 | chạy đủ logic, rc=2 (chặn `out.txt`) |
| `sh guard-acceptance.sh --client claude` | 140,9 ms | 135,6 | rc=0 |
| `powershell -File guard-acceptance.ps1 --client claude` | **343,1 ms** | 319,9 | cách Windows đang cài cho Cursor/Codex |
| `powershell -NoProfile -Command exit` (sàn PS) | 191,9 ms | 181,1 | nạp runtime PS chiếm khoảng 56% thời gian |

Lần đo thứ hai (N = 20) khi máy đang tải nặng vì nhiều agent chạy song song cho thứ tự tương tự: Rust 23,7 ms; launcher `sh` → Rust 92,6 ms; sàn `sh -c true` 45,8 ms; `guard-scope.sh` 126 ms; `guard-acceptance.sh` 297 ms; `.ps1` 566 ms.

**Kết luận:** Rust nhanh hơn `.ps1` khoảng 37 lần và hơn `.sh` khoảng 15 lần cho guard-acceptance. Gọi qua launcher sh tốn thêm đúng phần sàn `sh` (khoảng 20–46 ms trên Git Bash), nên với hook frontmatter của Claude Code (vốn đã chạy qua sh) nên **nhúng việc chọn binary thẳng vào chuỗi lệnh hook**, không gọi thêm một `sh` con.

### 4.3 Điều kiện bắt buộc vì `panic = "abort"`

Panic với `abort` làm process thoát bằng mã 134 (SIGABRT) hoặc `0xC0000409`, **không phải 2**. Theo tài liệu hooks, khi đó tool call **vẫn chạy** (fail-open). Hành vi hiện tại của script là chặn khi JSON hỏng (`guard-acceptance.sh:10`). Vì vậy binary phải đặt `std::panic::set_hook` in lý do ra stderr rồi `std::process::exit(2)` ở chế độ hook (hook chạy trước abort). Cần một test buộc panic và kiểm exit code là 2.

---

## 5. Gatekeeper, SmartScreen, Defender, code signing

| Rủi ro | Mức | Căn cứ | Giảm thiểu |
|---|---|---|---|
| macOS Gatekeeper chặn binary | **Thấp** | Gatekeeper chỉ xét file có `com.apple.quarantine`. Công cụ Unix (curl, git, tar, Node `fs`) không gắn cờ này ([Apple DTS forum](https://developer.apple.com/forums/thread/706442); [Unit 42](https://unit42.paloaltonetworks.com/gatekeeper-bypass-macos)). `npx skills` ghi file bằng Node `fs`, không qua trình duyệt | Không cần notarize. Nếu người dùng tải ZIP bằng trình duyệt thì có quarantine: launcher có thể `xattr -d com.apple.quarantine` trên file của chính skill, hoặc README hướng dẫn |
| macOS arm64 không chạy binary không có chữ ký | **Thấp–TB** | arm64 bắt buộc có chữ ký, ad-hoc là đủ, và linker Apple tự ký ad-hoc. Nguồn cộng đồng ([users.rust-lang.org](https://users.rust-lang.org/t/distributing-cli-apps-on-macos/70223)), chưa thấy tài liệu Apple chính thức | Build trên runner macOS (2.2-A). Bước CI `codesign --verify --strict` sau `strip`; lỗi thì `codesign -s - -f`. Conformance chạy chính binary đó trên `macos-latest` |
| Windows SmartScreen | **Thấp** | SmartScreen chỉ quét file có Mark-of-the-Web (`Zone.Identifier`) khi mở qua Shell ([Microsoft Support KB5071357](https://support.microsoft.com/help/5071357); [textslashplain](https://textslashplain.com/2016/04/04/downloads-and-the-mark-of-the-web/)). Git và Node không gắn MOTW. Hook gọi thẳng bằng `CreateProcess`, không qua `ShellExecute` | Không cần làm gì thêm |
| **Defender ML false positive** (`Wacatac.B!ml`…) cách ly hoặc xoá binary | **Trung bình** (hậu quả **cao**: hook không khởi động, mất guard nếu fail-open) | Gặp ở nhiều binary Rust: [WezTerm #5041](https://github.com/wez/wezterm/issues/5041), [#5074](https://github.com/wez/wezterm/issues/5074), [users.rust-lang.org](https://users.rust-lang.org/t/why-my-windows-defender-think-my-rust-file-is-trojan/111832). Nhãn `!ml` là phát hiện bằng học máy, dễ báo nhầm ([Microsoft Q&A](https://learn.microsoft.com/en-us/answers/questions/4159550/wacatac-false-positive-outbreak)) | (1) Launcher fail-closed + `onFailure: block` (mục 1.2). (2) Không dùng UPX hay packer. (3) Nhúng VERSIONINFO (`winresource`) với tên/công ty/mô tả. (4) CI quét VirusTotal mỗi bản; gửi [Microsoft WDSI](https://www.microsoft.com/wdsi/filesubmission) chủ động mỗi lần phát hành. (5) Nếu bị báo nhầm lặp lại thì ký bằng Azure Artifact Signing |
| Code signing Windows | — | [Azure Artifact Signing](https://azure.microsoft.com/pricing/details/artifact-signing/): gói Basic 5.000 chữ ký/tháng, phí theo tháng (trang giá hiện hiển thị theo vùng, chưa xác minh được số tiền; lần công bố đầu khoảng 9,99 USD/tháng). Cần xác thực danh tính, và bắt đầu tính phí ngay khi tạo account | Chưa ký lúc đầu. **Đổi khi:** có ≥ 1 báo cáo người dùng bị Defender chặn mà WDSI không gỡ trong 1 tuần |
| Notarization Apple | — | Apple Developer Program 99 USD/năm, chỉ cần khi có quarantine | Không làm |

---

## 6. Đảm bảo tương đương hành vi khi port

| Lớp | Cách làm | Vì sao |
|---|---|---|
| **1. Differential 3 chiều trong conformance có sẵn** | `conformance.sh` đã có `IMPLS="sh ps"` và hàm `run impl script args` (`tests/conformance.sh:31-47`), so output đã chuẩn hoá (`norm`) và `freeze.ini`. Thêm `impl=rs`: `run rs pipeline-check …` gọi binary qua launcher, so **sh ↔ ps ↔ rs** cho cả 80 bước. Chạy trên CI matrix (Windows: sh+ps+rs; Linux/macOS: sh+rs) với **đúng binary sẽ commit** | Tái dùng toàn bộ kịch bản đã bắt khoảng 70 lỗi logic (CHANGELOG 0.0.2); mọi lệch hiện ngay theo bước |
| **2. Golden test** | Trước khi bỏ script, ghi output đã chuẩn hoá của bản sh cho từng bước thành snapshot (`insta`, hoặc file `.out` trong `tests/golden/`). Sau khi gỡ sh/ps, conformance so rs với golden | Giữ chuẩn khi không còn bản tham chiếu |
| **3. Differential cho bộ tách lệnh shell** (SHLEX của guard, phần rủi ro nhất) | Corpus = mọi lệnh trong `conformance.sh` + `guard-scope.test.sh` + lệnh lấy từ transcript thật (ẩn danh), cộng biến thể sinh bằng `proptest` (ngoặc, heredoc, redirect, `sh -c`, glob, biến, đường dẫn Windows/MSYS). So **quyết định** (exit 0/2) và **tập đường dẫn bị chặn** giữa `guard-*.sh` và rs | Lỗi ở đây là fail-open âm thầm. Một false negative của guard là lỗi S1 (lách acceptance) |
| **4. Test riêng của Rust** | Unit test theo `sj96-unit-testing` cho từng module; test panic thì exit 2 (4.3); test thiếu binary, mất +x, có quarantine cho launcher (tạo fixture `chmod -x`, xoá file) | — |
| **5. Kiểm tĩnh phải viết lại** | `check_meta`/`check_process` trong `conformance.sh` grep nội dung script (`:109-266`). Khi script bị gỡ, các kiểm này phải chuyển sang kiểm mã Rust hoặc CLI `--help` | Tránh mất âm thầm các kiểm "chặn mâu thuẫn đã gặp" |
| **6. Lộ trình gỡ** | Giữ sh/ps song song tới khi rs PASS 100% conformance trên 3 OS trong 2 bản liên tiếp. Sau đó gỡ theo luật xoá (2 bằng chứng: không còn tham chiếu + công cụ `unused`), thay chỗ gọi trước rồi mới xoá | Đúng `AGENTS.md` "Xoá cần 2 bằng chứng" |

Thời gian chạy: conformance hiện chạy song song theo section × impl, nên thêm `rs` làm tăng số worker khoảng 1,5 lần, nhưng mỗi bước rs chỉ khoảng 10 ms.

---

## Rủi ro chính

| # | Rủi ro | Mức nếu bỏ qua | Biện pháp (đưa vào kế hoạch) |
|---|---|---|---|
| R1 | Hook không khởi động được (thiếu binary vì `skills` < 1.5.25, Defender cách ly, mất +x) thì Claude Code cho tool chạy (fail-open) | **S1** (lách acceptance đã đóng băng) | Launcher fail-closed exit 2 + chmod; `onFailure: block`; setup kiểm `SHA256SUMS`; README dùng `npx skills@latest` |
| R2 | Panic với `panic=abort` thoát ≠ 2, fail-open | **S1** | `panic::set_hook` gọi `exit(2)` + test |
| R3 | Commit binary từ Windows ra `100644` (`core.fileMode=false` trên máy này), mất +x trên macOS/Linux | S2 | CI Linux commit; conformance kiểm `git ls-files -s skills/*/bin/` = `100755` cho binary không phải Windows |
| R4 | Build local lộ `C:\Users\<tên>` và không tái lập được | S2 (dữ liệu cá nhân trong repo công khai) | Chỉ CI build; remap + `/Brepro` + `--locked` + toolchain ghim; CI build lại và so checksum |
| R5 | Lệch hành vi khi port (MSYS path, regex byte vs Unicode, BOM, ngữ nghĩa hash freeze) | S2 | Differential 3 chiều + golden + corpus guard (mục 6) |
| R6 | Lịch sử git phình | S3 | Chỉ rebuild khi `crates/` đổi; theo dõi kích thước repo |
| R7 | Đổi hành vi upstream `skills` (snapshot sắp hỗ trợ binary?, đổi exclude) | S3 | Job CI định kỳ: `npx skills@latest add <repo> -g` trên Linux/macOS/Windows, kiểm binary đúng SHA và +x |

## Điều kiện cho kế hoạch (đầu vào review `reviews/technical-consultant.md`)
1. `analysis.md` mục 10/12 ghi quyết định của user cho các câu hỏi bên dưới.
2. Mỗi rủi ro R1–R5 có task hoặc scenario tương ứng (R1, R2 là scenario s1).
3. Ghi phiên bản cụ thể: toolchain Rust, mọi crate trong `Cargo.lock`; `cargo-deny` PASS (giấy phép + advisory).
4. Có đường lui: giữ sh/ps tới khi đạt điều kiện ở mục 6, lớp 6.

## Câu hỏi cho user (khuyến nghị đứng đầu)

1. **Khi binary thiếu, mất +x hoặc bị cách ly, hook xử lý thế nào?**
   - (a) **Launcher tự `chmod`, còn lỗi thì chặn (exit 2) kèm hướng dẫn `npx skills@latest add …`, thêm `onFailure: block`** (khuyến nghị: giữ đúng hành vi fail-closed hiện tại).
   - (b) Dùng tạm script sh/ps cũ: phải duy trì 2 bản lâu dài.
   - (c) Cho qua (fail-open): đơn giản nhưng mất guard âm thầm.
2. **Bộ target**
   - (a) **6 binary riêng: win x64/arm64, linux x64/arm64 musl, macOS arm64/x64** (khuyến nghị).
   - (b) 5 binary, bỏ win-arm64 (chạy bản x64 qua giả lập).
   - (c) 4 binary, bỏ thêm macOS x64 (Intel; Rust đã hạ xuống Tier 2).
3. **Build và đưa binary vào repo**
   - (a) **GitHub Actions matrix native, bot mở PR commit `bin/` + `SHA256SUMS` + attestation, chạy conformance trên từng OS** (khuyến nghị).
   - (b) CI build, maintainer tải artifact rồi commit tay (dễ mất `100755`).
   - (c) Build local từ Windows bằng `cargo-zigbuild`: không test được macOS/Linux, dễ lộ đường dẫn máy.
4. **Tần suất cập nhật binary**
   - (a) **Chỉ rebuild khi mã Rust đổi, `BUILD-INFO` + conformance chống lệch** (khuyến nghị).
   - (b) Rebuild mỗi bản patch (lịch sử thêm khoảng 200 MB/năm).
   - (c) Nhánh `dist` force-push, đổi lệnh cài thành `npx skills add sj96/agent-skills#dist`.
5. **Ký số**
   - (a) **Chưa ký. VirusTotal trong CI + gửi Microsoft WDSI mỗi bản; ký bằng Azure Artifact Signing khi có báo nhầm không gỡ được** (khuyến nghị).
   - (b) Ký Azure Artifact Signing ngay: phí hằng tháng, cần xác thực danh tính.
   - (c) Ký Windows và notarize macOS (thêm 99 USD/năm cho Apple), không cần với cách phân phối qua git.
6. **Thư viện CLI**
   - (a) **`lexopt`**: thông báo tiếng Việt tự viết khớp bản cũ, nhẹ hơn khoảng 0,55 MB mỗi target (khuyến nghị).
   - (b) `clap` derive: tự sinh help/lỗi tiếng Anh, phải ghi đè để khớp conformance.

## Phát hiện

| # | Mức | Vị trí | Phát hiện | Đề xuất | Trạng thái |
|---|---|---|---|---|---|
| 1 | S4 | — | — (chưa có kế hoạch để review; rủi ro nằm ở bảng "Rủi ro chính") | — | — |

## Đề xuất thêm (không chặn)
- Khi gọi lệnh qua `node -e`/`python -c`, `guard-scope.sh` hiện coi chuỗi regex trong mã (vd `/\.(ttf|…)$/`) và chuỗi `\n` là đường dẫn ghi, rồi chặn nhầm. Gặp 2 lần trong phiên này. Khi port sang Rust nên xem lại heuristic "dò tên đường dẫn trong chuỗi mã" (đã ghi là hạn chế ở `guard-scope.sh:13-14`). Vai nên xem: tech-lead.
- Câu hỏi 1 ở trên nên hỏi kèm việc cố định `npx skills@latest` trong README và thông báo của launcher. Bản `skills` < 1.5.25 có thể cài thiếu binary (mục 1.1).
- Sau `npx skills add` người dùng luôn chạy `setup` (README bước 2), nên setup là nơi đúng để kiểm `SHA256SUMS`, sửa +x và báo sớm, trước khi hook đầu tiên chạy.
