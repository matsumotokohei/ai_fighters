extends Node
# ============================================================
# CharacterData.gd — オートロード
# 20体のキャラクターデータ定義
# ============================================================

# キャラクターデータ構造体（辞書）
# 各キャラは以下の属性を持つ:
#   name: 名前
#   archetype: アーキタイプ
#   stats: { hp, speed, attack, defense, jump, reach }
#   colors: { body, head, limb, accent }
#   body_props: { head_size, torso_len, arm_len, leg_len, thickness, shoulder_width }
#   specials: [ { name, input, damage, hitstun, knockback, type, desc } ]
#   super: { name, damage, input, desc }

var characters = []

func _ready() -> void:
	_init_characters()
	_add_visuals_defaults()

func _init_characters() -> void:
	characters = [
		# ===== Index 0: Kenjin (バランス型・リュウ系) =====
		{
			"name": "Kenjin",
			"archetype": "all_rounder",
			"description": "武道の道を極めし者。全ての技をバランスよく扱う。",
			"stats": { "hp": 1000, "speed": 100, "attack": 100, "defense": 100, "jump": 100, "reach": 100 },
			"colors": { "body": Color(0.9, 0.2, 0.1), "head": Color(1.0, 0.8, 0.6), "limb": Color(0.9, 0.2, 0.1), "accent": Color(1.0, 1.0, 0.2), "hair": Color(0.1, 0.1, 0.1) },
			"body_props": { "head_size": 12, "torso_len": 30, "arm_len": 24, "leg_len": 28, "thickness": 3, "shoulder_width": 14 },
			"special_moves": [
				{ "name": "波動拳", "input": "QCF", "damage": 120, "hitstun": 20, "knockback": 150, "type": "projectile", "meter_cost": 0, "hitstun_type": "normal", "desc": "気を練った弾を放つ" },
				{ "name": "昇竜拳", "input": "DP", "damage": 150, "hitstun": 25, "knockback": 100, "type": "uppercut", "meter_cost": 0, "hitstun_type": "launch", "desc": "アッパーカットで打ち上げる" },
				{ "name": "竜巻旋風脚", "input": "QCB", "damage": 130, "hitstun": 22, "knockback": 120, "type": "tatsu", "meter_cost": 0, "hitstun_type": "knockdown", "desc": "空中で回転蹴り" }
			],
			"super_art": { "name": "真・波動拳", "input": "QCFx2", "damage": 350, "type": "super_projectile", "meter_cost": 3, "hitstun_type": "knockdown", "desc": "最大出力の波動拳" }
		},
		# ===== Index 1: Mizuki (スピード型・春麗系) =====
		{
			"name": "Mizuki",
			"archetype": "speed",
			"description": "華麗なる蹴り技の使い手。風のような速さで敵を翻弄する。",
			"stats": { "hp": 900, "speed": 140, "attack": 85, "defense": 85, "jump": 130, "reach": 85 },
			"colors": { "body": Color(0.1, 0.3, 0.8), "head": Color(1.0, 0.85, 0.7), "limb": Color(0.1, 0.3, 0.8), "accent": Color(1.0, 1.0, 1.0), "hair": Color(0.1, 0.1, 0.8) },
			"body_props": { "head_size": 11, "torso_len": 28, "arm_len": 22, "leg_len": 32, "thickness": 2.5, "shoulder_width": 12 },
			"special_moves": [
				{ "name": "百裂脚", "input": "QCF", "damage": 100, "hitstun": 30, "knockback": 80, "type": "multi_hit", "meter_cost": 0, "hitstun_type": "normal", "desc": "連続蹴り" },
				{ "name": "スピニングバードキック", "input": "DP", "damage": 140, "hitstun": 20, "knockback": 130, "type": "tatsu", "meter_cost": 0, "hitstun_type": "knockdown", "desc": "空中回転蹴り" },
				{ "name": "気功拳", "input": "HCF", "damage": 90, "hitstun": 18, "knockback": 100, "type": "projectile", "meter_cost": 0, "hitstun_type": "normal", "desc": "気功弾を放つ" }
			],
			"super_art": { "name": "鳳翼脚", "input": "QCFx2", "damage": 380, "type": "super_combo", "meter_cost": 3, "hitstun_type": "knockdown", "desc": "鳳の如き連続蹴り" }
		},
		# ===== Index 2: Gorilla (パワー型・ザンギエフ系) =====
		{
			"name": "Gorilla",
			"archetype": "grappler",
			"description": "怪力無双の大男。投げ技で敵を粉砕する。",
			"stats": { "hp": 1200, "speed": 60, "attack": 130, "defense": 130, "jump": 60, "reach": 75 },
			"colors": { "body": Color(0.1, 0.6, 0.1), "head": Color(0.8, 0.6, 0.4), "limb": Color(0.1, 0.6, 0.1), "accent": Color(0.8, 0.4, 0.0), "hair": Color(0.3, 0.2, 0.1) },
			"body_props": { "head_size": 14, "torso_len": 36, "arm_len": 22, "leg_len": 24, "thickness": 6, "shoulder_width": 20 },
			"special_moves": [
				{ "name": "スクリューパイルドライバー", "input": "360", "damage": 200, "hitstun": 10, "knockback": 0, "type": "command_grab", "meter_cost": 0, "hitstun_type": "knockdown", "desc": "回転して投げる" },
				{ "name": "ダブルラリアット", "input": "QCF", "damage": 110, "hitstun": 18, "knockback": 140, "type": "armor_attack", "meter_cost": 0, "hitstun_type": "normal", "desc": "アーマー判定のラリアット" },
				{ "name": "ボディプレス", "input": "QCB", "damage": 160, "hitstun": 15, "knockback": 100, "type": "body_press", "meter_cost": 0, "hitstun_type": "knockdown", "desc": "飛び上がってプレス" }
			],
			"super_art": { "name": "ギガントパイル", "input": "360x2", "damage": 450, "type": "super_grab", "meter_cost": 3, "hitstun_type": "knockdown", "desc": "超巨大パイルドライバー" }
		},
		# ===== Index 3: Shadow (忍者型) =====
		{
			"name": "Shadow",
			"archetype": "mixup",
			"description": "闇に生きる忍者。分身と手裏剣で敵を撹乱する。",
			"stats": { "hp": 850, "speed": 135, "attack": 90, "defense": 80, "jump": 140, "reach": 90 },
			"colors": { "body": Color(0.3, 0.0, 0.3), "head": Color(0.9, 0.7, 0.5), "limb": Color(0.3, 0.0, 0.3), "accent": Color(0.8, 0.0, 0.0), "hair": Color(0.0, 0.0, 0.0) },
			"body_props": { "head_size": 10, "torso_len": 26, "arm_len": 23, "leg_len": 30, "thickness": 2.5, "shoulder_width": 11 },
			"special_moves": [
				{ "name": "手裏剣", "input": "QCF", "damage": 70, "hitstun": 15, "knockback": 50, "type": "projectile", "meter_cost": 0, "hitstun_type": "normal", "desc": "高速手裏剣" },
				{ "name": "分身の術", "input": "DP", "damage": 0, "hitstun": 0, "knockback": 0, "type": "teleport", "meter_cost": 1, "hitstun_type": "normal", "desc": "分身して移動" },
				{ "name": "影潜り", "input": "QCB", "damage": 120, "hitstun": 25, "knockback": 90, "type": "slide", "meter_cost": 0, "hitstun_type": "knockdown", "desc": "地面を滑って攻撃" }
			],
			"super_art": { "name": "影葬", "input": "QCFx2", "damage": 400, "type": "super_combo", "meter_cost": 3, "hitstun_type": "knockdown", "desc": "無数の影で貫く" }
		},
		# ===== Index 4: Blaze (ゾーン型) =====
		{
			"name": "Blaze",
			"archetype": "zoner",
			"description": "炎を自在に操る術師。遠距離からの火炎弾で圧倒する。",
			"stats": { "hp": 900, "speed": 90, "attack": 110, "defense": 90, "jump": 90, "reach": 140 },
			"colors": { "body": Color(0.9, 0.4, 0.0), "head": Color(1.0, 0.8, 0.6), "limb": Color(0.9, 0.4, 0.0), "accent": Color(1.0, 0.9, 0.0), "hair": Color(0.9, 0.0, 0.0) },
			"body_props": { "head_size": 11, "torso_len": 28, "arm_len": 25, "leg_len": 27, "thickness": 3, "shoulder_width": 13 },
			"special_moves": [
				{ "name": "火炎弾", "input": "QCF", "damage": 130, "hitstun": 22, "knockback": 130, "type": "projectile", "meter_cost": 0, "hitstun_type": "normal", "desc": "大きな火炎弾" },
				{ "name": "火の壁", "input": "HCF", "damage": 80, "hitstun": 40, "knockback": 50, "type": "trap", "meter_cost": 1, "hitstun_type": "normal", "desc": "設置型火炎壁" },
				{ "name": "炎の輪", "input": "QCB", "damage": 150, "hitstun": 20, "knockback": 140, "type": "anti_air", "meter_cost": 0, "hitstun_type": "launch", "desc": "周囲を炎で包む" }
			],
			"super_art": { "name": "煉獄", "input": "QCFx2", "damage": 400, "type": "super_projectile", "meter_cost": 3, "hitstun_type": "knockdown", "desc": "全身から放つ業火" }
		},
		# ===== Index 5: Crystal (セットプレイ型) =====
		{
			"name": "Crystal",
			"archetype": "setplay",
			"description": "氷の結晶を操る戦士。トラップでフィールドを制圧する。",
			"stats": { "hp": 950, "speed": 95, "attack": 95, "defense": 105, "jump": 90, "reach": 110 },
			"colors": { "body": Color(0.3, 0.7, 1.0), "head": Color(1.0, 0.85, 0.75), "limb": Color(0.3, 0.7, 1.0), "accent": Color(1.0, 1.0, 1.0), "hair": Color(0.0, 0.5, 1.0) },
			"body_props": { "head_size": 11, "torso_len": 29, "arm_len": 23, "leg_len": 28, "thickness": 3, "shoulder_width": 12 },
			"special_moves": [
				{ "name": "氷柱", "input": "QCF", "damage": 110, "hitstun": 25, "knockback": 100, "type": "projectile", "meter_cost": 0, "hitstun_type": "normal", "desc": "氷の礫を放つ" },
				{ "name": "氷の床", "input": "HCF", "damage": 60, "hitstun": 35, "knockback": 30, "type": "trap", "meter_cost": 1, "hitstun_type": "normal", "desc": "氷の床で足止め" },
				{ "name": "氷壁", "input": "QCB", "damage": 0, "hitstun": 0, "knockback": 0, "type": "barrier", "meter_cost": 1, "hitstun_type": "normal", "desc": "防御壁を生成" }
			],
			"super_art": { "name": "永久氷結", "input": "QCFx2", "damage": 380, "type": "super_combo", "meter_cost": 3, "hitstun_type": "knockdown", "desc": "敵を氷漬けにする" }
		},
		# ===== Index 6: Viper (カウンター型) =====
		{
			"name": "Viper",
			"archetype": "counter",
			"description": "蛇のようにしなやかで危険な戦士。毒とカウンターが武器。",
			"stats": { "hp": 880, "speed": 115, "attack": 105, "defense": 85, "jump": 110, "reach": 95 },
			"colors": { "body": Color(0.3, 0.7, 0.2), "head": Color(0.8, 0.75, 0.5), "limb": Color(0.3, 0.7, 0.2), "accent": Color(0.9, 0.0, 0.9), "hair": Color(0.2, 0.5, 0.1) },
			"body_props": { "head_size": 10, "torso_len": 30, "arm_len": 22, "leg_len": 30, "thickness": 2.5, "shoulder_width": 11 },
			"special_moves": [
				{ "name": "毒牙", "input": "QCF", "damage": 100, "hitstun": 20, "knockback": 80, "type": "projectile", "meter_cost": 0, "hitstun_type": "normal", "desc": "毒針を放つ" },
				{ "name": "カウンター", "input": "DP", "damage": 170, "hitstun": 30, "knockback": 120, "type": "counter", "meter_cost": 0, "hitstun_type": "launch", "desc": "相手の攻撃を返す" },
				{ "name": "尻尾攻撃", "input": "QCB", "damage": 110, "hitstun": 22, "knockback": 110, "type": "sweep", "meter_cost": 0, "hitstun_type": "knockdown", "desc": "低空蹴り" }
			],
			"super_art": { "name": "ポイズンブレス", "input": "QCFx2", "damage": 350, "type": "super_combo", "meter_cost": 3, "hitstun_type": "knockdown", "desc": "猛毒の息で溶かす" }
		},
		# ===== Index 7: Titan (超重量級) =====
		{
			"name": "Titan",
			"archetype": "heavy",
			"description": "巨体を誇る鉄壁の戦士。全ての攻撃を受け止める。",
			"stats": { "hp": 1400, "speed": 40, "attack": 140, "defense": 150, "jump": 40, "reach": 80 },
			"colors": { "body": Color(0.4, 0.4, 0.4), "head": Color(0.7, 0.6, 0.5), "limb": Color(0.4, 0.4, 0.4), "accent": Color(0.9, 0.8, 0.1), "hair": Color(0.2, 0.2, 0.2) },
			"body_props": { "head_size": 16, "torso_len": 40, "arm_len": 20, "leg_len": 22, "thickness": 8, "shoulder_width": 24 },
			"special_moves": [
				{ "name": "ボディプレス", "input": "DP", "damage": 180, "hitstun": 20, "knockback": 160, "type": "body_press", "meter_cost": 0, "hitstun_type": "knockdown", "desc": "巨体を浴びせて押し潰す" },
				{ "name": "アースシェイク", "input": "QCF", "damage": 90, "hitstun": 35, "knockback": 50, "type": "quake", "meter_cost": 0, "hitstun_type": "normal", "desc": "地面を叩いて衝撃波" },
				{ "name": "ヘッドバット", "input": "QCB", "damage": 130, "hitstun": 28, "knockback": 130, "type": "armor_attack", "meter_cost": 0, "hitstun_type": "normal", "desc": "頭突き" }
			],
			"super_art": { "name": "ジャイアントインパクト", "input": "QCFx2", "damage": 450, "type": "super_combo", "meter_cost": 3, "hitstun_type": "knockdown", "desc": "全身全霊の一撃" }
		},
		# ===== Index 8: Wind (機動型) =====
		{
			"name": "Wind",
			"archetype": "mobile",
			"description": "風の如く疾走する空戦スペシャリスト。空中戦を制する。",
			"stats": { "hp": 800, "speed": 150, "attack": 85, "defense": 75, "jump": 160, "reach": 90 },
			"colors": { "body": Color(0.8, 0.9, 1.0), "head": Color(1.0, 0.9, 0.8), "limb": Color(0.8, 0.9, 1.0), "accent": Color(0.5, 0.8, 1.0), "hair": Color(0.9, 0.9, 0.9) },
			"body_props": { "head_size": 10, "torso_len": 26, "arm_len": 22, "leg_len": 30, "thickness": 2, "shoulder_width": 10 },
			"special_moves": [
				{ "name": "疾風", "input": "QCF", "damage": 100, "hitstun": 18, "knockback": 120, "type": "dash_attack", "meter_cost": 0, "hitstun_type": "normal", "desc": "高速突進" },
				{ "name": "空舞", "input": "DP", "damage": 80, "hitstun": 20, "knockback": 80, "type": "air_dash", "meter_cost": 0, "hitstun_type": "normal", "desc": "空中ダッシュ" },
				{ "name": "風の刃", "input": "QCB", "damage": 110, "hitstun": 22, "knockback": 140, "type": "projectile", "meter_cost": 0, "hitstun_type": "normal", "desc": "風の刃を飛ばす" }
			],
			"super_art": { "name": "トルネード", "input": "QCFx2", "damage": 370, "type": "super_combo", "meter_cost": 3, "hitstun_type": "knockdown", "desc": "竜巻で吹き飛ばす" }
		},
		# ===== Index 9: Thunder (電撃型) =====
		{
			"name": "Thunder",
			"archetype": "command",
			"description": "雷の力を宿す戦士。電撃を纏った攻撃で敵を感電させる。",
			"stats": { "hp": 950, "speed": 95, "attack": 110, "defense": 95, "jump": 95, "reach": 100 },
			"colors": { "body": Color(0.9, 0.9, 0.0), "head": Color(1.0, 0.85, 0.6), "limb": Color(0.9, 0.9, 0.0), "accent": Color(1.0, 1.0, 0.5), "hair": Color(0.8, 0.8, 0.0) },
			"body_props": { "head_size": 11, "torso_len": 28, "arm_len": 24, "leg_len": 28, "thickness": 3, "shoulder_width": 13 },
			"special_moves": [
				{ "name": "雷撃", "input": "QCF", "damage": 120, "hitstun": 28, "knockback": 100, "type": "projectile", "meter_cost": 0, "hitstun_type": "normal", "desc": "雷球を放つ" },
				{ "name": "電磁バリア", "input": "HCF", "damage": 50, "hitstun": 20, "knockback": 100, "type": "counter", "meter_cost": 1, "hitstun_type": "normal", "desc": "電撃の防御バリア" },
				{ "name": "ライトニング", "input": "DP", "damage": 160, "hitstun": 30, "knockback": 130, "type": "uppercut", "meter_cost": 0, "hitstun_type": "launch", "desc": "電撃アッパー" }
			],
			"super_art": { "name": "サンダーストーム", "input": "QCFx2", "damage": 420, "type": "super_combo", "meter_cost": 3, "hitstun_type": "knockdown", "desc": "雷雲を呼び落雷" }
		},
		# ===== Index 10: Bone (リーチ型) =====
		{
			"name": "Bone",
			"archetype": "long_reach",
			"description": "骨を自在に伸ばす異形の戦士。驚異のリーチで遠距離から攻撃。",
			"stats": { "hp": 1000, "speed": 85, "attack": 100, "defense": 95, "jump": 85, "reach": 180 },
			"colors": { "body": Color(0.7, 0.6, 0.4), "head": Color(0.85, 0.75, 0.6), "limb": Color(0.7, 0.6, 0.4), "accent": Color(0.9, 0.8, 0.7), "hair": Color(0.3, 0.3, 0.3) },
			"body_props": { "head_size": 10, "torso_len": 30, "arm_len": 30, "leg_len": 28, "thickness": 2.5, "shoulder_width": 10 },
			"special_moves": [
				{ "name": "ボーンリーチ", "input": "QCF", "damage": 100, "hitstun": 22, "knockback": 120, "type": "long_poke", "meter_cost": 0, "hitstun_type": "normal", "desc": "腕を伸ばして攻撃" },
				{ "name": "ボーンクラッシュ", "input": "DP", "damage": 140, "hitstun": 25, "knockback": 140, "type": "uppercut", "meter_cost": 0, "hitstun_type": "launch", "desc": "骨のアッパー" },
				{ "name": "スケルトンバリア", "input": "QCB", "damage": 0, "hitstun": 0, "knockback": 0, "type": "barrier", "meter_cost": 1, "hitstun_type": "normal", "desc": "骨壁で防御" }
			],
			"super_art": { "name": "ボーンフィールド", "input": "QCFx2", "damage": 400, "type": "super_combo", "meter_cost": 3, "hitstun_type": "knockdown", "desc": "無数の骨で串刺し" }
		},
		# ===== Index 11: Psycho (ステルス型) =====
		{
			"name": "Psycho",
			"archetype": "stealth",
			"description": "精神エネルギーを使う謎の戦士。姿を消して攻撃する。",
			"stats": { "hp": 850, "speed": 110, "attack": 105, "defense": 80, "jump": 115, "reach": 95 },
			"colors": { "body": Color(0.7, 0.2, 0.7), "head": Color(0.9, 0.75, 0.6), "limb": Color(0.7, 0.2, 0.7), "accent": Color(0.3, 0.0, 0.5), "hair": Color(0.6, 0.0, 0.6) },
			"body_props": { "head_size": 11, "torso_len": 28, "arm_len": 23, "leg_len": 28, "thickness": 2.5, "shoulder_width": 12 },
			"special_moves": [
				{ "name": "サイコブラスト", "input": "QCF", "damage": 120, "hitstun": 22, "knockback": 130, "type": "projectile", "meter_cost": 0, "hitstun_type": "normal", "desc": "精神エネルギーの弾" },
				{ "name": "テレポート", "input": "DP", "damage": 0, "hitstun": 0, "knockback": 0, "type": "teleport", "meter_cost": 1, "hitstun_type": "normal", "desc": "瞬間移動" },
				{ "name": "サイコスラスト", "input": "QCB", "damage": 130, "hitstun": 25, "knockback": 110, "type": "dash_attack", "meter_cost": 0, "hitstun_type": "normal", "desc": "精神エネルギーで突き" }
			],
			"super_art": { "name": "サイコバースト", "input": "QCFx2", "damage": 400, "type": "super_combo", "meter_cost": 3, "hitstun_type": "knockdown", "desc": "全精神エネルギー解放" }
		},
		# ===== Index 12: Metal (鎧型) =====
		{
			"name": "Metal",
			"archetype": "armor",
			"description": "鋼鉄の鎧を纏った守護者。防御に徹しカウンターで勝つ。",
			"stats": { "hp": 1300, "speed": 70, "attack": 95, "defense": 160, "jump": 65, "reach": 90 },
			"colors": { "body": Color(0.5, 0.5, 0.5), "head": Color(0.8, 0.7, 0.6), "limb": Color(0.5, 0.5, 0.5), "accent": Color(0.7, 0.7, 0.9), "hair": Color(0.3, 0.3, 0.3) },
			"body_props": { "head_size": 12, "torso_len": 32, "arm_len": 22, "leg_len": 26, "thickness": 5, "shoulder_width": 18 },
			"special_moves": [
				{ "name": "メタルバリア", "input": "HCF", "damage": 0, "hitstun": 0, "knockback": 0, "type": "barrier", "meter_cost": 1, "hitstun_type": "normal", "desc": "鉄壁防御" },
				{ "name": "鉄球投げ", "input": "QCF", "damage": 130, "hitstun": 25, "knockback": 150, "type": "projectile", "meter_cost": 0, "hitstun_type": "normal", "desc": "鉄球を投げる" },
				{ "name": "メタルクロウ", "input": "DP", "damage": 120, "hitstun": 22, "knockback": 100, "type": "armor_attack", "meter_cost": 0, "hitstun_type": "normal", "desc": "鎧の爪で攻撃" }
			],
			"super_art": { "name": "メタルストーム", "input": "QCFx2", "damage": 420, "type": "super_combo", "meter_cost": 3, "hitstun_type": "knockdown", "desc": "全身鋼鉄弾丸" }
		},
		# ===== Index 13: Flame (突進型) =====
		{
			"name": "Flame",
			"archetype": "rushdown",
			"description": "炎を纏い突進する熱血戦士。接近戦で猛威を振るう。",
			"stats": { "hp": 950, "speed": 120, "attack": 115, "defense": 90, "jump": 100, "reach": 85 },
			"colors": { "body": Color(0.9, 0.2, 0.0), "head": Color(1.0, 0.8, 0.6), "limb": Color(0.9, 0.2, 0.0), "accent": Color(1.0, 0.6, 0.0), "hair": Color(0.8, 0.1, 0.0) },
			"body_props": { "head_size": 11, "torso_len": 28, "arm_len": 24, "leg_len": 28, "thickness": 3.5, "shoulder_width": 14 },
			"special_moves": [
				{ "name": "バーニングタックル", "input": "QCF", "damage": 140, "hitstun": 22, "knockback": 140, "type": "dash_attack", "meter_cost": 0, "hitstun_type": "knockdown", "desc": "炎を纏った体当たり" },
				{ "name": "火炎旋風", "input": "DP", "damage": 155, "hitstun": 26, "knockback": 130, "type": "tatsu", "meter_cost": 0, "hitstun_type": "knockdown", "desc": "回転しながら炎を散布" },
				{ "name": "フレイムキック", "input": "QCB", "damage": 110, "hitstun": 20, "knockback": 100, "type": "kick", "meter_cost": 0, "hitstun_type": "normal", "desc": "炎の蹴り" }
			],
			"super_art": { "name": "バーニングフィスト", "input": "QCFx2", "damage": 430, "type": "super_combo", "meter_cost": 3, "hitstun_type": "knockdown", "desc": "炎の拳乱舞" }
		},
		# ===== Index 14: Frost (トリッキー型) =====
		{
			"name": "Frost",
			"archetype": "tricky",
			"description": "氷のトリックスター。スライドと凍結で翻弄する。",
			"stats": { "hp": 900, "speed": 105, "attack": 95, "defense": 90, "jump": 110, "reach": 95 },
			"colors": { "body": Color(0.5, 0.8, 1.0), "head": Color(1.0, 0.9, 0.8), "limb": Color(0.5, 0.8, 1.0), "accent": Color(0.9, 0.9, 1.0), "hair": Color(0.3, 0.6, 1.0) },
			"body_props": { "head_size": 10, "torso_len": 27, "arm_len": 22, "leg_len": 30, "thickness": 2.5, "shoulder_width": 11 },
			"special_moves": [
				{ "name": "アイススライド", "input": "QCF", "damage": 90, "hitstun": 25, "knockback": 80, "type": "slide", "meter_cost": 0, "hitstun_type": "knockdown", "desc": "氷の上を滑り攻撃" },
				{ "name": "フリージング", "input": "DP", "damage": 120, "hitstun": 35, "knockback": 80, "type": "freeze", "meter_cost": 0, "hitstun_type": "normal", "desc": "凍結させ動きを止める" },
				{ "name": "アイスダーツ", "input": "QCB", "damage": 80, "hitstun": 18, "knockback": 90, "type": "projectile", "meter_cost": 0, "hitstun_type": "normal", "desc": "素早い氷の矢" }
			],
			"super_art": { "name": "ダイヤモンドダスト", "input": "QCFx2", "damage": 360, "type": "super_combo", "meter_cost": 3, "hitstun_type": "knockdown", "desc": "極寒の氷結地獄" }
		},
		# ===== Index 15: Storm (範囲型) =====
		{
			"name": "Storm",
			"archetype": "area",
			"description": "嵐を呼ぶ空の支配者。広範囲の攻撃で場を支配する。",
			"stats": { "hp": 950, "speed": 90, "attack": 110, "defense": 95, "jump": 100, "reach": 130 },
			"colors": { "body": Color(0.0, 0.1, 0.4), "head": Color(0.9, 0.8, 0.7), "limb": Color(0.0, 0.1, 0.4), "accent": Color(0.3, 0.5, 1.0), "hair": Color(0.0, 0.0, 0.3) },
			"body_props": { "head_size": 12, "torso_len": 30, "arm_len": 24, "leg_len": 28, "thickness": 3, "shoulder_width": 14 },
			"special_moves": [
				{ "name": "ストーム", "input": "QCF", "damage": 130, "hitstun": 25, "knockback": 140, "type": "projectile", "meter_cost": 0, "hitstun_type": "normal", "desc": "嵐のエネルギー弾" },
				{ "name": "トルネード", "input": "DP", "damage": 150, "hitstun": 30, "knockback": 160, "type": "tatsu", "meter_cost": 0, "hitstun_type": "knockdown", "desc": "竜巻投げ" },
				{ "name": "レイン", "input": "QCB", "damage": 70, "hitstun": 30, "knockback": 30, "type": "rain", "meter_cost": 1, "hitstun_type": "normal", "desc": "雨の様に攻撃" }
			],
			"super_art": { "name": "ハリケーン", "input": "QCFx2", "damage": 420, "type": "super_combo", "meter_cost": 3, "hitstun_type": "knockdown", "desc": "巨大ハリケーン" }
		},
		# ===== Index 16: Nova (光速型) =====
		{
			"name": "Nova",
			"archetype": "speedster",
			"description": "光の如き速さで打ちまくる高速戦士。連続攻撃が生命線。",
			"stats": { "hp": 800, "speed": 160, "attack": 90, "defense": 70, "jump": 150, "reach": 85 },
			"colors": { "body": Color(0.9, 0.8, 0.0), "head": Color(1.0, 0.85, 0.6), "limb": Color(0.9, 0.8, 0.0), "accent": Color(1.0, 1.0, 0.5), "hair": Color(0.9, 0.7, 0.0) },
			"body_props": { "head_size": 10, "torso_len": 26, "arm_len": 22, "leg_len": 30, "thickness": 2, "shoulder_width": 10 },
			"special_moves": [
				{ "name": "ライトニングフィスト", "input": "QCF", "damage": 80, "hitstun": 28, "knockback": 60, "type": "multi_hit", "meter_cost": 0, "hitstun_type": "normal", "desc": "超高速連打" },
				{ "name": "シャイニング", "input": "DP", "damage": 100, "hitstun": 22, "knockback": 120, "type": "dash_attack", "meter_cost": 0, "hitstun_type": "normal", "desc": "光の突進" },
				{ "name": "フラッシュ", "input": "QCB", "damage": 0, "hitstun": 0, "knockback": 0, "type": "teleport", "meter_cost": 1, "hitstun_type": "normal", "desc": "光速移動" }
			],
			"super_art": { "name": "ライトニングコンボ", "input": "QCFx2", "damage": 380, "type": "super_combo", "meter_cost": 3, "hitstun_type": "knockdown", "desc": "光速コンボ" }
		},
		# ===== Index 17: Earth (設置型) =====
		{
			"name": "Earth",
			"archetype": "trap",
			"description": "大地の力を操る堅実な戦士。地を利用した罠で戦う。",
			"stats": { "hp": 1100, "speed": 75, "attack": 105, "defense": 115, "jump": 70, "reach": 100 },
			"colors": { "body": Color(0.4, 0.25, 0.1), "head": Color(0.8, 0.7, 0.5), "limb": Color(0.4, 0.25, 0.1), "accent": Color(0.6, 0.4, 0.2), "hair": Color(0.3, 0.2, 0.05) },
			"body_props": { "head_size": 12, "torso_len": 30, "arm_len": 23, "leg_len": 27, "thickness": 4, "shoulder_width": 16 },
			"special_moves": [
				{ "name": "ロックウォール", "input": "HCF", "damage": 30, "hitstun": 20, "knockback": 30, "type": "barrier", "meter_cost": 1, "hitstun_type": "normal", "desc": "岩壁で防御" },
				{ "name": "アースクラック", "input": "QCF", "damage": 140, "hitstun": 30, "knockback": 120, "type": "quake", "meter_cost": 0, "hitstun_type": "normal", "desc": "地面を割る" },
				{ "name": "ストーンショット", "input": "QCB", "damage": 100, "hitstun": 20, "knockback": 110, "type": "projectile", "meter_cost": 0, "hitstun_type": "normal", "desc": "石つぶて" }
			],
			"super_art": { "name": "グランドクロス", "input": "QCFx2", "damage": 410, "type": "super_combo", "meter_cost": 3, "hitstun_type": "knockdown", "desc": "大地の怒り" }
		},
		# ===== Index 18: Spirit (召喚型) =====
		{
			"name": "Spirit",
			"archetype": "summoner",
			"description": "霊体を操る異界の者。目に見えない力で戦う。",
			"stats": { "hp": 880, "speed": 100, "attack": 100, "defense": 85, "jump": 100, "reach": 120 },
			"colors": { "body": Color(0.5, 0.3, 0.7), "head": Color(0.9, 0.8, 0.7), "limb": Color(0.5, 0.3, 0.7), "accent": Color(0.8, 0.6, 1.0), "hair": Color(0.4, 0.1, 0.6) },
			"body_props": { "head_size": 11, "torso_len": 28, "arm_len": 23, "leg_len": 28, "thickness": 2.5, "shoulder_width": 12 },
			"special_moves": [
				{ "name": "スピリットボール", "input": "QCF", "damage": 110, "hitstun": 22, "knockback": 120, "type": "projectile", "meter_cost": 0, "hitstun_type": "normal", "desc": "霊体の弾を放つ" },
				{ "name": "ソウルドレイン", "input": "DP", "damage": 80, "hitstun": 15, "knockback": 50, "type": "drain", "meter_cost": 0, "hitstun_type": "normal", "desc": "相手の体力を吸収" },
				{ "name": "ゴースト", "input": "QCB", "damage": 100, "hitstun": 20, "knockback": 100, "type": "summon", "meter_cost": 1, "hitstun_type": "normal", "desc": "霊体を召喚" }
			],
			"super_art": { "name": "スピリットワールド", "input": "QCFx2", "damage": 400, "type": "super_combo", "meter_cost": 3, "hitstun_type": "knockdown", "desc": "霊界の門を開く" }
		},
		# ===== Index 19: Chaos (ランダム型) =====
		{
			"name": "Chaos",
			"archetype": "random",
			"description": "カオスそのもの。何が出るか分からない予測不能な戦士。",
			"stats": { "hp": 1000, "speed": 100, "attack": 100, "defense": 100, "jump": 100, "reach": 100 },
			"colors": { "body": Color(0.3, 0.3, 0.3), "head": Color(0.9, 0.8, 0.7), "limb": Color(0.3, 0.3, 0.3), "accent": Color(0.9, 0.0, 0.9), "hair": Color(0.5, 0.0, 0.5) },
			"body_props": { "head_size": 12, "torso_len": 28, "arm_len": 24, "leg_len": 28, "thickness": 3, "shoulder_width": 13 },
			"special_moves": [
				{ "name": "カオスボール", "input": "QCF", "damage": 100, "hitstun": 20, "knockback": 100, "type": "projectile", "meter_cost": 0, "hitstun_type": "normal", "desc": "ランダム属性の弾" },
				{ "name": "チェンジ", "input": "DP", "damage": 0, "hitstun": 0, "knockback": 0, "type": "morph", "meter_cost": 0, "hitstun_type": "normal", "desc": "技がランダム変化" },
				{ "name": "ワイルド", "input": "QCB", "damage": 140, "hitstun": 25, "knockback": 130, "type": "wild", "meter_cost": 0, "hitstun_type": "normal", "desc": "予測不能攻撃" }
			],
			"super_art": { "name": "カオスディメンション", "input": "QCFx2", "damage": 420, "type": "super_combo", "meter_cost": 3, "hitstun_type": "knockdown", "desc": "次元そのものを歪める" }
		}
	]

