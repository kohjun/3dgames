# CLAUDE.md — TOTALLY EARTHLING! (Godot 4.7.2 3인 협동 잠입 게임)

이 저장소는 **Godot 4 (Forward+, Vulkan)** 기반의 3인 1인칭 감각 비대칭 협동 잠입 게임 **《TOTALLY EARTHLING! (트렌치코트 3인조: 외계인 마왕의 동네마트 잠입)》** 프로젝트입니다.

사용자는 현재 프로토타입의 **게임 화면 퀄리티(3D 비주얼, 조명, 셰이더, 캐릭터/소품 퀄리티, 연출)와 VFX가 기대에 한참 못 미친다**고 느끼고 있으며, 로컬 PC(Windows + RTX 4060 + Godot 4.7.2)에서 직접 실행·스크린샷 확인·반복 개선을 할 수 있는 **Claude Code**에게 비주얼/VFX 및 완성도 대폭 업그레이드를 맡기려고 합니다.

---

## 1. 로컬 실행 환경 (Windows)
- **프로젝트 경로**: `C:\Users\kohju\3dgames` (Git 브랜치: `feat/totally-earthling`)
- **Godot 4.7.2 실행 파일**:
  `C:\Users\kohju\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe`
- **콘솔 로그 확인용 실행 파일 (같은 폴더 내)**:
  `Godot_v4.7.2-stable_win64_console.exe` (셰이더 컴파일 오류·GDScript 에러를 stdout/stderr로 바로 확인 가능)
- **GPU**: NVIDIA GeForce RTX 4060 Laptop GPU (Vulkan 1.4, Forward+)
- **실행 명령**:
  ```powershell
  & "C:\Users\kohju\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe" --path .
  ```

---

## 2. 확정된 핵심 게임 설계 (절대 임의 변경 금지!)

### 레퍼런스 & 아트 방향
- ***PEAK*** + ***BOMBANANA!*** 오마주:
  - 어둡고 칙칙한 SF 화면이 아니라 **화사한 햇살이 쏟아지는 유쾌하고 감성적인 카툰 동네마트**
  - **스카우트 클립보드 · 크림 양피지 · 굵은 잉크 테두리 스티커 UI** (화면의 80% 이상이 시원하게 트여 있어야 함)
  - **이모티콘(Emoji) 절대 사용 금지** — 모든 미션지·역할·촉감·표정·체크박스는 `assets/icons/*.svg` 아이콘으로만 표시

### 확정된 라운드 목표 (단일 공물 심플 루프)
- 매 라운드 **외계인 마왕 조르곤**이 비밀 **공물 1개**를 랜덤 지령합니다.
- 선반에는 **진품 1개 + 3종 함정(촉감 함정 / 외형 함정 / 구역·높이 함정) + 일반 상품 5개**가 섞여 배치됩니다.
- 세 명이 각자 받은 1/3 지령을 합쳐 **진품 공물 1개를 찾아 → 계산대 벨트에 올리고 결제 → 정면 자동문으로 무사히 탈출**하면 승리합니다.

### 확정된 1:1:1 균등 역할 (청각은 3명 모두 공통!)
| 역할 | 나만 보는 마왕 지령 (1/3) | 1인칭 시야 & 고유 역할 | 조작키 |
|---|---|---|---|
| **`[1]` 상단 · 머리 (HEAD)** | **외형 단서** (색깔 · 모양 · 크기) | 마트 전체 3D 풀 시야 · 순찰하는 **마트 직원 / 계산대 직원**에게 들키지 않도록 이상해진 **외계인 얼굴 표정(콧수염·눈알·입꼬리) 고치기** | `우클릭 드래그` 또는 `J/L` 시선, **`Q` 콧수염 / `E` 눈알 / `F` 입꼬리** 표정 고치기 |
| **`[2]` 중앙 · 몸통 (TORSO)** | **촉감 단서** (온도 · 질감 · 무게) | **코트 단추 틈 시야** · 양팔로 물체를 인식·촉감 감별(Layer 4 냉기/온기 VFX 독점 시야) · 물건을 **집고 계산대 벨트에 올리기 & 결제** | **`좌클릭/F` 집기 & 결제**, **`우클릭/G` 벨트에 올리기 / 내려놓기**, **`Shift` 초록 손 숨기기** |
| **`[3]` 하단 · 다리 (LEGS)** | **선반 높이 & 바닥 진동 구역 단서** | **완전 암흑(시야 차단)** · 오직 **바닥 진동 소나(Layer 2)** (냉장고/중앙/음료/계산대/출구/직원 발소리/벽 부딪힘 진동)와 동료 목소리로 이동 및 높이 조절 | **`WASD` 이동**, **`Shift` 빠른 걸음**, **`Space` 까치발(높은 칸)**, **`C/Ctrl` 쪼그리기(낮은 칸)** |

