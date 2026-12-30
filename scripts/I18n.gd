class_name GameI18n
extends Node


signal lang_changed(new_lang: String)

const LANGS := ["zh", "en", "ja"]
const LANG_LABELS := {
	"zh": "中文",
	"en": "EN",
	"ja": "日本語",
}

var current_lang: String = "zh"

const DICT: Dictionary = {


	"app_title": {"zh": "氪金坦克", "en": "Gacha Tanks", "ja": "Gacha Tanks"},
	"nav_home": {"zh": "首页", "en": "Home", "ja": "ホーム"},
	"nav_workshop": {"zh": "整备", "en": "Workshop", "ja": "整備"},
	"nav_campaign": {"zh": "战役", "en": "Campaign", "ja": "キャンペーン"},
	"nav_endless": {"zh": "无尽", "en": "Endless", "ja": "エンドレス"},
	"nav_hangar": {"zh": "图鉴", "en": "Codex", "ja": "図鑑"},
	"nav_gacha": {"zh": "招募", "en": "Recruit", "ja": "スカウト"},
	"btn_quick_battle": {"zh": "快速开战", "en": "Quick Battle", "ja": "すぐ出撃"},
	"btn_save_modal": {"zh": "存档", "en": "Save", "ja": "セーブ"},
	"wallet_tickets": {"zh": "招募券", "en": "Tickets", "ja": "スカウト券"},
	"wallet_starlight": {"zh": "星辉", "en": "Starlight", "ja": "星の輝き"},
	"audio_on": {"zh": "音效:开", "en": "SFX:ON", "ja": "音:ON"},
	"audio_off": {"zh": "音效:关", "en": "SFX:OFF", "ja": "音:OFF"},


	"tier_limited": {"zh": "5★ 限定", "en": "5★ Limited", "ja": "5★ 限定"},
	"tier_legendary": {"zh": "4★ 传说", "en": "4★ Legend", "ja": "4★ 伝説"},
	"tier_epic": {"zh": "3★ 史诗", "en": "3★ Epic", "ja": "3★ エピック"},
	"tier_rare": {"zh": "2★ 稀有", "en": "2★ Rare", "ja": "2★ レア"},
	"tier_common": {"zh": "1★ 普通", "en": "1★ Common", "ja": "1★ コモン"},
	"tier_all": {"zh": "全稀有度", "en": "All Tiers", "ja": "全レア"},
	"faction_all": {"zh": "全阵营", "en": "All Factions", "ja": "全陣営"},
	"faction_star": {"zh": "星环联邦", "en": "Star-Ring Fed", "ja": "星環連邦"},
	"faction_magic": {"zh": "秘银塔议会", "en": "Mithril Council", "ja": "ミスリル評議会"},
	"faction_xian": {"zh": "太虚剑宗", "en": "Taixu Sword Sect", "ja": "太虚剣宗"},
	"faction_wild": {"zh": "野性领主", "en": "Wild Lords", "ja": "野生領主"},
	"faction_iron": {"zh": "铁血工造", "en": "Ironworks", "ja": "鉄血工造"},


	"home_eyebrow": {"zh": "Gacha Tanks", "en": "Gacha Tanks", "ja": "Gacha Tanks"},
	"home_live_badge": {"zh": "LIVE 动态立绘", "en": "LIVE Portrait", "ja": "LIVE 動画立ち絵"},
	"home_go_workshop": {"zh": "前往整备工坊", "en": "Open Workshop", "ja": "整備工房へ"},
	"home_go_campaign": {"zh": "主线战役", "en": "Campaign", "ja": "メイン戦役"},
	"home_go_endless": {"zh": "无尽肉鸽", "en": "Endless Rogue", "ja": "エンドレス"},
	"home_go_gacha": {"zh": "招募中心", "en": "Recruit Center", "ja": "スカウトへ"},
	"home_go_save": {"zh": "存档与设置", "en": "Save & Settings", "ja": "セーブと設定"},
	"home_stats_pilots": {"zh": "已拥有机师", "en": "Pilots Owned", "ja": "所持パイロット"},
	"home_stats_weapons": {"zh": "神铸专武", "en": "Divine Weapons", "ja": "神鋳専用武器"},
	"home_stats_cosmetics": {"zh": "霓虹外观", "en": "Cosmetics", "ja": "コスメティック"},
	"home_stats_campaign": {"zh": "战役进度", "en": "Campaign Clear", "ja": "戦役クリア"},
	"home_stats_endless": {"zh": "无尽最高波次", "en": "Endless Best", "ja": "無尽最高ウェーブ"},


	"hangar_title": {"zh": "全员图鉴 · 105 名机师", "en": "Pilot Codex · 105 Pilots", "ja": "パイロット図鑑 · 全105名"},
	"hangar_search": {"zh": "搜索机师名 / ID / 载具...", "en": "Search pilot name / ID...", "ja": "パイロット名 / ID で検索..."},
	"hangar_owned_only": {"zh": "仅看已拥有", "en": "Owned Only", "ja": "所持のみ"},
	"hangar_live_only": {"zh": "仅看 LIVE", "en": "LIVE Only", "ja": "LIVEのみ"},
	"hangar_deploy": {"zh": "设为出战机师", "en": "Deploy Pilot", "ja": "出撃機体に設定"},
	"hangar_deployed": {"zh": "当前出战中", "en": "Active Pilot", "ja": "出撃中"},
	"hangar_detail_btn": {"zh": "查看详情 / 出战", "en": "Details / Deploy", "ja": "詳細 / 出撃"},
	"hangar_sort_rarity": {"zh": "按稀有度排序", "en": "Sort by Rarity", "ja": "レア度順"},
	"hangar_sort_owned": {"zh": "按已拥有优先", "en": "Owned First", "ja": "所持優先"},
	"hangar_sort_faction": {"zh": "按阵营排序", "en": "Sort by Faction", "ja": "陣営順"},
	"hangar_count": {"zh": "显示 %d / %d 名机师（已拥有 %d）", "en": "Showing %d / %d pilots (%d owned)", "ja": "表示 %d / %d 名（所持 %d）"},
	"hangar_active": {"zh": "出战中", "en": "Active", "ja": "出撃中"},
	"hangar_owned": {"zh": "已拥有", "en": "Owned", "ja": "所持"},
	"hangar_codex": {"zh": "图鉴", "en": "Codex", "ja": "図鑑"},
	"faction_arcane": {"zh": "秘银圣庭", "en": "Mithril Court", "ja": "ミスリル聖庭"},
	"faction_xian_full": {"zh": "太虚仙宗", "en": "Taixu Immortal Sect", "ja": "太虚仙宗"},
	"hangar_locked": {"zh": "未招募", "en": "Locked", "ja": "未所持"},


	"workshop_title": {"zh": "整备工坊 · 实机试射与 80 外观预览", "en": "Workshop · Live Test-Fire & 80 Cosmetics", "ja": "整備工房 · 試射＆80外観プレビュー"},
	"workshop_test_fire": {"zh": "实机试射", "en": "Test Fire", "ja": "試射する"},
	"workshop_exclusive_active": {"zh": "神铸专武 #2（已自动启用）", "en": "Divine Weapon #2 (Active)", "ja": "神鋳専用武器 #2（有効）"},
	"workshop_builtin_active": {"zh": "预装专武 #1（当前）", "en": "Built-in Weapon #1 (Active)", "ja": "標準専用武器 #1（有効）"},


	"campaign_title": {"zh": "主线战役 · 12 关", "en": "Main Campaign · 12 Stages", "ja": "メインキャンペーン · 全12話"},
	"campaign_launch": {"zh": "开始挑战", "en": "Launch Stage", "ja": "出撃する"},
	"campaign_cleared": {"zh": "已通关", "en": "Cleared", "ja": "クリア済"},
	"endless_title": {"zh": "无尽肉鸽 · 词条与遗物三选一", "en": "Endless Roguelite · Perks & Relics", "ja": "エンドレス · 遺物3択ドラフト"},
	"endless_start": {"zh": "开始无尽挑战", "en": "Start Endless Run", "ja": "エンドレス開始"},
	"endless_continue": {"zh": "继续下一波", "en": "Next Wave", "ja": "次のウェーブへ"},


	"banner_up_kugong": {"zh": "星环池", "en": "Star UP ", "ja": "星環UP"},
	"banner_up_algebra": {"zh": "秘银池", "en": "Mithril UP ", "ja": "秘銀UP"},
	"banner_up_aegis": {"zh": "太虚池", "en": "Taixu UP ", "ja": "太虚UP"},
	"banner_up_valkyrie": {"zh": "野性池", "en": "Wild UP ", "ja": "野生UP"},
	"banner_up_marshal": {"zh": "铁血池", "en": "Iron UP ", "ja": "鉄血UP"},
	"banner_standard": {"zh": "常驻池", "en": "Standard", "ja": "恒常"},
	"banner_weapon": {"zh": "武器池", "en": "Weapons", "ja": "武器"},
	"banner_cosmetic": {"zh": "外观池", "en": "Cosmetics", "ja": "外観"},
	"gacha_pull_1": {"zh": "单抽 (160)", "en": "1× Pull (160)", "ja": "単発 (160)"},
	"gacha_pull_10": {"zh": "十抽 (1600)", "en": "10× Pull (1600)", "ja": "10連 (1600)"},
	"gacha_pull_100": {"zh": "◆ 百连流光雨 (16000)", "en": "◆ 100× Meteor Rain (16000)", "ja": "◆ 100連 流星雨 (16000)"},
	"gacha_free_6480": {"zh": "免费充值 6480（人机验证）", "en": "Free +6480 Tickets (CAPTCHA)", "ja": "無料チャージ +6480（認証）"},
	"gacha_checkin": {"zh": "每日签到", "en": "Daily Check-in", "ja": "デイリー受取"},
	"gacha_checkin_done": {"zh": "今日已签", "en": "Checked In", "ja": "受取済"},
	"gacha_starlight_shop": {"zh": "◆ 星辉直兑商店（神铸专武 & 霓虹外观）", "en": "◆ Starlight Exchange (Divine Weapons & Cosmetics)", "ja": "◆ 星の輝き交換所（神鋳武器＆外観）"},
	"gacha_redeem": {"zh": "直兑", "en": "Exchange", "ja": "交換"},
	"gacha_owned": {"zh": "已拥有", "en": "Owned", "ja": "所持済"},
	"gacha_reveal_all": {"zh": "◆ 全部翻开", "en": "◆ Reveal All", "ja": "◆ すべて開く"},
	"gacha_skip": {"zh": "跳过演出", "en": "Skip", "ja": "スキップ"},
	"gacha_again_1": {"zh": "再来单抽 (160)", "en": "1× Again (160)", "ja": "もう1回 (160)"},
	"gacha_again_10": {"zh": "再来十抽 (1600)", "en": "10× Again (1600)", "ja": "もう10連 (1600)"},
	"gacha_again_100": {"zh": "再来百连 (16000)", "en": "100× Again (16000)", "ja": "もう100連 (16000)"},
	"gacha_accept": {"zh": "收下", "en": "Collect", "ja": "受け取る"},


	"captcha_title": {"zh": "免费充值中心 · 过人机验证领 +6,480 招募券", "en": "Free Top-Up Center · Pass CAPTCHA for +6,480 Tickets", "ja": "無料チャージ · 認証クリアで +6,480 券"},
	"captcha_close": {"zh": "× 关闭", "en": "× Close", "ja": "× 閉じる"},
	"captcha_footer": {"zh": "完成验证后将自动发放 +6,480 招募券", "en": "Passing any mini-game instantly grants +6,480 Tickets", "ja": "認証クリアで +6,480 スカウト券を即時付与"},


	"save_title": {"zh": "存档与设置", "en": "Save & Settings", "ja": "セーブと設定"},
	"save_desc": {"zh": "粘贴本版导出的完整 JSON。导入会替换当前进度，并保留一份导入前的备份。", "en": "Paste a full save exported by this version. Import replaces your progress and keeps one backup.", "ja": "このバージョンの JSON を貼り付けてください。現在の進行状況をバックアップして置き換えます。"},
	"save_backup": {"zh":"读取导入前备份","en":"Load backup","ja":"バックアップ読込"},
	"save_backup_read": {"zh":"已读取导入前的存档。点击「导入」恢复，当前进度会另行备份。","en":"Backup loaded. Select Import to restore it and back up your current progress.","ja":"バックアップを読み込みました。インポートで復元し、現在の進行状況を保存します。"},
	"save_import_btn": {"zh": "导入存档", "en": "Import save", "ja": "セーブをインポート"},
	"save_export_btn": {"zh": "导出当前存档 JSON", "en": "Export Current JSON", "ja": "現在のJSONを書き出す"},
	"save_lang_label": {"zh": "界面语言：", "en": "Language:", "ja": "表示言語："},
	"save_audio_label": {"zh": "音频控制：", "en": "Audio:", "ja": "オーディオ："},
	"save_bgm_nomusic": {"zh": "背景音乐已关闭", "en": "Background music off", "ja": "BGM オフ"},
	"save_bgm_personal": {"zh": "已找到本地背景音乐", "en": "Local music available", "ja": "ローカルの BGM を検出しました"},


	"battle_back": {"zh": "返回机库", "en": "Back to Hangar", "ja": "格納庫へ戻る"},
	"battle_turn_player": {"zh": "玩家回合", "en": "Player Turn", "ja": "プレイヤーのターン"},
	"battle_turn_enemy": {"zh": "敌方回合", "en": "Enemy Turn", "ja": "敵のターン"},
	"battle_wind": {"zh": "风速", "en": "Wind", "ja": "風速"},
	"battle_fire_hint": {"zh": "A/D 移动 · W/S 调角 · 按住 Space 蓄力发射", "en": "A/D Move · W/S Aim · Hold Space to Fire", "ja": "A/D 移動 · W/S 角度 · Space 長押しで発射"},
}


