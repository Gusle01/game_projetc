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
