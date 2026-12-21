# Toolbox 3D 에셋 교체 가이드 (v1.4.0)

Paw Drift! 은 맵·카트·배경을 **코드로만** 생성합니다. 하지만 Roblox Studio **Toolbox**(크리에이터 스토어)에서 받은 무료 3D 모델(`MeshPart` 포함)을 코드 수정 없이 끼워 넣을 수 있도록 **교체 슬롯(CustomAssets 훅)** 을 준비해 두었습니다.

서버가 시작될 때 `WorldBuilder` → `KartBuilder` / `SceneryBuilder` 가 아래 폴더를 먼저 확인합니다.

```
ServerStorage
└── CustomAssets          ← 교체 슬롯 (WorldBuilder 가 자동으로 만들어 둡니다)
    ├── Kart_Blue          ← Model
    ├── Kart_Red
    ├── Tree_Round
    ├── Tree_Blossom
    ├── Tree_Pine
    ├── Bush
    ├── Flower
    ├── Grandstand_Main
    └── Grandstand_Infield
```

- 슬롯 이름과 **정확히 같은 이름**의 `Model` 이 있으면 → 기본 파츠 대신 그 모델을 **복제해서** 사용합니다.
- 없으면 → 지금의 기본 파츠 모델을 그대로 만듭니다. (일부 슬롯만 바꿔도 나머지는 정상 동작)

---

## 1. 먼저 꼭 확인할 것 (저작권·라이선스)

- 크리에이터 스토어 에셋의 **라이선스(무료·상업적 사용 허용 여부)** 를 확인하세요. 유료/제한 에셋을 무단으로 쓰면 게시가 중단될 수 있습니다.
- **기존 캐릭터·브랜드·타 게임 IP 모델은 금지**입니다. 유명 캐릭터 인형·동물 캐릭터·기존 카트 레이싱 게임의 차량/캐릭터/로고처럼 알아볼 수 있는 제3자 IP 는 쓰지 마세요. Paw Drift! 의 오리지널 마스코트(고양이·곰돌이·치와와)와 간판 문구(`PAW DRIFT!`, `TURBO!`, `BOOST!`, `DRIFT!`, `N2O!`)를 유지하세요.
- Toolbox 검색 시 `Free` / `Creator Store` / 상업적 이용 가능 필터를 켜고, 가급적 단순한 로우폴리 모델을 고르세요(모바일 FPS 보호).

---

## 2. 슬롯 표

| 슬롯 이름 (`ServerStorage.CustomAssets` 하위 Model) | 교체 대상 | 필수 구조 | 권장 크기(스터드) | 코드가 자동으로 하는 일 |
| --- | --- | --- | --- | --- |
| `Kart_Blue`, `Kart_Red` | 플레이어 카트 | `BasePart` 이름 **`Chassis`**, `VehicleSeat` 이름 **`Seat`** | Chassis 약 `4.8 × 1.3 × 8`, Seat은 그 위 | 복제 → 모든 파츠 Anchored=false, Chassis만 CanCollide=true → 나머지 파츠를 Chassis에 `WeldConstraint` → `LinearVelocity`/`AngularVelocity` 부착 → Seat의 `HeadsUpDisplay=false`, `MaxSpeed/Torque/TurnSpeed=0` → 그리드 위치로 `PivotTo`(정면 +X) → 배기 불꽃 이미터 부착 |
| `Tree_Round`, `Tree_Blossom`, `Tree_Pine` | 활엽수·벚꽃·소나무 (총 50그루, 변형별 랜덤) | `Model` (피벗 = 나무 밑동 지면) | 높이 6~10 | 복제 → 모든 `BasePart` Anchored=true, CanCollide=false → 밑동 지점에 배치 |
| `Bush` | 덤불 (40개) | `Model` (피벗 = 지면) | 지름 2~4, 높이 1.5~2.5 | 위와 동일 |
| `Flower` | 꽃밭 (22개) | `Model` (피벗 = 지면) | 지름 1~2, 높이 ~1 | 위와 동일 |
| `Grandstand_Main`, `Grandstand_Infield` | 스타트 직선 좌우 관중석 2동 | `Model` (피벗 = 앞면 중앙 지면, **모델의 −Z(정면)가 트랙 쪽**) | 길이 ~56, 깊이 ~12, 높이 ~10 | 복제 → 관중석이 트랙을 바라보도록 배치. 기본 관중(36명)은 사라지므로 원하면 모델 안에 관중을 넣으세요 |

### 카트 슬롯 세부

- `Chassis` 는 실제 물리 박스입니다. 크기·형태가 크게 바뀌면 주행감(터널링·코너 감속)이 달라지므로 가급적 `4.8 × 1.3 × 8` 근처를 유지하세요. `Chassis` 자체를 눈에 띄지 않게 하려면 투명한 파츠로 두고, 보이는 차체 `MeshPart` 들을 자식으로 두면 됩니다.
- `Seat`(`VehicleSeat`)은 캐릭터가 앉는 자리입니다. `Chassis` 위 적당한 높이(기본 y≈+1.0, z≈+1.0)에 두세요.
- **드리프트 스파크·연기·스키드마크**는 바퀴 파츠 이름이 `WheelRL`, `WheelRR` 일 때 자동으로 붙습니다. 커스텀 모델에 이 이름의 `MeshPart`/`Part` 를 넣으면 그 바퀴에서 이펙트가 나옵니다. 없어도 배기 불꽃(`ExhaustFlame`)은 `Chassis`에 자동 부착됩니다.
- 여러 파츠는 이름이 무엇이든 모두 `Chassis`에 자동 용접됩니다. `MeshPart` 도 `BasePart` 이므로 그대로 동작합니다.

