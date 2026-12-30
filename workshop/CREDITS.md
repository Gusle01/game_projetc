# v0.35 1인칭 장비 에셋

## 손과 장갑

[MPFB 2의 인체 메시 및 관절 가중치](https://github.com/makehumancommunity/mpfb2/tree/232321450cb8f1090efb30dd70465c6749dc94d6/src/mpfb/data)는 [MakeHuman CC0 코어 자료](https://static.makehumancommunity.org/mpfb/faq/use_in_closed_source.html)다. 원본 메시의 제작자는 Data Collection AB, Joel Palmius, Jonas Hauquier로 표기되어 있다.

`base.obj`의 성인 오른손에 `weights.game_engine.json`의 손가락 가중치를 적용했다. 손가락을 손잡이에 맞게 구부리고 손목에서 자른 뒤 표면을 세분화하고 두께를 더해 삽, 곡괭이, 드릴에 맞는 장갑 메시 세 개를 만들었다. 곡괭이용 장갑은 타원형 자루를 따라 검지를 높이고 나머지 손가락을 더 안으로 굽혔다. 같은 손 관절 가중치로 삽, 곡괭이, 드릴을 받치는 손과 수레 손잡이를 잡는 손의 장갑 메시 네 개를 추가했다. 손목의 굽힘과 봉제선은 workwear.gdshader에서 처리한다.

## 장비와 재질

[Poly Haven의 CC0 자료](https://polyhaven.com/license)를 Godot 4.4 리소스로 변환했다. 실행 시 네트워크 연결이나 추가 다운로드는 필요 없다.

| 원본 | 제작자 | 적용 |
| --- | --- | --- |
| [Rusted Spade 01](https://polyhaven.com/a/rusted_spade_01) | Blemonade | 나무 삽과 강철 삽의 메시, 색상, 노멀, 주변광 차폐·거칠기·금속성 지도 |
| [Brown Leather](https://polyhaven.com/a/brown_leather) | Rob Tuytel | 장갑과 손목 보호대의 가죽 재질 |
| [Rusty Painted Metal](https://polyhaven.com/a/rusty_painted_metal) | Amal Kumar | 드릴 모터 도장, 강화 금속과 가공실 설비의 표면 |
| [Denim Fabric](https://polyhaven.com/a/denim_fabric) | Rob Tuytel | 작업복 소매의 1K 색상, OpenGL 노멀, 주변광 차폐·거칠기·금속성 지도 |

삽의 1K glTF를 1인칭 도구의 손잡이 원점과 강화 부품 위치에 맞추고 날과 자루로 나눴다. 두 종류의 삽은 마감과 보강재가 다르다. 드릴 본체, 모터 통풍구, 볼트, 나선형 날은 equipment.gd에서 생성한다.
