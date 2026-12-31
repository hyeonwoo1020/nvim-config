# Neovim 설정

Windows와 Ubuntu에서 같은 설정 저장소를 사용하는 구성입니다. 설정을 기본 경로에 클론한 뒤 Neovim을 실행하면 lazy.nvim과 플러그인이 자동 설치됩니다. 플러그인과 캐시는 각 컴퓨터의 Neovim 데이터 경로에 저장됩니다.

## 필요한 프로그램

- Neovim 0.11.3 이상, LuaJIT 빌드
- Git 2.19 이상
- ripgrep (`rg`): 프로젝트 전체 내용 검색과 파일 검색
- Node.js 22.22.2 이상과 npm: Python·JavaScript/TypeScript·HTML/CSS·JSON 언어 서버 실행·설치
- OS별 언어 서버 다운로드·압축 해제 도구: 아래 점검 표 참고
- 첫 설치와 플러그인 업데이트 시 인터넷 연결

선택 프로그램:

- Codex CLI: Codex 연동을 사용하려면 `codex` 명령을 PATH에 등록하고 로그인합니다.
- .NET 10 SDK: C# 언어 서버를 사용할 때 필요합니다. 없으면 C# LSP만 비활성화하며 다른 언어 지원은 유지합니다.
- 시스템 클립보드 도구: OS·화면 환경에 맞는 제공자를 사용합니다. 없어도 의존성 점검은 실패하지 않습니다.

Python 인터프리터·pip 등은 프로젝트의 Python 코드를 실행할 때 별도로 준비합니다. 현재 Python 언어 서버인 Pyright는 Node.js/npm으로 설치·실행하므로 Python·pip·venv·ensurepip를 점검하지 않습니다.