### 의도적으로 제외한 요소 (다시 넣지 말 것!)
- 텔레파시 핑 ❌
- 코트 밸런스(기울기 게이지 / 쓰러짐) ❌
- 주머니 카드 제시 미니게임 ❌
- 어설픈 인사/블러프(`R`) ❌ (나중에 검토 예정)
- 경찰/보안 경비원 복장 ❌ (밝고 친근한 마트 직원 & 계산대 직원으로 통일!)

---

## 3. 프로젝트 구조 및 기존 에셋

```
project.godot               # Autoload: VisualAssets, NetworkManager, SoundFX, VfxManager
scenes/
  Main.tscn                 # 메인 엔트리 씬 (scripts/Main.gd)
scripts/
  Main.gd                   # 게임 루프, 마왕 지령 시드 동기화, 승패/결제/VFX 연결
  MartBuilder.gd            # 3D 동네마트, 햇살 야외 배경, 3중 함정 생성기, GPU 바닥 소나
  TrenchcoatRig.gd          # 3인칭 아님! 3부위 1인칭 카메라/손/발/카메라 연출/이동
  ShopItem.gd               # 3변수 상품(외형/촉감/높이구역) + Layer 4 촉감 파티클
  GuardNPC.gd               # 마트 직원 & 계산대 직원 NPC + 발소리 진동 발생
  HudUI.gd                  # 역할별 1인칭 HUD + 코트 단추 틈 셰이더 + 마왕 지령 배너
  LobbyUI.gd                # 타이틀/솔로(1·2·3 전환)/3인 ENet 멀티 로비
  VisualAssets.gd           # 런타임 PNG/JPG/SVG/GLSL/GLB 로더 & 툰 셀 머티리얼
  VfxManager.gd             # GPUParticles3D (햇살 먼지, 서리/열기, 스파크, 폭죽)
  SoundFX.gd                # ElevenLabs MP3 버퍼 로더 + 신스 폴백
  NetworkManager.gd         # 솔로(1/2/3 전환, Tab 엄격/편의) & 2~3인 ENet 멀티
shaders/
  stylized_outline.gdshader # 카메라 후처리 Depth+Normal Sobel 카툰 외곽선 + 색감 보정
  toon_cel.gdshader         # 2단 셀셰이딩 + 라벤더 그림자 + 골든 프레넬 림라이트
  sunbeam.gdshader          # 창문 볼류메트릭 햇살 광선(갓레이)
  sonar_floor.gdshader      # 다리([3]) 전용 풀플로어 GPU 음향 진동 소나 (Layer 2)
  coat_peephole.gdshader    # 몸통([2]) 전용 유기적 곡선 코트 단추 틈 비네팅
  conveyor_belt.gdshader    # 계산대 컨베이어 벨트 스크롤 셰이더
assets/
  models/*.glb              # 10종 절차적 GLB (mart_staff, mart_clerk, carton, flatbox, can, register, crate, basket, alien_hand, tree)
  textures/*.png            # Nano Banana 3 생성 텍스처 (mart_wallpaper, wood_shelf, mart_floor, trenchcoat_fabric/lining, posters, labels)
  ui/*.png                  # Nano Banana 3 생성 키아트 (lobby_key_art, overlord_portrait)
  icons/*.svg               # 34종 커스텀 카툰 잉크 SVG 아이콘 (이모티콘 대체)
  audio/*.mp3               # ElevenLabs AI 생성 BGM 1곡 + 효과음 14종 (총 15클립 — 유지 권장!)
tools/
  build_3d_models.py        # GLB 생성 스크립트
  build_svg_icons.py        # SVG 34종 생성 스크립트
  process_assets.py         # 이미지 후처리 스크립트
  generate_elevenlabs_audio.py
```

---

