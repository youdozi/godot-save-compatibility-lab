# Godot 저장 파일 호환성 실습

[v1.0.0 실습 ZIP 무료 다운로드](https://github.com/youdozi/godot-save-compatibility-lab/releases/download/v1.0.0/godot-save-lab.zip) · [SHA-256 체크섬](https://github.com/youdozi/godot-save-compatibility-lab/releases/download/v1.0.0/godot-save-lab.zip.sha256)

1. GitHub에서 실습 ZIP을 다운로드해 새 폴더에 풉니다. Godot 프로젝트 관리자에서 **가져오기**를 눌러 압축을 푼 폴더의 `godot-save-lab/project.godot`을 선택하고 에디터를 엽니다.
2. **F5** 또는 에디터 상단의 **프로젝트 실행(▶)**을 누릅니다. 실습 화면에서 **4개 사례 검사**를 누르면 각 입력과 기대값, 실제값이 표시됩니다.
3. **4/4 통과**를 확인한 뒤 **다시 검사**를 누릅니다. 회차가 늘어나며 새 임시 폴더에서도 같은 결과가 나옵니다. 화면 아래로 스크롤하면 이번 회차의 임시 폴더 경로를 볼 수 있습니다.

| 입력 | 기대값 |
| --- | --- |
| `save-v1.json` | `OK`. v2의 `progress`에 레벨 7과 경험치 420을 기록하고 v1 원본 바이트를 보존합니다. |
| `truncated.json` | `INVALID_JSON`. 경험치 값 중간에서 잘린 입력입니다. |
| `malformed.json` | `INVALID_JSON`. 레벨 값에 JSON 문법에 없는 `@`를 넣은 입력입니다. |
| `save-v3.json` | `FUTURE_VERSION`. 버전 3을 거부합니다. |

각 실패 사례는 같은 입력을 두 번 검사합니다. 출력 파일이 없는 경로에서는 파일이 생기지 않아야 합니다. 기존 v2를 준비한 경로에서는 해당 파일의 바이트가 그대로여야 합니다. 두 검사 직후마다 입력 원본의 바이트도 비교합니다.

합성 입력은 `fixtures/`에서 읽습니다. `converted-v2.json`과 비교용 기존 v2 파일은 운영체제의 임시 디렉터리 안에 만든 회차별 `godot-save-compatibility*` 폴더에 남겨 직접 열어 볼 수 있습니다. 확인이 끝나면 화면에 나온 해당 임시 폴더를 삭제해도 됩니다.

검증 환경은 macOS 26.3.1 (25D2128), Apple Silicon (arm64), Godot `4.7.2.stable.official.ed1daf0bf`입니다. 아래 명령은 압축을 푼 폴더에서 실행합니다. ZIP과 체크섬 파일을 다운로드한 폴더에서는 `shasum -a 256 -c godot-save-lab.zip.sha256`으로 ZIP을 확인할 수 있습니다.

설치된 Godot 실행 파일 경로에 맞춰 아래 `godot`을 바꾸면 화면 없이도 검사할 수 있습니다. 두 회차가 모두 통과하면 종료 상태가 0입니다.

```sh
godot --headless --path godot-save-lab --editor --import
godot --headless --path godot-save-lab -- --verify
```
