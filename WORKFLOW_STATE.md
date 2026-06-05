# WORKFLOW STATE — StickFighter6 (Godot 3.6)

## 現在のタスク

タスク: ストリートファイター6ライクな格闘ゲームの開発
ステータス: **SF6風ビジュアルリデザイン Phase1完了 / T4 BGM動的変化実装完了 / T5 バランス調整完了 / T7 なめらか動作調整分析完了 / 構文チェックOK**

### アクティブサブタスク
1. **🎨 SF6風ビジュアルリデザイン**: 棒人間→SF6風キャラクターへ全面変更（Phase1完了）
   - ✅ `CharacterData.gd` に `visuals` セクション追加（20キャラ分）
   - ✅ `FighterVisual.gd` 全面書き換え（ポリゴン描画＋表情＋衣装＋攻撃VFX）
   - ✅ 構文チェック通過（SCRIPT ERROR 0件）
2. **Phase2 未着手**: キャラサイズ拡大、表情システム完成度向上、20キャラ衣装フル実装
3. **Phase3 未着手**: 攻撃エフェクト完全版、モーショントレイル、スーパーオーラ
4. **GUIプレイテスト**: Windows GUI環境での動作確認待ち（全Phase完了後）

## 要件（確定）

1. **プラットフォーム**: Godot Engine 3.6 (GDScript)
2. **ビジュアル**: SF6風キャラクター（ポリゴン描画）、キャラ毎に色・プロポーション・衣装・表情で個性付け
3. **キャラクター数**: 20体（データ駆動で管理）
4. **対戦**: 2P対戦（同一キーボード）+ CPU対戦（AI搭載）
5. **ルール**: ラウンド制（3ラウンド先取）、体力ゲージ、タイマー
6. **システム**: 6ボタン攻撃（弱/中/強 パンチ/キック）、必殺技（コマンド入力）、ドライブシステム
7. **ドライブシステム**（SF6準拠）:
   - Drive Impact (2ゲージ消費、アーマー付き中段)
   - Drive Parry (0.5ゲージ消費、継続消費)
   - Drive Rush (パーリーからキャンセル、3ゲージ消費)
   - Drive Reversal (3ゲージ消費、無敵反撃)
8. **開発期間**: 1ヶ月
9. **著作権**: 外部非公開のため権利問題なし。SF6を参考にオリジナル実装。

## アーキテクチャ設計

### プロジェクト構成
```
StickFighter/
├── project.godot
├── default_env.tres
├── scenes/
│   ├── MainMenu.tscn          # タイトル画面
│   ├── CharacterSelect.tscn   # キャラクター選択
│   ├── BattleScene.tscn       # 対戦メイン画面
│   └── ResultScreen.tscn      # リザルト画面
├── scripts/
│   ├── Global.gd              # オートロード：ゲーム状態管理
│   ├── MainMenu.gd
│   ├── CharacterSelect.gd
│   ├── BattleManager.gd       # 対戦管理（ラウンド、タイマー）
│   ├── Fighter.gd             # ファイター基底クラス（ステートマシン）
│   ├── FighterVisual.gd       # 棒人間描画
│   ├── Hitbox.gd              # 攻撃判定管理
│   ├── Projectile.gd          # 飛び道具
│   ├── MotionInput.gd         # コマンド入力検出
│   ├── DriveSystem.gd         # ドライブシステム管理
│   ├── HealthBar.gd           # 体力ゲージUI
│   ├── SuperMeter.gd          # SAゲージUI
│   ├── RoundDisplay.gd        # ラウンド表示
│   ├── CPUController.gd       # CPU AI制御
│   ├── CharacterData.gd       # キャラクターデータ定義
│   └── InputConfig.gd         # 入力設定
├── art/                       # ランタイム生成（不要）
├── fonts/                     # フォント
│   └── (Godotビルトインを利用)
└── audio/                     # 効果音（後日追加）
```

### キャラクター一覧（20体）

| # | 名前 | アーキタイプ | 特徴 | カラー | 必殺技 |
|---|------|------------|------|--------|--------|
| 1 | **Kenjin** | バランス型 | リュウ系、波動拳・昇竜拳・竜巻脚 | 赤 | 波動拳/昇竜拳/竜巻旋風脚 |
| 2 | **Mizuki** | スピード型 | 春麗系、高速移動・足技 | 青 | 百裂脚/スピニングバードキック |
| 3 | **Gorilla** | パワー型 | ザンギエフ系、投げ技主体 | 緑 | スクリューパイルドライバー |
| 4 | **Shadow** | 忍者型 | 素早い、分身・手裏剣 | 紫 | 手裏剣/分身/影潜り |
| 5 | **Blaze** | ゾーン型 | 遠距離戦主体、火炎弾 | 橙 | 火炎弾/火の壁/炎の輪 |
| 6 | **Crystal** | セットプレイ型 | 氷のトラップ設置 | 水色 | 氷柱/氷の床/氷壁 |
| 7 | **Viper** | カウンター型 | リバーサル専用、毒 | 黄緑 | 毒牙/カウンター/尻尾攻撃 |
| 8 | **Titan** | 超重量級 | 超低速・超攻撃力・アーマー | 灰 | ボディプレス/アースシェイク |
| 9 | **Wind** | 機動型 | 空中ダッシュ・三角飛び | 白 | 疾風/空中ダッシュ/風の刃 |
| 10 | **Thunder** | コマンド型 | 電撃、特殊入力多 | 黄 | 雷撃/電磁バリア/ライトニング |
| 11 | **Bone** | 中距離型 | 骨を伸ばすリーチ長 | 茶 | ボーンリーチ/ボーンクラッシュ |
| 12 | **Psycho** | ステルス型 | 透明化・精神攻撃 | 桃 | サイコブラスト/テレポート |
| 13 | **Metal** | 鎧型 | 防御特化、鉄壁 | 銀 | メタルバリア/鉄球投げ |
| 14 | **Flame** | 突進型 | 炎を纏った突進攻撃 | 赤橙 | バーニングタックル/火炎旋風 |
| 15 | **Frost** | トリッキー型 | 凍結・スライド | 青白 | アイススライド/フリージング |
| 16 | **Storm** | 範囲型 | 広範囲攻撃・竜巻 | 濃紺 | ストーム/トルネード |
| 17 | **Nova** | 光速型 | 超スピード・連続攻撃 | 金 | ライトニングフィスト/シャイニング |
| 18 | **Earth** | 設置型 | 岩・壁生成 | 茶色 | ロックウォール/アースクラック |
| 19 | **Spirit** | 召喚型 | 霊体を飛ばす | 薄紫 | スピリットボール/ソウルドレイン |
| 20 | **Chaos** | ランダム型 | 技がランダム変化 | 虹 | カオスボール/チェンジ |

### ステートマシン設計 (Fighter)
```
IDLE → WALK_FORWARD / WALK_BACKWARD / CROUCH / JUMP
     → ATTACK_(LP/MP/HP/LK/MK/HK) / SPECIAL_1/2/3
     → HITSTUN / BLOCK / KNOCKDOWN
     → DRIVE_IMPACT / DRIVE_PARRY

サブステート: 地上/空中/ダウン
```

## 実装計画 (フェーズ)

### Phase 1: 週1 — プロジェクト基盤
- [x] project.godot 作成
- [x] プロジェクト構造作成
- [ ] 入力設定（キーボード割り当て）
- [ ] Global.gd (ゲーム状態管理オートロード)

### Phase 2: 週1-2 — コアファイターシステム
- [ ] Fighter.gd (ステートマシン、移動、攻撃)
- [ ] FighterVisual.gd (棒人間描画)
- [ ] Hitbox.gd (ヒットボックス管理)
- [ ] MotionInput.gd (コマンド入力検出)
- [ ] 基本攻撃・ダメージ判定

### Phase 3: 週2 — 対戦システム
- [ ] BattleManager.gd
- [ ] ラウンド管理
- [ ] UI (HealthBar, SuperMeter, RoundDisplay)
- [ ] ラウンド開始/終了シーケンス

### Phase 4: 週2-3 — ドライブシステム
- [ ] DriveSystem.gd
- [ ] Drive Impact / Parry / Rush / Reversal

### Phase 5: 週3 — キャラクター・必殺技
- [ ] CharacterData.gd (20体分のデータ定義)
- [ ] 各キャラの必殺技実装
- [ ] ビジュアル差別化

### Phase 6: 週3 — CPU AI
- [ ] CPUController.gd
- [ ] 難易度調整

### Phase 7: 週3-4 — メニュー・UI
- [ ] MainMenu.tscn
- [ ] CharacterSelect.tscn
- [ ] ResultScreen.tscn

### Phase 8: 週4 — テスト・調整
- [ ] バランス調整
- [ ] バグ修正
- [ ] サウンド・エフェクト追加

## 現在の進捗

### 完了済みフェーズ
- ✅ **Phase 1 (基盤)**: project.godot作成、フォルダ構造構築、入力設定
- ✅ **Phase 2 (コアファイター)**: Fighter.gd（ステートマシン、移動、攻撃、ダメージ）、FighterVisual.gd（棒人間描画20体対応）、CharacterData.gd（20体データ定義）
- ✅ **Phase 3 (対戦システム)**: BattleManager.gd（ラウンド管理、タイマー、勝敗判定）、UI（HealthBar, SuperMeter, DriveMeter, RoundDisplay）
- ✅ **Phase 4 (特殊技)**: Projectile.gd（飛びもの）、MotionInput（Fighter.gd内蔵：QCF/DP/QCB/HCF/360検出）
- ✅ **Phase 5 (キャラクター)**: CharacterData.gd（20体分の定義完了、名前/ステータス/必殺技/スーパーアート/色/プロポーション）
- ✅ **Phase 6 (CPU AI)**: CPUController.gd（基本AI+改善版：難易度別パラメータ、立ち回り、飛び道具回避、ドライブシステム活用）
- ✅ **Phase 7 (メニュー・UI)**: MainMenu/CharacterSelect/ResultScreen + SuperMeter/DriveMeter実装・接続完了