### 관중석 슬롯 세부

- 관중을 모델에 직접 넣으면 각 파츠에 Attribute 를 주어 자동 애니메이션을 켤 수 있습니다: `MascotMode = "bob"` (위아래) 또는 `"sway"` (좌우 기울기), 선택으로 `MascotAmp`, `MascotSway`, `MascotFreq`, `MascotPhase`. `Scenery` 하위의 파츠는 이름과 관계없이 자동으로 인식됩니다.
- 파츠 수가 많으면 모바일에서 무거워집니다. 기본 관중석 한 동은 약 50파츠입니다.

---

## 3. Studio에서 바꾸는 순서

1. `games/paw-drift` 로 빌드한 `paw-drift.rbxl` 을 Roblox Studio 에서 엽니다(또는 `rojo serve` 로 연결).
2. **Toolbox → Creator Store** 에서 원하는 무료 모델을 찾아 **Insert**(또는 Workspace 에 임시로 넣어 편집)합니다.
3. 모델을 정리합니다.
   - `Model` 이름을 위 표의 **슬롯 이름**과 정확히 같게 바꿉니다(대소문자 구분).
   - 카트라면 중심 파츠를 `Chassis`, 좌석을 `Seat`(`VehicleSeat`)로 이름을 바꿉니다.
   - 피벗(또는 `PrimaryPart`)이 지면/밑동에 오도록 `Model` 의 `WorldPivot` 을 맞춥니다(Studio 의 **Pivot 편집**).
   - 모든 파츠를 하나의 `Model` 아래로 정리합니다(여러 개의 `MeshPart` 를 한 모델로 묶으면 됩니다).
4. 완성한 모델을 **Explorer → ServerStorage → CustomAssets** 아래로 옮깁니다.
5. **F5(Play)** 로 실행하면 서버 시작 시 자동으로 교체됩니다. 확인 방법:
   - `Workspace.Karts.Kart_Blue` → Attribute `UsedCustomAsset = true` 이면 커스텀 적용됨.
   - `Workspace.Scenery` → Attribute `CustomAssetCount` 가 커스텀으로 교체된 식물/관중석 개수.
6. 마음에 들면 Studio 에서 **File → Save As** 로 저장하거나, 서버에 게시(배포)하세요.

> **중요**: `rojo build` 는 코드만으로 `.rbxl` 을 다시 만듭니다. Studio 에서 `CustomAssets` 에 넣은 모델은 빌드 결과물에 자동으로 들어가지 않으므로, 커스텀 모델을 유지하려면 Studio 에서 저장한 사본을 사용하거나 모델 파일을 `.rbxm` 으로 내보내 보관하세요. (기본 파츠만으로도 게임은 100% 동작합니다.)

---

## 4. 문제 해결

| 증상 | 원인 / 해결 |
| --- | --- |
| 커스텀이 적용되지 않고 기본 파츠가 보임 | 슬롯 이름의 대소문자·띄어쓰기 확인. `CustomAssets` 폴더가 `ServerStorage` 바로 아래인지 확인. 카트는 `Chassis`/`Seat` 이름이 없으면 자동으로 기본 카트로 폴백합니다. |
| 카트가 제자리에 있거나 이상하게 움직임 | `Chassis` 크기가 너무 크거나 무거운 `MeshPart` 이 Chassis에 안 묶였는지 확인하세요. 모든 파츠는 자동 용접되지만, `Anchored=true` 로 둔 파츠는 빌더가 다시 false 로 바꿉니다. |
| 나무가 공중에 뜸/땅에 묻힘 | 모델의 피벗이 밑동(지면)에 있는지 확인하세요. |
| 관중석이 트랙을 등지고 있음 | 모델의 **−Z(정면)** 가 트랙 쪽을 향하도록 모델을 회전시켜 두세요. |
| 테스트에서 파츠 수 경고 | `lune run tools/testing/run.luau` 는 기본 모델 기준 파츠 예산(2500)을 검사합니다. 커스텀 모델을 넣은 뒤에는 Studio에서 직접 확인하세요. |

---

## 5. 관련 코드

- `src/server/World/WorldBuilder.luau` — `ServerStorage.CustomAssets` 폴더 보장, 맵 조립
- `src/server/World/KartBuilder.luau` — 카트 슬롯(`Kart_Blue`/`Kart_Red`) 처리, 이펙트 부착
- `src/server/World/SceneryBuilder.luau` — 식물·관중석 슬롯 처리 (`Tree_*`, `Bush`, `Flower`, `Grandstand_*`)
- `src/shared/Config.luau` — `ENABLE_SCENERY`, `EFFECTS_ENABLED` 등 시각 설정
