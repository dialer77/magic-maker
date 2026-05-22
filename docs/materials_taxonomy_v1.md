# 재료 분류 체계 v1

> 컨셉 v6 §3 마법진 시스템에서 흩어져 등장하는 재료(화염 코어, 관통 인장 등)를 코드 가능한 분류·데이터 모델로 정리한다.

---

## 1. 카테고리

프로토타입에서는 **2분류**로 시작. 부족하면 향후 추가.

### 1-1. 코어 (Core) — 속성 결정

마법의 **속성**과 **형태**를 정의. 마법진의 공격 슬롯(I·II·III)에 배치되며, 슬롯별로 효과가 달라진다(런별 시드).

| ID | 이름 | 기본 속성 | 비고 |
|---|---|---|---|
| `fire` | 🔥 화염 코어 | 화염 | 폭발·도트 계열로 변형되기 쉬움 |
| `ice` | ❄️ 냉기 코어 | 냉기 | 둔화·광역 계열로 변형되기 쉬움 |
| `lightning` | ⚡ 번개 코어 | 번개 | 연쇄·고속 계열로 변형되기 쉬움 |
| `holy` | ✨ 신성 코어 | 신성 | 회복·정화·언데드 특화 |

### 1-2. 인장 (Sigil) — 효과 부여

마법의 **부가 효과**·**판정 변형**을 담당. 코어가 "무엇을 발사하는가"라면 인장은 "어떻게 작용하는가".

| ID | 이름 | 기본 효과 (공격 슬롯) | R슬롯 효과 (고정) |
|---|---|---|---|
| `pierce` | 🗡️ 관통 인장 | 투사체가 적을 관통 | 마나 소모 -20 |
| `vampiric` | 🩸 흡혈 인장 | 데미지의 일부 HP로 회수 | 마나 소모 -15 |
| `echo` | 🌀 메아리 인장 | 발동 후 잔향으로 1회 추가 발동 | 시전 시간 -200ms, 실패율 -12% |

(코어 R슬롯 효과는 컨셉 v6 §3-4 표 그대로 유지)

| 코어 ID | R슬롯 효과 |
|---|---|
| `ice` | 발동 실패율 -15%, 시전 시간 -100ms |
| `holy` | 발동 실패율 -20%, 마나 소모 -8 |
| `lightning` | 마나 소모 -12 |

---

## 2. 데이터 모델 (Godot Resource)

### 2-1. `MaterialDef` (Resource)

재료 한 종류의 정의. `.tres` 파일로 디스크에 저장 가능, 인스펙터로 편집.

```gdscript
# scripts/resources/material_def.gd
extends Resource
class_name MaterialDef

enum Category { CORE, SIGIL }

@export var id: StringName           ## "fire", "pierce" 등 고유 키
@export var display_name: String     ## "화염 코어"
@export var icon_emoji: String       ## "🔥" (프로토타입용, 추후 Texture2D)
@export var category: Category
@export var attack_slot_tag: StringName  ## 슬롯 효과 시드 테이블 키 (예: "fire", "pierce")

## R슬롯에 배치 시 적용되는 고정 감소 효과
@export var r_fail_reduction: float = 0.0      ## 0.0 ~ 1.0
@export var r_cast_time_reduction_ms: int = 0
@export var r_mana_reduction: int = 0
```

### 2-2. `MaterialStack` (보유 인벤토리 항목)

플레이어 인벤토리에 들어가는 "재료 + 수량" 페어. Resource 대신 단순 Dictionary 또는 작은 클래스로 충분.

```gdscript
# scripts/resources/material_stack.gd
extends Resource
class_name MaterialStack

@export var material: MaterialDef
@export var count: int = 1
```

### 2-3. 재료 등록 위치

`res://data/materials/` 아래에 각 재료를 `.tres`로 작성:

```
data/
  materials/
    core_fire.tres
    core_ice.tres
    core_lightning.tres
    core_holy.tres
    sigil_pierce.tres
    sigil_vampiric.tres
    sigil_echo.tres
```

`MaterialRegistry`(autoload 또는 Resource collection)에서 부팅 시 로드해 ID로 조회 가능하게 한다.

---

## 3. 마법진 데이터 모델 (참고용 — 자세한 건 코드 단계 D에서)

재료가 정의되면 마법진이 그것을 슬롯별로 참조한다.

```gdscript
# scripts/resources/magic_circle.gd
extends Resource
class_name MagicCircle

enum Size { SMALL, MEDIUM, LARGE }

@export var id: StringName
@export var display_name: String
@export var size: Size

## 공격 슬롯 — 크기에 따라 2~3칸 사용
@export var attack_slots: Array[MaterialDef] = []  ## I, II, III 순

## R슬롯 — 크기에 따라 0~2칸 사용
@export var risk_slots: Array[MaterialDef] = []

## 컨셉 §3-1 기본값 (R슬롯 감소 효과 적용 전)
@export var base_mana_cost: int = 0
@export var base_cast_time_ms: int = 0
@export var base_fail_rate: float = 0.0
```

크기별 슬롯 개수 제약 (컨셉 §3-1):

| Size | 공격 슬롯 | R슬롯 | 기본값 (마나/시전/실패율) |
|---|---|---|---|
| SMALL | 2 | 0 | 0 / 0 / 0% |
| MEDIUM | 3 | 1 | 20 / 0 / 0% |
| LARGE | 3 | 2 | 40 / 1500ms / 25% |

---

## 4. 슬롯 효과 시드 (런별 랜덤화)

컨셉 §3-2, §3-5에 따라 **공격 슬롯**에서 코어가 어떤 효과를 내는지는 런마다 바뀐다. R슬롯 효과(위 표)는 고정.

런 시작 시 생성되는 시드 테이블의 형식 (참고):

```gdscript
# 예시 — 실제 구현은 Phase E (4단계 슬롯·레시피)에서
var slot_effect_table: Dictionary = {
    "fire": {
        SLOT_I:   "직선 투사체",
        SLOT_II:  "폭발 반경 +50%",
        SLOT_III: "화상 도트 3초",
    },
    "ice": {
        SLOT_I:   "광역 냉기장판",
        ...
    },
}
```

본 문서는 분류·데이터 구조만 정의하고, 시드 테이블 생성 로직은 별도 문서로 분리 예정.

---

## 5. 향후 검토

- 카테고리 추가 (예: "촉매(Catalyst)" — 마법진 자체를 강화하는 별도 슬롯 후보)
- 재료 희귀도(common/rare/epic) 도입 여부 — 드롭률·상점 가격 결정에 필요
- 재료 친화도 시스템(컨셉 §3-7)의 데이터 표현: MaterialDef에 `affinity_tags: Array[StringName]` 추가 검토
- 재료 → 아이콘 Texture2D 교체 (현재 emoji)