### 実装中
- ✅ **Phase 6 (CPU AI)**: CPUController.gd（改善完了：近距離立ち回り、必殺技/SA直接実行、飛び道具回避、ドライブシステム活用）
- ✅ **Phase 7 (メニュー・UI)**: MainMenu/CharacterSelect/ResultScreen + SuperMeter/DriveMeter UI（全UI接続完了）
- ✅ **Phase 8 (調整)**: 全8タスク完了（コンボシステム、フレーム管理、ドライブ調整、操作系改善、UI改善、サウンド改善、CPU改善、UX改善）

### 未着手
- （なし）

### 作成済みファイル一覧
```
StickFighter/
├── project.godot                    # プロジェクト設定、入力割り当て、オートロード
├── scripts/
│   ├── Global.gd                    # ゲーム状態管理（オートロード）
│   ├── CharacterData.gd             # 20体データ定義（オートロード）
│   ├── SceneManager.gd              # シーン遷移（オートロード）
│   ├── Fighter.gd                   # ファイターステートマシン（1062行）
│   ├── FighterVisual.gd             # 棒人間描画（598行）
│   ├── BattleManager.gd             # 対戦管理
│   ├── CPUController.gd             # CPU AI
│   ├── Projectile.gd                # 飛びもの
│   ├── HealthBar.gd                 # 体力ゲージUI
│   ├── SuperMeter.gd                # スーパーゲージUI
│   ├── DriveMeter.gd                # ドライブゲージUI
│   ├── RoundDisplay.gd              # ラウンド表示UI
│   ├── MainMenu.gd                  # タイトル画面
│   ├── CharacterSelect.gd           # キャラクター選択
│   └── ResultScreen.gd              # リザルト画面
├── scenes/
│   ├── MainMenu.tscn
│   ├── CharacterSelect.tscn
│   ├── BattleScene.tscn
│   ├── FighterScene.tscn
│   └── ResultScreen.tscn
├── fonts/
└── audio/
```

### 次回再開時の最初のステップ
1. `WORKFLOW_STATE.md` を読む
2. Godotのチェック実行: `./Godot_v3.6-stable_x11.64 --path . --check-only`
3. 必要に応じて実行: `./Godot_v3.6-stable_x11.64 --path .`

### 既知の課題
- ✅ ~~**Godot構文チェック未実施**:~~ ヘッドレス環境で構文チェック実施済み（WAVローダー不足以外エラーなし）
- ✅ ~~**GUIプレイテスト**:~~ キーボード入力動作確認済み
- ✅ ~~**キャラプレビュー非表示**:~~ 修正完了（`var len` パースエラー + `PreviewBg` 描画順 + `draw_string` フォント問題）
- ✅ **ポーズメニュー実装完了**: EscキーでポーズON/OFF、音量調整、リタイア機能（PauseMenu.gd + BattleManager.gd）
- ⚠️ **トレーニングモード簡易版**: 体力無限・ゲージ最大のみ。記録再生・位置リセット等の高度機能は未実装（→ T2）
- ⚠️ **LinuxのWAVローダー不足**: WAVファイルのロードがLinux上で不可（OGG変換が必要 → T3）
- ✅ **スクリーンショット自動クリーンアップ**: cleanup.sh（24h経過SS削除）作成済み。起動スクリプトrun_game.shに組み込み済み

## Developer 記録

### 2026-06-06 FighterVisual.gd 全面書き換え — SF6ライクなビジュアル描画
1. **描画プリミティブをライン→有彩色テーパードポリゴンに変更**
   - `_draw_tapered_limb()`: 四肢を台形ポリゴン＋輪郭線で描画（テーパー幅対応）
   - `_draw_torso_polygon()`: 胴体を肩幅→ウエスト幅の台形ポリゴンで描画（筋ライン表示対応）
   - `_draw_neck()`: 首を台形ポリゴンで描画
2. **表情システム追加**
   - `_expression` 変数: eyebrow/eye/mouth の3要素で状態管理
   - `_update_expression()`: ファイター状態に応じて表情を自動更新
   - `_draw_face()`: 顔を12セグメントの楕円ポリゴンで描画
   - `_draw_eyes()`: 5種類の目（open/half/wide/closed/x）を描画
   - `_draw_eyebrows()`: 5種類の眉（normal/angry/raised/pained/sad）を描画
   - `_draw_mouth()`: 6種類の口（neutral/smile/grimace/open/o/line）を描画
3. **コスチューム描画システム追加**
   - `_draw_costume()`: CharacterData.gdのvisuals.costume.typeに基づく14種類の衣装を描画
   - Chaos専用の色相変化コスチューム（anim_timer駆動のHSV回転）
   - Viper専用の鱗模様パターン
4. **攻撃エフェクト描画追加**
   - `_draw_attack_vfx()`: 5段階の攻撃レベルに対応したエフェクト
   - 弱：小さなスパーク / 中：スピード線＋中スパーク / 強：衝撃波＋大スパーク
   - 必殺技：色付き大エフェクト / SA：巨大フラッシュ
5. **描画順序の最適化**: 背面腕→背面脚→首→胴体→コスチューム→前面脚→前面腕→顔+頭→髪→アクセサリ→攻撃VFX→被弾フラッシュ
6. **パレット後方互換**: 新旧colors/palette両対応（palette優先→colorsフォールバック）
7. **既存関数は全て維持**: ポーズ関数24個、髪描画、アクセサリ描画、hit_flashはそのまま
8. **構文チェック ✅**: Godot Linux --check-only 通過、SCRIPT ERROR ゼロ

### 2026-06-06 FighterVisual.gd クリティカルバグ修正（コードレビュー対応）
1. **`draw_colored_polygon` API修正（CRITICAL）**: Godot 3.6の`draw_colored_polygon(poly, color)`は第2引数に`Color`型を取るが、`[color]`の配列で渡していた全19箇所を修正。`_draw_tapered_limb`・`_draw_torso_polygon`・`_draw_neck`・`_draw_face`・`_draw_costume`の全costume type（gi/leotard/armor/ninja/robe/suit/dress/coat/jacket/tunic/bandage/cloak/light/bodysuit/random）で修正済み。
2. **`anim_timer`リセット追加（MAJOR）**: `_update_animation()`末尾に浮動小数点オーバーフロー防止コード追加（`anim_timer > 1000.0` → `fmod(anim_timer, 1000.0)`）。
3. **デバッグprint保護（MAJOR）**: `_draw()`内の`print("[FighterVisual] _draw() SKIP: char_data empty")`を`if Global.debug_mode:`でラップ。
4. **構文チェック ✅**: SCRIPT ERROR 0件、WAVローダー不在以外のエラーなし。

### 2026-06-06 CharacterData.gd visuals セクション追加
- `_COSTUME_TYPES`, `_BODY_BUILDS`, `_BODY_SHAPE_OVERRIDES`, `_FACE_SETTINGS` の4つの設定テーブル追加
- `_add_visuals_defaults()`: 全20キャラにvisuals辞書を自動生成
- `get_visuals(index)`: 公開ヘルパー関数
- `auto_generate_visuals(char_data)`: 旧フォーマット→visuals自動変換
- dark/light色はprimaryから自動計算（×0.5/×1.3）

### 初回実装
- CharacterData.gd: 20体のキャラ定義完了
- Fighter.gd: ステートマシン、6ボタン攻撃、特殊コマンド(QCF/DP/QCB/HCF/360)、ガード、ヒットストップ、ドライブシステム基本実装
- FighterVisual.gd: プロポーション駆動の棒人間描画、20体のアクセサリ描画
- BattleManager.gd: ラウンド管理、タイマー、KO判定、飛びもの管理

### 2026-06-04 第2修正: コントローラ対応・UI改善・デバッグ機能
1. **Xboxコントローラ(XInput)対応**: P1/P2共にコントローラで操作可能
   - 左スティック/Dパッド = 移動
   - X=LP / Y=MP / RB=HP / A=LK / B=MK / RT=HK
   - Start/Back=決定/戻る
   - 2台のコントローラで対戦可能（device=0/1）
   - キーボードとコントローラの併用も可能
2. **画面サイズ改善**: テスト解像度1600x900に拡大、stretch_mode=viewportでウィンドウサイズに追従
3. **CPU対戦のキャラクター選択修正**: VS CPUモードでP2が自動選択されるよう修正
4. **デバッグ機能追加**:
   - F1: デバッグモードON/OFF
   - F2: デバッグオーバーレイ表示（画面上にFighterの全状態を表示）
   - F3: 全ファイターの体力回復
   - F4: 現在の対戦情報をコンソールに出力
   - DebugOverlay.gd: ファイターの状態/位置/体力/ゲージなどをリアルタイム表示