# キャラクター数を取得
func get_character_count() -> int:
	return characters.size()

# インデックスでキャラクターデータを取得
func get_character(index: int) -> Dictionary:
	if index >= 0 and index < characters.size():
		return characters[index].duplicate(true)
	return characters[0].duplicate(true)

# キャラクター名を取得
func get_character_name(index: int) -> String:
	return get_character(index)["name"]

# ============================================================
# Visual Data — SF6ライクなビジュアル設定（自動生成/後方互換）
# ============================================================

# 衣装タイプ定義（キャラ名→データ）
const _COSTUME_TYPES := {
	"Kenjin": {"type": "gi", "has_belt": true},
	"Mizuki": {"type": "leotard"},
	"Gorilla": {"type": "wrestling", "has_belt": true},
	"Shadow": {"type": "ninja"},
	"Blaze": {"type": "robe"},
	"Crystal": {"type": "dress"},
	"Viper": {"type": "bodysuit"},
	"Titan": {"type": "armor", "has_shoulder_pads": true},
	"Wind": {"type": "light", "skirt_length": 1},
	"Thunder": {"type": "gi"},
	"Bone": {"type": "bandage"},
	"Psycho": {"type": "cloak"},
	"Metal": {"type": "armor", "has_shoulder_pads": true, "boot_height": 2},
	"Flame": {"type": "pants_only"},
	"Frost": {"type": "jacket"},
	"Storm": {"type": "coat"},
	"Nova": {"type": "suit"},
	"Earth": {"type": "tunic"},
	"Spirit": {"type": "robe"},
	"Chaos": {"type": "random"},
}

