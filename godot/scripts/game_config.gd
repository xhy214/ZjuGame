extends RefCounted
class_name GameConfig

# 严格对齐的昼夜时长规则：白天 5 分钟 (300s)，睡觉占用 2 分钟 (120s)，夜晚 1.5 分钟 (90s)
const DAY_DURATION: float = 300.0
const NIGHT_DURATION: float = 90.0
const SLEEP_TIME_COST: float = 120.0

# 前线可自由搭建 1x1x1 方块的平地边界 (X: -20..19 对称40格, Y: 0..6, Z: -29..-2)
# The five openings share a pitch with the spawn lanes.
const GATE_Z := -36.5
const GATE_PITCH := 7.0
const GATE_SPAWN_Z := GATE_Z - 4.0
const GATE_EXIT_Z := GATE_Z + 2.7

const BUILD_MIN_X: int = -20
const BUILD_MAX_X: int = 19
const BUILD_MIN_Z: int = -29
const BUILD_MAX_Z: int = -2
const BUILD_MAX_Y: int = 6

# 物品与 1x1x1 现代方块全表 (全部拥有手持 3D 体素实物模型)
const ITEMS: Dictionary = {
	# --- 现代武器 ---
	"bat": {
		"name": "铝合金棒球棍",
		"kind": "weapon",
		"wtype": "melee",
		"damage": 55.0,
		"cooldown": 0.32,
		"range": 3.3,
		"knockback": 9.5,
		"desc": "近战击退感染者；右键瞄准自己搭的方块可快速无损拆除回收"
	},
	"pistol": {
		"name": "9mm 战术手枪",
		"kind": "weapon",
		"wtype": "gun",
		"damage": 38.0,
		"cooldown": 0.18,
		"range": 58.0,
		"spread": 0.008,
		"pellets": 1,
		"clip": 18,
		"reload": 0.80,
		"ammo_use": 0,
		"auto": false,
		"knockback": 2.8,
		"desc": "精准现代半自动手枪，自带无限备用 9mm 弹匣 (按 R 快速换弹)"
	},
	"shotgun": {
		"name": "警用防暴霰弹枪",
		"kind": "weapon",
		"wtype": "gun",
		"damage": 24.0,
		"cooldown": 0.56,
		"range": 30.0,
		"spread": 0.058,
		"pellets": 7,
		"clip": 8,
		"reload": 1.00,
		"ammo_use": 1,
		"auto": false,
		"knockback": 10.0,
		"desc": "金工训练中心制造！单发 7 颗鹿弹近距轰飞成片感染者"
	},
	"rifle": {
		"name": "现代突击步枪",
		"kind": "weapon",
		"wtype": "gun",
		"damage": 34.0,
		"cooldown": 0.10,
		"range": 70.0,
		"spread": 0.014,
		"pellets": 1,
		"clip": 36,
		"reload": 1.05,
		"ammo_use": 1,
		"auto": true,
		"knockback": 2.4,
		"desc": "全息瞄具制式突击步枪，站在自建二层混凝土高台上全自动压制尸潮"
	},

	# --- 1x1x1 自由叠放现代建材方块 & 功能机关方块 ---
	"wood_crate": {
		"name": "木质货运箱块",
		"kind": "block",
		"hp": 130.0,
		"solid": true,
		"tex_top": "crate_wood",
		"tex_side": "crate_wood",
		"tex_bot": "crate_wood",
		"desc": "轻便 1×1×1 木箱方块，适合快速搭阶梯、二层射击高台与初期矮墙"
	},
	"red_brick": {
		"name": "实心红砖墙块",
		"kind": "block",
		"hp": 300.0,
		"solid": true,
		"tex_top": "red_brick",
		"tex_side": "red_brick",
		"tex_bot": "red_brick",
		"desc": "坚固 1×1×1 现代红砖块，逐格垒筑标准防线城墙与射击垛口"
	},
	"concrete": {
		"name": "钢筋混凝土块",
		"kind": "block",
		"hp": 650.0,
		"solid": true,
		"tex_top": "concrete_block",
		"tex_side": "concrete_block",
		"tex_bot": "concrete_block",
		"desc": "高强度 1×1×1 钢筋混凝土块，能有效扛住CC98 的机械爪攻击"
	},
	"steel_block": {
		"name": "防爆装甲钢块",
		"kind": "block",
		"hp": 1250.0,
		"solid": true,
		"tex_top": "steel_plate",
		"tex_side": "steel_plate",
		"tex_bot": "steel_plate",
		"desc": "超高硬度 1×1×1 铆接防爆钢块，构筑核心堡垒首选"
	},
	"wire_trap": {
		"name": "高压铁丝电网块",
		"kind": "block",
		"hp": 240.0,
		"solid": false,
		"desc": "铺在城墙前地面的 1×1 高压电网刺带，使踏入的怪物减速 55% 并持续电击掉血"
	},
	"c4_bomb": {
		"name": "工业 C4 感应炸药块",
		"kind": "block",
		"hp": 120.0,
		"solid": false,
		"desc": "高威力现代爆破块！怪物贴近或被枪击中即刻引爆，轰碎周围整片怪群(不伤自家方块)"
	},

	# --- 浙大食堂 3D 实物餐品 (端走入快捷栏，左键/右键随时食用) ---
	"meal_drumstick": {
		"name": "留食大鸡腿套餐",
		"kind": "food",
		"heal": 65.0,
		"buff": "speed",
		"buff_sec": 75.0,
		"desc": "食堂招牌烤鸡腿配米饭西兰花！食用恢复 65 生命，并提升 25% 移动速度 (75秒)"
	},
	"meal_noodles": {
		"name": "大碗红烧牛肉面",
		"kind": "food",
		"heal": 110.0,
		"buff": "tough",
		"buff_sec": 90.0,
		"desc": "热气腾腾的牛肉面！食用大幅恢复 110 生命，并获得 25% 受伤减免 (90秒)"
	},
	"drink_americano": {
		"name": "早八续命冰美式",
		"kind": "food",
		"heal": 30.0,
		"buff": "haste",
		"buff_sec": 75.0,
		"desc": "提神醒脑冰美式！恢复 30 生命，枪械射速、换弹与挥棍速度提升 35% (75秒)"
	}
}

