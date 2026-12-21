# v0.32 환경 에셋

[Poly Haven의 CC0 에셋](https://polyhaven.com/license)을 Godot 4.4 리소스로 변환했다. 게임을 실행할 때 추가 다운로드가 필요 없다.

| 원본 | 제작자 | 적용 |
| --- | --- | --- |
| [Rock Moss Set 01](https://polyhaven.com/a/rock_moss_set_01) | Kless Gyzen | 이끼 바위 6종 |
| [Fern 02](https://polyhaven.com/a/fern_02) | Rob Tuytel, Rico Cilliers | 양치식물 4종 |
| [Forest Floor](https://polyhaven.com/a/forest_floor) | eye-candy.xyz | 지상 토양 및 낙엽 |
| [Rock Face](https://polyhaven.com/a/rock_face) | Greg Zaal, Dario Barresi | 갱도 암벽 |
| [Weathered Brown Planks](https://polyhaven.com/a/weathered_brown_planks) | Dimitrios Savva, Rico Cilliers | 상점, 마루 및 주택 목재 |
| [Roof Slates 02](https://polyhaven.com/a/roof_slates_02) | Rob Tuytel | 주택 및 상점 지붕 |

모델은 1K glTF의 메시와 재질을 MeshLibrary에 저장했다. 양치식물은 별도 알파 지도를 합쳤다. 지표와 암벽은 1K 색상 텍스처와 표면 텍스처를 사용한다. 표면 데이터의 RG 채널은 OpenGL 노멀 XY, B는 주변광 차폐, A는 거칠기다. 건축 재질은 512px 색상, 노멀, ORM 텍스처로 구성한다.

침엽수의 줄기와 가지는 게임에서 직접 생성한다. 생성 코드는 woodland.gd와 spruce.gdshader에 있다.

## v0.37 마을 외곽 · Godot Asset Store

| 출처 | 사용 범위 | 이용 조건 |
| --- | --- | --- |
| [EZ-Tree For Godot](https://store.godotengine.org/asset/leomclaughlin4/ez-tree-godot-port/) · 다운로드 5633 | ambientCG의 나무껍질 색상, 노멀, 거칠기 지도 3장만 사용. 원본 512×1024를 256×512로 축소하고 밉맵을 포함해 `pine_bark.res`로 저장 | [CC0](https://creativecommons.org/publicdomain/zero/1.0/). 스토어에 AI 보조가 표시된 애드온 코드와 문서는 포함하지 않음 |
| [Rocks and Stones – Sample Pack](https://store.godotengine.org/asset/renard-noir/rocks-and-stones-sample-pack/) · v1.0 · 다운로드 6802 | Renard Noir의 바위 5종을 메시만 추출해 `outcrop.res`에 저장. 표면은 기존 Poly Haven Rock Face와 자체 셰이더 사용 | [MIT 원문 및 저작권 고지](RenardNoir-LICENSE.txt). 게임 내보내기에도 포함되도록 MeshLibrary의 license 메타데이터에 원문을 저장 |

두 리소스는 Godot 4.4.1에서 변환했다. 원본 ZIP, 외부 플러그인, 온라인 연결 없이 실행할 수 있다. 원본 파일의 SHA-256은 다음과 같다.

- EZ-Tree For Godot · `8d165091778eac55f3607cdcd0cbb94a26f627d159d2e3afbe5cab6cca6cf16e`
- Rocks and Stones · `cafd2cd51645755be318e8546cec9ee8f9a8203e4dbc5defe3ff58e7215cf8f6`

## v0.37 자갈 흙길과 외곽 지형

- [Gravelly Sand](https://polyhaven.com/a/gravelly_sand) · Dario Barresi, Poly Haven · [CC0](https://polyhaven.com/license). 1K Diffuse, nor_gl, arm 원본의 체크섬을 확인하고 색상과 표면 지도 두 장으로 변환했다. 기존 Forest Floor와 같은 채널 배치를 사용한다.
- 풀 포기, 외곽 구릉과 산맥, 중거리 침엽수는 meadow.gd와 highlands.gd에서 자체 생성한다. 산비탈에는 기존 Forest Floor와 Rock Face를 사용한다.