func set_lang(lang: String, persist: bool = true) -> void:
	var target := lang if LANGS.has(lang) else "zh"
	if target == current_lang and not persist:
		return
	current_lang = target
	if persist:
		var store := get_node_or_null("/root/ProfileStore") as GameProfileStore
		if store != null:
			store.set_lang(target)
	lang_changed.emit(current_lang)


func cycle_lang() -> String:
	var idx := LANGS.find(current_lang)
	var next := str(LANGS[(idx + 1) % LANGS.size()])
	set_lang(next, true)
	return next


func t(key: String, fallback: String = "") -> String:
	if DICT.has(key):
		var entry: Dictionary = DICT[key]
		if entry.has(current_lang):
			return str(entry[current_lang])
		if entry.has("zh"):
			return str(entry["zh"])
	return fallback if not fallback.is_empty() else key


func tr_tier(tier: String) -> String:
	var key := "tier_" + tier
	return t(key, tier)


func tr_faction(faction_id: String, zh_fallback: String = "") -> String:
	var key := "faction_" + faction_id
	if DICT.has(key):
		return t(key)
	return zh_fallback if not zh_fallback.is_empty() else faction_id


func has_cjk(text: String) -> bool:
	for i in range(text.length()):
		var cp := text.unicode_at(i)
		if (cp >= 0x4E00 and cp <= 0x9FFF) or (cp >= 0x3400 and cp <= 0x4DBF):
			return true
	return false
