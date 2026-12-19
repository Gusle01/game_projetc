# 광부 시뮬레이터 · Unity 실험판 0.1

Godot v0.31을 보존하면서 Unity 6에서 자유 굴착과 지상 거래를 시험하는 프로젝트입니다. 이 버전은 한 번의 탐험에 집중합니다. 종료하면 채굴한 지형과 가방이 초기화됩니다. Godot 저장 파일은 읽거나 수정하지 않습니다.

## 시작하기

- **macOS**에서 [PlayMac.command](PlayMac.command)를 실행합니다. 앱이 없으면 Unity 6000.3.31f1로 빌드합니다. 코드를 변경한 후에는 아래 빌드 명령으로 앱을 갱신하세요. 직접 편집하려면 Unity 라이선스를 활성화한 뒤 [PlayUnity.command](PlayUnity.command)를 실행하고 에디터 상단의 ▶ 버튼을 누릅니다.
- **Windows**에서는 Unity Hub로 Unity 6000.3.31f1을 설치한 뒤 `Unity/MinerSimulator` 폴더를 프로젝트로 추가합니다. [Mine.unity](MinerSimulator/Assets/Scenes/Mine.unity)를 열고 ▶ 버튼을 누릅니다.
- 렌더링에 URP 17.3.0을 사용합니다. 첫 실행 시 패키지를 준비하므로 인터넷 연결이 필요할 수 있습니다. 숲, 광산과 도구는 플레이를 시작할 때 생성합니다. 편집 모드에서 빈 하늘만 보이는 것은 정상입니다.

![광물 조준과 줍기 안내](preview.png)

## 첫 번째 탐험

1. 정면의 나무 기둥 사이 바닥을 향해 마우스 왼쪽 버튼을 누릅니다. 첫 광맥은 기둥 중앙 아래 7개 층에 있습니다. 최대 깊이는 18m입니다.
2. 흙 속에서 드러난 광물을 더 파면 광물이 떨어집니다. 떨어진 물건을 겨냥한 뒤 **F**를 누릅니다. 가방은 10개까지 담을 수 있습니다.
3. 지하로 내려갈 때는 위로 열린 길을 확보하세요. 바닥에 선 뒤 **G**로 사다리를 설치하고 **Space**를 길게 누릅니다. 지상에 닿으면 옆으로 이동합니다. 이 실험판은 사다리 비용이 없습니다.
4. 화면 위의 화살표를 따라 지상 매입소로 가서 **E**로 판매합니다. **U**로 삽을 두 번 개량할 수 있습니다. 비용은 각각 220원과 650원이며, 채굴 범위가 넓어지고 다음 타격까지 필요한 시간이 짧아집니다.

**WASD**로 이동하고 마우스로 시야를 돌립니다. **Space**는 점프, **L**은 헤드랜턴, **Esc**는 일시정지입니다. 판매 단가는 구리 50원, 수정 90원, 금 225원입니다.

## 개발 검증

저장소 루트에서 다음 명령을 실행할 수 있습니다. Unity 배치 명령을 실행하려면 같은 프로젝트를 연 에디터를 먼저 닫으세요.

```sh
dotnet run --project Unity/MinerSimulator/Tests/Checks.csproj -c Release
Unity/PlayUnity.command --check
Unity/PlayUnity.command --build
"Unity/MinerSimulator/Builds/MinerSimulator.app/Contents/MacOS/Miner Simulator" --mine-check
```

- 순수 C# 테스트는 .NET 7 SDK를 사용합니다. 갱도 경계, 지형 부분 갱신과 전체 재생성의 일치, 중복 채굴, 가방과 거래 한도를 검사합니다.
- 에디터에서 **Mine → Validate prototype**으로 현재 씬, 카메라, URP와 재질 참조를 확인할 수 있습니다.
- `--mine-check`는 독립 실행 앱의 첫 채굴과 줍기, 사다리 설치와 상승, 판매를 자동으로 시험하고 종료합니다. 화면 캡처 경로와 결과를 플레이어 로그에 기록합니다.
- 앱과 Unity 에디터는 Git에 포함하지 않습니다. Windows 빌드는 Windows 에디터의 Build Profiles에서 별도로 생성합니다.

## 범위와 출처

게임플레이와 지형은 이 프로젝트의 C# 구현입니다. Unity 공식 [URP 기본 템플릿 17.1.0](https://packages.unity.com/com.unity.template.urp-blank)에서 프로젝트 설정, 렌더링 설정과 기본 씬을 가져와 수정했습니다. [Unity Companion License](MinerSimulator/UnityTemplateLicense.md)를 참고하세요.

기존 도감, 장비 강화 확률, NPC, 다국어, 저장과 심층 이벤트는 Godot 버전에서 이용할 수 있습니다.