# 体型タイプ定義（キャラ名→build）
const _BODY_BUILDS := {
	"Kenjin": "athletic",
	"Thunder": "athletic",
	"Mizuki": "slender",
	"Wind": "slender",
	"Nova": "slender",
	"Frost": "slender",
	"Gorilla": "heavy",
	"Titan": "heavy",
	"Earth": "heavy",
	"Shadow": "slim",
	"Viper": "slim",
	"Psycho": "slim",
	"Spirit": "slim",
	"Blaze": "athletic",
	"Crystal": "athletic",
	"Bone": "athletic",
	"Storm": "athletic",
	"Metal": "muscular",
	"Flame": "athletic",
	"Chaos": "athletic",
}

# 体型詳細オーバーライド（キャラ名→上書き値）
const _BODY_SHAPE_OVERRIDES := {
	"Gorilla": {"torso_shape": "barrel", "shoulder_build": "massive", "waist_ratio": 0.8, "muscle_definition": 0.9},
	"Titan": {"torso_shape": "barrel", "shoulder_build": "massive", "waist_ratio": 0.85, "muscle_definition": 0.7},
	"Mizuki": {"torso_shape": "hourglass", "shoulder_build": "narrow", "waist_ratio": 0.55},
	"Metal": {"torso_shape": "rectangle", "shoulder_build": "broad", "waist_ratio": 0.7, "muscle_definition": 0.5},
	"Wind": {"torso_shape": "rectangle", "shoulder_build": "narrow", "waist_ratio": 0.6},
	"Nova": {"torso_shape": "rectangle", "shoulder_build": "narrow", "waist_ratio": 0.6},
	"Shadow": {"torso_shape": "v", "shoulder_build": "narrow", "waist_ratio": 0.6},
	"Viper": {"torso_shape": "v", "shoulder_build": "narrow", "waist_ratio": 0.6},
}