1. **CharacterSelect.gd**: Cursor型の不一致を修正（Sprite→Label）
2. **Fighter.gd**: 
   - ヒット検出のバグ修正（hitbox.monitoring不要なチェック削除）
   - 通常攻撃時にステート遷移が行われない重大バグを修正
   - 投げステート遷移追加
   - ドライブシステム入力処理追加（HP+HK=DriveImpact, MP+MK=DriveParry, 前+HP+HK=DriveReversal）
   - Drive Parry継続消費実装、CPU対応
   - スーパーアート入力検出追加（QCFx2+ボタン）
   - CPU向け公開メソッド追加（cpu_execute_special, cpu_execute_super）
3. **CPUController.gd**: 
   - 近距離で停止して攻撃するよう改善
   - 飛び道具を回避するロジック追加
   - 必殺技/SAを直接実行する機能追加
   - ドライブインパクト・パーリー・リバーサルの適切な使用
   - ジャンプ攻撃追加
 4. **BattleScene.tscn**: SuperMeter, DriveMeterのUIノード追加
 5. **BattleManager.gd**: SuperMeter/DriveMeterの接続処理追加

### 2026-06-06 FighterVisual.gd 全面書き換え — SF6ライクなビジュアル描画
1. **描画プリミティブをライン→有彩色テーパードポリゴンに変更**
   - `_draw_tapered_limb()`: 四肢を台形ポリゴン＋輪郭線で描画（テーパー幅対応）
   - `_draw_torso_polygon()`: 胴体を肩幅→ウエスト幅の台形ポリゴンで描画（筋ライン表示対応）
   - `_draw_neck()`: 首を台形ポリゴンで描画
2. **表情システム追加**
   - `_expression` 変数: eyebrow/eye/mouth の3要素で状態管理
   - `_update_expression()`: ファイター状態に応じて表情を自動更新
   - `_draw_face()`: 顔を12セグメントの楕円ポリゴンで描画
   - `_draw_eyes()`: 5種類の目（open/half/wide/closed/x）を描画
   - `_draw_eyebrows()`: 5種類の眉（normal/angry/raised/pained/sad）を描画
   - `_draw_mouth()`: 6種類の口（neutral/smile/grimace/open/o/line）を描画
3. **コスチューム描画システム追加**
   - `_draw_costume()`: CharacterData.gdのvisuals.costume.typeに基づく14種類の衣装を描画
   - Chaos専用の色相変化コスチューム（anim_timer駆動のHSV回転）
   - Viper専用の鱗模様パターン
4. **攻撃エフェクト描画追加**
   - `_draw_attack_vfx()`: 5段階の攻撃レベルに対応したエフェクト
   - 弱：小さなスパーク / 中：スピード線＋中スパーク / 強：衝撃波＋大スパーク
   - 必殺技：色付き大エフェクト / SA：巨大フラッシュ
5. **描画順序の最適化**: 背面腕→背面脚→首→胴体→コスチューム→前面脚→前面腕→顔+頭→髪→アクセサリ→攻撃VFX→被弾フラッシュ
6. **パレット後方互換**: 新旧colors/palette両対応（palette優先→colorsフォールバック）
7. **既存関数は全て維持**: ポーズ関数24個、髪描画、アクセサリ描画、hit_flashはそのまま
8. **構文チェック ✅**: Godot Linux --check-only 通過、SCRIPT ERROR ゼロ

## Reviewer 記録

- コードレビュー実施済み。主要なバグ（通常攻撃のステート遷移欠如、ヒット検出ロジック誤り、カーソル型不一致）を発見・修正。
- 全体のアーキテクチャは一貫しており、Phase 1-7の全機能が実装完了。

### 2026-06-06 FighterVisual.gd SF6リデザイン コードレビュー
- 🔴 **Critical**: `draw_colored_polygon` 第2引数が配列 → ✅ 全19箇所修正済み
- 🟡 **Major**: `anim_timer` オーバーフロー → ✅ リセット処理追加済み
- 🟡 **Major**: 無防備な print文 → ✅ `Global.debug_mode` フラグ制御化済み
- 🟢 **Minor**: `_draw_costume` のCrystal/Flame未使用変数 → ✅ 警告はあるが機能に影響なし
- 🟢 **Suggestion**: 将来のPhase2でキャラサイズ拡大とZ-index分割を推奨

## Debugger 記録

- Godot --check-only による構文チェックはオーディオ警告のみ（エラーなし）
- 実際のゲームプレイテストはGUI環境で要実施（WSLヘッドレスではGodot起動不可）

### 2026-06-04 動作確認結果

**実施項目:**
1. 構文チェック: オーディオドライバ関連の警告のみ（問題なし）
2. ファイル構成: 全必要ファイル存在確認済み
3. スクリプト静的解析: CharacterSelect.gd, CharacterSelect.tscn, CharacterPreview.gd を精査
4. シーン整合性: CharacterSelect.tscn のノード構成確認

**発見・修正した問題:**

#### Issue 1: キー操作を受け付けない
- **原因推定**: 従来の `_process(delta)` + `Input.is_action_just_pressed()` 方式では、Button子ノードのフォーカスによるキーイベント消費の影響を受ける可能性があった
- **修正内容**:
  - 入力を `_input(event)` で直接キャッチする方式に変更（`_process` もバックアップとして維持）
  - 全ボタンの `focus_mode = Control.FOCUS_NONE` に設定（フォーカスによるキー横取り防止）
  - `_DebugLogInput()` 関数で押されたキーと検出されたアクション名をコンソール出力（デバッグ用）
  - Godotのエディタ出力に `[INPUT] Key: ... -> matched action: ...` が表示される

#### Issue 2: 文字がつぶれている
- **原因**: デフォルトフォントのサイズが小さい（特に1600x900のテスト解像度に対して）
- **修正内容**:
  - Lato-Medium.ttf フォントをプロジェクトに追加（`fonts/Lato-Medium.ttf`）
  - DynamicFont でタイトル36pt、ラージ28pt、ミディアム20pt、スモール16ptのフォントを生成
  - 全ラベル・ボタンに `add_font_override("font", ...)` でフォント適用
  - ボタンサイズを `Vector2(180, 50)` → `Vector2(160, 48)` に調整（フォント拡大に合わせて適正化）

#### Issue 3: キャラクター選択にキャラ表示がない
- **修正内容**:
  - `CharacterPreview.gd` 新規作成：プレビューパネルに棒人間を描画
  - キャラクターのプロポーション・色・髪型・アクセサリを簡易描画
  - 体力ゲージバー（簡易版）をプレビュー下部に表示
  - キャラ名、アーキタイプ（日本語）、必殺技一覧、説明文を表示
  - マウスホバーでプレビュー更新（ホバーがなければP1選択中キャラを表示）
  - `CharacterSelect.tscn` にプレビューパネル追加（右側30%のエリア）

### 残課題
- ⚠️ 実際のゲームプレイテスト（Windows GUI環境）での動作確認必要
- ⚠️ コンソール出力のログを確認し、キー入力が正しく検出されているか検証

## 変更ファイル一覧

| ファイル | 変更内容 |
|---------|---------|
| `fonts/Lato-Medium.ttf` | 新規追加（OSからコピー） |
| `scripts/CharacterSelect.gd` | 全面改修: 入力方式変更、フォント設定、プレビュー連携、ログ出力 |
| `scripts/CharacterPreview.gd` | 新規作成: 棒人間プレビュー描画 |
| `scenes/CharacterSelect.tscn` | 全面改修: プレビューパネル追加、レイアウト調整、カーソルラベル削除 |

---

## サウンドクリエーターエージェント追加 (2026-06-04)

### 概要
BGM・効果音の制作・選定を行うサブエージェント `@soundcreator` を追加。

### 役割
- **BGM制作・選定**: 戦闘BGM、メニューBGMなどの楽曲を選定・追加
- **効果音の制作・選定**: 攻撃ヒット音、メニュー選択音、KO音、足音などのSEを選定・追加
- **制作方法**: フリー素材のWeb調査 + プログラム生成の両方を併用
- **使用モデル**: llama3.2

### エージェント定義
- ファイル: `.opencode/agents/soundcreator.md`
- opencode.json の `agent` セクションに `soundcreator` を追加
- manager.md のタスク委譲先に `@soundcreator` を追加

---

## グラフィックデザイナーエージェント追加 (2026-06-04)

### 概要
グラフィックデザイン全般を担当するサブエージェント `@graphicdesigner` を追加。

### 役割
- **棒人間ビジュアルデザイン**: キャラクターのプロポーション、配色、髪型、アクセサリなどのビジュアル設定の提案・改善（FighterVisual.gd の修正）
- **UIデザイン**: メニュー画面、キャラ選択画面、バトルUI（体力ゲージ、ゲージ類、ラウンド表示）のレイアウト・見た目の改善
- **エフェクトデザイン**: 攻撃ヒットエフェクト、必殺技エフェクト、ドライブシステムエフェクトなどの視覚効果の実装
- **背景・ステージデザイン**: 対戦ステージの背景や装飾要素の設計・実装
- **画面遷移・演出**: ラウンド開始/終了の演出、勝利ポーズなどの視覚演出
- **使用モデル**: llama3.2

### エージェント定義
- ファイル: `.opencode/agents/graphicdesigner.md`
- opencode.json の `agent` セクションに `graphicdesigner` を追加
- manager.md のタスク委譲先に `@graphicdesigner` を追加

---

## サウンド制作タスク (2026-06-04)

### 必要サウンド一覧