# 食堂档口窗口陈列的 3 款真实 3D 菜品
const CANTEEN_STALLS: Array[Dictionary] = [
	{
		"item_id": "meal_drumstick",
		"price": 15,
		"stall_title": "鸡腿饭",
		"offset_x": -3.2
	},
	{
		"item_id": "meal_noodles",
		"price": 20,
		"stall_title": "牛肉面",
		"offset_x": 0.0
	},
	{
		"item_id": "drink_americano",
		"price": 12,
		"stall_title": "冰美式",
		"offset_x": 3.2
	}
]

# 启真超市收银员 NPC 直接售卖商品目录（刷校园卡直接入背包/快捷栏）
const MARKET_SHOP_ITEMS: Array[Dictionary] = [
	{
		"id": "shop_brick",
		"title": "实心红砖墙块 ×24",
		"cost": 15,
		"icon": "red_brick",
		"item_id": "red_brick",
		"amount": 24,
		"ammo": 0,
		"desc": "300 HP 主力城墙方块，适合大面积垒筑防线与垛口"
	},
	{
		"id": "shop_concrete",
		"title": "钢筋混凝土块 ×16",
		"cost": 25,
		"icon": "concrete",
		"item_id": "concrete",
		"amount": 16,
		"ammo": 0,
		"desc": "650 HP 高强混凝土块，抵御电驴冲撞与机械爪猛击"
	},
	{
		"id": "shop_steel",
		"title": "防爆装甲钢块 ×10",
		"cost": 35,
		"icon": "steel_block",
		"item_id": "steel_block",
		"amount": 10,
		"ammo": 0,
		"desc": "1250 HP 超高硬度铆接钢块，核心堡垒首选"
	},
	{
		"id": "shop_wire",
		"title": "高压铁丝电网 ×5",
		"cost": 20,
		"icon": "wire_trap",
		"item_id": "wire_trap",
		"amount": 5,
		"ammo": 0,
		"desc": "铺在城墙前地面，使怪物减速 55% 并持续电击掉血"
	},
	{
		"id": "shop_c4",
		"title": "工业 C4 感应炸药 ×3",
		"cost": 25,
		"icon": "c4_bomb",
		"item_id": "c4_bomb",
		"amount": 3,
		"ammo": 0,
		"desc": "怪物靠近或枪击引爆，瞬间轰碎周围怪群(不伤自家方块)"
	},
	{
		"id": "shop_ammo",
		"title": "制式备用弹药箱 +60",
		"cost": 18,
		"icon": "hud_ammo",
		"item_id": "",
		"amount": 0,
		"ammo": 60,
		"desc": "直接补充 60 发通用备弹（供霰弹枪与突击步枪使用）"
	}
]

# 浙大校园特色现代怪物表（已优化前期爽快度与血量梯度）
const MONSTERS: Dictionary = {
	"cc98_senior": {
		"name": "赶DDL学长",
		"hp": 46.0,
		"speed": 2.30,
		"attack": 8.0,
		"coins": 10,
		"scale": 1.0
	},
	"qizhen_goose": {
		"name": "启真湖大鹅",
		"hp": 36.0,
		"speed": 3.70,
		"attack": 9.0,
		"coins": 12,
		"scale": 1.05
	},
	"ebike_rider": {
		"name": "紫金港狂飙小电驴",
		"hp": 80.0,
		"speed": 4.30,
		"attack": 12.0,
		"coins": 18,
		"scale": 1.05
	},
	"cc98": {
		"name": "CC98",
		"hp": 120.0,
		"speed": 2.15,
		"attack": 15.0,
		"coins": 22,
		"scale": 1.12
	},
	"laohe_boar": {
		"name": "老和山野猪",
		"hp": 195.0,
		"speed": 2.70,
		"attack": 18.0,
		"coins": 35,
		"scale": 1.22
	},
	"502": {
		"name": "502",
		"hp": 65.0,
		"speed": 3.2,
		"attack": 10.0,
		"coins": 15,
		"scale": 1.1
	},
	"course": {
		"name": "选课系统",
		"hp": 160.0,
		"speed": 2.25,
		"attack": 16.0,
		"coins": 30,
		"scale": 1.0
	},
	"twelve_run": {
		"name": "十二分钟跑",
		"hp": 90.0,
		"speed": 4.80,
		"attack": 11.0,
		"coins": 20,
		"scale": 1.0
	}
}