# 顔設定オーバーライド（キャラ名→上書き値）
const _FACE_SETTINGS := {
	"Kenjin": {"eye_type": "anime", "eyebrow_style": "thick"},
	"Mizuki": {"eye_type": "anime", "eye_size": 1.2},
	"Gorilla": {"eye_type": "round", "eye_size": 0.8, "eyebrow_style": "thick"},
	"Shadow": {"eye_type": "sharp", "eyebrow_style": "angled"},
	"Blaze": {"eye_type": "sharp", "eye_size": 1.1},
	"Crystal": {"eye_type": "anime", "eye_size": 1.2},
	"Viper": {"eye_type": "sharp", "eyebrow_style": "angled"},
	"Titan": {"eye_type": "round", "eye_size": 0.7, "jaw_shape": "square"},
	"Wind": {"eye_type": "anime"},
	"Thunder": {"eye_type": "sharp", "eyebrow_style": "angled"},
	"Bone": {"eye_type": "sharp", "eyebrow_style": "thick"},
	"Psycho": {"eye_type": "glow"},
	"Metal": {"eye_type": "sharp", "jaw_shape": "square"},
	"Flame": {"eye_type": "sharp", "eyebrow_style": "thick"},
	"Frost": {"eye_type": "anime"},
	"Storm": {"eye_type": "sharp"},
	"Nova": {"eye_type": "anime", "jaw_shape": "soft"},
	"Earth": {"eye_type": "round", "eyebrow_style": "thick", "jaw_shape": "square"},
	"Spirit": {"eye_type": "glow"},
	"Chaos": {"eye_type": "glow"},
}