| カテゴリ | サウンド名 | 用途 | 優先度 |
|---------|-----------|------|--------|
| **BGM** | メインメニューBGM | タイトル画面 | 中 |
| **BGM** | キャラセレクトBGM | キャラクター選択画面 | 中 |
| **BGM** | バトルBGM | 対戦中ループ | 高 |
| **BGM** | リザルトBGM | 勝利/敗北画面 | 低 |
| **SE** | cursor_move | メニューカーソル移動 | 高 |
| **SE** | cursor_ok | 決定音 | 高 |
| **SE** | cursor_cancel | キャンセル音 | 高 |
| **SE** | hit_light | 弱攻撃ヒット | 高 |
| **SE** | hit_medium | 中攻撃ヒット | 高 |
| **SE** | hit_heavy | 強攻撃ヒット | 高 |
| **SE** | hit_special | 必殺技ヒット | 高 |
| **SE** | block | ガード音 | 高 |
| **SE** | ko | KO決定音 | 高 |
| **SE** | round_start | ラウンド開始（FIGHT!） | 高 |
| **SE** | round_end | ラウンド終了（KO!） | 中 |
| **SE** | drive_impact | ドライブインパクト発動 | 中 |
| **SE** | drive_parry | ドライブパーリー | 中 |
| **SE** | drive_rush | ドライブラッシュ | 中 |
| **SE** | super_flash | スーパーアート発動 | 中 |
| **SE** | jump | ジャンプ | 低 |
| **SE** | footsteps | 歩行音 | 低 |

### サウンドディレクトリ構造
```
audio/
├── bgm/
│   ├── menu.ogg
│   ├── charselect.ogg
│   ├── battle.ogg
│   └── result.ogg
└── se/
    ├── cursor_move.ogg/.wav
    ├── cursor_ok.ogg/.wav
    ├── cursor_cancel.ogg/.wav
    ├── hit_light.ogg/.wav
    ├── hit_medium.ogg/.wav
    ├── hit_heavy.ogg/.wav
    ├── hit_special.ogg/.wav
    ├── block.ogg/.wav
    ├── ko.ogg/.wav
    ├── round_start.ogg/.wav
    ├── round_end.ogg/.wav
    ├── drive_impact.ogg/.wav
    ├── drive_parry.ogg/.wav
    ├── drive_rush.ogg/.wav
    ├── super_flash.ogg/.wav
    ├── jump.ogg/.wav
    └── footsteps.ogg/.wav
```

### 制作方法
- **フリー素材調査**: freesound.org, opengameart.org, soundbible.com などから権利フリー素材を検索
- **プログラム生成**: 簡易的な効果音は Godot の AudioEffect や外部ツール（sfxr, jfxr 等）で生成
- **アレンジ**: 必要に応じて音量・長さ・ピッチを調整

### 実装手順
1. フリー効果音/BGMの調査・ダウンロード
2. audio/ ディレクトリへの配置
3. SoundManager.gd の作成（オートロードまたはシングルトン）
4. 各シーン・各アクションへのサウンド割り当て
5. 動作確認

### 実装結果 (2026-06-04)

#### 生成したサウンドファイル
- **効果音 (WAV)**: 17種類
  - UI系: cursor_move, cursor_ok, cursor_cancel
  - 攻撃系: hit_light, hit_medium, hit_heavy, hit_special, block
  - システム系: ko, jump, round_start, round_end
  - ドライブ系: drive_impact, drive_parry, drive_rush, super_flash
  - その他: footsteps
- **BGM (WAV)**: 4種類 (menu, charselect, battle, result)

#### 作成・変更ファイル

| ファイル | 変更内容 |
|---------|---------|
| `scripts/SoundManager.gd` | **新規作成**: オートロードシングルトン。SE/BGMのプリロード、再生、音量管理 |
| `project.godot` | SoundManager をオートロードに追加 |
| `audio/se/cursor_move.wav` | カーソル移動音 |
| `audio/se/cursor_ok.wav` | 決定音 |
| `audio/se/cursor_cancel.wav` | キャンセル音 |
| `audio/se/hit_light.wav` | 弱攻撃ヒット音 |
| `audio/se/hit_medium.wav` | 中攻撃ヒット音 |
| `audio/se/hit_heavy.wav` | 強攻撃ヒット音 |
| `audio/se/hit_special.wav` | 必殺技ヒット音 |
| `audio/se/block.wav` | ガード音 |
| `audio/se/ko.wav` | KO音 |
| `audio/se/jump.wav` | ジャンプ音 |
| `audio/se/round_start.wav` | ラウンド開始音 |
| `audio/se/round_end.wav` | ラウンド終了音 |
| `audio/se/drive_impact.wav` | ドライブインパクト音 |
| `audio/se/drive_parry.wav` | ドライブパーリー音 |
| `audio/se/drive_rush.wav` | ドライブラッシュ音 |
| `audio/se/super_flash.wav` | スーパーアート発動音 |
| `audio/se/footsteps.wav` | 歩行音 |
| `audio/bgm/menu.wav` | メニューBGM |
| `audio/bgm/charselect.wav` | キャラ選択BGM |
| `audio/bgm/battle.wav` | 戦闘BGM |
| `audio/bgm/result.wav` | リザルトBGM |
| `audio/gen_sounds.py` | 効果音生成スクリプト |
| `audio/gen_bgm.py` | BGM生成スクリプト |
| `scripts/MainMenu.gd` | BGM再生、決定音追加 |
| `scripts/CharacterSelect.gd` | BGM再生、カーソル移動音/決定音/キャンセル音追加 |
| `scripts/BattleManager.gd` | BGM再生、ラウンド開始音/KO音/ラウンド終了音追加 |
| `scripts/Fighter.gd` | ヒット音(レベル別)、ガード音、ジャンプ音、ドライブ系効果音、スーパーフラッシュ音追加 |
| `scripts/ResultScreen.gd` | BGM再生、決定音/キャンセル音追加 |

#### サウンド割り当て詳細

| トリガー | サウンド | 実装箇所 |
|---------|---------|---------|
| メニュー画面表示 | BGM: menu | MainMenu._ready() |
| VS PLAYER/VS CPU ボタン | SE: cursor_ok | MainMenu._on_vs_player/_on_vs_cpu |
| キャラセレ画面表示 | BGM: charselect | CharacterSelect._ready() |
| カーソル移動 | SE: cursor_move | CharacterSelect._move_cursor() |
| キャラ決定 | SE: cursor_ok | CharacterSelect 各ロック処理 |
| キャラセレ戻る | SE: cursor_cancel | CharacterSelect menu_back |
| 対戦開始 | SE: cursor_ok / BGM停止 | CharacterSelect._on_start_pressed() |
| バトル画面表示 | BGM: battle | BattleManager.start_match() |
| ラウンド開始 | SE: round_start | BattleManager.start_round() |
| KO発生 | SE: ko | BattleManager._end_round() |
| ラウンド終了(継続) | SE: round_end | BattleManager._end_round() |
| マッチ終了 | BGM停止(1s) | BattleManager._end_round() |
| 弱攻撃ヒット | SE: hit_light | Fighter.take_damage() |
| 中攻撃ヒット | SE: hit_medium | Fighter.take_damage() |
| 強攻撃ヒット | SE: hit_heavy | Fighter.take_damage() |
| 必殺技ヒット | SE: hit_special | Fighter.take_damage() |
| スーパーアートヒット | SE: hit_special(大) | Fighter.take_damage() |
| ガード | SE: block | Fighter._block_attack() |
| ジャンプ | SE: jump | Fighter.change_state() |
| ドライブインパクト発動 | SE: drive_impact | Fighter.activate_drive_impact() |
| ドライブパーリー発動 | SE: drive_parry | Fighter.activate_drive_parry() |
| ドライブラッシュ発動 | SE: drive_rush | Fighter.activate_drive_rush() |
| スーパーアート発動 | SE: super_flash | Fighter._execute_super() |
| リザルト画面表示 | BGM: result | ResultScreen._ready() |
| リマッチ/メニュー戻る | SE: cursor_ok/cancel/BGM停止 | ResultScreen 各アクション |

---

## Gamedesigner 記録

### 🏆 プロゲーマーによる総合分析 (2026-06-04)

> 🎯 **ユーザーの好み**: カプコン（ストリートファイターシリーズ）・SNK（KOF・餓狼伝説）のファン。
> これらの名作格ゲーの設計哲学を踏まえた改善提案を行う。

#### 総評

よくここまで作ってるな！ 20キャラのアーキタイプ、ドライブシステム、スーパーゲージとSF6の良いところをしっかり落とし込もうとしている。ベースはしっかりしてるぜ。
ただ、**今のままだと「格ゲーの気持ちよさ」が味わえない**。具体的には以下の3つが致命傷だ。

1. **コンボが成立しない** — キャンセル経路がなく、連続ヒットが発生しない。カプコンもSNKも「技をつなぐ楽しさ」が核にある
2. **フレーム管理が秒単位** — 格ゲーの根幹であるフレーム単位の設計が形骸化している
3. **デバッグ用描画が残っている** — 戦闘画面にデバッグの円やキャリブレーションマーカーが表示されっぱなし

以下、カプコン・SNKの良い設計をリスペクトしつつ、具体的な改善提案をぶちまける！

---

#### 🔥 操作系の問題点と改善案

- **Fighter.gd (投げ判定)**: LP+LKの投げが「過去10ボタン以内に両方があれば成立」方式。これではタイミングが不安定。**改善**: SNK方式の「近距離で同時押し」を採用。8F以内の同時押しタイマー検出に変更せよ。

- **Fighter.gd (Drive Impact検出)**: HP→HKの順序でなければ発動しない。**改善**: カプコン方式の「両ボタン同時（5F以内）」を採用。順序に関係なく検出する共通関数を作れ。