## 4. Godot 4.7.2 기술 규칙 및 주의사항
1. **비주얼 레이어(Visual Layers) 규칙**:
   - `Layer 1 (mask 1)`: 일반 마트 월드, 상품, 마트 직원, 머리/몸통 카메라, 외곽선 후처리 쿼드
   - `Layer 2 (mask 2)`: **다리(`[3]`) 전용** 암흑 바닥 GPU 진동 소나 (`cam_legs.cull_mask = 2`)
   - `Layer 3 (1 | 2)`: 다리 발밑의 은은하게 빛나는 3발가락 외계인 발
   - `Layer 4 (mask 4)`: **몸통(`[2]`) 전용** 냉기 서리 / 온기 증기 `GPUParticles3D` (`cam_arms.cull_mask = 5`)
2. **Godot 4.7.2 Parse Error 주의**:
   - 에디터 `--import` 없이 CLI로 바로 실행할 경우 전역 `class_name` 캐시가 없을 수 있으므로, `preload("res://scripts/...")` 상수 타입을 유지하거나 필요 시 `godot --headless --import`를 선행하세요.
   - `Dictionary` / `Array` 인덱싱이나 Autoload 반환값에는 `:=` 대신 명시적 타입(`var x: float = ...`)을 사용하세요.
3. **기존 오디오·일러스트·SVG 자산 활용**:
   - `assets/audio/*.mp3` (15개 ElevenLabs 클립), `assets/ui/lobby_key_art.png`, `assets/ui/overlord_portrait.png`, `assets/textures/*.png`, `assets/icons/*.svg` (34종)는 모두 검증 완료된 자산이므로 유지·활용하세요.

---

## 5. Claude Code 최우선 개선 과제 (현재 가장 아쉬운 부분)
1. **실제 실행 검증 & 셰이더/조명 디버깅**:
   - `Godot_v4.7.2-stable_win64_console.exe --path .`로 실행해 셰이더 컴파일 경고·에러, Reverse-Z Depth 외곽선 아티팩트, 과노출/암부 깨짐, GLB 로딩 및 스케일/방향 문제를 직접 눈으로 확인하고 수정하세요.
2. **게임 화면 퀄리티를 "프로토타입 → 진짜 스팀 인디게임(PEAK × BOMBANANA!)" 수준으로 끌어올리기**:
   - 현재 단순한 평면 박스 기반의 벽·선반·냉장고·계산대·진열 소품들을 **입체적인 디테일(둥근 모서리, 선반 상품 빽빽한 밀도, 냉장고 유리문/손잡이/조명, 카운터 디바이더/쇼핑카트/바닥 러그/천장 덕트/화분/창틀, 따뜻한 볼류메트릭 빛 & 리얼한 컬러 그레이딩)**로 업그레이드하세요.
   - 필요하면 무료 CC0 저폴리 3D 에셋(예: Kenney Food/Furniture/Mini-Characters 등)이나 Blender/Godot 씬 기반 고퀄리티 프리팹(`.tscn`)으로 교체해도 좋습니다.
3. **VFX & 게임 필(Game Feel) 전면 강화**:
   - **머리(`[1]`)**: 마트/계산대 직원이 쳐다볼 때의 긴장감 연출(시선 포커스, 만화 땀방울/경고 VFX, 표정이 무너지고 `[Q/E/F]`로 복구될 때의 직관적이고 웃긴 애니메이션·사운드·파티클 피드백).
   - **몸통(`[2]`)**: 1인칭 외계인 양손의 자연스러운 스웨이·잡기·놓기 모션, 냉기/온기/질감/무게가 화면과 손끝 VFX로 즉각 체감되는 연출(서리 결정, 아지랑이, 묵직한 카메라 처짐, 촉감 스캔 링), 물건이 컨베이어 벨트 위를 지나 바코드 레이저에 스캔되는 쾌감 연출.
   - **다리(`[3]`)**: 암흑 속 **GPU 바닥 진동 소나**가 진짜 멋지고 공간감이 느껴지도록 파동 대비·블룸·거리감·발자국 잔상·벽 충돌 펄스·까치발/쪼그리기 높이 변화를 시각적·청각적으로 극대화.
   - **전반적 주스(Juice)**: 부드러운 카메라 보간, 스프링 애니메이션, 계산대 결제 시 화려한 바코드 스캔 + 콘페티/별 이펙트, 자동문 개방 연출.