# _add_visuals_defaults — 全キャラにvisualsデータを追加（後方互換）
func _add_visuals_defaults() -> void:
	for i in range(characters.size()):
		if not characters[i].has("visuals"):
			characters[i]["visuals"] = auto_generate_visuals(characters[i])

# get_visuals — 公開ヘルパー：インデックス指定でvisualsを取得
func get_visuals(index: int) -> Dictionary:
	var char_data: Dictionary = get_character(index)
	if char_data.has("visuals"):
		return char_data["visuals"]
	return auto_generate_visuals(char_data)

# auto_generate_visuals — colors/body_propsからvisuals辞書を生成
func auto_generate_visuals(char_data: Dictionary) -> Dictionary:
	var name: String = char_data.get("name", "")
	var colors: Dictionary = char_data.get("colors", {})
	var primary: Color = colors.get("body", Color(1, 1, 1))

	# === パレット ===
	var palette: Dictionary = {
		"primary": primary,
		"secondary": colors.get("accent", Color(1, 1, 1)),
		"skin": colors.get("head", Color(1.0, 0.8, 0.6)),
		"hair": colors.get("hair", Color(0.2, 0.2, 0.2)),
		"dark": Color(
			min(primary.r * 0.5, 1.0),
			min(primary.g * 0.5, 1.0),
			min(primary.b * 0.5, 1.0)
		),
		"light": Color(
			min(primary.r * 1.3, 1.0),
			min(primary.g * 1.3, 1.0),
			min(primary.b * 1.3, 1.0)
		),
		"eye": Color(1, 1, 1),
		"eye_pupil": Color(0, 0, 0),
		"outline": Color(0, 0, 0),
	}

	# === 体型 ===
	var build: String = _BODY_BUILDS.get(name, "athletic")
	var shape_ov: Dictionary = _BODY_SHAPE_OVERRIDES.get(name, {})
	var body_shape: Dictionary = {
		"build": build,
		"torso_shape": shape_ov.get("torso_shape", "v"),
		"shoulder_build": shape_ov.get("shoulder_build", "broad"),
		"waist_ratio": shape_ov.get("waist_ratio", 0.65),
		"muscle_definition": shape_ov.get("muscle_definition", 0.3),
	}

	# === 顔 ===
	var face_ov: Dictionary = _FACE_SETTINGS.get(name, {})
	var face: Dictionary = {
		"eye_type": face_ov.get("eye_type", "anime"),
		"eye_size": face_ov.get("eye_size", 1.0),
		"eyebrow_style": face_ov.get("eyebrow_style", "standard"),
		"jaw_shape": face_ov.get("jaw_shape", "rounded"),
	}

	# === 衣装 ===
	var costume_data: Dictionary = _COSTUME_TYPES.get(name, {"type": "gi"})
	var costume: Dictionary = {
		"type": costume_data.get("type", "gi"),
		"has_belt": costume_data.get("has_belt", false),
		"has_shoulder_pads": costume_data.get("has_shoulder_pads", false),
		"skirt_length": costume_data.get("skirt_length", 0),
		"glove_length": costume_data.get("glove_length", 0),
		"boot_height": costume_data.get("boot_height", 1),
	}

	return {
		"palette": palette,
		"body_shape": body_shape,
		"face": face,
		"costume": costume,
	}