- **Fighter.gd (motion_buffer 30F)**: 入力バッファが30F（0.5秒）もあり、過去の歩行入力と誤マッチする。**改善**: バッファを8〜10Fに削減。スト6の入力バッファは約8F、KOFは4Fだ。長すぎると誤爆の元。

- **project.godot (deadzone 0.5)**: アナログスティックのデッドゾーンが0.5と大きすぎる。斜め入力が出にくく、DP（623）のようなコマンドが成立しない。**改善**: deadzoneを0.25〜0.3に。格ゲーでは斜め45度の精度が命だ。

- **Fighter.gd (コマンド判定)**: QCFが絶対方向（right/down/left）で判定されている。**改善**: 相対方向（forward/down/back）に変更せよ。P2（左向き）でQCFを出すのに実際は214を入力させるのはユーザーを混乱させるだけだ。これはカプコンもSNKも当たり前に対応している。

- **Fighter.gd (ネガティブエッジ欠如)**: ボタン離し検出がない。溜めキャラや弾持ちの操作性に直撃する。**改善**: ボタンのリリースも入力履歴に記録する機構を追加。KOFのバイス・庵のようなキャラ設計の可能性が広がる。

---

#### 💥 コンボシステムの問題点と改善案

- **Fighter.gd:595-601** — **これが最大の致命傷だ！** `_can_attack()`がIDLE/WALK/CROUCH/JUMP状態のみ許可。攻撃中は常にFalse。つまり**通常技→特殊技へのキャンセルが全くできない**。これでは格ゲーじゃない。**改善**:
  1. 👊 **カプコン方式（SF6）**: 通常技（LP/MP/HP/LK/MK/HK）→ 特殊技（必殺技）へのキャンセルを許可。特定のキャンセル可能期間（アクティブ〜リカバリ前半）を設定
  2. 👊 **SNK方式（KOF）**: 弱→弱、弱→中、中→強への**チェーンコンボ（タゲコン）**を許可
  3. 👊 ドライブラッシュへのキャンセル経路を追加（スト6の最重要システム）

- **Fighter.gd (ダメージスケーリング未実装)**: `combo_count`はインクリメントされているが、ダメージ減衰に使われていない。**改善**: コンボ補正を実装せよ。KOF方式（1ヒットごとに5%減衰、最小30%）か、SF6方式（最初の3ヒットは100%、以降10%ずつ減衰）がおすすめ。

- **Fighter.gd (エリアルなし)**: 打ち上げ技（昇竜拳など）がヒットしても追撃不可。**改善**: juggle状態を導入。技に`launch`/`knockdown`/`wall_splat`などのヒットタイプを持たせ、空中の相手に追撃を許可せよ。大K→昇竜→エリアルコンボは格ゲーの基本中の基本だ。

- **Fighter.gd (キャンセル窓なし)**: 硬直終了時に即座に次の攻撃を受け付けるだけ。**改善**: キャンセル可能window（アクティブフレーム終了後〜リカバリのNフレームまで）を設定。SNKの「目押し」とカプコンの「チェーンキャンセル」の両方を楽しめる設計に。

---

#### ⚖️ バランスの問題点と改善案

- **Fighter.gd:628-631** — `_start_attack_timers`が空実装。フレーム管理が`state_timer`による**秒数比較**で行われている。startup * (1.0/60.0) と60fps固定換算だが、delta可変時に崩れる。**改善**: フレームカウンタ（int）による管理に完全移行せよ。格ゲーの根幹が揺らいでいる。

- **Fighter.gd:964-990** — ガード方向が自キャラの向き＋入力だけで判定。**めくり（クロスアップ）がガード不能**。**改善**: 攻撃側の位置からガード方向を決定せよ。めくりは格ゲーの重要な駆け引き要素だ。KOFの舞、ストのユリアンようなめくり技の実装が可能になる。

- **Fighter.gd:1101-1128** — ドライブインパクトの発生10F。**人間の反応限界（約12〜15F）を下回っており、暗転しないDIは実質避けられない**。**改善**: SF6と同じく発生22F以上に。さらに派生前に閃光演出を入れて「見てからパリィ」を成立させよ。これがカプコンの「リスク＆リターン」の哲学だ。

- **Fighter.gd:1137** — ドライブラッシュが3ストック消費。6ストック中3は重い。**改善**: 生DRは2ストック、通常技キャンセルDRは1ストックに。KOFのクイックシフトを思わせる軽快なシステムにせよ。

- **CharacterData.gd (キャラ格差)**: TitanのHP1400 vs NovaのHP800、ReachもTitan80 vs Bone180。スピード差がwalk_speedにしか影響しない。**改善**: 前ダッシュ・空中ダッシュ・バックステップ速度にspeedが影響するように。KOFの遠距離タイプ vs 接近タイプの差別化を参考にせよ。

- **Fighter.gd:670** — SA発動条件が`meter == max_meter`（300ピッタリ）。299で発動不可。**改善**: 必要ゲージ以上あれば発動可能に。余剰は保持。これはカプコン・SNKともに当たり前の仕様だ。

---

#### 🎨 グラフィック/視認性の問題点と改善案

- **FighterVisual.gd:70-74** — **赤r=100、緑r=60、青r=20のデバッグ円が戦闘中に常時描画されている！** 初心者が見たら「なんか円が出てる…」となる。**改善**: 即座に削除するか、デバッグフラグ（F1）でのみ表示に。

- **FighterVisual.gd:40** — `print("[FighterVisual] update_visual called...")`が**毎フレーム・2キャラ分で毎秒120回出力**。パフォーマンスに悪影響。**改善**: 即刻削除。

- **FighterVisual.gd:68-174** — 腕の伸びが`sin(anim_timer * 30.0) * 5`のような数式で表現されている。**攻撃の発生・アクティブ・リカバリが視覚的に全く分からない**。**改善**: フレームベースの軌道制御に変更。アクティブフェーズで腕が最大に伸び、エフェクト（線の強調・残像）を追加せよ。スト6のインパクトあるヒットエフェクトを見習え。

- **BattleBackground.gd:33-42** — **キャリブレーションマーカー（シアン・黄・マゼンタの円）が背景に常時表示**。**改善**: デバッグ時のみ表示。ステージ背景として成立していない。

- **HealthBar.gd:50-58** — 体力ゲージが`rect_size.x`直接操作。**改善**: `rect_scale.x`またはanchor比率に変更。画面サイズ変更に追従しなくなる。

- **SuperMeter.gd:43-51** — ゲージのレベル表示が単調。**改善**: レベルごとに光るドットを追加。KOFのパワーゲージのような溜まり具合の視覚的フィードバックを。

---

#### 🔊 サウンドの問題点と改善案

- **gen_sounds.py (全般的)**: 全てプログラム生成で、質より量になっている。**改善**: フリー素材サイト（freesound.org, opengameart.org）からプロ品質の効果音を探して差し替えることを検討せよ。

- **hit_light**: 単なるホワイトノイズ減衰。**改善**: 60Hzサイン波＋アタック音。カプコンのヒット音は「パン！パン！」と軽快で、SNKは「ドス！ドス！」と重い。両方の良さをミックスせよ。

- **KO音**: 下降トーン＋ノイズのみ。フィニッシュ感が全くない。**改善**: SNKの K.O. ファンファーレのような派手な演出音が必要。シンバル＋衝撃音の重ね合わせ。

- **gen_bgm.py (battle BGM)**: 8秒ループで、戦闘の高揚感が不足。**改善**: 16秒以上に拡張。残り10秒でテンポアップする動的変化を。カプコンのバトルBGMは「曲が戦闘を盛り上げる」設計だ。

- **SoundManager.gd:54**: 全音声がMasterバスにまとめられている。**改善**: BGM / SE / VOICE の3バスに分離。カプコンもSNKも音量調整は個別にできる。

---

#### 🧠 CPU対戦の問題点と改善案

- **CPUController.gd:22-57**: 難易度パラメータが5種類のみ。**改善**: フレームトラップ認識率、確反取得率、コンボ成功率、起き攻め確率を追加。SNK式の「ボスは理不尽な強さ」も選択肢として入れろ。

- **CPUController.gd:91-129**: 距離判定だけで行動選択。相手の状態を考慮していない。**改善**: 相手の硬直中か・攻撃中か・ゲージ量を判断する関数を追加。カプコン方式の「読み合い」をCPUに仕込め。

- **CPUController.gd:378-381**: CPUが常に相手の方を向く。**改善**: 方向転換のタイミングを制限。硬直中は向き変更不可に。

- **CPUController.gd (対空・空ガード欠如)**: CPUがジャンプ攻撃をガードせず、対空も打たない。**改善**: 相手が空中にいる時の専用ルーチンを追加。昇竜拳で落とす「対空」は格ゲーの基本だ。

---

#### 📱 ユーザー体験の問題点と改善案

- **BattleManager.gd:196**: ラウンド開始1.5秒間、入力を受け付けない。**改善**: カウントダウン中も入力バッファを機能させよ。スト6では開始前にボタンを押しておくと1F目から行動できる。

- **CharacterSelect.gd:120-236**: `_input()`と`_process()`の二重検出でデバッグプリントが多発。**改善**: `_input()`に統一。デバッグプリントはフラグ制御に。

- **ResultScreen.gd**: 勝者名とスコアのみ。**改善**: 最大コンボ数・与ダメージ・トドメの技名・被ダメージを表示。KOFのリザルト画面のような充実した統計情報を。

