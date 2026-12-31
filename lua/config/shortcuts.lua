local M = {}

local shortcuts = {
  "설정   F1                 단축키 검색 (일반·입력)",
  "설정   F2                 파일 탐색기 열기·닫기",
  "설정   F3                 현재 파일 심볼 검색 (LSP)",
  "설정   F4 / F5            터미널 / Codex 전환 (일반·입력·터미널)",
  "설정   F6                 Codex에 파일 경로·선택 범위 추가",
  "설정   F7                 모든 버퍼의 오류·경고 목록",
  "설정   F8                 열린 버퍼 전환",
  "설정   Ctrl+P             프로젝트 파일명 검색",
  "설정   Ctrl+H             프로젝트 내용 검색",
  "설정   Ctrl+G             커서 아래 단어를 프로젝트에서 검색",
  "설정   Esc                검색 강조 해제",
  "설정   Space              다음 창으로 이동",
  "설정   Ctrl+J / Ctrl+K    현재 줄·선택한 줄 아래로 / 위로 이동",
  "Git    [c / ]c            이전 / 다음 변경 영역으로 이동",
  "Git    gh                 현재 변경 영역 미리보기",
  "Git    gb                 현재 줄의 마지막 커밋 정보 조회",
  "LSP    gd / gD            정의 / 선언으로 이동",
  "LSP    grr / gri          참조 찾기 / 구현으로 이동",
  "LSP    grn / gra          이름 변경 / 코드 수정 동작",
  "LSP    K / gl             문서 / 현재 줄 진단 표시",
  "기본   [d / ]d            이전 / 다음 진단으로 이동",
  "탐색기 m / gm             이름 변경·이동 / 북마크 전환",
  "탐색기 V → j 또는 k → m   여러 항목 선택 후 이동",
  "완성   Ctrl+Space         자동완성 후보·설명 표시",
  "완성   Ctrl+J / Ctrl+K    다음 / 이전 후보 선택",
  "완성   Ctrl+Y / Ctrl+E    후보 확정 / 완성 창 닫기",
  "완성   Tab / Shift+Tab    스니펫 다음 / 이전 입력 위치",
  "Codex  Shift+Enter        줄바꿈 (Ctrl+J도 가능)",
  "기본   h j k l            왼쪽·아래·위·오른쪽 이동",
  "기본   w / b / e          다음 단어 / 이전 단어 / 단어 끝",
  "기본   0 / ^ / $          줄 시작 / 첫 글자 / 줄 끝",
  "기본   gg / G             파일 처음 / 끝으로 이동",
  "기본   Ctrl+F / Ctrl+B    한 화면 아래로 / 위로 이동",
  "기본   Ctrl+D / Ctrl+U    반 화면 아래로 / 위로 이동",
  "기본   Ctrl+O / Ctrl+I    이전 / 다음 점프 위치",
  "기본   i / a              커서 앞 / 뒤에서 입력",
  "기본   o / O              아래 / 위에 새 줄 추가",
  "기본   v / V / Ctrl+V     문자 / 줄 / 블록 선택",
  "기본   yy / dd            현재 줄 복사 / 잘라내기",
  "기본   p / P              뒤 / 앞에 붙여넣기",
  "기본   u / Ctrl+R         실행 취소 / 다시 실행",
  "기본   .                  마지막 변경 반복",
  "기본   / 또는 ?           앞으로 / 뒤로 검색",
  "기본   n / N              같은 방향 / 반대 방향으로 다시 검색",
  "기본   :sp / :vsp         상하 / 좌우 창 분할",
  "기본   :w / :q / :wq      저장 / 닫기 / 저장 후 닫기",
  "기본   :help index        Neovim 기본 키 전체 목록",
}

function M.show()
  local actions = require("telescope.actions")
  local opts = require("telescope.themes").get_dropdown({
    prompt_title = "단축키 검색  ·  Esc 닫기",
    layout_config = { height = 0.85 },
    previewer = false,
  })

  require("telescope.pickers").new(opts, {
    finder = require("telescope.finders").new_table({ results = shortcuts }),
    sorter = require("telescope.config").values.generic_sorter(opts),
    attach_mappings = function(_, map)
      require("telescope.actions.set").select:replace(function(buf)
        actions.close(buf)
      end)
      map({ "i", "n" }, "<F1>", actions.close)
      return true
    end,
  }):find()
end

return M
