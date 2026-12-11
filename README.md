# Neovim 설정

Windows와 Ubuntu에서 같은 설정 저장소를 사용하는 구성입니다. 설정을 기본 경로에 클론한 뒤 Neovim을 실행하면 lazy.nvim과 플러그인이 자동 설치됩니다. 플러그인과 캐시는 각 컴퓨터의 Neovim 데이터 경로에 저장됩니다.

## 필요한 프로그램

- Neovim 0.11.3 이상, LuaJIT 빌드
- Git 2.19 이상
- ripgrep (`rg`): 프로젝트 전체 내용 검색과 파일 검색
- Node.js 22 이상 LTS와 npm 7 이상: Python·JavaScript/TypeScript·HTML/CSS·JSON 언어 서버 실행·설치
- Python 3.10 이상: Python 개발·가상환경·pip
- .NET 10 SDK: C# 언어 서버 실행·설치
- 첫 설치와 플러그인 업데이트 시 인터넷 연결
- 시스템 클립보드를 사용할 경우 아래 OS별 클립보드 도구

Neovim은 [공식 설치 안내](https://github.com/neovim/neovim/blob/master/INSTALL.md)를 참고합니다. `nvim --version`으로 버전을 확인하고, Ubuntu 패키지의 버전이 0.11.3보다 오래되었다면 공식 릴리스를 사용합니다. Telescope는 안정 릴리스인 0.2.x 계열을 사용합니다.

현재 구성은 기본 편집·인덴트·테마·파일 탐색기·프로젝트 검색·자동완성·언어 지원까지입니다. 개발 대상에 맞는 컴파일러·런타임·SDK는 별도로 준비합니다. 저장 시 자동 포맷과 디버깅은 아직 구성하지 않았습니다.

## 의존성 자동 설치

저장소 루트에서 OS에 맞는 스크립트를 실행합니다. Git이 없는 컴퓨터에서는 저장소 ZIP을 받아 설치 스크립트를 먼저 실행할 수 있습니다. 스크립트는 설정 파일을 복사하거나 덮어쓰지 않으며, 필요한 프로그램을 설치한 뒤 확인합니다.

| 항목 | 설치 기준 |
| --- | --- |
| Neovim | 0.11.3 이상 LuaJIT 빌드이면 재사용, 신규 설치는 검증한 0.12.6 |
| Git / ripgrep | Git 2.19 이상, `rg` 실행 파일 |
| Node.js / npm | Node.js 22 이상 LTS와 npm 7 이상이면 재사용, 부족하면 최신 LTS 설치 |
| Python | 3.10 이상이면 재사용, Windows 신규 설치는 3.14, Ubuntu는 배포판 Python·pip·venv |
| .NET | 10.0 SDK가 있으면 재사용, 없으면 .NET 10 SDK 설치 |
| 압축·클립보드 | Windows 기본 PowerShell·curl·tar·clip 확인, Ubuntu에는 curl·tar·gzip·xz·unzip·xclip·wl-clipboard 등 설치 |

프로젝트 빌드용 MSVC·GCC·CMake·Ninja 등은 프로젝트에 맞게 별도로 준비합니다. 플러그인은 Neovim 첫 실행 시 lazy.nvim이, 언어 서버는 코드 파일을 처음 열 때 Mason이 설치합니다.

### Windows 10/11 (64비트)

Windows PowerShell 5.1 이상에서 실행합니다.

```powershell
./scripts/install-windows.ps1
```

실행 정책 때문에 스크립트가 차단될 때만 다음 대체 명령을 사용합니다.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./scripts/install-windows.ps1
```

이 명령의 `ExecutionPolicy Bypass`는 새로 시작한 PowerShell 프로세스에만 적용합니다.

WinGet으로 설치하며 패키지·저장소 약관을 자동 수락합니다. WinGet이 없으면 Microsoft의 `Microsoft.WinGet.Client` 모듈을 현재 사용자 범위에 설치하고 WinGet을 준비합니다. 일부 설치 프로그램은 Windows 관리자 권한 확인 창을 표시할 수 있습니다. [WinGet 설치 안내](https://learn.microsoft.com/windows/package-manager/winget/)

스크립트는 갱신된 PATH로 설치 결과와 버전을 확인합니다. 설치가 끝나면 새 터미널을 열고 `nvim`을 실행합니다.

설치 없이 점검하거나 예정 작업만 표시할 수도 있습니다.

```powershell
./scripts/install-windows.ps1 -Check
./scripts/install-windows.ps1 -WhatIf
```

이 경우에도 실행 정책에 막히면 위 대체 명령 끝에 `-Check` 또는 `-WhatIf`를 추가합니다.

### Ubuntu 22.04 이상 (x86_64 / ARM64)

일반 사용자 계정에서 실행합니다. 시스템 패키지를 설치하는 단계에서만 `sudo`를 사용합니다. 실행 권한을 Git에 기록하므로 클론한 뒤 바로 실행할 수 있습니다.

```bash
./scripts/install-ubuntu.sh
```

파일을 복사하는 과정 등에서 실행 권한이 보존되지 않았다면 한 번만 권한을 부여한 뒤 실행합니다.

```bash
chmod +x ./scripts/install-ubuntu.sh
./scripts/install-ubuntu.sh
```

기본 도구는 APT로 설치합니다. .NET 10 SDK가 현재 APT 저장소에 없으면 Ubuntu .NET backports PPA를 추가합니다. 기존 패키지 제거가 필요한 설치는 중단하도록 구성했습니다. [.NET Ubuntu 설치 안내](https://learn.microsoft.com/dotnet/core/install/linux-ubuntu)

Neovim과 Node.js의 버전이 부족하면 공식 배포본을 SHA256으로 검증한 뒤 `${XDG_DATA_HOME:-$HOME/.local/share}/nvim-deps` 아래에 설치합니다. 실행 링크는 그 안의 `bin` 폴더에 두며 기존 시스템 바이너리는 덮어쓰지 않습니다. [Neovim 0.12.6](https://github.com/neovim/neovim/releases/tag/v0.12.6), [Node.js 배포 안내](https://nodejs.org/en/download)

이 경로를 쓸 때는 `env.sh`를 만들고 `~/.profile`·`~/.bashrc`에 PATH 설정을 읽는 줄을 한 번만 추가합니다. 새 터미널을 열거나, 현재 Bash에서 아래 명령을 실행합니다. 다른 셸을 사용하는 경우에는 해당 셸에서도 이 PATH가 적용되어야 합니다.

```bash
. "${XDG_DATA_HOME:-$HOME/.local/share}/nvim-deps/env.sh"
```

설치 없이 점검·계획 확인:

```bash
./scripts/install-ubuntu.sh --check
./scripts/install-ubuntu.sh --dry-run
```

점검 모드는 프로그램이 누락되었거나 버전이 부족하면 종료 코드 1을 반환합니다. 설치 스크립트는 반복 실행할 수 있으며 이미 충족한 버전은 유지합니다.

### ripgrep 설치

Windows PowerShell:

```powershell
winget install --id BurntSushi.ripgrep.MSVC --exact
```

Ubuntu:

```bash
sudo apt install ripgrep
```

설치 후 새 터미널에서 `rg --version`이 실행되는지 확인합니다. Windows에서 기존 터미널의 PATH가 갱신되지 않았다면 Neovim이 사용자 WinGet 설치 위치에서 ripgrep을 찾아 사용합니다. 사용자 이름이나 버전 경로를 고정하지 않으며, 시스템 PATH도 변경하지 않습니다. Telescope와 의존 플러그인인 plenary.nvim은 첫 실행 시 lazy.nvim이 자동 설치합니다.

### 언어 서버 설치에 필요한 도구

`node --version`, `npm --version`, `dotnet --list-sdks`로 Node.js·npm·.NET 10 SDK를 확인합니다. Windows에서는 PowerShell·Git·tar를 사용할 수 있어야 합니다. Ubuntu에서는 Mason의 다운로드·압축 해제 도구를 준비합니다.

```bash
sudo apt install curl unzip tar gzip
```

Node.js와 .NET SDK는 [Node.js 설치 안내](https://nodejs.org/en/download)와 [.NET 설치 안내](https://learn.microsoft.com/dotnet/core/install/)를 참고합니다. Mason의 전체 설치 조건은 [공식 문서](https://github.com/mason-org/mason.nvim#requirements)에서 확인할 수 있습니다.

## Windows에서 사용

PowerShell에서 `<저장소 URL>`을 실제 Git 저장소 주소로 바꿔 실행합니다. 대상은 기본 설정 경로입니다.

```powershell
$repoUrl = "<저장소 URL>"
git clone $repoUrl (Join-Path $env:LOCALAPPDATA "nvim")
Set-Location (Join-Path $env:LOCALAPPDATA "nvim")
./scripts/install-windows.ps1
```

실행 정책에 막히면 앞의 Windows 의존성 설치 안내에 있는 대체 명령을 사용합니다. 설치가 끝나면 새 터미널을 열고 `nvim`을 실행합니다.

## Ubuntu에서 사용

```bash
repo_url="<저장소 URL>"
git clone "$repo_url" "${XDG_CONFIG_HOME:-$HOME/.config}/nvim"
cd "${XDG_CONFIG_HOME:-$HOME/.config}/nvim"
./scripts/install-ubuntu.sh
# 설치 스크립트가 nvim-deps 경로를 만든 경우 현재 셸에도 적용합니다.
if [ -f "${XDG_DATA_HOME:-$HOME/.local/share}/nvim-deps/env.sh" ]; then
  . "${XDG_DATA_HOME:-$HOME/.local/share}/nvim-deps/env.sh"
fi
nvim
```

실제 설정 위치는 Neovim에서 `:echo stdpath('config')`로 확인할 수 있습니다. `XDG_CONFIG_HOME`이나 `NVIM_APPNAME`을 변경한 환경에서는 해당 설정 위치에 클론합니다.

## 클립보드

`unnamedplus` 설정은 두 OS에서 공통으로 사용하며, Neovim이 사용 가능한 클립보드 도구를 자동 감지합니다.

- Windows: `win32yank.exe`, 또는 Windows의 `clip.exe`와 PowerShell
- Ubuntu Wayland: `sudo apt install wl-clipboard`
- Ubuntu X11: `sudo apt install xclip`

SSH 등 원격 터미널에서는 해당 터미널의 클립보드 전달 방식에 따라 달라집니다. 상태는 `:checkhealth vim.provider`로 확인합니다. [Neovim 공식 클립보드 안내](https://neovim.io/doc/user/provider/#clipboard)

## 파일 구성

```text
init.lua
scripts/install-windows.ps1  Windows 의존성 설치·점검
scripts/install-ubuntu.sh    Ubuntu 의존성 설치·점검
lua/config/options.lua       공통 기본 옵션
lua/config/indent.lua        언어별 인덴트
lua/config/keymaps.lua       공통 키맵
lua/config/terminal.lua      하단 터미널 창·세션 유지
lua/config/lazy.lua          플러그인 관리자 설치·로딩
lua/config/lsp.lua           진단 표시·LSP 키맵·서버 연결
lua/config/lsp_servers.lua   언어 서버 목록·언어별 설정
lua/plugins/gruvbox.lua      gruvbox dark
lua/plugins/nvim-tree.lua    탐색기 표시·F2 키맵
lua/plugins/telescope.lua    프로젝트 검색·Ctrl+H 키맵
lua/plugins/blink.lua        자동완성 표시·입력 키맵
lua/plugins/mason.lua        언어 도구 설치 관리자
lua/plugins/lsp.lua          LSP 관련 플러그인 로딩
lazy-lock.json               설치할 플러그인 버전
```

Git에는 위 설정 파일, `lazy-lock.json`, README와 Git 설정 파일을 포함합니다. 설치된 플러그인, 로그, 스왑, 캐시, 로컬 세션은 포함하지 않습니다. 이 설정은 사용자 이름이나 특정 OS의 절대 경로를 지정하지 않습니다.

## 기본 사용법

- 편집 창에 절대 줄 번호 표시
- 일반 모드 `F2`: 탐색기 열기·닫기
- `F4`: 하단 터미널 열기·숨기기 (일반·입력·터미널 모드)
- 일반 모드 `Space`: 탐색기를 포함한 다음 창으로 이동
- 일반 모드 `Ctrl+H`: 프로젝트 전체 내용 검색. 검색어를 입력하면 일치하는 파일·행을 표시하고, `Enter`로 이동하며 `Esc`로 닫기
- `:Telescope find_files`: 현재 작업 폴더의 파일명 검색
- 검색어가 소문자뿐이면 대소문자를 무시하고, 대문자가 포함되면 구분해서 검색
- `:Lazy`: 플러그인 관리 화면
- `:checkhealth lazy`: 플러그인 관리자 상태 확인
- 탐색기 `+` / `-`: 폴더 접힘 / 펼침
- 폴더 이름 뒤 `/`, Git 상태는 `[M]`, `[S]`, `[?]` 등으로 표시
- 프로젝트의 `.editorconfig`는 언어별 인덴트 기본값보다 우선 적용

특수 아이콘 글꼴은 필요하지 않습니다.

`Ctrl+H`는 현재 파일이 속한 Git 저장소의 최상위 폴더를 검색합니다. Git 저장소가 없으면 현재 작업 폴더를 사용합니다. 숨김 파일도 검색하지만 `.git` 내부와 `.gitignore`로 제외된 파일은 검색하지 않습니다. 소문자 검색어는 대소문자를 무시하고, 대문자가 포함되면 구분합니다.

## 하단 터미널

`F4`를 누르면 코드 아래에 높이 12줄의 터미널 창을 열고 바로 입력할 수 있습니다. 다시 누르면 창을 숨기며, 실행 중인 셸과 프로그램은 유지됩니다. 이후 `F4`로 같은 세션을 다시 표시합니다. 셸을 `exit`로 종료하면 해당 세션은 끝나며, 다음에 터미널을 열 때 새 세션을 시작합니다.

터미널은 현재 작업 폴더에서 시작하며 Neovim의 `shell` 옵션을 사용합니다. 셸은 `:set shell?`, 작업 폴더는 `:pwd`로 확인합니다. Windows에서는 설정된 PowerShell 등의 셸을, Ubuntu에서는 해당 환경의 셸을 사용합니다. 이미 숨긴 터미널의 작업 폴더와 환경은 그대로 유지합니다.

터미널을 표시한 채 코드 창으로 이동하려면 `Ctrl+\` 다음 `Ctrl+N`으로 일반 모드에 들어간 뒤 기존 `Space` 키를 누릅니다. 터미널 창으로 돌아와 `i`를 누르면 다시 명령을 입력할 수 있습니다. 코드 창의 줄 번호는 유지하고 터미널 창의 줄 번호는 표시하지 않습니다.

## 자동완성·언어 지원

코드 파일을 처음 열면 Mason이 아래 언어 서버를 자동 설치하고 Neovim 내장 LSP에 연결합니다. 첫 설치가 끝날 때까지 시간이 걸릴 수 있으며 `:Mason`에서 진행 상태를 확인합니다. 설치된 서버는 각 컴퓨터의 Neovim 데이터 경로 아래 `mason` 폴더에 저장됩니다.

| 언어 | 언어 서버 |
| --- | --- |
| C/C++ | clangd |
| C# | csharp-ls 0.24.0 (.NET 10 SDK) |
| Python | Pyright |
| JavaScript/TypeScript, JSX/TSX | TypeScript Language Server |
| HTML | HTML Language Server |
| CSS/SCSS/Less | CSS Language Server |
| JSON/JSONC | JSON Language Server |
| XML/XSD | LemMinX |
| Lua | Lua Language Server |

서버 목록과 설정은 `lua/config/lsp_servers.lua`에서 관리합니다. C# 서버는 .NET 10과 호환되는 버전으로 고정하며, 다른 서버는 첫 설치 시 Mason 레지스트리 버전을 사용합니다. `lazy-lock.json`은 Neovim 플러그인 버전을 기록하며 언어 서버 버전은 기록하지 않습니다.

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

각 서버가 지원하는 기능만 사용할 수 있습니다. 진단은 `E`·`W`·`I`·`H`와 `*`로 표시하며 F2·Space·Ctrl+H 키맵은 유지합니다.

C/C++의 프로젝트 헤더·매크로·빌드 옵션을 정확히 분석하려면 `compile_commands.json`이나 `.clangd` 설정을 준비합니다. C#은 `.sln`·`.slnx`·`.csproj`가 있는 프로젝트를 열어 사용합니다. LSP 상태는 `:LspInfo`, 설치 도구 상태는 `:checkhealth mason`으로 확인합니다. [Neovim LSP 설정 안내](https://github.com/neovim/nvim-lspconfig#quickstart), [Blink 사용 안내](https://cmp.saghen.dev/configuration/keymap)

## 다른 컴퓨터와 동기화

설정과 플러그인 버전 변경을 함께 커밋합니다. 다른 컴퓨터에서는 저장소를 갱신한 뒤 기록된 플러그인 버전으로 복원합니다.

```text
git pull
nvim
:Lazy restore
```

복원 후 Neovim을 다시 실행합니다. 플러그인을 업데이트할 때는 `:Lazy update`를 실행하고, 변경된 `lazy-lock.json`도 함께 커밋합니다.