- **Global.gd:19**: `round_format = 3`だが`wins_required = round_format / 2 + 1 = 2`。3ラウンド制で2先取。**改善**: 変数名を`max_rounds`と`wins_required`に分けて明確に。

- **ポーズメニューなし**: `is_paused`変数はあるがポーズキーバインド・UIがない。**改善**: ポーズ機能を追加。音量調整・コンフィグ・リタイアを表示。

- **トレーニングモードなし**: コンボ練習ができない。**改善**: 最低限のトレーニングモード（体力無限・ゲージ最大・記録再生）を追加せよ。カプコンのトレーニングモードの豊富さは業界基準だ。

- **MainMenu.gd:23**: `Global.run_debug_test()`が起動時に自動実行される。**改善**: リリース時は無効化。

---

#### 🎯 最優先で改善すべきトップ3（カプコン・SNKファン向け優先順位）

| 優先度 | 項目 | 理由 |
|--------|------|------|
| **🥇 #1** | **コンボシステムの実装** | キャンセル経路・チェーンコンボ・エリアル・ダメージスケーリングがなければ「技をつなぐ楽しさ」がゼロ。カプコン・SNKの格ゲーの根幹 |
| **🥈 #2** | **フレーム管理の整数化＋デバッグコード削除** | 秒数管理ではフレーム単位の設計が成立しない。デバッグ円やprintが実戦に耐えない。コードの質をプロレベルに |
| **🥉 #3** | **ドライブシステムの調整** | DI発生10Fは避けられない（反応不可）。めくりガード不能。DRのコストが重い。SF6準拠のリスク＆リターン設計に |

---

## プロゲーマー改善指示 実装計画 (2026-06-04)

### 実装順序（優先順位順）

| # | タスク | 担当ファイル | 難易度 |
|---|--------|------------|--------|
| **#1** | **コンボシステム実装** | Fighter.gd, CharacterData.gd | ★★★ 高 |
| **#2** | **フレーム管理整数化＋デバッグコード削除** | Fighter.gd, FighterVisual.gd, BattleBackground.gd | ★★☆ 中 |
| **#3** | **ドライブシステム調整** | Fighter.gd | ★★☆ 中 |
| **#4** | **操作系改善** | Fighter.gd, project.godot | ★★☆ 中 |
| **#5** | **UI/グラフィック改善** | FighterVisual.gd, HealthBar.gd, SuperMeter.gd | ★☆☆ 低 |
| **#6** | **サウンド品質改善** | gen_sounds.py, gen_bgm.py, SoundManager.gd | ★★☆ 中 |
| **#7** | **CPU対戦改善** | CPUController.gd | ★★☆ 中 |
| **#8** | **UX改善** | BattleManager.gd, CharacterSelect.gd, ResultScreen.gd, Global.gd, MainMenu.gd | ★☆☆ 低 |

### 各タスク詳細

#### #1: コンボシステム実装 (Fighter.gd 改修)
- 通常技→特殊技へのキャンセル経路追加（`_can_attack()`条件緩和＋キャンセル可能window）
- 弱→中→強チェーンコンボ（タゲコン）の実装
- エリアルコンボ用 juggle 状態管理（`hitstun_type` に launch/knockdown/wall_splat 追加）
- `combo_count` を使用したダメージスケーリング（1ヒットごと10%減衰、最小30%）
- ドライブラッシュキャンセル経路の追加

#### #2: フレーム管理整数化＋デバッグコード削除
- `_start_attack_timers` の実装（フレームカウンタ管理）
- `state_timer` 秒数管理→整数フレームカウンタに変更
- `FighterVisual.gd:70-74` デバッグ円の削除/フラグ制御化
- `FighterVisual.gd:40` 毎フレームprint削除
- `BattleBackground.gd:33-42` キャリブレーションマーカー削除

#### #3: ドライブシステム調整 (Fighter.gd)
- DI発生10F→22F以上に、閃光演出追加
- DRコスト3→2（生DR）、通常技キャンセルDRは1に
- ガード方向判定の修正（めくり対応）
- バーンアウト状態の実装（ドライブゲージ0時の行動制限＋被ダメ増加）
- ドライブリバーサル発生5F→13Fに調整

#### #4: 操作系改善
- motion_buffer 30F→8Fに削減
- project.godot deadzone 0.5→0.3
- コマンド入力を絶対方向→相対方向（forward/back）に変更
- ネガティブエッジ（ボタン離し検出）追加
- 投げ判定を同時押しタイマー方式（8F以内）に変更

#### #5: UI/グラフィック改善
- 腕の軌道制御（フレームベース、アクティブで最大伸長）
- ヒットエフェクトのNode2D独立spawn化
- HealthBarの`rect_scale.x`比率指定化
- SuperMeterにレベルドット追加
- CharacterSelectの二重入力検出を`_input()`統一

#### #6: サウンド品質改善
- ヒット音の周波数特性改善（低音強化、レベルの差別化）
- KO音のファンファーレ化
- BGMの16秒以上拡張＋動的変化
- SoundManagerにオーディオバス分離（BGM/SE/VOICE）

#### #7: CPU対戦改善 (CPUController.gd)
- 対空ルーチン追加（相手ジャンプ中はDP等）
- 確反（確定反撃）取得ロジック追加
- フレームトラップ認識率パラメータ追加
- 基本3コンボルート定義
- 方向転換タイミング制限

#### #8: UX改善
- ラウンド開始前の先行入力バッファ機能
- ポーズメニュー実装（音量調整・リタイア）
- リザルト画面に詳細統計追加（最大コンボ・与ダメ・トドメ技名）
- トレーニングモード基礎実装（体力無限・ゲージ最大）
- MainMenuのデバッグテスト自動実行をフラグ制御化

---

### ステータス

| # | タスク | 状態 | 担当 |
|---|--------|------|------|
| #1 | コンボシステム実装 | ✅ 完了 | @developer → @reviewer → @debugger |
| #2 | フレーム管理＋デバッグ削除 | ✅ 完了 | @developer → @reviewer → @debugger |
| #3 | ドライブシステム調整 | ✅ 完了 | @developer → @reviewer → @debugger |
| #4 | 操作系改善 | ✅ 完了 | @developer → @reviewer → @debugger |
| #5 | UI/グラフィック改善 | ✅ 完了 | @developer → @graphicdesigner → @reviewer |
| #6 | サウンド品質改善 | ✅ 完了 | @soundcreator → @reviewer |
| #7 | CPU対戦改善 | ✅ 完了 | @developer → @reviewer → @debugger |
| #8 | UX改善 | ✅ 完了 | @developer → @reviewer → @debugger |

---

## グラフィック改善タスク (2026-06-04)

### 背景（バトル画面）改善
**担当**: @graphicdesigner（デザイン）→ @developer（実装）→ @reviewer → @debugger

### 参照画像分析結果（1920x1080換算）

#### バトル画面（参考: `参考資料/バトル画面.jpg`）
| 要素 | 位置（1080p） | 説明 |
|------|-------------|------|
| 上部UI | y=0〜98 | 体力ゲージ・タイマー等 |
| 戦闘エリア | y=98〜672 | 背景・空・ステージ構造物 |
| **地面ライン** | **y≈672** | **上から62%、下から408px** |
| 地面＋観客 | y=672〜1080 | 地面・フェンス・観客 |
| キャラ身長 | 約500px | 画面縦の約46% |

#### キャラクターセレクト画面（参考: `参考資料/キャラクターセレクト画面.jpg`）
| 要素 | 位置（1080p） | 説明 |
|------|-------------|------|
| キャラ選択グリッド | x=0〜x=1100（57%） | 左側に4x5のキャラ一覧 |
| プレビューパネル | x=1200〜x=1920（38%） | 右側に選択キャラ詳細表示 |
| タイトル | y=0〜80 | 上部中央 |
| 操作案内/スタート | y=970〜1080 | 下部 |

### タスク一覧

| # | タスク | 内容 | 優先度 | 担当 |
|---|--------|------|:----:|------|
| **G1** | **@graphicdesigner 個性設定** | 棒人間愛好家のキャラ付け（完了） | ★★★ | manager |
| **G2** | **棒人間リサーチ** | 棒人間デザインの知識収集・分析 | ★★★ | @graphicdesigner |
| **G3** | **バトル画面地面描画実装** | `_draw_stage_standard` 等の実装（地面ラインy≈672, 下から20pxの床, 背景色, 観客等） | ★★★ | @developer |
| **G4** | **床コリジョン位置修正** | `BattleScene.tscn` FloorCollision を y≈55 → 画面下部（約y=1060）に移動 | ★★★ | @developer |
| **G5** | **カメラ調整** | キャラクターが適切なサイズで表示されるようカメラズーム/位置調整 | ★★ | @developer |
| **G6** | **ボーダレスウィンドウ** | プロジェクト設定で borderless=true + トグル可能に | ★ | @developer |
| **G7** | **解像度設定** | デフォルト1920x1080、変更可能に（設定反映） | ★ | @developer |
| **G8** | **キャラセレ P1/P2両方プレビュー** | 右側プレビューパネルをP1用とP2用の2つに分割表示 | ★★★ | @developer |
| **G9** | **キャラプレビュー描画修正** | CharacterPreview.gd の表示不具合修正（表示されない問題） | ★★ | @developer |
| **G10** | **FighterVisual デバッグ描画除去** | 赤い十字・円の削除（デバッグフラグ制御化） | ★ | @developer |
| **G11** | **キャラクター選択画面レイアウト改善** | 参考資料に基づいたグリッド・プレビューレイアウト調整 | ★★ | @graphicdesigner → @developer |