Neovim은 [공식 설치 안내](https://github.com/neovim/neovim/blob/master/INSTALL.md)를 참고합니다. `nvim --version`으로 버전을 확인하고, Ubuntu 패키지의 버전이 0.11.3보다 오래되었다면 공식 릴리스를 사용합니다. Telescope는 안정 릴리스인 0.2.x 계열을 사용합니다.

현재 구성은 기본 편집·인덴트·테마·파일 탐색기·프로젝트 검색·Git 변경 확인·자동완성·언어 지원까지입니다. 개발 대상에 맞는 컴파일러·런타임·SDK는 별도로 준비합니다. 저장 시 자동 포맷과 디버깅은 아직 구성하지 않았습니다.

## 의존성 점검

저장소 루트에서 OS에 맞는 스크립트를 실행합니다. 현재 PATH에 등록된 프로그램의 존재 여부·버전·필수 기능을 확인하고 결과를 출력합니다. 프로그램 설치·다운로드나 PATH·셸 설정 변경은 수행하지 않습니다.

| 항목 | 필요한 이유와 충족 기준 |
| --- | --- |
| Neovim | 내장 LSP·플러그인 실행. 0.11.3 이상, LuaJIT 빌드 |
| Git | lazy.nvim의 플러그인 설치·갱신과 gitsigns.nvim의 변경·커밋 조회. 부분 클론을 지원하는 2.19 이상 |
| ripgrep | Telescope의 파일·내용 검색. 버전 확인이 가능한 `rg` 실행 파일 |
| Node.js / npm | Mason의 npm 패키지 설치와 언어 서버 실행. Node.js 22.22.2 이상, 실행 가능한 npm |
| Windows 다운로드·ZIP 해제 | Mason의 서버 배포 파일 처리. ZIP은 PowerShell의 `Expand-Archive`, 다운로드는 curl·wget·PowerShell `Invoke-WebRequest` 중 하나 |
| Ubuntu 다운로드·압축 해제 | Mason의 서버 배포 파일 처리. 다운로드는 curl·wget 중 하나, ZIP은 unzip, LuaLS의 `.tar.gz`는 tar 또는 gtar와 gzip |
| .NET (선택) | .NET 10 SDK. 없어도 점검 실패로 처리하지 않으며 C# LSP만 비활성화 |
| 클립보드 (선택) | 해당 화면 환경의 제공자를 확인. Wayland는 wl-copy·wl-paste, X11은 xclip 또는 xsel 등. 없어도 점검 실패로 처리하지 않음 |

Node.js 최소 버전은 현재 Mason 설치 대상인 [TypeScript Language Server 6.1.0의 요구 사항](https://github.com/typescript-language-server/typescript-language-server/blob/v6.1.0/package.json)을 기준으로 합니다. LTS 여부와 npm의 별도 최소 버전은 검사하지 않습니다.

각 항목에 `[OK]`, `[MISSING/OLD]` 또는 `[MISSING]`, `[OPTIONAL]` 상태를 표시합니다. 필수 항목을 모두 충족하면 종료 코드 0, 누락되거나 버전이 부족하면 1을 반환합니다. 부족한 프로그램을 직접 설치·업데이트한 뒤 새 터미널에서 다시 점검합니다.

프로젝트 빌드용 MSVC·GCC·CMake·Ninja 등은 프로젝트에 맞게 별도로 준비합니다. 플러그인은 Neovim 첫 실행 시 lazy.nvim이, 언어 서버는 코드 파일을 처음 열 때 Mason이 설치합니다.

### Windows 10/11 (64비트)

Windows PowerShell 5.1 이상에서 실행합니다.

```powershell
./scripts/check-windows.ps1
```

실행 정책 때문에 스크립트가 차단될 때만 다음 대체 명령을 사용합니다.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./scripts/check-windows.ps1
```

이 명령의 `ExecutionPolicy Bypass`는 새로 시작한 PowerShell 프로세스에만 적용합니다.

### Ubuntu

실행 권한을 Git에 기록하므로 클론한 뒤 바로 실행할 수 있습니다.

```bash
./scripts/check-ubuntu.sh
```

파일을 복사하는 과정 등에서 실행 권한이 보존되지 않았다면 한 번만 권한을 부여한 뒤 실행합니다.

```bash
chmod +x ./scripts/check-ubuntu.sh
./scripts/check-ubuntu.sh
```

.NET 10 SDK가 이미 있는 컴퓨터에서는 Neovim이 C# 지원을 자동으로 활성화합니다.

### ripgrep 설치

Windows PowerShell:

```powershell
winget install --id BurntSushi.ripgrep.MSVC --exact
```

Ubuntu:

```bash
sudo apt install ripgrep
```

설치 후 새 터미널에서 `rg --version`이 실행되는지 확인합니다. Windows에서 기존 터미널의 PATH가 갱신되지 않았다면 Neovim과 점검 스크립트가 사용자 WinGet 설치 위치에서 ripgrep을 찾아 사용합니다. 사용자 이름이나 버전 경로를 고정하지 않으며, 시스템 PATH도 변경하지 않습니다. Telescope와 의존 플러그인인 plenary.nvim은 첫 실행 시 lazy.nvim이 자동 설치합니다.

### 언어 서버 설치에 필요한 도구

`node --version`, `npm --version`으로 Node.js·npm을 확인합니다. C# 언어 서버를 사용할 경우에만 `dotnet --list-sdks`로 .NET 10 SDK를 확인합니다. 다운로드·압축 해제 도구는 위 점검 표의 OS별 조합을 준비합니다. Windows에서 현재 서버들의 ZIP을 푸는 데에는 PowerShell을 사용하며 별도 tar는 요구하지 않습니다.

Node.js와 .NET SDK는 [Node.js 설치 안내](https://nodejs.org/en/download)와 [.NET 설치 안내](https://learn.microsoft.com/dotnet/core/install/)를 참고합니다. Mason의 전체 설치 조건은 [공식 문서](https://github.com/mason-org/mason.nvim#requirements)에서 확인할 수 있습니다.

## Windows에서 사용

PowerShell에서 `<저장소 URL>`을 실제 Git 저장소 주소로 바꿔 실행합니다. 대상은 기본 설정 경로입니다.

```powershell
$repoUrl = "<저장소 URL>"
git clone $repoUrl (Join-Path $env:LOCALAPPDATA "nvim")
Set-Location (Join-Path $env:LOCALAPPDATA "nvim")
./scripts/check-windows.ps1
```

실행 정책에 막히면 앞의 Windows 의존성 점검 안내에 있는 대체 명령을 사용합니다. 점검 결과에 따라 필요한 프로그램을 준비한 뒤 `nvim`을 실행합니다.

## Ubuntu에서 사용

```bash
repo_url="<저장소 URL>"
git clone "$repo_url" "${XDG_CONFIG_HOME:-$HOME/.config}/nvim"
cd "${XDG_CONFIG_HOME:-$HOME/.config}/nvim"
./scripts/check-ubuntu.sh
```

점검 결과에 따라 필요한 프로그램을 준비한 뒤 `nvim`을 실행합니다.

실제 설정 위치는 Neovim에서 `:echo stdpath('config')`로 확인할 수 있습니다. `XDG_CONFIG_HOME`이나 `NVIM_APPNAME`을 변경한 환경에서는 해당 설정 위치에 클론합니다.

## 클립보드

로컬에서 실행하면 Windows와 Ubuntu 모두 `unnamedplus`를 사용하며, Neovim이 사용 가능한 클립보드 도구를 자동 감지합니다. 상태는 `:checkhealth vim.provider`로 확인합니다.

- Windows: `win32yank.exe`, 또는 Windows의 `clip.exe`와 PowerShell
- Ubuntu Wayland: `sudo apt install wl-clipboard`
- Ubuntu X11: `sudo apt install xclip`

### SSH로 접속한 경우

원격 PC에도 이 설정이 있으면 Neovim이 SSH 접속을 자동으로 감지합니다. 레지스터를 따로 지정하지 않고 `y`로 복사하면 원격 Neovim과 접속에 사용한 PC의 클립보드에 함께 저장됩니다.

- 일반 모드에서 `yy`는 현재 줄, `3yy`는 현재 줄부터 세 줄, `yiw`는 커서가 있는 단어를 복사합니다.
- `v`로 문자, `V`로 줄, `Ctrl+V` 또는 `Ctrl+Q`로 사각형 영역을 선택한 뒤 `y`를 누르면 선택한 내용을 복사합니다. Windows Terminal에서 `Ctrl+V`가 붙여넣기로 동작하면 `Ctrl+Q`를 사용합니다.

삭제·변경 명령(`dd`, `x`, `ciw` 등)과 `"ay`처럼 이름을 지정한 레지스터로 복사하는 동작은 PC 클립보드에 자동 전송하지 않습니다. `p`는 원격 Neovim의 레지스터에서 붙여넣습니다. PC 클립보드의 내용을 원격 Neovim에 붙여넣으려면 Windows Terminal에서 입력 모드로 전환한 뒤 `Ctrl+Shift+V`를 누릅니다.

접속에 사용하는 터미널은 [OSC 52 클립보드 쓰기](https://neovim.io/doc/user/provider/#clipboard-osc52)를 지원하고 허용해야 합니다. `tmux`를 사용하면 OSC 52가 터미널까지 전달되도록 별도 설정이 필요할 수 있습니다.

## 파일 구성

```text
init.lua
scripts/check-windows.ps1    Windows 의존성 존재·버전 점검
scripts/check-ubuntu.sh      Ubuntu 의존성 존재·버전 점검
lua/config/options.lua       공통 기본 옵션
lua/config/clipboard.lua     로컬 클립보드·SSH 복사
lua/config/indent.lua        언어별 인덴트
lua/config/keymaps.lua       공통 키맵
lua/config/shortcuts.lua     F1 단축키 검색 목록
lua/config/codex.lua         Codex 창·세션 유지 및 파일 정보 전달
lua/config/terminal.lua      플로팅 터미널 창·세션 유지
lua/config/nvim_tree.lua     탐색기 이동·북마크 키맵과 최우측 편집 창 선택
lua/config/lazy.lua          플러그인 관리자 설치·로딩
lua/config/lsp.lua           진단 표시·LSP 키맵·서버 연결
lua/config/lsp_servers.lua   언어 서버 목록·언어별 설정
lua/plugins/gruvbox.lua      gruvbox dark
lua/plugins/gitsigns.lua     Git 변경 표시·이동·미리보기와 커밋 정보 조회
lua/plugins/nvim-tree.lua    탐색기 표시·F2 키맵
lua/plugins/telescope.lua    프로젝트·버퍼·심볼·진단 검색과 단축키
lua/plugins/blink.lua        자동완성 표시·입력 키맵
lua/plugins/mason.lua        언어 도구 설치 관리자
lua/plugins/lsp.lua          LSP 관련 플러그인 로딩
lazy-lock.json               설치할 플러그인 버전
```

Git에는 위 설정 파일, `lazy-lock.json`, README와 Git 설정 파일을 포함합니다. 설치된 플러그인, 로그, 스왑, 캐시, 로컬 세션은 포함하지 않습니다. 이 설정은 사용자 이름이나 특정 OS의 절대 경로를 지정하지 않습니다.

## 기본 사용법

- 편집 창에 절대 줄 번호 표시
- 일반·입력 모드에서 `F1`을 누르면 이 설정의 단축키와 자주 쓰는 Neovim 기본 키가 표시됩니다. 키 이름이나 한글 설명으로 검색하고 `Esc` 또는 `F1`으로 닫습니다. 기본 도움말은 `:help`, 전체 기본 키 목록은 `:help index`로 엽니다.
- 일반 모드 `F2`: 탐색기 열기·닫기
- 탐색기에서 `Enter`·`o`·더블클릭으로 새로 여는 파일은 현재 탭의 가장 오른쪽 편집 창에 표시. 이미 다른 창에 열린 파일은 기존처럼 해당 창으로 이동
- 탐색기 일반 모드에서 파일이나 폴더 위에 커서를 놓고 `m`을 누르면 `Rename to`에 현재 전체 경로가 표시됩니다. 파일명이나 폴더명까지 포함한 새 경로로 수정한 뒤 `Enter`로 이동하거나 `Esc`로 취소합니다.
- 탐색기에서 `V`로 선택을 시작하고 `j`·`k`로 여러 파일과 폴더를 선택한 뒤 `m`을 누릅니다. `Move to`에 기존 대상 폴더 경로만 입력하고 `Enter`를 누르면 이름을 유지한 채 함께 이동합니다. `Esc`로 취소할 수 있습니다.
  - 폴더와 그 안의 항목을 함께 선택하면 폴더째 한 번만 이동합니다. 대상에 같은 이름이 있으면 전체 이동을 시작하지 않습니다.
- 탐색기 일반 모드와 비주얼 모드에서 `gm`으로 북마크를 지정하거나 해제합니다.
- `F5`: Codex 플로팅 창 열기·숨기기 (일반·입력·터미널 모드)
- `F6`: Codex 입력창에 파일 경로 또는 선택 영역 추가 (일반·Visual 모드)
- `F4`: 플로팅 터미널 열기·숨기기 (일반·입력·터미널 모드)
- 일반 모드 `Space`: 탐색기를 포함한 다음 창으로 이동
- `Ctrl+J`는 한 줄 아래로, `Ctrl+K`는 한 줄 위로 옮깁니다. 일반 모드에서는 현재 줄을, 비주얼 모드에서는 선택 영역에 걸친 줄 전체를 함께 옮깁니다. 들여쓰기와 커서의 열 위치가 유지되며, 이동 후에도 선택이 유지되어 연속으로 옮길 수 있습니다.
- 일반 모드 `Ctrl+H`: 프로젝트 전체 내용 검색. 검색어를 입력하면 일치하는 파일·행을 표시하고, `Enter`로 이동하며 `Esc`로 닫기
- 일반 모드 `Ctrl+P`로 프로젝트 파일명을 검색하고 `Ctrl+G`로 커서 아래 단어 전체가 일치하는 위치를 검색합니다.
- 일반 모드 `F8`로 열린 버퍼를 검색하고 전환합니다.
- 일반 모드 `F3`으로 현재 파일의 함수·구조체·클래스 등 심볼을 검색합니다. 문서 심볼을 지원하는 언어 서버가 연결되어 있어야 합니다.
- 일반 모드 `F7`로 모든 버퍼에 보고된 오류와 경고를 확인합니다. 목록에서 `Enter`를 누르면 해당 위치로 이동합니다.
- 일반 모드 `Esc`로 검색 강조를 지웁니다. `n`이나 `N`으로 검색을 이어갈 수 있습니다.
- 일반 모드에서 `Ctrl+F`는 한 화면 아래로, `Ctrl+B`는 한 화면 위로 이동합니다.
- 기존 일반 모드의 `Ctrl+P`(위로 이동), `Ctrl+G`(파일 정보)는 각각 `k`, `:file`로 사용할 수 있습니다.
- 검색어가 소문자뿐이면 대소문자를 무시하고, 대문자가 포함되면 구분해서 검색
- `:Lazy`: 플러그인 관리 화면
- `:checkhealth lazy`: 플러그인 관리자 상태 확인
- 탐색기 `+` / `-`: 폴더 접힘 / 펼침
- 폴더 이름 뒤 `/`, Git 상태는 `[M]`, `[S]`, `[?]` 등으로 표시
- 탐색기에서 `.gitignore`로 제외된 파일과 폴더도 기본으로 표시하며, `Shift+I`로 숨기거나 다시 표시
- `CMakeLists.txt`, `*.cmake`, `*.cmake.in` 파일은 기본적으로 공백 4칸으로 들여쓰기
- 프로젝트의 `.editorconfig`는 언어별 인덴트 기본값보다 우선 적용

특수 아이콘 글꼴은 필요하지 않습니다.

`Ctrl+H`·`Ctrl+G`·`Ctrl+P`는 현재 파일이 속한 Git 저장소의 최상위 폴더를 검색합니다. Git 저장소가 없으면 현재 작업 폴더를 기준으로 저장소를 찾고, 없으면 해당 폴더를 사용합니다. 소문자 검색어는 대소문자를 무시하고, 대문자가 포함되면 구분합니다.

세 검색 모두 숨김 파일과 `.gitignore`로 제외된 파일·폴더를 포함합니다. `.git` 내부와 `.ignore` 또는 `.rgignore`로 제외된 항목은 제외합니다. 현재 작업 폴더에서만 파일명을 검색하려면 `:Telescope find_files`를 사용합니다.

## Git 변경 확인

Git이 추적하는 파일을 열면 [gitsigns.nvim](https://github.com/lewis6991/gitsigns.nvim)이 줄 번호 왼쪽에 변경 사항을 표시합니다. `+`는 추가, `~`는 수정, `_`는 해당 줄 아래에서 삭제, `^`는 해당 줄 위에서 삭제를 뜻합니다. 수정과 삭제가 한 기호로 표시될 때는 `~_`가 보입니다.

Git 변경과 LSP 진단은 고정된 한 칸을 공유합니다. 같은 줄에 둘 다 있으면 진단 기호를 우선 표시합니다. Git 기호가 가려진 줄에서도 `gh`로 변경 내용을 확인할 수 있습니다.

저장 전 편집 내용도 Git 인덱스와 비교합니다. 이미 스테이징한 변경은 옅은 색으로 표시합니다. Neovim 0.11 지원과 스테이징한 변경의 미리보기 번호 수정을 모두 포함하는 버전으로 플러그인을 고정했습니다.

| 일반 모드 키 | 동작 |
| --- | --- |
| `[c` / `]c` | 현재 파일에서 이전 / 다음 변경 영역으로 이동. 스테이징한 변경도 포함 |
| `gh` | 커서가 있는 변경 영역의 전후 내용을 팝업으로 확인 |
| `gb` | 현재 줄을 마지막으로 변경한 커밋의 해시·작성자·시각·제목 확인. 아직 커밋하지 않은 줄은 미커밋으로 표시 |

비교 창(`diff`)에서는 `[c`와 `]c`가 기존처럼 창 사이의 차이로 이동합니다. Git 단축키가 적용된 파일에서 기존 `gh`의 문자 단위 선택 모드는 `v` 다음 `Ctrl+G`로 시작할 수 있습니다.

## Codex

Codex 입력창에서 `Shift+Enter` 또는 `Ctrl+J`로 줄을 바꾸고 `Enter`로 전송합니다. 터미널에서 `Shift+Enter`를 일반 `Enter`와 구분하지 못하면 `Ctrl+J`를 사용합니다.

`F5`를 누르면 Neovim을 시작한 폴더에서 Codex CLI가 실행됩니다. 플로팅 창은 편집 창 배치를 유지하면서 화면 중앙에 표시되며, 화면 크기가 바뀌면 너비와 높이를 각각 화면의 85%로 조정합니다. 이후 `:cd`로 폴더를 바꿔도 시작 위치는 유지됩니다. 창을 숨겼다가 다시 열면 같은 대화가 이어집니다. 이전 대화를 선택하려면 실행 전에는 `:CodexResume`을, 실행 중에는 Codex 입력창에서 `/resume`을 사용합니다.

`F6`은 파일 경로를, Visual 모드에서는 `src/main.cpp:12-30`처럼 선택한 줄 범위까지 입력합니다. 저장 전 변경이 있는 파일에서는 Visual 모드로 선택한 텍스트도 함께 넣습니다. 내용을 확인하고 질문을 추가한 뒤 Enter로 제출합니다.

Codex 입력 상태에서 마우스 휠이나 `PageUp`·`PageDown`으로 이전 대화를 스크롤할 수 있습니다.

코드 창으로 돌아오거나 커서가 잠시 멈추면 디스크 변경을 확인합니다. 저장하지 않은 편집 내용이 있는 버퍼는 자동으로 덮어쓰지 않습니다.

## 플로팅 터미널

`F4`와 `F5`를 번갈아 누르면 일반 터미널과 Codex 사이를 전환합니다. 두 세션은 유지되며 한 번에 한 창만 표시됩니다. 현재 창의 단축키를 다시 누르면 편집 창으로 돌아갑니다.

`F4`를 누르면 화면 중앙에 가로·세로 85% 크기의 일반 터미널 창을 열고 바로 입력할 수 있습니다. 다시 누르면 창을 숨기며, 실행 중인 셸과 프로그램은 유지됩니다. 이후 `F4`로 같은 세션을 다시 표시합니다. 셸을 `exit`로 종료하면 해당 세션은 끝나며, 다음에 터미널을 열 때 새 세션을 시작합니다.

`F4` 터미널과 `F5` Codex 창은 Neovim을 실행한 터미널의 기본 글자색과 배경색, ANSI 16색을 사용합니다. 셸 프롬프트는 셸에 설정한 테마를 따르며 편집 창은 Gruvbox를 유지합니다.

Neovim 0.14 이상에서 `sh`를 사용할 수 있으면 새 세션을 열 때 터미널의 기본색을 조회해 Codex에 전달합니다. Codex는 이 색을 기준으로 입력창 색을 정합니다. 색상을 조회할 수 없는 환경에서는 Codex의 기본 동작을 따릅니다.

터미널은 현재 작업 폴더에서 시작하며 Neovim의 `shell` 옵션을 사용합니다. 셸은 `:set shell?`, 작업 폴더는 `:pwd`로 확인합니다. Windows에서는 설정된 PowerShell 등의 셸을, Ubuntu에서는 해당 환경의 셸을 사용합니다. 이미 숨긴 터미널의 작업 폴더와 환경은 그대로 유지합니다.

창 크기는 화면 크기에 맞춰 자동으로 조정됩니다. 터미널을 표시한 채 코드 창으로 이동하려면 `Ctrl+\` 다음 `Ctrl+N`으로 일반 모드에 들어간 뒤 기존 `Space` 키를 누릅니다. 터미널 창으로 돌아와 `i`를 누르면 다시 명령을 입력할 수 있습니다. 코드 창의 줄 번호는 유지하고 터미널 창의 줄 번호는 표시하지 않습니다.

## 자동완성·언어 지원

코드 파일을 처음 열면 Mason이 아래 언어 서버 중 사용 가능한 항목을 자동 설치하고 Neovim 내장 LSP에 연결합니다. 첫 설치가 끝날 때까지 시간이 걸릴 수 있으며 `:Mason`에서 진행 상태를 확인합니다. 설치된 서버는 각 컴퓨터의 Neovim 데이터 경로 아래 `mason` 폴더에 저장됩니다.

| 언어 | 언어 서버 |
| --- | --- |
| C/C++ | clangd |
| C# (선택) | csharp-ls 0.24.0 (.NET 10 SDK가 있을 때만 활성화) |
| Python | Pyright |
| JavaScript/TypeScript, JSX/TSX | TypeScript Language Server |
| HTML | HTML Language Server |
| CSS/SCSS/Less | CSS Language Server |
| JSON/JSONC | JSON Language Server |
| XML/XSD | LemMinX |
| Lua | Lua Language Server |

서버 목록과 설정은 `lua/config/lsp_servers.lua`에서 관리합니다. C# 서버는 .NET 10과 호환되는 버전으로 고정하며, 다른 서버는 첫 설치 시 Mason 레지스트리 버전을 사용합니다. `lazy-lock.json`은 Neovim 플러그인 버전을 기록하며 언어 서버 버전은 기록하지 않습니다.

Neovim은 `dotnet --list-sdks`로 .NET 10 SDK를 확인합니다. 없으면 C# 서버를 자동 설치·활성화 목록에서 제외하며, C# 서버가 이미 설치되어 있어도 실행하지 않습니다. 다른 언어의 LSP와 기본 편집·단어 완성 기능은 유지합니다. SDK를 추가한 뒤에는 Neovim을 다시 실행하면 C# 지원이 활성화됩니다.

Blink는 LSP·파일 경로·스니펫·열린 문서의 단어를 완성 후보로 제공합니다. 표시에는 특수 아이콘 글꼴을 사용하지 않으며, 별도 Rust 설치가 필요 없는 Lua 검색기를 사용합니다. OMG/CORBA IDL과 CSV/TSV에는 전용 언어 서버를 연결하지 않았으므로 문서 단어·경로 완성을 사용합니다. 이 파일들에 의미 분석에 기반한 진단·정의 이동·이름 변경은 제공하지 않습니다.

입력 모드:

| 키 | 동작 |
| --- | --- |
| `Ctrl+Space` | 완성 후보 표시·설명 창 열기 |
| `Ctrl+J` / `Ctrl+K`, 아래 / 위 방향키 | 다음 / 이전 후보 선택 |
| `Ctrl+Y` | 선택한 후보 확정 |
| `Ctrl+E` | 완성 창 닫기 |
| `Tab` / `Shift+Tab` | 스니펫 내부에서는 다음 / 이전 입력 위치로 이동 |

`Enter`는 줄바꿈으로, 스니펫 밖의 `Tab`은 기존 인덴트 입력으로 사용합니다. 자동완성 후보를 이동하기만 해서는 본문을 변경하지 않습니다.

LSP가 연결된 편집 창의 일반 모드:

| 키 | 동작 |
| --- | --- |
| `gd` / `gD` | 정의 / 선언으로 이동 |
| `grr` / `gri` | 참조 찾기 / 구현으로 이동 |
| `grn` | 변수·함수 등의 이름과 관련 사용처 변경 |
| `gra` | 사용 가능한 코드 수정 동작 표시 |
| `K` | 커서 아래 항목의 설명 표시 |
| `gl` | 현재 줄의 진단 내용 표시 |
| `[d` / `]d` | 이전 / 다음 진단으로 이동 |

각 서버가 지원하는 기능만 사용할 수 있습니다. 진단은 밑줄과 왼쪽의 `E`·`W`·`I`·`H`로 표시하며, 표시 영역의 너비를 고정해 본문이 좌우로 움직이지 않도록 합니다. 줄 옆의 긴 진단 문구와 추가 진단 줄은 표시하지 않습니다.

일반 모드에서 진단이 있는 줄에 커서를 약 0.5초 멈추면 상세 내용을 커서 아래쪽 팝업으로 표시합니다. 커서를 움직이거나 입력 모드로 들어가면 자동 팝업을 닫으며, `gl`로도 현재 줄의 진단 내용을 열 수 있습니다. F2·Space·Ctrl+H 키맵은 유지합니다.

C/C++의 프로젝트 헤더·매크로·빌드 옵션을 정확히 분석하려면 `compile_commands.json`이나 `.clangd` 설정을 준비합니다. C#은 `.sln`·`.slnx`·`.csproj`가 있는 프로젝트를 열어 사용합니다. LSP 상태는 `:LspInfo`, 설치 도구 상태는 `:checkhealth mason`으로 확인합니다. [Neovim LSP 설정 안내](https://github.com/neovim/nvim-lspconfig#quickstart), [Blink 사용 안내](https://cmp.saghen.dev/configuration/keymap)

## 다른 컴퓨터와 동기화

설정과 플러그인 버전 변경을 함께 커밋합니다. 다른 컴퓨터에서는 저장소를 갱신한 뒤 기록된 플러그인 버전으로 복원합니다.

```text
git pull
nvim
:Lazy restore
```

복원 후 Neovim을 다시 실행합니다. 플러그인을 업데이트할 때는 `:Lazy update`를 실행하고, 변경된 `lazy-lock.json`도 함께 커밋합니다.

