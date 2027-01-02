# v0.34 주민과 건축 부품

## 주민

[MakeHuman의 코어 그래픽 자료](https://static.makehumancommunity.org/mpfb/faq/use_in_closed_source.html)는 CC0로 제공된다. 프로젝트에는 변환한 그래픽 리소스가 들어 있다. MakeHuman 또는 MPFB 실행 파일이나 플러그인 코드는 포함하지 않는다.

- [MPFB 2 원본](https://github.com/makehumancommunity/mpfb2/tree/232321450cb8f1090efb30dd70465c6749dc94d6/src/mpfb/data)의 `3dobjs/base.obj`, `targets/macrodetails`의 성인 체형, `rigs/standard/weights.game_engine.json`을 사용했다. 원본 모델에는 Data Collection AB, Joel Palmius, Jonas Hauquier가 표기되어 있다.
- [MakeHuman 시스템 에셋](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html)에서 피부, 모발, 눈썹, 눈, 옷, 신발을 가져왔다. 공통 부품은 eyebrow001, low-poly, brown_eye, shoes01이다.
- 각 체형에 의상을 맞추고 가려지는 신체 부위를 제거했다. 피부 지도는 보이는 표면의 UV 영역에 여백을 두고 남겼다. 메시당 여섯 개의 표면에 11개 관절과 정점당 최대 네 개의 가중치를 적용했다. 턱, 눈꺼풀, 눈썹용 가중치와 동작은 게임에 맞게 제작했다.

| 주민 모델 | 피부 | 모발 | 의상 |
| --- | --- | --- | --- |
| resident0 | middleage_caucasian_male | short02 | male_casualsuit02 |
| resident1 | young_asian_female | ponytail01 | male_worksuit01 |
| resident2 | young_caucasian_female | braid01 | female_casualsuit02 |
| resident3 | old_asian_male | short01 | male_casualsuit02 |
| resident4 | middleage_african_male | short02 | male_worksuit01 |
| resident5 | middleage_asian_male | short02 | male_worksuit01 |
| resident6 | young_african_female | ponytail01 | female_casualsuit02 |
| resident7 | young_caucasian_male | short02 | male_worksuit01 |

## 건축 부품

[Poly Haven CC0](https://polyhaven.com/license) 자료의 glTF 모델을 Godot MeshLibrary로 변환했다. 실내 진열장, 전등, 창문 텍스처는 512px로 줄였다.

| 모델 | 제작자 | 적용 |
| --- | --- | --- |
| [Large Castle Door](https://polyhaven.com/a/large_castle_door) | Tina | 공방과 집 내부의 문틀과 양쪽 문짝 |
| [Modular Factory Facade](https://polyhaven.com/a/modular_factory_facade) | James Ray Cock | 공방의 window_centered_medium_02 모듈 |
| [Industrial Wall Lamp](https://polyhaven.com/a/industrial_wall_lamp) | Kuutti Siitonen | 공방 벽등 |
| [Hanging Industrial Lamp](https://polyhaven.com/a/hanging_industrial_lamp) | Kuutti Siitonen | 상점과 집의 펜던트 조명 |
| [Wooden Display Shelves 01](https://polyhaven.com/a/wooden_display_shelves_01) | James Ray Cock | 판매대 뒤 진열장과 서랍 |

## v0.37 상점 거리와 광부의 집

[Godot Asset Store의 Medieval Village MegaKit](https://store.godotengine.org/asset/quaternius/medieval-village-megakit/) · Quaternius · Standard 1.0 무료판(다운로드 142) · [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)

- glTF 원본에서 벽체·모서리·출입문 테두리, 창문·덧문, 지붕·굴뚝, 발코니, 덩굴, 상자, 수레 등 23개 모듈을 추려 Godot 4.4.1 MeshLibrary인 `merchant_row.res`에 저장했다. 지붕과 목재, 석재 텍스처는 최대 512px, 나머지는 최대 256px로 변환했다. 재질을 공유하고 간판·차양·덧문의 배색은 가게별로 조정했다.
- `village_kit.gd`에서 신규 부품과 기존 Poly Haven의 문, 조명, 목재, 슬레이트를 조합한다. 차양은 직접 생성한다. 원본 ZIP과 추가 플러그인은 실행에 필요 없다.
- 원본 ZIP SHA-256 · `e60dea67c10f30dccccfbff92a7933f5ea5cfe99be0e2a0fa5118cceabeec5c4`