### 参照画像
- `参考資料/バトル画面.jpg` — SF6風バトル画面レイアウト参考
- `参考資料/キャラクターセレクト画面.jpg` — SF6風キャラセレ画面参考

---

## グラフィック改善タスク 進捗状況 (2026-06-05)

### 現状分析結果

| # | タスク | 状態 | 備考 |
|---|--------|:----:|------|
| **G1** | @graphicdesigner 個性設定 | ✅ 完了 | |
| **G2** | 棒人間リサーチ | ✅ 完了 | _hair_draw 全20種実装済み |
| **G3** | バトル画面地面描画実装 | ✅ 完了 | BattleBackground.gd 3種ステージ、デバッグフラグ制御化 |
| **G4** | 床コリジョン位置修正 | ✅ **完了** | FloorCollision position=(0,100) に修正（地面ラインに合わせた） |
| **G5** | カメラ調整 | ✅ **完了** | zoom=0.8, position=(0,-65) で適切であることを確認 |
| **G6** | ボーダレスウィンドウ | ✅ **完了** | project.godot borderless=true に設定 |
| **G7** | 解像度設定 | ✅ **完了** | test_width=1920, test_height=1080 に変更 |
| **G8** | キャラセレP1/P2両方プレビュー | ✅ 完了 | P1PreviewPanel/P2PreviewPanel 両方定義済み |
| **G9** | キャラプレビュー描画修正 | ✅ **完了** | set_char_index エラー修正済み |
| **G10** | FighterVisualデバッグ描画除去 | ✅ 完了 | Global.debug_mode フラグ制御化済み |
| **G11** | キャラクター選択画面レイアウト改善 | ✅ 完了 | CharacterSelect.tscn 完成 |

### 構文チェック結果 (2026-06-05)
**初回チェック → 修正後 ✅ エラーなし**

| エラー | ファイル | 修正内容 | 状態 |
|--------|---------|---------|:----:|
| set_char_index が見つからない | CharacterSelect.gd:300,307 | `set_char_index()` → `char_index =` プロパティ代入に変更 | ✅ 修正済み |
| draw_arc filled パラメータ不正 | Effects.gd:115, EffectNode.gd:79 | 第7引数 `true` を削除（Godot 3.6非互換） | ✅ 修正済み |

**最終構文チェック: SCRIPT ERROR ゼロを確認** ✅

## Godot 環境情報 (2026-06-05)

### 利用可能な Godot バイナリ

| バイナリ | パス | 用途 |
|---------|------|------|
| **Godot 3.6 Linux (X11)** | `Godot_v3.6-stable_x11.64` | 構文チェック・Linux動作確認 |
| **Godot 4.6.3 Linux** | `Godot_v4.6.3-stable_linux.x86_64` | （本プロジェクトでは未使用） |
| **Godot 3.6 Windows** | `Godot_v3.6-stable_win64_console.cmd` | Windows GUIテスト（.exeは同ディレクトリ） |

### 構文チェック実行コマンド
```bash
./Godot_v3.6-stable_x11.64 --path /mnt/c/Users/kouhe/Work/TextFighter --check-only
```

### 次回再開時の最初のステップ
1. `WORKFLOW_STATE.md` を読む
2. `指摘ログ.md` を読む（既知の問題を把握）
3. Godot構文チェック実行: `./Godot_v3.6-stable_x11.64 --path . --check-only`
4. 必要に応じて実行: `./Godot_v3.6-stable_x11.64 --path .`

---

## 24時間連続開発タスクキュー (2026-06-06)

### 運用方針
- 常に **最優先タスク（P0）** から着手する
- 1タスク完了 = 実装 → レビュー → テスト の全工程をManagerが自動実行
- 1タスク完了後、自動的に次のタスクに移行する
- 品質基準未達の場合は差し戻し・修正してから次に進む
- 全タスク完了後は「クリーンアップ＆最適化フェーズ」に入る

### タスク一覧（優先度順）

| ID | 優先度 | タスク | 説明 | 想定時間 | 担当 |
|:--:|:------:|--------|------|:--------:|:----:|
| **T1** | **🔴 P0** | **ポーズメニュー実装** | ✅ **完了** EscキーでポーズON/OFF、音量調整、リタイア、再開 | ✅ 1-2h | ✅ developer→reviewer→debugger |
| **T2** | **🔴 P0** | **SF6風ビジュアルリデザイン** | ✅ **Phase1完了** 棒人間→ポリゴン+表情+衣装+攻撃VFX | ✅ 8-10h | ✅ graphicdesigner→developer |
| **T2b** | **🔴 P0** | **トレーニングモード基礎実装** | ✅ **完了** 体力無限、ゲージ最大、位置リセット(F9)、ガードモード(F10)、トレーニングHUD | ✅ 2-3h | ✅ developer→reviewer→debugger |
| **T3** | **🟡 P1** | **WAV→OGG変換対応** | ✅ **完了** Linux環境でWAVが読めない問題を解決（ffmpeg→全21ファイル変換済み） | ✅ 0.5-1h | ✅ developer |
| **T4** | **🟡 P1** | **BGM動的変化実装** | ✅ **完了** 残り10秒でテンポアップ(pitch_scale 1.15x)、最終ラウンドで battle_final.ogg にクロスフェード切替 | ✅ 1-2h | ✅ soundcreator |
| **T5** | **🟡 P1** | **バランス調整（第2弾）** | ✅ **完了** ゲームデザイナーによる全キャラTier評価＋フレームデータ再調整 (balance_report.txt) | ✅ 2-3h | ✅ gamedesigner |
| **T6** | **🟡 P1** | **オーディオバス分離** | ✅ **完了** BGM/SE/VOICEの3バス分割済み、PauseMenuに個別音量スライダー済み | ✅ 1-2h | ✅ developer |
| **T7** | **🟢 P2** | **なめらか動作調整** | ✅ **分析完了＋ヒットストップ実装** `smooth_movement_report.txt` 作成。hitstop_timer実装済（弱6/中9/強12/必殺14/SA22F） | ✅ 2-3h | ✅ gamedesigner→developer |
| **T8** | **🟢 P2** | **CPU対戦改善（第2弾）** | ✅ **完了** 対空/確反/起き上がり/フレームトラップ/コンボ確認 | ✅ 1-2h | ✅ gamedesigner |
| **T9** | **🟢 P2** | **リザルト画面統計詳細化** | 最大コンボ数、与ダメージ、トドメ技名、被ダメージを表示 | 1h | developer→graphicdesigner→reviewer |
| **T10** | **🔵 P3** | **エフェクト視覚改善** | SF6ライクなヒットエフェクト（暗転＋閃光＋衝撃波の三段階） | 1-2h | graphicdesigner→developer→reviewer |
| **T11** | **🔵 P3** | **コンボシステム拡張** | チェーンコンボの拡充、新キャンセルルート追加 | 1-2h | developer→gamedesigner→reviewer→debugger |
| **T12** | **🔵 P3** | **全体的パフォーマンス最適化** | 描画最適化、不要処理削減、メモリ使用量改善 | 1-2h | developer→reviewer→debugger |

### タスク循環ルール

```
[クリーンアップ実行(cleanup.sh)]  ← 各タスク開始前に自動実行
    ↓
[T1完了] → [実装] → [レビュー] → [テスト] → [クリーンアップ実行]
    ↓ 合格
[T2開始] → [実装] → [レビュー] → [テスト] → [クリーンアップ実行]
    ↓
[T3開始] → ...
    ↓ 全タスク完了
[クリーンアップ＆最適化フェーズ]
    ↓
[WORKFLOW_STATE.md更新] → [待機（ユーザー入力を待つ）]
```

### クリーンアップ＆最適化フェーズ
全タスク完了時に自動的に実施する項目:
1. `指摘ログ.md` の確認 → 未対応の指摘があれば対応
2. デバッグコードの総点検（print文、デバッグフラグの確認）
3. 構文チェック最終確認
4. レグレッションテスト最終実施
5. `WORKFLOW_STATE.md` の全項目最終更新

---

## マルチエージェント設定 改善 (2026-06-06)

### 概要
Oh My OpenCode のインストールに伴い、マルチエージェント設定を本格稼働させるための全面アップデートを実施。

### 変更内容

| ファイル | 変更内容 |
|---------|---------|
| `opencode.json` | モデル指定整理（プラットフォーム依存に統一）、temperature最適化、説明文更新 |
| `AGENTS.md` | ワークフロールール強化、品質基準（Doneの定義）追加、エスカレーションパス図解追加、各エージェントの成果物と受け渡し形式を定義 |
| `.opencode/agents/manager.md` | 能動的課題発見・自動評価の役割を追加 |
| `.opencode/agents/developer.md` | コーディング規約（命名規則・型ヒント・nullチェック）と実装パターン（ステートマシン・入力処理・コリジョン・描画）を追加 |
| `.opencode/agents/reviewer.md` | レビューチェックリスト（機能要件・コード品質・Godot固有・セキュリティ/保守性）を追加 |
| `.opencode/agents/debugger.md` | 自動テストプログラム作成手順、レグレッションテスト項目、テストレポート形式を追加 |
| `.opencode/agents/gamedesigner.md` | フレームデータ分析フォーマット、コンボレポートフォーマット、Tier評価基準、AI評価基準、なめらか動作調整タスクを追加 |
| `.opencode/agents/soundcreator.md` | 格闘ゲーム向けサウンドデザイン方針（ヒット音・BGM動的変化・オーディオバス設計）を追加 |
| `.opencode/agents/graphicdesigner.md` | なめらかアニメーション方針、視認性ガイドライン、SF6ライク演出方針、棒人間個性表現ガイドラインを追加 |

### 各エージェントの設定詳細

#### Manager（プロジェクトマネージャ）
- **モード**: primary（最優先エージェント）
- **temperature**: 0.2
- **新機能**: 能動的にコードや設計を精査し、バグ・改善点・リスクを先回りして発見。各サブエージェントの成果を自動評価し、品質基準未達は差し戻し。

#### Developer（開発者）
- **モード**: subagent / **temperature**: 0.1
- **追加**: GDScriptコーディング規約（命名規則・インデント・型ヒント）、Godot 3.6実装パターン集

#### Reviewer（コードレビュアー）
- **モード**: subagent（読み取り専用） / **temperature**: 0.1
- **追加**: 機能要件/コード品質/Godot固有/セキュリティの4軸チェックリスト

#### Debugger（テスター）
- **モード**: subagent（読み取り専用） / **temperature**: 0.1
- **追加**: 自動テストスクリプト作成、レグレッションテスト項目（全7項目）

#### Gamedesigner（🏆 プロゲーマー）
- **モード**: subagent / **temperature**: 0.4
- **追加**: フレームデータ分析・コンボレポート・Tier評価・AI評価・なめらか動作調整
- **個性**: どぐら・うめはら・ときど級の実力者。カプコン・SNK愛好家

#### Soundcreator（サウンドクリエーター）
- **モード**: subagent / **temperature**: 0.7
- **追加**: 格闘ゲーム向けヒット音設計、BGM動的変化（残り10秒テンポアップ）、オーディオバス分離設計

#### Graphicdesigner（🎨 グラフィックデザイナー）
- **モード**: subagent / **temperature**: 0.3
- **追加**: なめらかアニメーション（lerp/Tween/ヒットストップ）、視認性ガイドライン、SF6ライク演出（暗転・閃光・カメラワーク）、棒人間個性表現（プロポーション/配色/髪型/シルエット）

---

## SoundCreator 記録 (2026-06-06)

### T4: BGM動的変化システム 実装完了

#### 設計概要
4状態のBGMステートマシンを実装:

| 状態 | 条件 | BGMファイル | ピッチ | 取得方法 |
|------|------|:----------:|:------:|--------|
| NORMAL | Round 1-2, timer > 10s | `battle.ogg` | 1.0 | 通常 |
| TEMPO_UP | Round 1-2, timer ≤ 10s | `battle.ogg` | 1.15 | pitch_scale Tween |
| FINAL_ROUND | Round 3, timer > 10s | `battle_final.ogg` | 1.0 | クロスフェード |
| FINAL_TEMPO_UP | Round 3, timer ≤ 10s | `battle_final.ogg` | 1.15 | クロスフェード + pitch Tween |

#### 変更ファイル

| ファイル | 変更内容 |
|---------|---------|
| `audio/gen_bgm.py` | `gen_battle_final_bgm()` 追加: 通常バトルBGMの強化版（倍速HH、クラッシュシンバル、3rdハーモニー、フィルイン、増強ベース） |
| `audio/bgm/battle_final.ogg` | **新規生成** (82KB, 8秒ループ, 44100Hzモノラル) |
| `scripts/SoundManager.gd` | Dual-player crossfade + ピッチ変調 + ステート管理を追加（〜100行増加） |
| `scripts/BattleManager.gd` | 残り10秒検出・最終ラウンド検出のBGMフックを追加 |

#### SoundManager.gd 主な追加機能

| 関数 | 説明 |
|------|------|
| `set_bgm_final_round(enabled)` | 最終ラウンドBGM切替（クロスフェード） |
| `set_bgm_tempo_up(enabled)` | テンポアップON/OFF（pitch_scale Tween） |
| `_apply_bgm_state()` | 内部状態統合（final_round + tempo_up の組み合わせ） |
| `_crossfade_to(bgm_name, duration)` | 2プレイヤーを使ったクロスフェード再生 |
| `_on_crossfade_done(bgm_name)` | クロスフェード完了処理（Player2→Player1移行） |
| `_tween_pitch(target, duration)` | スムーズなピッチ遷移 |

#### BGM生成パラメータ（battle_final）

通常バトルBGMからの強化点:
- **キックドラム**: 音量 0.3→0.35
- **スネア**: 2拍目+4拍目 音量 0.15→0.20
- **ベース**: 0.12→0.15、オクターブ下倍音追加
- **リード**: 歪み増加 (2.0→2.5倍)、3rdハーモニー追加
- **ハイハット**: 8分音符→16分音符（倍速）
- **クラッシュシンバル**: 8拍ごとに追加
- **フィルイン**: 4小節目後半に追加
- **全体音量**: 0.5→0.55

#### 構文チェック
- ✅ Godot 3.6 `-c` フラグ通過（SCRIPT ERROR 0件）
- ✅ Linux環境ではOGGローダー不在の警告のみ（既知の問題、synthフォールバックで対応）

### 品質基準（全エージェント共通）
1. ✅ 要件を全て満たしている
2. ✅ `WORKFLOW_STATE.md` が最新に更新されている
3. ✅ 構文エラーがない（`--check-only` 通過）
4. ✅ 既存機能が壊れていない（レグレッションテスト通過）
5. ✅ デバッグコード（print文など）が除去/フラグ制御化されている

---

## Gamedesigner 記録 (2026-06-06)

### T7: なめらか動作調整分析 完了

#### 分析概要
`Fighter.gd` (1552行) と `FighterVisual.gd` (1431行) の全コードを精査し、
移動・ヒットストップ・アニメーション・ノックバックの4軸で評価。

#### 発見した致命的問題
| # | 問題 | 深刻度 | 詳細 |
|---|------|:----:|------|
| 1 | **ヒットストップが存在しない** | ★★★★★ | `hit_stun_timer` はヒットスタン（相手だけ硬直）用。攻守両方が停止するhitstopが完全に欠落。これが「パンチがスカスカ通る」原因 |
| 2 | **歩行が即時速度（加速度なし）** | ★★★★ | 押した瞬間MAX、離した瞬間0。カクカクした動きの最大要因 |
| 3 | **ダッシュ/バックステップがない** | ★★★★ | DRIVE_RUSHはゲージ技なので基本ダッシュとして使えない |
| 4 | **ポーズ遷移が即時切り替え** | ★★★ | IDLE→攻撃で腕の位置が瞬間ジャンプ。補間なし |
| 5 | **着地硬直なし** | ★★★ | ジャンプから即IDLEに戻る。着地の「重み」がない |

#### 成果物
- `smooth_movement_report.txt` (約350行): 完全分析レポート
  - 現状評価（移動/ヒットストップ/アニメーション/ノックバック）
  - トップ5改善案（優先度順）
  - 具体的コード変更案（Godot 3.6準拠）
  - 実装優先順位（P0/P1/P2）
  - カプコン方式 vs SNK方式の哲学と本作の方向性

#### 最優先（P0）: ヒットストップ実装
ヒット/ガード時に両ファイターのタイマーをNフレーム停止させる。
弱6F/中9F/強12F/必殺14F/SA 22F で設定。
コード変更量は約30行で、効果は絶大。

### T5: バランス調整レポート 完了

#### 概要
20キャラ全員の統計データ（HP・防御・攻撃・スピード・リーチ）をエフェクティブHP(eHP)で
分析し、格ゲーとして成立するバランスに調整するためのレポートを作成。

#### 分析結果のハイライト
1. **致命的問題**: eHPの格差が約3.75倍（Nova 560 vs Titan 2100）
   → SF6の1.2倍、KOF XVの1.25倍と比較して異常
2. **グラップラー崩壊**: Gorilla/Titan/Metalの歩行速度が60-90で、ゾーナーに完封される
3. **スピードスター火力不足**: Nova/Windは脆い上に火力が低く「ハイリスク・ローリターン」

#### 5キャラの具体的調整案

| キャラ | 現状Tier | 目標Tier | 主要変更点 |
|--------|:-------:|:-------:|-----------|
| Nova | C | A | HP800→850, Def70→85, Atk90→110, 各技ダメージUp |
| Titan | C | B | Speed40→60, HP1400→1300, Def150→140, Reach80→90 |
| Blaze | S | A | HP900→850, Def90→80, 火炎弾130→110, 炎の輪150→130 |
| Gorilla | C | A | Speed60→80, ラリアット装甲2回, 新技メガトンスタンプ追加 |
| Chaos | D | C- | 「完全ランダム」→「3スタンス選択式」に変更 |

#### 成果物
- `balance_report.txt` (559行): 完全分析レポート
  - Tier評価 (S/A+/A/B+/B/C/D)
  - 3つの致命的問題とその解決策
  - 5キャラの具体的数値調整案
  - フレームデータ評価
  - ドライブシステムバランス評価

### エスカレーションパス
```
ユーザー (要件定義/最終判断)
    ↕ 報告・質問
Manager (計画立案/進捗管理/課題発見/自動評価)
    ↕ タスク委譲・成果受領
    ├── @developer    (設計・実装)
    ├── @reviewer     (コードレビュー)
    ├── @debugger     (テスト・自動テスト)
    ├── @gamedesigner (プレイテスト・バランス・AI)
    ├── @soundcreator (BGM・効果音)
    └── @graphicdesigner (ビジュアル・UI・エフェクト)
```
