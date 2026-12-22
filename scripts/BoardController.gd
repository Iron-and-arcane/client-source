extends Node3D

const GameL10n := preload("res://scripts/GameL10n.gd")
const APP_VERSION := "v0.1.21-beta"
const LANE_X := [-2.04, 0.0, 2.04]
const COLOR_HEX := {
	"Red": Color(0.84, 0.23, 0.19),
	"Green": Color(0.20, 0.66, 0.28),
	"Blue": Color(0.18, 0.48, 0.88),
	"Black": Color(0.46, 0.26, 0.62),
	"Yellow": Color(0.84, 0.68, 0.22),
	"None": Color(0.45, 0.46, 0.48)
}
const COLOR_SHORT := {"Red": "P", "Green": "V", "Blue": "S", "Black": "M"}
const COLOR_SHORT_EN := {"Red": "R", "Green": "G", "Blue": "U", "Black": "B"}

const DIFFICULTY_INFO := {
	"easy": "Helppo (Vapaa magia): Kaikki kortit ja loitsut käyvät mille tahansa kaistalle ilman värirajaa. Saman värin kaistabonus toimii silti. Botti pelaa rennosti eikä osta kaupasta.",
	"normal": "Normaali (Suositus): Tarvitset vähintään 1 elävän samanvärisen sankarin jollain kaistalla. Omalla kaistalla bonus (-1 mana / +1/+1). Botti tähtää fiksusti ja käy kaupassa.",
	"hard": "Vaikea (Tiukat kaistavärit): Kortti/loitsu vaatii samanvärisen elävän sankarin juuri kyseisellä kaistalla (ristikaistaloitsut yltävät muualle). Botti lukee taisteluennusteen ja ostaa esineitä."
}
const DIFFICULTY_LABELS := {"easy": "Helppo", "normal": "Normaali", "hard": "Vaikea"}

@onready var camera: Camera3D = $Camera3D
@onready var sfx_player: AudioStreamPlayer = $SfxPlayer

@onready var round_label: Label = $MobileHud/TopBar/VBox/RoundLabel
@onready var turn_label: Label = $MobileHud/TopBar/VBox/TitleLabel
@onready var mana_label: Label = $MobileHud/TopBar/ManaBadge/ManaValue
@onready var gold_label: Label = $MobileHud/TopBar/GoldBadge/GoldValue
@onready var mute_button: Button = $MobileHud/TopBar/MuteBtn
@onready var help_button: Button = $MobileHud/TopBar/HelpBtn
@onready var new_game_button: Button = $MobileHud/TopBar/NewGameBtn
@onready var lane_buttons: Array[Button] = [
	$MobileHud/BottomArea/LaneTabs/Lane1Btn,
	$MobileHud/BottomArea/LaneTabs/Lane2Btn,
	$MobileHud/BottomArea/LaneTabs/Lane3Btn,
	$MobileHud/BottomArea/LaneTabs/OverviewBtn
]

@onready var deploy_panel: PanelContainer = $MobileHud/BottomArea/DeployPanel
@onready var deploy_title: Label = $MobileHud/BottomArea/DeployPanel/VBox/DeployTitle
@onready var deploy_choices: HBoxContainer = $MobileHud/BottomArea/DeployPanel/VBox/DeployScroll/DeployChoices

@onready var spell_toast: PanelContainer = $MobileHud/SpellToast
@onready var toast_art: TextureRect = $MobileHud/SpellToast/HBox/ToastArt
@onready var toast_who: Label = $MobileHud/SpellToast/HBox/VB/ToastWho
@onready var toast_card: Label = $MobileHud/SpellToast/HBox/VB/ToastCard
@onready var toast_desc: Label = $MobileHud/SpellToast/HBox/VB/ToastDesc

@onready var shop_panel: PanelContainer = $MobileHud/ShopPanel
@onready var shop_title_lbl: Label = $MobileHud/ShopPanel/VBox/Header/Title
@onready var shop_gold_label: Label = $MobileHud/ShopPanel/VBox/Header/ShopGold
@onready var shop_hero_cards: HBoxContainer = $MobileHud/ShopPanel/VBox/ShopHeroScroll/ShopHeroCards
@onready var shop_items_box: VBoxContainer = $MobileHud/ShopPanel/VBox/ShopItemsScroll/ShopItems
@onready var shop_reroll_btn: Button = $MobileHud/ShopPanel/VBox/ShopControlsRow/RerollBtn
@onready var shop_upgrade_btn: Button = $MobileHud/ShopPanel/VBox/ShopControlsRow/UpgradeShopBtn
@onready var shop_skip_btn: Button = $MobileHud/ShopPanel/VBox/SkipShopBtn

@onready var setup_panel: PanelContainer = $MobileHud/SetupPanel
@onready var setup_title_lbl: Label = $MobileHud/SetupPanel/VBox/HeaderRow/Title
@onready var setup_feedback_btn: Button = $MobileHud/SetupPanel/VBox/HeaderRow/PalauteBtn
@onready var server_btn: Button = $MobileHud/SetupPanel/VBox/UtilityRow/ServerBtn
@onready var setup_help_btn: Button = $MobileHud/SetupPanel/VBox/UtilityRow/SetupHelpBtn
@onready var edit_team_btn: Button = $MobileHud/SetupPanel/VBox/UtilityRow/EditTeamBtn
@onready var utility_row: HBoxContainer = $MobileHud/SetupPanel/VBox/UtilityRow
@onready var collection_label: Label = $MobileHud/SetupPanel/VBox/CollectionLabel
@onready var mode_buttons_row: HBoxContainer = $MobileHud/SetupPanel/VBox/ModeButtons
@onready var run10_btn: Button = $MobileHud/SetupPanel/VBox/ModeButtons/Run10Btn
@onready var run5_btn: Button = $MobileHud/SetupPanel/VBox/ModeButtons/Run5Btn
@onready var quick_btn: Button = $MobileHud/SetupPanel/VBox/ModeButtons/QuickBtn
@onready var pvp_btn: Button = $MobileHud/SetupPanel/VBox/ModeButtons/PvPBtn
@onready var diff_buttons_row: HBoxContainer = $MobileHud/SetupPanel/VBox/DiffButtons
@onready var easy_btn: Button = $MobileHud/SetupPanel/VBox/DiffButtons/EasyBtn
@onready var normal_btn: Button = $MobileHud/SetupPanel/VBox/DiffButtons/NormalBtn
@onready var hard_btn: Button = $MobileHud/SetupPanel/VBox/DiffButtons/HardBtn
@onready var diff_desc_label: Label = $MobileHud/SetupPanel/VBox/DiffDesc
@onready var selected_hero_row: HBoxContainer = $MobileHud/SetupPanel/VBox/SelectedHeroRow
@onready var filter_row: HBoxContainer = $MobileHud/SetupPanel/VBox/FilterRow
@onready var filter_all_btn: Button = $MobileHud/SetupPanel/VBox/FilterRow/AllBtn
@onready var filter_red_btn: Button = $MobileHud/SetupPanel/VBox/FilterRow/RedBtn
@onready var filter_green_btn: Button = $MobileHud/SetupPanel/VBox/FilterRow/GreenBtn
@onready var filter_blue_btn: Button = $MobileHud/SetupPanel/VBox/FilterRow/BlueBtn
@onready var filter_black_btn: Button = $MobileHud/SetupPanel/VBox/FilterRow/BlackBtn
@onready var hero_gallery_scroll: ScrollContainer = $MobileHud/SetupPanel/VBox/HeroGalleryScroll
@onready var hero_gallery_grid: GridContainer = $MobileHud/SetupPanel/VBox/HeroGalleryScroll/HeroGalleryGrid
@onready var play_spacer: Control = $MobileHud/SetupPanel/VBox/PlaySpacer
@onready var setup_hero_name_lbl: Label = $MobileHud/SetupPanel/VBox/SetupInspectPanel/HBox/HeroInfo/HeroName
@onready var setup_hero_passive_lbl: Label = $MobileHud/SetupPanel/VBox/SetupInspectPanel/HBox/HeroInfo/HeroPassive
@onready var setup_sig_holder: VBoxContainer = $MobileHud/SetupPanel/VBox/SetupInspectPanel/HBox/SigHolder
@onready var deck_mode_row: HBoxContainer = $MobileHud/SetupPanel/VBox/DeckModeRow
@onready var auto_deck_btn: Button = $MobileHud/SetupPanel/VBox/DeckModeRow/AutoDeckBtn
@onready var custom_deck_btn: Button = $MobileHud/SetupPanel/VBox/DeckModeRow/CustomDeckBtn
@onready var edit_deck_btn: Button = $MobileHud/SetupPanel/VBox/DeckModeRow/EditDeckBtn
@onready var continue_run_btn: Button = $MobileHud/SetupPanel/VBox/ActionBottomRow/ContinueRunBtn
@onready var start_match_btn: Button = $MobileHud/SetupPanel/VBox/ActionBottomRow/StartMatchBtn
@onready var team_done_btn: Button = $MobileHud/SetupPanel/VBox/ActionBottomRow/TeamDoneBtn
@onready var bottom_safe_spacer: Control = $MobileHud/SetupPanel/VBox/BottomSafeSpacer

@onready var run_map_panel: PanelContainer = $MobileHud/RunMapPanel
@onready var run_title_lbl: Label = $MobileHud/RunMapPanel/VBox/Header/RunTitle
@onready var view_deck_btn: Button = $MobileHud/RunMapPanel/VBox/Header/ViewDeckBtn
@onready var run_menu_btn: Button = $MobileHud/RunMapPanel/VBox/Header/RunMenuBtn
@onready var map_feedback_btn: Button = $MobileHud/RunMapPanel/VBox/Header/MapFeedbackBtn
@onready var run_relics_lbl: Label = $MobileHud/RunMapPanel/VBox/RelicsLabel
@onready var run_team_row: HBoxContainer = $MobileHud/RunMapPanel/VBox/TeamRow
@onready var run_nodes_scroll: ScrollContainer = $MobileHud/RunMapPanel/VBox/MapFrame/NodesScroll
@onready var run_nodes_list: VBoxContainer = $MobileHud/RunMapPanel/VBox/MapFrame/NodesScroll/NodesList
@onready var run_next_btn: Button = $MobileHud/RunMapPanel/VBox/NextStopBtn

@onready var reward_panel: PanelContainer = $MobileHud/RewardPanel
@onready var reward_title_lbl: Label = $MobileHud/RewardPanel/VBox/RewardTitle
@onready var reward_sub_lbl: Label = $MobileHud/RewardPanel/VBox/RewardSub
@onready var reward_hero_row: HBoxContainer = $MobileHud/RewardPanel/VBox/RewardHeroRow
@onready var reward_choices_box: VBoxContainer = $MobileHud/RewardPanel/VBox/RewardChoicesScroll/RewardChoices
@onready var skip_reward_btn: Button = $MobileHud/RewardPanel/VBox/SkipRewardBtn

@onready var deck_view_panel: PanelContainer = $MobileHud/DeckViewPanel
@onready var deck_title_lbl: Label = $MobileHud/DeckViewPanel/VBox/Header/DeckTitle
@onready var close_deck_top_btn: Button = $MobileHud/DeckViewPanel/VBox/Header/CloseDeckTopBtn
@onready var deck_sub_lbl: Label = $MobileHud/DeckViewPanel/VBox/DeckSubLabel
@onready var deck_list_box: VBoxContainer = $MobileHud/DeckViewPanel/VBox/DeckScroll/DeckList
@onready var close_deck_bottom_btn: Button = $MobileHud/DeckViewPanel/VBox/CloseDeckBottomBtn

@onready var deck_builder_panel: PanelContainer = $MobileHud/DeckBuilderPanel
@onready var db_title_lbl: Label = $MobileHud/DeckBuilderPanel/VBox/Header/DeckBuildTitle
@onready var db_save_close_btn: Button = $MobileHud/DeckBuilderPanel/VBox/BottomActions/SaveCloseDeckBuildBtn
@onready var db_progress: ProgressBar = $MobileHud/DeckBuilderPanel/VBox/DeckProgress
@onready var db_stats_lbl: Label = $MobileHud/DeckBuilderPanel/VBox/DeckStatsLabel
@onready var db_slot1_btn: Button = $MobileHud/DeckBuilderPanel/VBox/SlotsRow/Slot1Btn
@onready var db_slot2_btn: Button = $MobileHud/DeckBuilderPanel/VBox/SlotsRow/Slot2Btn
@onready var db_slot3_btn: Button = $MobileHud/DeckBuilderPanel/VBox/SlotsRow/Slot3Btn
@onready var db_sub_lbl: Label = $MobileHud/DeckBuilderPanel/VBox/DeckBuildSub
@onready var db_all_btn: Button = $MobileHud/DeckBuilderPanel/VBox/FilterRow/DbAllBtn
@onready var db_picked_btn: Button = $MobileHud/DeckBuilderPanel/VBox/FilterRow/DbPickedBtn
@onready var db_creep_btn: Button = $MobileHud/DeckBuilderPanel/VBox/FilterRow/DbCreepBtn
@onready var db_spell_btn: Button = $MobileHud/DeckBuilderPanel/VBox/FilterRow/DbSpellBtn
@onready var db_imp_btn: Button = $MobileHud/DeckBuilderPanel/VBox/FilterRow/DbImpBtn
@onready var db_team_col_toggle: Button = $MobileHud/DeckBuilderPanel/VBox/FilterRow/TeamColToggle
@onready var db_autofill_btn: Button = $MobileHud/DeckBuilderPanel/VBox/ActionRow/AutoFillBtn
@onready var db_clear_btn: Button = $MobileHud/DeckBuilderPanel/VBox/ActionRow/ClearDeckBtn
@onready var db_scroll: ScrollContainer = $MobileHud/DeckBuilderPanel/VBox/CardsScroll
@onready var db_cards_list: VBoxContainer = $MobileHud/DeckBuilderPanel/VBox/CardsScroll/CardsList

@onready var help_panel: PanelContainer = $MobileHud/HelpPanel
@onready var help_text: RichTextLabel = $MobileHud/HelpPanel/VBox/HelpScroll/HelpText
@onready var close_help_top_btn: Button = $MobileHud/HelpPanel/VBox/Header/CloseTopBtn
@onready var close_help_bottom_btn: Button = $MobileHud/HelpPanel/VBox/CloseBottomBtn

@onready var quickmatch_panel: PanelContainer = $MobileHud/QuickmatchPanel
@onready var qm_status_lbl: Label = $MobileHud/QuickmatchPanel/VBox/QmStatus
@onready var player_name_edit: LineEdit = $MobileHud/QuickmatchPanel/VBox/NameRow/PlayerNameEdit
@onready var server_url_edit: LineEdit = $MobileHud/QuickmatchPanel/VBox/UrlRow/ServerUrlEdit
@onready var save_url_btn: Button = $MobileHud/QuickmatchPanel/VBox/UrlRow/SaveUrlBtn
@onready var queue_action_btn: Button = $MobileHud/QuickmatchPanel/VBox/QueueActionBtn
@onready var close_qm_btn: Button = $MobileHud/QuickmatchPanel/VBox/CloseQmBtn

@onready var end_panel: PanelContainer = $MobileHud/EndPanel
@onready var end_title: Label = $MobileHud/EndPanel/VBox/EndTitle
@onready var end_sub: Label = $MobileHud/EndPanel/VBox/EndSub
@onready var restart_btn: Button = $MobileHud/EndPanel/VBox/RestartBtn
@onready var end_feedback_btn: Button = $MobileHud/EndPanel/VBox/EndFeedbackBtn

@onready var feedback_panel: PanelContainer = $MobileHud/FeedbackPanel
@onready var fb_up_btn: Button = $MobileHud/FeedbackPanel/VBox/RatingRow/FbUpBtn
@onready var fb_down_btn: Button = $MobileHud/FeedbackPanel/VBox/RatingRow/FbDownBtn
@onready var fb_cat_all_btn: Button = $MobileHud/FeedbackPanel/VBox/CatRow/FbCatAllBtn
@onready var fb_cat_bug_btn: Button = $MobileHud/FeedbackPanel/VBox/CatRow/FbCatBugBtn
@onready var fb_cat_bal_btn: Button = $MobileHud/FeedbackPanel/VBox/CatRow/FbCatBalBtn
@onready var fb_cat_ui_btn: Button = $MobileHud/FeedbackPanel/VBox/CatRow/FbCatUiBtn
@onready var fb_text_edit: TextEdit = $MobileHud/FeedbackPanel/VBox/FbTextEdit
@onready var fb_ctx_lbl: Label = $MobileHud/FeedbackPanel/VBox/FbContextLbl
@onready var fb_status_lbl: Label = $MobileHud/FeedbackPanel/VBox/FbStatusLbl
@onready var fb_close_btn: Button = $MobileHud/FeedbackPanel/VBox/FbBtnRow/CloseFbBtn
@onready var fb_send_btn: Button = $MobileHud/FeedbackPanel/VBox/FbBtnRow/SendFbBtn

@onready var bottom_area: VBoxContainer = $MobileHud/BottomArea
@onready var inspect_panel: PanelContainer = $MobileHud/BottomArea/InspectPanel
@onready var inspect_title: Label = $MobileHud/BottomArea/InspectPanel/VBox/InspectHeader/InspectTitle
@onready var close_inspect_btn: Button = $MobileHud/BottomArea/InspectPanel/VBox/InspectHeader/CloseInspectBtn
@onready var inspect_stats: Label = $MobileHud/BottomArea/InspectPanel/VBox/InspectStats
@onready var inspect_text: Label = $MobileHud/BottomArea/InspectPanel/VBox/InspectText
@onready var hint_label: Label = $MobileHud/BottomArea/HintLabel
@onready var hand_scroll: ScrollContainer = $MobileHud/BottomArea/HandScroll
@onready var hand_container: HBoxContainer = $MobileHud/BottomArea/HandScroll/HandCards
@onready var action_row: HBoxContainer = $MobileHud/BottomArea/ActionRow
@onready var cast_btn: Button = $MobileHud/BottomArea/ActionRow/CastBtn
@onready var pass_btn: Button = $MobileHud/BottomArea/ActionRow/PassBtn

var engine: MatchEngine
var meta: MetaProgress
var _ui_rng := RandomNumberGenerator.new()
var _cards_raw: Array = []
var _art_by_file := {}
var _board_root: Node3D
var _props_container: Node3D
var _units_container: Node3D
var _slots_container: Node3D
var _vfx_container: Node3D
var _arrows_container: Node3D

var _unit_nodes := {}
var _slot_pads := []
var _tower_hp_labels := []
var _tower_mana_labels := []
var _tower_nodes := []
var _imp_containers := []
var _default_item_art: Texture2D = null

var _chosen_heroes: Array[String] = ["Axe", "Drow Ranger", "Crystal Maiden", "Debbi the Cunning", "Bounty Hunter"]
var _active_pick_slot: int = 0
var _inspected_setup_hero: String = "Axe"
var _hero_filter_color: String = "All"
var _setup_team_mode: bool = false
var _shop_selected_hero: String = ""
var _game_mode: String = "run10"
var _active_run: Dictionary = {}
var _reward_queue: Array = []
var _reward_selected_hero: String = ""
var _in_run_battle: bool = false
var _end_handled_for_round: bool = false
var _end_screen_dismissed: bool = false
var _advance_step_after_rewards: bool = false
var _last_xp_summary: String = ""
var _use_custom_deck: bool = false
var _db_slot: int = 0
var _match_id_str: String = ""
var _match_started_msec: int = 0
var _match_in_progress: bool = false
var _match_deck_source: String = ""
var _match_deck_counts: Dictionary = {}
var _match_shop_buys: Array = []
var _match_cards_played: int = 0
var _match_node_title: String = ""
var _db_type_filter: String = "All"
var _db_team_only: bool = true

var _selected_difficulty: String = "normal"
var _selected_deploy_hero: String = ""
var _selected_hand_uid: String = ""
var _selected_board_unit: CardUnit3D = null
var _active_view: int = 1
var _cam_tween: Tween
var _is_muted: bool = true
var _is_busy: bool = false
var _toast_seq: int = 0
var _opp_reveal_panel: PanelContainer = null
var _opp_reveal_art_frame: PanelContainer = null
var _opp_reveal_art: TextureRect = null
var _opp_reveal_mana_lbl: Label = null
var _opp_reveal_stats_bar: PanelContainer = null
var _opp_reveal_stats_lbl: Label = null
var _opp_reveal_who_lbl: Label = null
var _opp_reveal_type_lbl: Label = null
var _opp_reveal_card_lbl: Label = null
var _opp_reveal_desc_lbl: Label = null
var _opp_reveal_target_lbl: Label = null
var _opp_reveal_hint_lbl: Label = null
var _opp_reveal_seq: int = 0
var _opp_reveal_dismissed: bool = false
var _hud_base_offsets := {}

var _ws := WebSocketPeer.new()
var _pvp_connecting: bool = false
var _pvp_active: bool = false
var _pvp_queued: bool = false
var _pvp_auto_queue: bool = false
var _pvp_opp_name: String = ""
var _pvp_pending_syncs: Array = []
var _pvp_animating: bool = false
var _pvp_reconnecting: bool = false
var _pvp_reconnect_elapsed: float = 0.0
var _pvp_reconnect_retry_t: float = 0.0
var _pvp_queue_elapsed: float = 0.0
var _pvp_queue_base_txt: String = ""

var _cloud_push_inflight: bool = false
var _cloud_push_dirty: bool = false
var _cloud_sync_label: String = ""

var _tutorial_active: bool = false
var _tutorial_banner: PanelContainer = null
var _tutorial_banner_lbl: Label = null
var _tutorial_prompt_panel: PanelContainer = null

var _fast_combat: bool = false
var _lang: String = "fi"
var _lang_setup_btn: Button = null
var _settings_lang_btn: Button = null
var _nickname_prompt_panel: PanelContainer = null
var _nick_prompt_edit: LineEdit = null
var _nick_title_lbl: Label = null
var _nick_desc_lbl: Label = null
var _nick_save_btn: Button = null
var _settings_panel: PanelContainer = null
var _settings_title_lbl: Label = null
var _settings_close_btn: Button = null
var _settings_nm_hdr: Label = null
var _settings_nm_save_btn: Button = null
var _settings_av_hdr: Label = null
var _settings_guide_hdr: Label = null
var _settings_tut_btn: Button = null
var _settings_help_btn: Button = null
var _settings_srv_hdr: Label = null
var _settings_sync_btn: Button = null
var _settings_srv_btn: Button = null
var _settings_fb_btn: Button = null
var _settings_name_edit: LineEdit = null
var _settings_mute_btn: Button = null
var _settings_speed_btn: Button = null
var _settings_cloud_lbl: Label = null

var _tut_title_lbl: Label = null
var _tut_desc_lbl: Label = null
var _tut_skip_btn: Button = null
var _tut_go_btn: Button = null

var _leaderboard_panel: PanelContainer = null
var _lb_title_lbl: Label = null
var _lb_close_btn: Button = null
var _lb_refresh_btn: Button = null
var _lb_tab_overall_btn: Button = null
var _lb_tab_daily_btn: Button = null
var _lb_tab: String = "overall"
var _lb_list_box: VBoxContainer = null
var _lb_status_lbl: Label = null

var _daily_mode_btn: Button = null
var _daily_lb_btn: Button = null
var _in_daily_challenge: bool = false
var _daily_spec: Dictionary = {}
var _daily_entries: Array = []
var _daily_submitted: bool = false
var _daily_result_text: String = ""

var _puzzles_list: Array = []
var _selected_puzzle_idx: int = 0
var _active_puzzle_id: String = ""
var _puzzle_mode_btn: Button = null
var _puzzle_pick_btn: Button = null
var _puzzle_panel: PanelContainer = null
var _puzzle_title_lbl: Label = null
var _puzzle_close_btn: Button = null
var _puzzle_prog_lbl: Label = null
var _puzzle_list_box: VBoxContainer = null

var _end_qfb_row: HBoxContainer = null
var _end_qfb_up_btn: Button = null
var _end_qfb_down_btn: Button = null
var _end_qfb_status_lbl: Label = null
var _end_qfb_sent: bool = false

var _drag_active: bool = false
var _drag_start: Vector2 = Vector2.ZERO
var _drag_moved: bool = false

var _sfx_left: AudioStream
var _sfx_right: AudioStream
var _sfx_zoom_out: AudioStream
var _sfx_zoom_in: AudioStream
var _sfx_pickup: AudioStream
var _sfx_drop: AudioStream
var _sfx_drop_alt: AudioStream
var _sfx_death: AudioStream
var _sfx_death_alt: AudioStream
var _sfx_equip: AudioStream
var _sfx_shop_buy: AudioStream
var _sfx_shop_open: AudioStream
var _sfx_tower_hit: AudioStream
var _sfx_victory_stinger: AudioStream
var _sfx_defeat_stinger: AudioStream
var _sfx_horn: AudioStream
var _sfx_coin: AudioStream
var _sfx_duel: AudioStream

var _music_player: AudioStreamPlayer = null
var _music_muted: bool = false
var _music_mode: String = ""
var _music_menu_stream: AudioStream
var _music_battle_streams: Array[AudioStream] = []
var _music_battle_idx: int = 0
var _settings_music_btn: Button = null
var _sfx_end_played: bool = false

var _ui_icons: Dictionary = {}
var _ui_theme_texs: Dictionary = {}
var _radiance_theme: Theme = null
var _radiance_semibold: Font = null
var _setup_gauntlet_pips: HBoxContainer = null
var _inspect_fx_row: HBoxContainer = null
var _menu_video_wrap: Control = null
var _menu_video_player: VideoStreamPlayer = null
var _end_video_wrap: Control = null
var _end_video_player: VideoStreamPlayer = null
var _end_video_last_won: int = -1

func _ready() -> void:
	_ui_rng.randomize()
	if get_tree() != null:
		get_tree().quit_on_go_back = false
	_build_extra_overlays()
	_cache_mobile_hud_offsets()
	_apply_mobile_safe_area()
	if get_viewport() != null:
		get_viewport().size_changed.connect(_apply_mobile_safe_area)
	meta = MetaProgress.new()
	meta.on_saved_callback = _on_meta_saved
	_use_custom_deck = (meta.active_deck_slot >= 0)
	_db_slot = clampi(meta.active_deck_slot, 0, 2) if meta.active_deck_slot >= 0 else 0
	_load_user_settings()
	_apply_mute(_is_muted)
	_load_audio()
	_load_ui_icons_and_theme()
	_load_cards_db()
	_load_board()
	_build_board_props_and_slots()
	_connect_ui()
	_apply_button_styles()
	_build_setup_panel()
	_populate_help_text()
	_apply_static_lang()
	_select_game_mode("run10")
	_select_difficulty("normal")
	_select_deck_mode(_use_custom_deck)
	_switch_view(1, false)
	engine.start_match(_selected_hero_names(), _selected_difficulty, {"allowedPoolNames": meta.unlocked_cards})
	setup_panel.visible = true
	_sync_all()
	_sync_cloud_save_pull()
	_fetch_daily_info()
	_maybe_show_startup_prompts()
	_track_event("app_start", {
		"version": APP_VERSION,
		"viewport": "%dx%d" % [int(get_viewport().get_visible_rect().size.x), int(get_viewport().get_visible_rect().size.y)],
		"os": OS.get_name(),
		"model": OS.get_model_name(),
		"unlockedHeroes": meta.unlocked_heroes.size(),
		"unlockedCards": meta.unlocked_cards.size(),
		"runsCompleted": meta.runs_completed
	})

func _cache_mobile_hud_offsets() -> void:
	_hud_base_offsets.clear()
	var hud_paths: Array[String] = [
		"MobileHud/TopBar", "MobileHud/SpellToast", "MobileHud/OppCardReveal", "MobileHud/TutorialBanner",
		"MobileHud/BottomArea",
		"MobileHud/ShopPanel", "MobileHud/SetupPanel", "MobileHud/RunMapPanel",
		"MobileHud/RewardPanel", "MobileHud/DeckViewPanel", "MobileHud/DeckBuilderPanel",
		"MobileHud/HelpPanel", "MobileHud/LeaderboardPanel", "MobileHud/SettingsPanel"
	]
	for p in hud_paths:
		var ctrl := get_node_or_null(p) as Control
		if ctrl != null:
			_hud_base_offsets[p] = {
				"left": ctrl.offset_left,
				"top": ctrl.offset_top,
				"right": ctrl.offset_right,
				"bottom": ctrl.offset_bottom
			}

func _apply_mobile_safe_area() -> void:
	if _hud_base_offsets.is_empty():
		return
	var top_in: float = 0.0
	var bot_in: float = 0.0
	var left_in: float = 0.0
	var right_in: float = 0.0
	var os_name: String = OS.get_name()
	if os_name == "Android" or os_name == "iOS":
		var win_sz: Vector2i = DisplayServer.window_get_size()
		var safe: Rect2i = DisplayServer.get_display_safe_area()
		var vp: Viewport = get_viewport()
		if win_sz.x > 0 and win_sz.y > 0 and safe.size.x > 0 and safe.size.y > 0 and vp != null:
			var vp_sz: Vector2 = vp.get_visible_rect().size
			if vp_sz.x > 0.0 and vp_sz.y > 0.0 and safe.position.x >= 0 and safe.position.y >= 0 and safe.end.x <= win_sz.x and safe.end.y <= win_sz.y:
				var sx: float = vp_sz.x / float(win_sz.x)
				var sy: float = vp_sz.y / float(win_sz.y)
				top_in = clampf(float(safe.position.y) * sy, 0.0, 96.0)
				bot_in = clampf(float(win_sz.y - safe.end.y) * sy, 0.0, 96.0)
				left_in = clampf(float(safe.position.x) * sx, 0.0, 64.0)
				right_in = clampf(float(win_sz.x - safe.end.x) * sx, 0.0, 64.0)

	var top_only: Array[String] = ["MobileHud/TopBar", "MobileHud/SpellToast", "MobileHud/OppCardReveal", "MobileHud/TutorialBanner"]
	for p in top_only:
		var c := get_node_or_null(p) as Control
		var b: Dictionary = _hud_base_offsets.get(p, {})
		if c != null and not b.is_empty():
			c.offset_left = float(b["left"]) + left_in
			c.offset_right = float(b["right"]) - right_in
			c.offset_top = float(b["top"]) + top_in
			c.offset_bottom = float(b["bottom"]) + top_in

	var bot_ctrl := get_node_or_null("MobileHud/BottomArea") as Control
	var bot_b: Dictionary = _hud_base_offsets.get("MobileHud/BottomArea", {})
	if bot_ctrl != null and not bot_b.is_empty():
		bot_ctrl.offset_left = float(bot_b["left"]) + left_in
		bot_ctrl.offset_right = float(bot_b["right"]) - right_in
		bot_ctrl.offset_top = float(bot_b["top"]) - bot_in
		bot_ctrl.offset_bottom = float(bot_b["bottom"]) - bot_in

	var full_modals: Array[String] = [
		"MobileHud/ShopPanel", "MobileHud/SetupPanel", "MobileHud/RunMapPanel",
		"MobileHud/RewardPanel", "MobileHud/DeckViewPanel", "MobileHud/DeckBuilderPanel",
		"MobileHud/HelpPanel", "MobileHud/LeaderboardPanel", "MobileHud/SettingsPanel"
	]
	for p in full_modals:
		var c := get_node_or_null(p) as Control
		var b: Dictionary = _hud_base_offsets.get(p, {})
		if c != null and not b.is_empty():
			c.offset_left = float(b["left"]) + left_in
			c.offset_right = float(b["right"]) - right_in
			c.offset_top = float(b["top"]) + top_in
			c.offset_bottom = float(b["bottom"]) - bot_in

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_mobile_back()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		if _pvp_active and str(engine.state.get("phase", "")) != "finished" and _ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
			_pvp_reconnect_retry_t = 0.05
			if not _pvp_connecting:
				_pvp_connect()

func _handle_mobile_back() -> void:
	if _nickname_prompt_panel != null and _nickname_prompt_panel.visible:
		pass
	elif _settings_panel != null and _settings_panel.visible:
		_settings_panel.visible = false
		_sync_hud_and_panels()
	elif _puzzle_panel != null and _puzzle_panel.visible:
		_puzzle_panel.visible = false
		_sync_hud_and_panels()
	elif _leaderboard_panel != null and _leaderboard_panel.visible:
		_leaderboard_panel.visible = false
		_sync_hud_and_panels()
	elif _tutorial_prompt_panel != null and _tutorial_prompt_panel.visible:
		_tutorial_prompt_panel.visible = false
		_sync_hud_and_panels()
	elif quickmatch_panel != null and quickmatch_panel.visible:
		_on_close_qm_pressed()
	elif help_panel != null and help_panel.visible:
		help_panel.visible = false
	elif deck_builder_panel != null and deck_builder_panel.visible:
		_save_close_deck_builder()
	elif deck_view_panel != null and deck_view_panel.visible:
		deck_view_panel.visible = false
	elif inspect_panel != null and inspect_panel.visible:
		inspect_panel.visible = false
	elif shop_panel != null and shop_panel.visible:
		if not _is_busy:
			_on_skip_shop_pressed()
	elif run_map_panel != null and run_map_panel.visible:
		run_map_panel.visible = false
		if deck_view_panel != null:
			deck_view_panel.visible = false
		setup_panel.visible = true
		_rebuild_setup_ui()
		_sync_hud_and_panels()
	elif reward_panel != null and reward_panel.visible:
		pass
	elif end_panel != null and end_panel.visible:
		_on_end_continue_pressed()
	elif setup_panel != null and setup_panel.visible:
		if _setup_team_mode:
			_set_setup_team_mode(false)
		elif get_tree() != null:
			get_tree().quit()
	else:
		# During active match, Back safely opens Help rather than accidentally aborting combat
		if help_panel != null:
			help_panel.visible = true

func _apply_mute(muted: bool) -> void:
	_is_muted = muted
	AudioServer.set_bus_mute(0, muted)
	if mute_button != null:
		mute_button.button_pressed = muted
		mute_button.text = _t("Mykistetty", "Muted") if muted else _t("Äänet: Päällä", "Sound: On")
	if _settings_mute_btn != null:
		_settings_mute_btn.button_pressed = not muted
		_settings_mute_btn.text = _t("🔊 Äänet: Päällä" if not muted else "🔇 Äänet: Mykistetty", "🔊 Sound: On" if not muted else "🔇 Sound: Muted")
	_update_music_playback()

func _apply_music_mute(muted: bool) -> void:
	_music_muted = muted
	if _settings_music_btn != null:
		_settings_music_btn.button_pressed = not muted
		_settings_music_btn.text = _t("🎵 Musiikki: Päällä" if not muted else "🎵 Musiikki: Pois", "🎵 Music: On" if not muted else "🎵 Music: Off")
	_update_music_playback()

func _on_mute_toggled(toggled_on: bool) -> void:
	_apply_mute(toggled_on)
	_save_user_settings()

func _load_audio() -> void:
	_sfx_left = load("res://assets/audio/right_to_left.wav")
	_sfx_right = load("res://assets/audio/left_to_right.wav")
	_sfx_zoom_out = load("res://assets/audio/lane_to_tactical.wav")
	_sfx_zoom_in = load("res://assets/audio/tactical_to_lane.wav")
	_sfx_pickup = load("res://assets/audio/bone_pickup_01.wav")
	_sfx_drop = load("res://assets/audio/deploy_impact_01.ogg") if ResourceLoader.exists("res://assets/audio/deploy_impact_01.ogg") else load("res://assets/audio/bone_drop_01.wav")
	_sfx_drop_alt = load("res://assets/audio/deploy_impact_02.ogg") if ResourceLoader.exists("res://assets/audio/deploy_impact_02.ogg") else _sfx_drop
	_sfx_death = load("res://assets/audio/creep_death_shatter_01.ogg") if ResourceLoader.exists("res://assets/audio/creep_death_shatter_01.ogg") else load("res://assets/audio/creep_death_shatter_01.wav")
	_sfx_death_alt = load("res://assets/audio/creep_death_shatter_02.ogg") if ResourceLoader.exists("res://assets/audio/creep_death_shatter_02.ogg") else _sfx_death
	_sfx_equip = load("res://assets/audio/bone_equip_01.wav")
	_sfx_shop_buy = load("res://assets/audio/shop_buy.wav")
	_sfx_shop_open = load("res://assets/audio/shop_open.wav")
	_sfx_tower_hit = load("res://assets/audio/tower_hit.wav")
	if ResourceLoader.exists("res://assets/audio/victory.ogg"):
		_sfx_victory_stinger = load("res://assets/audio/victory.ogg")
	if ResourceLoader.exists("res://assets/audio/defeat.ogg"):
		_sfx_defeat_stinger = load("res://assets/audio/defeat.ogg")
	if ResourceLoader.exists("res://assets/audio/horn_of_the_alpha.ogg"):
		_sfx_horn = load("res://assets/audio/horn_of_the_alpha.ogg")
	if ResourceLoader.exists("res://assets/audio/player_coin_turn_jiggle_01.ogg"):
		_sfx_coin = load("res://assets/audio/player_coin_turn_jiggle_01.ogg")
	if ResourceLoader.exists("res://assets/audio/duel_victory.ogg"):
		_sfx_duel = load("res://assets/audio/duel_victory.ogg")

	if ResourceLoader.exists("res://assets/audio/artifact_open.ogg"):
		_music_menu_stream = load("res://assets/audio/artifact_open.ogg")
	_music_battle_streams.clear()
	for mp in [
		"res://assets/audio/two_towers.ogg",
		"res://assets/audio/fires_of_rebellion.ogg",
		"res://assets/audio/red_mist.ogg",
		"res://assets/audio/dcg_intense_01.ogg"
	]:
		if ResourceLoader.exists(mp):
			var ms: AudioStream = load(mp)
			if ms != null:
				_music_battle_streams.append(ms)

	if _music_player == null:
		_music_player = AudioStreamPlayer.new()
		_music_player.name = "MusicPlayer"
		_music_player.volume_db = -11.5
		add_child(_music_player)
		_music_player.finished.connect(_on_music_finished)

func _load_ui_icons_and_theme() -> void:
	for k in [
		"type_hero", "type_creep", "type_spell", "type_improvement", "type_consumable",
		"stat_attack", "stat_armor", "stat_health", "slot_weapon", "slot_armor", "slot_health",
		"icon_gear", "icon_close", "icon_info", "gauntlet_win", "gauntlet_loss", "gauntlet_unplayed",
		"eff_cleave", "eff_piercing", "eff_siege", "eff_retaliate", "eff_immunity", "eff_death_shield"
	]:
		var ipath := "res://assets/ui/icons/%s.png" % k
		if ResourceLoader.exists(ipath):
			_ui_icons[k] = load(ipath)
	for vk in ["particle_flare", "bokeh"]:
		var vpath := "res://assets/vfx/%s.png" % vk
		if ResourceLoader.exists(vpath):
			_ui_icons[vk] = load(vpath)
	for tk in [
		"btn_play_large", "btn_tab", "etched_panel", "popup_bg", "bottom_bar_bg", "subheader_bar",
		"mode_adventure", "mode_quick", "mode_pvp", "mode_daily", "mode_puzzle"
	]:
		var tpath := "res://assets/ui/theme/%s.png" % tk
		if ResourceLoader.exists(tpath):
			_ui_theme_texs[tk] = load(tpath)

	if ResourceLoader.exists("res://assets/fonts/radiance-semibold.otf"):
		_radiance_semibold = load("res://assets/fonts/radiance-semibold.otf")

	if _radiance_theme == null and ResourceLoader.exists("res://assets/fonts/radiance-regular.otf"):
		var f_reg: Font = load("res://assets/fonts/radiance-regular.otf")
		var hud_node := get_node_or_null("MobileHud")
		if f_reg != null:
			_radiance_theme = Theme.new()
			_radiance_theme.default_font = f_reg
			if _radiance_semibold != null:
				_radiance_theme.set_font("font", "Button", _radiance_semibold)
			if hud_node != null:
				for ch in hud_node.get_children():
					if ch is Control:
						(ch as Control).theme = _radiance_theme
	_apply_classic_theme_look()

func _make_tex_panel_box(tex_key: String, tint: Color, pad_v: int = 12, pad_h: int = 14) -> StyleBox:
	var tex: Texture2D = _ui_theme_texs.get(tex_key, null)
	if tex != null:
		var st := StyleBoxTexture.new()
		st.texture = tex
		st.modulate_color = tint
		st.set_texture_margin_all(4.0)
		st.content_margin_left = float(pad_h)
		st.content_margin_right = float(pad_h)
		st.content_margin_top = float(pad_v)
		st.content_margin_bottom = float(pad_v)
		return st
	return _make_styled_btn_box(Color(0.08, 0.09, 0.13, 0.97), Color(0.55, 0.62, 0.78, 0.85), 2, 4, pad_v, pad_h)

func _apply_classic_theme_look() -> void:
	var hud_node := get_node_or_null("MobileHud")
	if hud_node == null:
		return
	# Apply Classic etched slate-violet modal backdrop on dialogs & panels (keep SetupPanel/EndPanel video-friendly)
	for modal_nm in ["HelpPanel", "ShopPanel", "DeckViewPanel", "DeckBuilderPanel", "QuickmatchPanel", "FeedbackPanel", "LeaderboardPanel", "SettingsPanel", "PuzzlePanel"]:
		var mp := hud_node.get_node_or_null(modal_nm) as PanelContainer
		if mp != null:
			mp.add_theme_stylebox_override("panel", _make_tex_panel_box("popup_bg", Color(0.84, 0.86, 0.96, 0.98), 14, 14))
	var setup_insp := hud_node.get_node_or_null("SetupPanel/VBox/SetupInspectPanel") as PanelContainer
	if setup_insp != null:
		setup_insp.add_theme_stylebox_override("panel", _make_tex_panel_box("etched_panel", Color(0.78, 0.80, 0.92, 0.95), 8, 10))
	if inspect_panel != null:
		inspect_panel.add_theme_stylebox_override("panel", _make_tex_panel_box("etched_panel", Color(0.80, 0.82, 0.94, 0.95), 8, 10))
	if setup_panel != null:
		setup_panel.add_theme_stylebox_override("panel", _make_styled_btn_box(Color(0.08, 0.09, 0.13, 0.97), Color(0.54, 0.74, 0.92, 0.82), 2, 4, 14, 14))
	if end_panel != null:
		end_panel.add_theme_stylebox_override("panel", _make_styled_btn_box(Color(0.08, 0.09, 0.14, 0.97), Color(0.88, 0.72, 0.38, 0.92), 2, 6, 16, 16))
	# Add subtle Classic subheader divider under SetupPanel title header if present
	var setup_vb := hud_node.get_node_or_null("SetupPanel/VBox")
	var hdr_row := hud_node.get_node_or_null("SetupPanel/VBox/HeaderRow")
	if setup_vb != null and hdr_row != null and setup_vb.get_node_or_null("SubHeaderDivider") == null:
		var sh_tex: Texture2D = _ui_theme_texs.get("subheader_bar", null)
		if sh_tex != null:
			var div := TextureRect.new()
			div.name = "SubHeaderDivider"
			div.texture = sh_tex
			div.custom_minimum_size = Vector2(0, 4)
			div.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			div.stretch_mode = TextureRect.STRETCH_SCALE
			div.modulate = Color(0.65, 0.82, 1.0, 0.75)
			setup_vb.add_child(div)
			setup_vb.move_child(div, hdr_row.get_index() + 1)

func _on_music_finished() -> void:
	if DisplayServer.get_name() == "headless" or _is_muted or _music_muted:
		return
	if _music_mode == "battle" and not _music_battle_streams.is_empty():
		_music_battle_idx = (_music_battle_idx + 1) % _music_battle_streams.size()
		_music_player.stream = _music_battle_streams[_music_battle_idx]
		_music_player.play()
	elif _music_mode == "menu" and _music_menu_stream != null:
		_music_player.stream = _music_menu_stream
		_music_player.play()

func _update_music_playback() -> void:
	if _music_player == null or DisplayServer.get_name() == "headless":
		return
	if _is_muted or _music_muted:
		if _music_player.playing:
			_music_player.stop()
		return
	var target_mode := "battle"
	if setup_panel != null and setup_panel.visible:
		target_mode = "menu"
	elif end_panel != null and end_panel.visible:
		target_mode = "end"
	if target_mode == "end":
		if _music_player.playing:
			_music_player.stop()
		_music_mode = "end"
		return
	if target_mode != _music_mode or not _music_player.playing:
		_music_mode = target_mode
		if target_mode == "menu" and _music_menu_stream != null:
			_music_player.stream = _music_menu_stream
			_music_player.play()
		elif target_mode == "battle" and not _music_battle_streams.is_empty():
			_music_player.stream = _music_battle_streams[_music_battle_idx % _music_battle_streams.size()]
			_music_player.play()

func _play_sfx(stream: AudioStream, alt_stream: AudioStream = null) -> void:
	if _is_muted or sfx_player == null:
		return
	var picked: AudioStream = stream
	if alt_stream != null and (_ui_rng.randi() % 2 == 1):
		picked = alt_stream
	if picked == null:
		return
	sfx_player.stream = picked
	sfx_player.play()

func _load_cards_db() -> void:
	var file := FileAccess.open("res://assets/data/cards.json", FileAccess.READ)
	if file:
		var parsed = JSON.parse_string(file.get_as_text())
		if parsed is Array:
			_cards_raw = parsed
	engine = MatchEngine.new(_cards_raw)

	var pf := FileAccess.open("res://assets/data/puzzles.json", FileAccess.READ)
	if pf:
		var pp = JSON.parse_string(pf.get_as_text())
		if pp is Array:
			_puzzles_list = pp

	var dir := DirAccess.open("res://assets/card_art")
	if dir:
		dir.list_dir_begin()
		var fname := dir.get_next()
		while fname != "":
			if not dir.current_is_dir():
				var clean_name := fname.trim_suffix(".import") if fname.ends_with(".png.import") else fname
				if clean_name.ends_with(".png") and not _art_by_file.has(clean_name):
					var tex := ResourceLoader.load("res://assets/card_art/" + clean_name)
					if tex is Texture2D:
						_art_by_file[clean_name] = tex
			fname = dir.get_next()
	for it in engine.all_items:
		var anm := str(it.get("art", ""))
		var tex := _get_art_tex(anm)
		if tex != null:
			_default_item_art = tex
			break

func _get_art_tex(art_file: String) -> Texture2D:
	if art_file.is_empty():
		return null
	if _art_by_file.has(art_file):
		return _art_by_file[art_file]
	var full_path := "res://assets/card_art/" + art_file
	if ResourceLoader.exists(full_path):
		var tex := ResourceLoader.load(full_path)
		if tex is Texture2D:
			_art_by_file[art_file] = tex
			return tex
	return null

func _art_for_card(card_name: String) -> Texture2D:
	var card: Dictionary = engine.cards_by_name.get(card_name, {})
	var art_tex := _get_art_tex(str(card.get("art", "")))
	if art_tex != null:
		return art_tex
	var fallbacks := {
		"Fahrvhan the Dreamer": "path_of_the_dreamer.png",
		"Lion": "assassinate.png",
		"Outworld Devourer": "arcane_assault.png",
		"Verdant Refuge": "path_of_the_dreamer.png",
		"Grand Melee": "tresdins_standards.png",
		"Nether Ward": "pugna.png",
		"Steel Reinforcement": "time_of_triumph.png",
		"Stonehall Pike": "broadsword.png",
		"Stonehall Plate": "leather_armor.png",
		"Chainmail": "barbed_mail.png",
		"Fur-lined Mantle": "cloak_of_endless_carnage.png",
		"Rumusque Vestments": "rumusque_blessing.png",
		"Platemail": "vesture_of_the_tyrant.png"
	}
	var fb_tex := _get_art_tex(str(fallbacks.get(card_name, "")))
	if fb_tex != null:
		return fb_tex
	if str(card.get("type", "")) == "Item" and _default_item_art != null:
		return _default_item_art
	return _get_art_tex("melee_creep.png")

func _load_board() -> void:
	var board_scene: PackedScene = load("res://assets/board/full_board_3lanes.gltf")
	if board_scene:
		_board_root = board_scene.instantiate() as Node3D
		_board_root.name = "ArtifactBoard3Lanes"
		add_child(_board_root)
		_cleanup_board_meshes_and_water(_board_root)

	_props_container = Node3D.new()
	_props_container.name = "BoardProps"
	add_child(_props_container)

	_slots_container = Node3D.new()
	_slots_container.name = "BoardSlotPads"
	add_child(_slots_container)

	_units_container = Node3D.new()
	_units_container.name = "BoardUnits"
	add_child(_units_container)

	_vfx_container = Node3D.new()
	_vfx_container.name = "SpellVfx"
	add_child(_vfx_container)

	_arrows_container = Node3D.new()
	_arrows_container.name = "CombatArrows"
	add_child(_arrows_container)

func _cleanup_board_meshes_and_water(board: Node) -> void:
	var river_mat := StandardMaterial3D.new()
	river_mat.albedo_color = Color(0.05, 0.20, 0.27, 0.88)
	river_mat.roughness = 0.18
	river_mat.metallic = 0.12
	river_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_walk_board_fix(board, river_mat)

func _walk_board_fix(node: Node, river_mat: StandardMaterial3D) -> void:
	var lower_name := node.name.to_lower()
	if "destroyed" in lower_name or "broken" in lower_name:
		if node is Node3D:
			node.visible = false
	if node is Node3D and (node.name.contains("_TowerBase") or node.name.contains("_TowerDire") or node.name.contains("_TowerRadiant")):
		node.position.y = 0.032
		node.scale = Vector3.ONE * 1.35

	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh:
			for s in range(mi.mesh.get_surface_count()):
				var mat: Material = mi.get_active_material(s)
				if mat:
					var mname: String = mat.resource_name.to_lower()
					if ("water" in mname or "river" in mname) and not ("rock" in mname):
						mi.set_surface_override_material(s, river_mat)

	for child in node.get_children():
		_walk_board_fix(child, river_mat)

func _build_board_props_and_slots() -> void:
	var health_scene: PackedScene = load("res://assets/props/dcg_tower_health.glb")
	var mana_scene: PackedScene = load("res://assets/props/dcg_tower_mana.glb")
	var armor_scene: PackedScene = load("res://assets/props/dcg_tower_armor.glb")
	var coin_scene: PackedScene = load("res://assets/props/player_coin.glb")
	var wallet_scene: PackedScene = load("res://assets/props/card_wallet.glb")
	var anc_rad_scene: PackedScene = load("res://assets/props/dcg_ancient_radiant.glb")
	var anc_dire_scene: PackedScene = load("res://assets/props/dcg_ancient_dire.glb")
	var imp_scene: PackedScene = load("res://assets/props/imp.glb")
	var gem_scene: PackedScene = load("res://assets/props/chaos_gauntlet_gem.glb")
	var shop_coin_scene: PackedScene = load("res://assets/props/dcg_shop_coin.glb")

	var health_mat_rad := _make_tinted_mat(Color(0.14, 0.34, 0.22), 0.45)
	var health_mat_dire := _make_tinted_mat(Color(0.42, 0.13, 0.13), 0.45)
	var mana_mat := _make_tinted_mat(Color(0.10, 0.32, 0.62), 0.25)
	var gem_mat := _make_tinted_mat(Color(0.24, 0.56, 0.92), 0.12)
	var gold_coin_mat := _make_tinted_mat(Color(0.86, 0.66, 0.22), 0.18)

	_tower_hp_labels.clear()
	_tower_mana_labels.clear()
	_tower_nodes.clear()
	_imp_containers.clear()
	_slot_pads.clear()

	for lane in range(3):
		var lx: float = LANE_X[lane]
		var hp_pair: Array = [null, null]
		var mana_pair: Array = [null, null]
		var tnode_pair: Array = [{}, {}]

		for side in [0, 1]:
			var dir_z: float = 1.0 if side == 1 else -1.0
			var tz: float = 0.4775 * dir_z
			if health_scene:
				var hp_node := health_scene.instantiate() as Node3D
				hp_node.position = Vector3(lx + 0.15 * dir_z, 0.055, tz)
				hp_node.rotation_degrees = Vector3(-72.0, 0.0, 0.0)
				hp_node.scale = Vector3.ONE * 1.15
				_override_all_materials(hp_node, health_mat_rad if side == 1 else health_mat_dire)
				_props_container.add_child(hp_node)
				hp_pair[side] = _add_world_badge_label(hp_node, "40", Vector3(0.0, 0.0, 0.032), Color(1.0, 0.94, 0.72))
			if mana_scene:
				var mana_node := mana_scene.instantiate() as Node3D
				mana_node.position = Vector3(lx - 0.14 * dir_z, 0.055, tz)
				mana_node.rotation_degrees = Vector3(-72.0, 0.0, 0.0)
				mana_node.scale = Vector3.ONE * 1.25
				_override_all_materials(mana_node, mana_mat)
				_props_container.add_child(mana_node)
				mana_pair[side] = _add_world_badge_label(mana_node, "3", Vector3(0.0, 0.0, 0.024), Color(0.75, 0.94, 1.0))
			if armor_scene:
				var arm_node := armor_scene.instantiate() as Node3D
				arm_node.position = Vector3(lx - 0.07 * dir_z, 0.048, tz + 0.03 * dir_z)
				arm_node.rotation_degrees = Vector3(-72.0, 0.0, 0.0)
				_props_container.add_child(arm_node)

			var anc_scene := anc_rad_scene if side == 1 else anc_dire_scene
			var anc_node: Node3D = null
			if anc_scene:
				anc_node = anc_scene.instantiate() as Node3D
				anc_node.position = Vector3(lx, 0.042, tz)
				anc_node.scale = Vector3.ONE * 1.45
				if side == 0:
					anc_node.rotation_degrees = Vector3(0.0, 180.0, 0.0)
				anc_node.visible = false
				_props_container.add_child(anc_node)

			var intact_name := "Lane%d_Tower%s" % [lane + 1, "Radiant" if side == 1 else "Dire"]
			var intact_node := _board_root.find_child(intact_name, true, false) as Node3D if _board_root else null
			tnode_pair[side] = {"intact": intact_node, "ancient": anc_node}

		_tower_hp_labels.append(hp_pair)
		_tower_mana_labels.append(mana_pair)
		_tower_nodes.append(tnode_pair)

		var imp_pair: Array = []
		for side in [0, 1]:
			var ic := Node3D.new()
			ic.position = Vector3(lx + (0.42 if side == 1 else -0.42), 0.040, 0.39 if side == 1 else -0.39)
			_props_container.add_child(ic)
			imp_pair.append(ic)
		_imp_containers.append(imp_pair)

		if gem_scene:
			var g_node := gem_scene.instantiate() as Node3D
			g_node.position = Vector3(lx - 0.26, 0.045, 0.495)
			g_node.scale = Vector3.ONE * 0.78
			_override_all_materials(g_node, gem_mat)
			_props_container.add_child(g_node)

		if shop_coin_scene:
			var sc_node := shop_coin_scene.instantiate() as Node3D
			sc_node.position = Vector3(lx + 0.638, 0.033, 0.476)
			sc_node.scale = Vector3.ONE * 0.85
			_override_all_materials(sc_node, gold_coin_mat)
			_props_container.add_child(sc_node)

		if coin_scene:
			var rad_coin := coin_scene.instantiate() as Node3D
			rad_coin.position = Vector3(lx + 0.638, 0.026, 0.476)
			rad_coin.scale = Vector3.ONE * 1.1
			_props_container.add_child(rad_coin)
			var dire_coin := coin_scene.instantiate() as Node3D
			dire_coin.position = Vector3(lx - 0.638, 0.026, -0.476)
			dire_coin.scale = Vector3.ONE * 1.1
			_props_container.add_child(dire_coin)

		if wallet_scene:
			var rad_deck := wallet_scene.instantiate() as Node3D
			rad_deck.position = Vector3(lx - 0.701, 0.022, 0.470)
			rad_deck.rotation_degrees = Vector3(0.0, 90.0, 0.0)
			_props_container.add_child(rad_deck)
			var dire_deck := wallet_scene.instantiate() as Node3D
			dire_deck.position = Vector3(lx + 0.701, 0.022, -0.460)
			dire_deck.rotation_degrees = Vector3(0.0, -90.0, 0.0)
			_props_container.add_child(dire_deck)

		var lane_pads: Array = [[], []]
		_slot_pads.append(lane_pads)
		_ensure_slot_pads_for_lane(lane, 5)

	if imp_scene:
		var imp := imp_scene.instantiate() as Node3D
		imp.position = Vector3(-0.78, 0.07, 0.34)
		imp.rotation_degrees = Vector3(0.0, 26.0, 0.0)
		imp.scale = Vector3.ONE * 0.85
		_props_container.add_child(imp)
		var anim_player := _find_animation_player(imp)
		if anim_player and anim_player.has_animation("dcg_card_imp_idle"):
			var anim := anim_player.get_animation("dcg_card_imp_idle")
			if anim:
				anim.loop_mode = Animation.LOOP_LINEAR
			anim_player.play("dcg_card_imp_idle")

func _lane_col_count(lane: int) -> int:
	if engine == null or engine.state.is_empty():
		return 5
	return engine.lane_cols(lane)

func _lane_card_scale(lane: int) -> float:
	var n: int = _lane_col_count(lane)
	return 1.0 if n <= 5 else clampf(5.0 / float(n), 0.34, 1.0)

func _lane_slot_x(lane: int, slot: int, override_cols: int = -1) -> float:
	var n: int = override_cols if override_cols >= 5 else _lane_col_count(lane)
	var sc: float = 1.0 if n <= 5 else clampf(5.0 / float(n), 0.34, 1.0)
	var spacing: float = 0.26 * sc
	return (float(slot) - float(n - 1) * 0.5) * spacing

func _ensure_slot_pads_for_lane(lane: int, cols: int) -> void:
	if lane < 0 or lane >= _slot_pads.size():
		return
	var lx: float = LANE_X[lane]
	var target_cols: int = maxi(5, cols)
	var sc: float = 1.0 if target_cols <= 5 else clampf(5.0 / float(target_cols), 0.34, 1.0)
	for side in [0, 1]:
		var z: float = -0.197 if side == 0 else 0.210
		var pads_arr: Array = _slot_pads[lane][side]
		while pads_arr.size() < target_cols:
			var s_idx: int = pads_arr.size()
			var pad := _create_slot_pad(lane, side, s_idx, Vector3(lx + _lane_slot_x(lane, s_idx, target_cols), 0.016, z))
			pads_arr.append(pad)
		for s_i in range(pads_arr.size()):
			var p: MeshInstance3D = pads_arr[s_i]
			p.position = Vector3(lx + _lane_slot_x(lane, s_i, target_cols), 0.016, z)
			p.scale = Vector3.ONE * sc

func _create_slot_pad(lane: int, side: int, slot: int, pos: Vector3) -> MeshInstance3D:
	var pad := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(0.21, 0.31)
	pad.mesh = plane
	pad.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.78, 0.30, 0.38)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pad.material_override = mat
	pad.visible = false

	var body := StaticBody3D.new()
	body.set_meta("slot_info", {"lane": lane, "side": side, "slot": slot})
	var shape_node := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.21, 0.04, 0.31)
	shape_node.shape = box
	shape_node.disabled = true
	body.add_child(shape_node)
	pad.add_child(body)
	pad.set_meta("col_shape", shape_node)
	_slots_container.add_child(pad)
	return pad

func _make_tinted_mat(col: Color, rough: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = rough
	mat.metallic = 0.22
	return mat

func _override_all_materials(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh:
			for s in range(mi.mesh.get_surface_count()):
				mi.set_surface_override_material(s, mat)
	for child in node.get_children():
		_override_all_materials(child, mat)

func _add_world_badge_label(parent: Node3D, txt: String, offset: Vector3, color: Color) -> Label3D:
	var lbl := Label3D.new()
	lbl.text = txt
	lbl.position = offset
	lbl.font_size = 34
	lbl.pixel_size = 0.0014
	lbl.outline_size = 10
	lbl.modulate = color
	parent.add_child(lbl)
	return lbl

func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null

func _connect_ui() -> void:
	for i in range(lane_buttons.size()):
		lane_buttons[i].pressed.connect(_switch_view.bind(i, true))
	mute_button.toggled.connect(_on_mute_toggled)
	help_button.pressed.connect(func(): help_panel.visible = true)
	server_btn.pressed.connect(_open_settings_panel)
	setup_help_btn.pressed.connect(_open_leaderboard_panel)
	setup_feedback_btn.pressed.connect(_open_feedback_panel)
	end_feedback_btn.pressed.connect(_open_feedback_panel)
	map_feedback_btn.pressed.connect(_open_feedback_panel)
	fb_close_btn.pressed.connect(func():
		feedback_panel.visible = false
		_sync_hud_and_panels()
	)
	fb_send_btn.pressed.connect(_on_send_feedback_pressed)
	edit_team_btn.pressed.connect(func(): _set_setup_team_mode(true))
	team_done_btn.pressed.connect(func(): _set_setup_team_mode(false))
	close_inspect_btn.pressed.connect(func():
		inspect_panel.visible = false
		if _selected_board_unit != null:
			_selected_board_unit.set_selected(false)
			_selected_board_unit = null
	)
	save_url_btn.pressed.connect(_on_save_server_url_pressed)
	queue_action_btn.pressed.connect(_on_queue_action_pressed)
	close_qm_btn.pressed.connect(_on_close_qm_pressed)
	close_help_top_btn.pressed.connect(func(): help_panel.visible = false)
	close_help_bottom_btn.pressed.connect(func(): help_panel.visible = false)
	easy_btn.pressed.connect(_select_difficulty.bind("easy"))
	normal_btn.pressed.connect(_select_difficulty.bind("normal"))
	hard_btn.pressed.connect(_select_difficulty.bind("hard"))
	run10_btn.pressed.connect(_select_game_mode.bind("run10"))
	run5_btn.pressed.connect(_select_game_mode.bind("run5"))
	quick_btn.pressed.connect(_select_game_mode.bind("quick"))
	pvp_btn.pressed.connect(_select_game_mode.bind("pvp"))
	filter_all_btn.pressed.connect(_set_hero_filter.bind("All"))
	filter_red_btn.pressed.connect(_set_hero_filter.bind("Red"))
	filter_green_btn.pressed.connect(_set_hero_filter.bind("Green"))
	filter_blue_btn.pressed.connect(_set_hero_filter.bind("Blue"))
	filter_black_btn.pressed.connect(_set_hero_filter.bind("Black"))
	new_game_button.pressed.connect(func():
		if _match_in_progress and str(engine.state.get("phase", "")) != "finished":
			var p1_ab: Dictionary = engine.state["players"][1]
			var p0_ab: Dictionary = engine.state["players"][0]
			_track_event("match_abandoned", {
				"matchId": _match_id_str,
				"mode": "pvp" if _pvp_active else (("run%d" % int(_active_run.get("length", 10))) if _in_run_battle else "quick"),
				"difficulty": _selected_difficulty,
				"round": int(engine.state.get("round", 1)),
				"durationSec": maxi(1, int((Time.get_ticks_msec() - _match_started_msec) / 1000)),
				"playerTowers": p1_ab.get("towers", [40, 40, 40]),
				"aiTowers": p0_ab.get("towers", [40, 40, 40]),
				"heroes": p1_ab.get("heroNames", _selected_hero_names()),
				"deckSource": _match_deck_source,
				"deckCounts": _match_deck_counts,
				"shopBuys": _match_shop_buys,
				"cardsPlayed": _match_cards_played,
				"nodeTitle": _match_node_title
			})
			_match_in_progress = false
		_leave_pvp_match()
		_tutorial_active = false
		setup_panel.visible = true
		run_map_panel.visible = false
		reward_panel.visible = false
		deck_view_panel.visible = false
		deck_builder_panel.visible = false
		quickmatch_panel.visible = false
		_rebuild_setup_ui()
		_sync_hud_and_panels()
	)
	auto_deck_btn.pressed.connect(_select_deck_mode.bind(false))
	custom_deck_btn.pressed.connect(_select_deck_mode.bind(true))
	edit_deck_btn.pressed.connect(_open_deck_builder)
	db_save_close_btn.pressed.connect(_save_close_deck_builder)
	db_slot1_btn.pressed.connect(func(): _db_slot = 0; _rebuild_deck_builder())
	db_slot2_btn.pressed.connect(func(): _db_slot = 1; _rebuild_deck_builder())
	db_slot3_btn.pressed.connect(func(): _db_slot = 2; _rebuild_deck_builder())
	db_all_btn.pressed.connect(func(): _db_type_filter = "All"; _rebuild_deck_builder(true))
	db_picked_btn.pressed.connect(func(): _db_type_filter = "Picked"; _rebuild_deck_builder(true))
	db_creep_btn.pressed.connect(func(): _db_type_filter = "Creep"; _rebuild_deck_builder(true))
	db_spell_btn.pressed.connect(func(): _db_type_filter = "Spell"; _rebuild_deck_builder(true))
	db_imp_btn.pressed.connect(func(): _db_type_filter = "Improvement"; _rebuild_deck_builder(true))
	db_team_col_toggle.toggled.connect(func(pressed: bool): _db_team_only = pressed; _rebuild_deck_builder(true))
	db_autofill_btn.pressed.connect(_on_db_autofill_pressed)
	db_clear_btn.pressed.connect(_on_db_clear_pressed)
	continue_run_btn.pressed.connect(_on_continue_run_pressed)
	start_match_btn.pressed.connect(_on_start_match_pressed)
	restart_btn.pressed.connect(_on_end_continue_pressed)
	view_deck_btn.pressed.connect(_open_deck_view)
	close_deck_top_btn.pressed.connect(func(): deck_view_panel.visible = false)
	close_deck_bottom_btn.pressed.connect(func(): deck_view_panel.visible = false)
	run_menu_btn.pressed.connect(func():
		run_map_panel.visible = false
		deck_view_panel.visible = false
		setup_panel.visible = true
		_rebuild_setup_ui()
		_sync_hud_and_panels()
	)
	run_next_btn.pressed.connect(_on_run_next_stop_pressed)
	skip_reward_btn.pressed.connect(_on_skip_reward_pressed)
	pass_btn.pressed.connect(_on_pass_pressed)
	cast_btn.pressed.connect(_on_cast_selected_pressed)
	shop_reroll_btn.pressed.connect(_on_shop_reroll_pressed)
	shop_upgrade_btn.pressed.connect(_on_shop_upgrade_pressed)
	shop_skip_btn.pressed.connect(_on_skip_shop_pressed)

func _build_setup_panel() -> void:
	_chosen_heroes = []
	var preferred := ["Axe", "Drow Ranger", "Crystal Maiden", "Debbi the Cunning", "Bounty Hunter"]
	for hn in preferred:
		if meta != null and meta.is_hero_unlocked(hn):
			_chosen_heroes.append(hn)
	if meta != null:
		for hn in meta.unlocked_heroes:
			if _chosen_heroes.size() >= 5:
				break
			if not _chosen_heroes.has(hn):
				_chosen_heroes.append(hn)
	while _chosen_heroes.size() < 5 and engine.all_heroes.size() > _chosen_heroes.size():
		var fb: String = str(engine.all_heroes[_chosen_heroes.size()]["name"])
		if not _chosen_heroes.has(fb):
			_chosen_heroes.append(fb)
	_active_pick_slot = 0
	_inspected_setup_hero = _chosen_heroes[0] if not _chosen_heroes.is_empty() else "Axe"
	_hero_filter_color = "All"
	_set_setup_team_mode(false)
	_rebuild_setup_ui()

func _set_setup_team_mode(team_open: bool) -> void:
	_setup_team_mode = team_open
	if filter_row != null:
		filter_row.visible = team_open
	if hero_gallery_scroll != null:
		hero_gallery_scroll.visible = team_open
	if play_spacer != null:
		play_spacer.visible = not team_open
	if mode_buttons_row != null:
		mode_buttons_row.visible = not team_open
	if _daily_mode_btn != null and _daily_mode_btn.get_parent() != null:
		_daily_mode_btn.get_parent().visible = not team_open
	if _puzzle_mode_btn != null and _puzzle_mode_btn.get_parent() != null:
		_puzzle_mode_btn.get_parent().visible = not team_open
	if diff_buttons_row != null:
		diff_buttons_row.visible = (not team_open and _game_mode != "daily" and _game_mode != "puzzle")
	if diff_desc_label != null:
		diff_desc_label.visible = not team_open
	if deck_mode_row != null:
		deck_mode_row.visible = (not team_open and _game_mode != "daily" and _game_mode != "puzzle")
	if utility_row != null:
		utility_row.visible = not team_open
	if team_done_btn != null:
		team_done_btn.visible = team_open
	if start_match_btn != null:
		start_match_btn.visible = not team_open
	if continue_run_btn != null:
		var has_saved: bool = (meta != null and not meta.active_run.is_empty() and not bool(meta.active_run.get("finished", false)))
		continue_run_btn.visible = (not team_open and has_saved)
	if _setup_gauntlet_pips != null:
		var has_saved_pips: bool = (meta != null and not meta.active_run.is_empty() and not bool(meta.active_run.get("finished", false)))
		_setup_gauntlet_pips.visible = (not team_open and has_saved_pips)
	if bottom_safe_spacer != null:
		bottom_safe_spacer.size_flags_vertical = Control.SIZE_FILL
		bottom_safe_spacer.size_flags_stretch_ratio = 0.05
		bottom_safe_spacer.custom_minimum_size = Vector2(0, 6)

func _make_faceted_btn_box(tint: Color, pad_v: int, pad_h: int) -> StyleBox:
	var tex: Texture2D = _ui_theme_texs.get("btn_play_large", null)
	if tex != null:
		var st := StyleBoxTexture.new()
		st.texture = tex
		st.modulate_color = tint
		st.set_texture_margin_all(4.0)
		st.content_margin_left = float(pad_h)
		st.content_margin_right = float(pad_h)
		st.content_margin_top = float(pad_v)
		st.content_margin_bottom = float(pad_v)
		return st
	return _make_styled_btn_box(tint.darkened(0.2), tint.lightened(0.35), 2, 4, pad_v, pad_h)

func _style_faceted_button(btn: Button, tint: Color, text_col: Color, font_sz: int = 16, pad_v: int = 12, pad_h: int = 12) -> void:
	if btn == null:
		return
	var norm := _make_faceted_btn_box(tint, pad_v, pad_h)
	var hov := _make_faceted_btn_box(tint.lightened(0.18), pad_v, pad_h)
	var prs := _make_faceted_btn_box(tint.lightened(0.30), pad_v, pad_h)
	var dis := _make_faceted_btn_box(tint.darkened(0.45), pad_v, pad_h)
	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_stylebox_override("hover_pressed", prs)
	btn.add_theme_stylebox_override("disabled", dis)
	btn.add_theme_stylebox_override("focus", hov)
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	btn.add_theme_color_override("font_pressed_color", Color(1.0, 0.96, 0.80))

func _attach_mode_card_art(btn: Button, tex_key: String, left_align_text: bool = false) -> void:
	if btn == null:
		return
	btn.clip_contents = true
	if left_align_text:
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var tex: Texture2D = _ui_theme_texs.get(tex_key, null)
	if tex == null:
		return
	if btn.get_node_or_null("ModeArtBg") != null:
		return
	var art := TextureRect.new()
	art.name = "ModeArtBg"
	art.texture = tex
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.show_behind_parent = true
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.anchor_left = 0.25 if left_align_text else 0.15
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.modulate = Color(1.0, 1.0, 1.0, 0.48)
	btn.add_child(art)

func _sync_mode_card_visuals() -> void:
	var map := {
		run10_btn: (_game_mode == "run10"),
		run5_btn: (_game_mode == "run5"),
		quick_btn: (_game_mode == "quick"),
		pvp_btn: (_game_mode == "pvp"),
		_daily_mode_btn: (_game_mode == "daily"),
		_puzzle_mode_btn: (_game_mode == "puzzle")
	}
	for b in map.keys():
		if b == null:
			continue
		var is_sel: bool = bool(map[b])
		var art_node := (b as Button).get_node_or_null("ModeArtBg") as TextureRect
		if art_node != null:
			art_node.modulate = Color(1.0, 1.0, 1.0, 0.94 if is_sel else 0.48)

func _make_styled_btn_box(bg: Color, border: Color, border_w: int, radius: int, pad_v: int, pad_h: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(mini(radius, 5))
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	sb.shadow_size = 4
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	sb.shadow_offset = Vector2(0, 2)
	return sb

func _style_button(btn: Button, bg: Color, border: Color, text_col: Color, radius: int = 4, font_sz: int = 12, pad_v: int = 7, pad_h: int = 10, active_bg: Color = Color(0.16, 0.28, 0.44, 1.0), active_border: Color = Color(0.46, 0.80, 0.98, 1.0)) -> void:
	if btn == null:
		return
	var r: int = mini(radius, 5)
	var norm := _make_styled_btn_box(bg, border, 1, r, pad_v, pad_h)
	var hov := _make_styled_btn_box(bg.lightened(0.12), Color(0.47, 0.76, 0.96, 0.92), 1, r, pad_v, pad_h)
	var prs := _make_styled_btn_box(active_bg if btn.toggle_mode else bg.darkened(0.12), active_border if btn.toggle_mode else Color(0.92, 0.78, 0.42, 1.0), 2, r, pad_v, pad_h)
	var dis := _make_styled_btn_box(bg.darkened(0.42), border.darkened(0.48), 1, r, pad_v, pad_h)
	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_stylebox_override("hover_pressed", prs)
	btn.add_theme_stylebox_override("disabled", dis)
	btn.add_theme_stylebox_override("focus", hov)
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.99, 0.94))
	btn.add_theme_color_override("font_pressed_color", Color(0.90, 0.96, 1.0) if btn.toggle_mode else Color(1.0, 1.0, 1.0))
	btn.add_theme_color_override("font_hover_pressed_color", Color(0.95, 0.98, 1.0))

func _apply_button_styles() -> void:
	var toggle_bg := Color(0.11, 0.11, 0.16, 0.96)
	var toggle_border := Color(0.32, 0.37, 0.48, 0.80)
	var toggle_txt := Color(0.78, 0.84, 0.90)
	for mb in [run10_btn, run5_btn, quick_btn, pvp_btn]:
		_style_button(mb, toggle_bg, toggle_border, toggle_txt, 4, 14, 10, 6)
	_style_button(_daily_mode_btn, Color(0.11, 0.11, 0.17, 0.96), Color(0.76, 0.60, 0.28, 0.85), Color(0.96, 0.92, 0.82), 4, 15, 10, 12)
	_style_button(_daily_lb_btn, Color(0.11, 0.15, 0.22, 0.96), Color(0.42, 0.60, 0.82, 0.85), toggle_txt, 4, 14, 10, 8)
	_style_button(_puzzle_mode_btn, Color(0.12, 0.11, 0.18, 0.96), Color(0.52, 0.48, 0.86, 0.86), Color(0.92, 0.90, 0.99), 4, 15, 10, 12)
	_style_button(_puzzle_pick_btn, Color(0.12, 0.15, 0.24, 0.96), Color(0.46, 0.60, 0.88, 0.86), Color.WHITE, 4, 14, 10, 8)
	for db in [easy_btn, normal_btn, hard_btn, filter_all_btn, filter_red_btn, filter_green_btn, filter_blue_btn, filter_black_btn]:
		_style_button(db, toggle_bg, toggle_border, toggle_txt, 4, 15, 10, 7)
	for dkb in [auto_deck_btn, custom_deck_btn]:
		_style_button(dkb, toggle_bg, toggle_border, toggle_txt, 4, 14, 10, 6)
	for lb in lane_buttons:
		_style_button(lb, Color(0.08, 0.11, 0.16, 0.90), Color(0.38, 0.66, 0.72, 0.78), Color(0.76, 0.90, 0.94), 3, 14, 9, 5, Color(0.13, 0.27, 0.36, 0.98), Color(0.58, 0.86, 0.88, 1.0))
	for hb in [mute_button, help_button, new_game_button]:
		_style_button(hb, Color(0.09, 0.12, 0.17, 0.92), Color(0.46, 0.74, 0.78, 0.80), Color(0.78, 0.92, 0.94), 3, 11, 4, 6)
	if help_button != null and _ui_icons.has("icon_info"):
		help_button.icon = _ui_icons["icon_info"]
		help_button.add_theme_constant_override("icon_max_width", 14)

	_style_button(edit_team_btn, Color(0.13, 0.15, 0.24, 0.96), Color(0.44, 0.56, 0.82, 0.86), Color(0.90, 0.94, 0.99), 4, 15, 11, 10)
	_style_button(edit_deck_btn, Color(0.12, 0.16, 0.24, 0.96), Color(0.40, 0.56, 0.76, 0.84), Color(0.88, 0.94, 0.99), 4, 14, 10, 8)
	_style_button(server_btn, Color(0.12, 0.15, 0.22, 0.96), Color(0.42, 0.56, 0.74, 0.84), Color(0.88, 0.94, 0.99), 4, 15, 11, 8)
	if server_btn != null and _ui_icons.has("icon_gear"):
		server_btn.icon = _ui_icons["icon_gear"]
		server_btn.add_theme_constant_override("icon_max_width", 16)
	_style_button(setup_help_btn, Color(0.14, 0.15, 0.21, 0.96), Color(0.78, 0.64, 0.34, 0.88), Color(0.96, 0.90, 0.70), 4, 15, 11, 8)

	_style_faceted_button(continue_run_btn, Color(0.24, 0.66, 0.42, 1.0), Color(0.92, 1.0, 0.95), 16, 13, 12)
	_style_faceted_button(start_match_btn, Color(0.32, 0.58, 0.86, 1.0), Color(0.88, 0.95, 1.0), 17, 13, 12)
	_style_faceted_button(team_done_btn, Color(0.24, 0.66, 0.42, 1.0), Color(0.92, 1.0, 0.95), 16, 12, 14)
	_style_faceted_button(run_next_btn, Color(0.24, 0.66, 0.42, 1.0), Color(0.92, 1.0, 0.95), 17, 12, 14)
	_style_faceted_button(cast_btn, Color(0.24, 0.66, 0.42, 1.0), Color(0.92, 1.0, 0.95), 16, 12, 10)
	_style_button(pass_btn, Color(0.26, 0.12, 0.15, 0.96), Color(0.74, 0.38, 0.36, 0.90), Color(1.0, 0.90, 0.90), 4, 16, 12, 10)

	_attach_mode_card_art(run10_btn, "mode_adventure", false)
	_attach_mode_card_art(run5_btn, "mode_adventure", false)
	_attach_mode_card_art(quick_btn, "mode_quick", false)
	_attach_mode_card_art(pvp_btn, "mode_pvp", false)
	_attach_mode_card_art(_daily_mode_btn, "mode_daily", true)
	_attach_mode_card_art(_puzzle_mode_btn, "mode_puzzle", true)
	_sync_mode_card_visuals()

	for dbs in [db_slot1_btn, db_slot2_btn, db_slot3_btn]:
		_style_button(dbs, toggle_bg, toggle_border, toggle_txt, 11, 13, 7, 8)
	for dbf in [db_all_btn, db_picked_btn, db_creep_btn, db_spell_btn, db_imp_btn, db_team_col_toggle]:
		_style_button(dbf, toggle_bg, toggle_border, toggle_txt, 10, 11, 6, 4)
	_style_button(db_autofill_btn, Color(0.14, 0.25, 0.38, 1.0), Color(0.44, 0.68, 0.92, 0.90), Color(0.92, 0.97, 1.0), 12, 13, 8, 8)
	_style_button(db_clear_btn, Color(0.30, 0.14, 0.16, 1.0), Color(0.78, 0.42, 0.38, 0.88), Color(1.0, 0.92, 0.92), 12, 13, 8, 10)
	_style_button(db_save_close_btn, Color(0.13, 0.44, 0.26, 1.0), Color(0.38, 0.88, 0.56, 1.0), Color(1.0, 1.0, 1.0), 14, 15, 10, 14)

	_style_button(setup_feedback_btn, Color(0.17, 0.25, 0.38, 1.0), Color(0.46, 0.72, 0.96, 0.90), Color(0.94, 0.98, 1.0), 10, 13, 6, 8)
	_style_button(end_feedback_btn, Color(0.17, 0.25, 0.38, 1.0), Color(0.46, 0.72, 0.96, 0.90), Color(0.94, 0.98, 1.0), 11, 13, 8, 10)
	_style_button(map_feedback_btn, Color(0.17, 0.25, 0.38, 1.0), Color(0.46, 0.72, 0.96, 0.90), Color(0.94, 0.98, 1.0), 9, 13, 5, 6)
	for fbt in [fb_up_btn, fb_down_btn, fb_cat_all_btn, fb_cat_bug_btn, fb_cat_bal_btn, fb_cat_ui_btn]:
		_style_button(fbt, toggle_bg, toggle_border, toggle_txt, 10, 12, 6, 6)
	_style_button(fb_close_btn, Color(0.24, 0.16, 0.20, 1.0), Color(0.68, 0.45, 0.46, 0.88), Color(1.0, 0.92, 0.92), 12, 14, 8, 10)
	_style_button(fb_send_btn, Color(0.13, 0.44, 0.26, 1.0), Color(0.38, 0.88, 0.56, 1.0), Color(1.0, 1.0, 1.0), 12, 15, 8, 12)

func _set_hero_filter(col_filter: String) -> void:
	_hero_filter_color = col_filter
	_rebuild_setup_ui()

func _select_game_mode(mode: String) -> void:
	_game_mode = mode if ["run10", "run5", "quick", "pvp", "daily", "puzzle"].has(mode) else "run10"
	run10_btn.button_pressed = (_game_mode == "run10")
	run5_btn.button_pressed = (_game_mode == "run5")
	quick_btn.button_pressed = (_game_mode == "quick")
	if pvp_btn != null:
		pvp_btn.button_pressed = (_game_mode == "pvp")
	if _daily_mode_btn != null:
		_daily_mode_btn.button_pressed = (_game_mode == "daily")
	if _puzzle_mode_btn != null:
		_puzzle_mode_btn.button_pressed = (_game_mode == "puzzle")
	_sync_mode_card_visuals()
	if diff_buttons_row != null:
		diff_buttons_row.visible = (not _setup_team_mode and _game_mode != "daily" and _game_mode != "puzzle")
	if deck_mode_row != null:
		deck_mode_row.visible = (not _setup_team_mode and _game_mode != "daily" and _game_mode != "puzzle")
	if _game_mode == "puzzle":
		var p_info: Dictionary = _puzzles_list[_selected_puzzle_idx] if (_selected_puzzle_idx >= 0 and _selected_puzzle_idx < _puzzles_list.size()) else {}
		var plbl: String = _puzzle_display_title(p_info)
		var ptow: Array = p_info.get("playerTowers", [40, 40, 40])
		var etow: Array = p_info.get("enemyTowers", [40, 40, 40])
		var p_t_mid: int = int(ptow[1]) if ptow.size() > 1 else 40
		var e_t_mid: int = int(etow[1]) if etow.size() > 1 else 40
		diff_desc_label.text = _t(
			"🧩 #%d %s · Tornit %d vs %d · Alkumana %d" % [_selected_puzzle_idx + 1, plbl, p_t_mid, e_t_mid, int(p_info.get("initialMana", 3))],
			"🧩 #%d %s · Towers %d vs %d · Start Mana %d" % [_selected_puzzle_idx + 1, plbl, p_t_mid, e_t_mid, int(p_info.get("initialMana", 3))]
		)
		start_match_btn.text = _t("🧩 Aloita Puzzle #%d" % (_selected_puzzle_idx + 1), "🧩 Start Puzzle #%d" % (_selected_puzzle_idx + 1))
	elif _game_mode == "daily":
		var dspec := _effective_daily_spec()
		var dtitle := str(dspec.get("titleEn" if _lang == "en" else "titleFi", _t("Päivähaaste", "Daily Challenge")))
		var ddesc := str(dspec.get("descEn" if _lang == "en" else "descFi", ""))
		diff_desc_label.text = "📅 %s (%s) — %s" % [dtitle, str(dspec.get("dateKey", "")), ddesc]
		start_match_btn.text = _t("Aloita Päivähaaste (%s)" % dtitle, "Start Daily Challenge (%s)" % dtitle)
	elif _game_mode == "run10":
		diff_desc_label.text = GameL10n.diff_desc(_lang, _selected_difficulty)
		start_match_btn.text = _t("Aloita 10 taistelun retki", "Start 10-Battle Adventure")
	elif _game_mode == "run5":
		diff_desc_label.text = GameL10n.diff_desc(_lang, _selected_difficulty)
		start_match_btn.text = _t("Aloita 5 taistelun retki", "Start 5-Battle Adventure")
	elif _game_mode == "pvp":
		diff_desc_label.text = GameL10n.diff_desc(_lang, _selected_difficulty)
		start_match_btn.text = _t("Hae Quickmatch (%s)" % GameL10n.diff_label(_lang, _selected_difficulty), "Find Quickmatch (%s)" % GameL10n.diff_label(_lang, _selected_difficulty))
	else:
		diff_desc_label.text = GameL10n.diff_desc(_lang, _selected_difficulty)
		start_match_btn.text = _t("Aloita pikapeli", "Start Quick Battle")

func _select_deck_mode(use_custom: bool) -> void:
	_use_custom_deck = use_custom
	if meta != null:
		meta.active_deck_slot = _db_slot if use_custom else -1
		meta.save_to_disk()
	if auto_deck_btn != null:
		auto_deck_btn.button_pressed = not _use_custom_deck
	if custom_deck_btn != null:
		custom_deck_btn.button_pressed = _use_custom_deck
		if meta != null:
			var c_cnt: int = mini(30, meta.get_saved_deck_cards(_db_slot).size())
			custom_deck_btn.text = _t("Oma pakka (%d/40)" % (10 + c_cnt) if c_cnt > 0 else "Oma pakka (tyhjä)", "Custom Deck (%d/40)" % (10 + c_cnt) if c_cnt > 0 else "Custom Deck (empty)")

func _build_hero_mini_card(hero_name: String, live_unit: Dictionary, card_size: Vector2, is_selected: bool, top_badge: String, sub_text: String, on_tap: Callable, dimmed: bool = false, locked: bool = false) -> PanelContainer:
	var hc: Dictionary = engine.cards_by_name.get(hero_name, {})
	var col_name: String = str(hc.get("color", "None"))
	var col: Color = COLOR_HEX.get(col_name, COLOR_HEX["None"])
	var atk: int = int(live_unit["atk"]) + int(live_unit.get("attackBonus", 0)) if not live_unit.is_empty() else int(hc.get("attack", 0))
	var arm: int = int(live_unit["armor"]) if not live_unit.is_empty() else int(hc.get("armor", 0))
	var hp: int = int(live_unit["hp"]) if not live_unit.is_empty() else int(hc.get("health", 1))
	var has_max: bool = (not live_unit.is_empty() and live_unit.has("maxHp"))
	var max_hp: int = int(live_unit.get("maxHp", hp)) if has_max else hp
	var visual_dim: bool = dimmed or locked

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.custom_minimum_size = card_size
	var sb := StyleBoxFlat.new()
	sb.bg_color = col.darkened(0.84 if visual_dim else (0.58 if is_selected else 0.72))
	sb.border_width_top = 4
	sb.border_width_left = 3 if is_selected else 1
	sb.border_width_right = 3 if is_selected else 1
	sb.border_width_bottom = 3 if is_selected else 1
	sb.border_color = Color(0.45, 0.48, 0.54) if locked else (Color(1.0, 0.88, 0.40) if is_selected else col.lightened(0.20))
	sb.set_corner_radius_all(7)
	sb.set_content_margin_all(4)
	panel.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	panel.add_child(vb)

	if not top_badge.is_empty():
		var b_lbl := Label.new()
		b_lbl.text = top_badge
		b_lbl.add_theme_font_size_override("font_size", 9)
		b_lbl.add_theme_color_override("font_color", Color(0.82, 0.68, 0.44) if locked else (Color(1.0, 0.90, 0.48) if is_selected else Color(0.84, 0.90, 0.96)))
		b_lbl.clip_text = true
		vb.add_child(b_lbl)

	var art_rect := TextureRect.new()
	art_rect.texture = _art_for_card(hero_name)
	art_rect.custom_minimum_size = Vector2(0, maxf(34.0, card_size.y - (66.0 if not sub_text.is_empty() else 52.0)))
	art_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if visual_dim:
		art_rect.modulate = Color(0.45, 0.45, 0.48, 0.78)
	vb.add_child(art_rect)

	var nm_lbl := Label.new()
	nm_lbl.text = hero_name
	nm_lbl.add_theme_font_size_override("font_size", 10)
	nm_lbl.clip_text = true
	vb.add_child(nm_lbl)

	var st_lbl := Label.new()
	var arm_ch: String = _t("P", "A")
	if has_max:
		st_lbl.text = ("⚔%d %s%d ♥%d/%d" % [atk, arm_ch, arm, maxi(0, hp), max_hp]) if (hp < max_hp or card_size.x >= 90.0) else ("⚔%d %s%d ♥%d" % [atk, arm_ch, arm, maxi(0, hp)])
		if hp <= 0:
			st_lbl.add_theme_color_override("font_color", Color(0.70, 0.45, 0.45))
		elif hp < max_hp:
			st_lbl.add_theme_color_override("font_color", Color(1.0, 0.56, 0.42) if hp <= max_hp / 2 else Color(1.0, 0.84, 0.36))
		else:
			st_lbl.add_theme_color_override("font_color", Color(0.66, 0.96, 0.68))
	else:
		st_lbl.text = "⚔%d %s%d ♥%d" % [atk, arm_ch, arm, hp]
		st_lbl.add_theme_color_override("font_color", Color(0.98, 0.88, 0.62))
	st_lbl.add_theme_font_size_override("font_size", 10)
	st_lbl.clip_text = true
	vb.add_child(st_lbl)

	if has_max and max_hp > 0:
		var bar_bg := ColorRect.new()
		bar_bg.custom_minimum_size = Vector2(0, 4)
		bar_bg.color = Color(0.14, 0.14, 0.18, 0.95)
		vb.add_child(bar_bg)
		var bar_fill := ColorRect.new()
		var ratio: float = clampf(float(maxi(0, hp)) / float(max_hp), 0.0, 1.0)
		bar_fill.anchor_right = ratio
		bar_fill.anchor_bottom = 1.0
		bar_fill.color = Color(0.32, 0.84, 0.42) if ratio >= 0.85 else (Color(0.96, 0.72, 0.24) if ratio > 0.4 else Color(0.94, 0.32, 0.28))
		bar_bg.add_child(bar_fill)

	if not sub_text.is_empty():
		var s_lbl := Label.new()
		s_lbl.text = sub_text
		s_lbl.add_theme_font_size_override("font_size", 9)
		s_lbl.add_theme_color_override("font_color", Color(0.78, 0.86, 0.92))
		s_lbl.clip_text = true
		vb.add_child(s_lbl)

	var click_btn := Button.new()
	click_btn.flat = true
	click_btn.mouse_filter = Control.MOUSE_FILTER_PASS
	click_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	click_btn.disabled = dimmed
	click_btn.pressed.connect(on_tap)
	panel.add_child(click_btn)
	return panel

func _total_unlockable_cards() -> int:
	if engine == null:
		return 157
	var total: int = 0
	for nm in engine.cards_by_name.keys():
		if MatchEngine.TREASURE_CARDS.has(nm):
			continue
		var c: Dictionary = engine.cards_by_name[nm]
		var ct: String = str(c.get("type", ""))
		if ct == "Creep" and engine.is_creep_supported(c):
			total += 1
		elif ct == "Spell" and MatchEngine.SPELL_EFFECTS.has(nm) and not engine.is_signature_spell(nm):
			total += 1
		elif ct == "Improvement" and MatchEngine.IMPROVEMENT_EFFECTS.has(nm):
			total += 1
	return maxi(1, total)

func _rebuild_setup_ui() -> void:
	for c in selected_hero_row.get_children():
		c.queue_free()
	for c in hero_gallery_grid.get_children():
		c.queue_free()

	if setup_title_lbl != null:
		var bauth: Dictionary = preload("res://scripts/BootLoader.gd").get_beta_auth()
		var blabel := str(bauth.get("label", "")).strip_edges()
		setup_title_lbl.text = ("Iron & Arcane · %s · Beta: %s" % [APP_VERSION, blabel]) if not blabel.is_empty() else ("Iron & Arcane · %s" % APP_VERSION)

	if meta != null:
		var total_h: int = engine.all_heroes.size() if not engine.all_heroes.is_empty() else 47
		var unlocked_h_cnt: int = total_h if MetaProgress.BETA_UNLOCK_ALL_HEROES else meta.unlocked_heroes.size()
		collection_label.text = _t(
			"Kokoelma: %d/%d sankaria · %d/%d korttia · %d/%d reliikkiä · Retkiä: %d" % [unlocked_h_cnt, total_h, meta.unlocked_cards.size(), _total_unlockable_cards(), meta.unlocked_relics.size(), MetaProgress.RELICS.size(), meta.runs_completed],
			"Collection: %d/%d heroes · %d/%d cards · %d/%d relics · Runs: %d" % [unlocked_h_cnt, total_h, meta.unlocked_cards.size(), _total_unlockable_cards(), meta.unlocked_relics.size(), MetaProgress.RELICS.size(), meta.runs_completed]
		)
		var has_saved_run: bool = (not meta.active_run.is_empty() and not bool(meta.active_run.get("finished", false)))
		continue_run_btn.visible = (not _setup_team_mode and has_saved_run)
		if has_saved_run:
			var layers_saved: Array = meta.active_run.get("layers", [])
			var total_steps: int = maxi(1, layers_saved.size() if not layers_saved.is_empty() else int(meta.active_run.get("length", 10)))
			var r_step: int = mini(int(meta.active_run.get("step", 0)) + 1, total_steps)
			continue_run_btn.text = _t("Jatka retkeä (%d/%d)" % [r_step, total_steps], "Continue Run (%d/%d)" % [r_step, total_steps])
		if _setup_gauntlet_pips == null:
			var setup_vb2 := get_node_or_null("MobileHud/SetupPanel/VBox")
			var act_row := get_node_or_null("MobileHud/SetupPanel/VBox/ActionBottomRow")
			if setup_vb2 != null and act_row != null:
				_setup_gauntlet_pips = HBoxContainer.new()
				_setup_gauntlet_pips.name = "GauntletPipsRow"
				_setup_gauntlet_pips.alignment = BoxContainer.ALIGNMENT_CENTER
				_setup_gauntlet_pips.add_theme_constant_override("separation", 5)
				setup_vb2.add_child(_setup_gauntlet_pips)
				setup_vb2.move_child(_setup_gauntlet_pips, act_row.get_index())
		if _setup_gauntlet_pips != null:
			for ch in _setup_gauntlet_pips.get_children():
				ch.queue_free()
			_setup_gauntlet_pips.visible = (not _setup_team_mode and has_saved_run)
			if _setup_gauntlet_pips.visible:
				var layers_s: Array = meta.active_run.get("layers", [])
				var tot_s: int = clampi(layers_s.size() if not layers_s.is_empty() else int(meta.active_run.get("length", 5)), 1, 10)
				var done_s: int = clampi(int(meta.active_run.get("step", 0)), 0, tot_s)
				for pi in range(tot_s):
					var pip := TextureRect.new()
					pip.texture = _ui_icons.get("gauntlet_win" if pi < done_s else "gauntlet_unplayed", null)
					pip.custom_minimum_size = Vector2(18, 18)
					pip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					pip.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					_setup_gauntlet_pips.add_child(pip)
		if edit_team_btn != null:
			edit_team_btn.text = _t("Muokkaa tiimiä (%d/%d)" % [unlocked_h_cnt, total_h], "Edit Team (%d/%d)" % [unlocked_h_cnt, total_h])
		if custom_deck_btn != null:
			var c_cnt: int = mini(30, meta.get_saved_deck_cards(_db_slot).size())
			custom_deck_btn.text = _t("Oma pakka (%d/40)" % (10 + c_cnt) if c_cnt > 0 else "Oma pakka (tyhjä)", "Custom Deck (%d/40)" % (10 + c_cnt) if c_cnt > 0 else "Custom Deck (empty)")

	for i in range(5):
		var hn: String = _chosen_heroes[i]
		var lvl: int = meta.get_hero_level(hn) if meta != null else 1
		var slot_card := _build_hero_mini_card(hn, {}, Vector2(76, 94), i == _active_pick_slot, "#%d · Lv.%d" % [i + 1, lvl], "", func():
			_active_pick_slot = i
			_inspected_setup_hero = _chosen_heroes[i]
			_play_sfx(_sfx_pickup)
			_rebuild_setup_ui()
		)
		selected_hero_row.add_child(slot_card)

	var sorted_heroes := engine.all_heroes.duplicate()
	sorted_heroes.sort_custom(func(a, b):
		var a_un: int = 0 if (meta == null or meta.is_hero_unlocked(str(a["name"]))) else 1
		var b_un: int = 0 if (meta == null or meta.is_hero_unlocked(str(b["name"]))) else 1
		if a_un != b_un:
			return a_un < b_un
		if str(a["color"]) != str(b["color"]):
			return str(a["color"]) < str(b["color"])
		return str(a["name"]) < str(b["name"])
	)

	for h in sorted_heroes:
		var hdict: Dictionary = h
		var hn: String = str(hdict["name"])
		var col_name: String = str(hdict.get("color", "None"))
		if _hero_filter_color != "All" and col_name != _hero_filter_color:
			continue
		var is_unlocked: bool = (meta == null or meta.is_hero_unlocked(hn))
		var slot_idx: int = _chosen_heroes.find(hn)
		var lvl: int = meta.get_hero_level(hn) if meta != null else 1
		var badge: String
		if not is_unlocked:
			badge = "🔒 %s" % col_name
		elif slot_idx >= 0:
			badge = _t("Tiimi #%d" % (slot_idx + 1), "Team #%d" % (slot_idx + 1))
		else:
			badge = "%s · Lv.%d" % [col_name, lvl]
		var is_inspected: bool = (hn == _inspected_setup_hero)
		var g_card := _build_hero_mini_card(hn, {}, Vector2(92, 102), is_inspected or slot_idx >= 0, badge, "", func():
			_inspected_setup_hero = hn
			if is_unlocked:
				var prev_idx: int = _chosen_heroes.find(hn)
				if prev_idx >= 0:
					if prev_idx != _active_pick_slot:
						var tmp: String = _chosen_heroes[_active_pick_slot]
						_chosen_heroes[_active_pick_slot] = hn
						_chosen_heroes[prev_idx] = tmp
				else:
					_chosen_heroes[_active_pick_slot] = hn
					_active_pick_slot = (_active_pick_slot + 1) % 5
			_play_sfx(_sfx_pickup)
			_rebuild_setup_ui()
		, false, not is_unlocked)
		hero_gallery_grid.add_child(g_card)

	_update_setup_inspect()

func _update_setup_inspect() -> void:
	var hc: Dictionary = engine.cards_by_name.get(_inspected_setup_hero, {})
	if hc.is_empty():
		return
	var col_name: String = str(hc.get("color", ""))
	var is_unlocked: bool = (meta == null or meta.is_hero_unlocked(_inspected_setup_hero))
	var lvl: int = meta.get_hero_level(_inspected_setup_hero) if meta != null else 1
	var lvl_tag: String = (" · Lv.%d" % lvl) if is_unlocked else _t(" · 🔒 Lukittu", " · 🔒 Locked")
	var arm_ch: String = _t("P", "A")
	setup_hero_name_lbl.text = "%s · %s%s (⚔%d %s%d ♥%d)" % [_inspected_setup_hero, col_name, lvl_tag, int(hc.get("attack", 0)), arm_ch, int(hc.get("armor", 0)), int(hc.get("health", 1))]
	setup_hero_name_lbl.add_theme_color_override("font_color", COLOR_HEX.get(col_name, COLOR_HEX["None"]).lightened(0.35))
	var p_txt: String = _t("Kyky: %s", "Ability: %s") % engine.hero_passive(_inspected_setup_hero, _lang)
	if not is_unlocked:
		p_txt = _t("🔒 LUKITTU — Suorita Seikkailu (5 tai 10 etappia) avataksesi sankarin!\n", "🔒 LOCKED — Complete an Adventure (5 or 10 stages) to unlock this hero!\n") + p_txt
	elif lvl > 1 and meta != null:
		p_txt += _t("\nKoulutustaso Lv.%d: %s", "\nTraining Lv.%d: %s") % [lvl, GameL10n.hero_level_bonus(_lang, lvl)]
	setup_hero_passive_lbl.text = p_txt

	for c in setup_sig_holder.get_children():
		c.queue_free()
	var sig_name: String = engine.hero_signature_name(_inspected_setup_hero)
	var sig_card: Dictionary = engine.cards_by_name.get(sig_name, {})
	if not sig_card.is_empty():
		var col: Color = COLOR_HEX.get(str(sig_card.get("color", col_name)), COLOR_HEX["None"])
		var sc_panel := PanelContainer.new()
		sc_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var sb := StyleBoxFlat.new()
		sb.bg_color = col.darkened(0.75)
		sb.border_width_left = 2
		sb.border_width_top = 3
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		sb.border_color = Color(1.0, 0.86, 0.42)
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(4)
		sc_panel.add_theme_stylebox_override("panel", sb)

		var svb := VBoxContainer.new()
		svb.add_theme_constant_override("separation", 2)
		sc_panel.add_child(svb)

		var hbox := HBoxContainer.new()
		var tag_l := Label.new()
		tag_l.text = _t("★ 2× pakassa", "★ 2× in deck")
		tag_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tag_l.add_theme_font_size_override("font_size", 9)
		tag_l.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
		var mana_l := Label.new()
		mana_l.text = "%d Mana" % engine.base_mana_cost(sig_card)
		mana_l.add_theme_font_size_override("font_size", 9)
		mana_l.add_theme_color_override("font_color", Color(0.58, 0.90, 1.0))
		hbox.add_child(tag_l)
		hbox.add_child(mana_l)
		svb.add_child(hbox)

		var s_art := TextureRect.new()
		s_art.texture = _art_for_card(sig_name)
		s_art.custom_minimum_size = Vector2(0, 34)
		s_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		s_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		svb.add_child(s_art)

		var snm := Label.new()
		snm.text = sig_name
		snm.add_theme_font_size_override("font_size", 10)
		snm.clip_text = true
		svb.add_child(snm)

		var seff := Label.new()
		seff.text = engine.spell_short(sig_name, _lang)
		seff.add_theme_font_size_override("font_size", 9)
		seff.add_theme_color_override("font_color", Color(0.86, 0.92, 0.98))
		seff.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		svb.add_child(seff)

		setup_sig_holder.add_child(sc_panel)

func _selected_hero_names() -> Array[String]:
	var out: Array[String] = []
	for hn in _chosen_heroes:
		if not out.has(hn) and (meta == null or meta.is_hero_unlocked(hn)):
			out.append(hn)
	if meta != null:
		for hn in meta.unlocked_heroes:
			if out.size() >= 5:
				break
			if not out.has(hn):
				out.append(hn)
	for h in engine.all_heroes:
		if out.size() >= 5:
			break
		var hn: String = str(h["name"])
		if not out.has(hn):
			out.append(hn)
	return out

func _select_difficulty(diff: String) -> void:
	_selected_difficulty = diff if ["easy", "normal", "hard"].has(diff) else "normal"
	easy_btn.button_pressed = (_selected_difficulty == "easy")
	normal_btn.button_pressed = (_selected_difficulty == "normal")
	hard_btn.button_pressed = (_selected_difficulty == "hard")
	if _game_mode == "daily":
		return
	diff_desc_label.text = GameL10n.diff_desc(_lang, _selected_difficulty)
	if _game_mode == "pvp":
		start_match_btn.text = _t("Hae Quickmatch (%s)" % GameL10n.diff_label(_lang, _selected_difficulty), "Find Quickmatch (%s)" % GameL10n.diff_label(_lang, _selected_difficulty))

func _populate_help_text() -> void:
	if _lang == "en":
		help_text.text = GameL10n.help_bbcode_en()
		return
	var txt := ""
	txt += "[b][color=#F5D58A]1. OTTELUN TAVOITE[/color][/b]\n"
	txt += "Pelissä on kolme rinnakkaista kaistaa ([b]K1, K2, K3[/b]). Jokaisella kaistalla puolustaa torni ([b]40 HP[/b]). Kun torni tuhoutuu, sen tilalle nousee [b]Muinaiskohde (Ancient, 80 HP)[/b].\n"
	txt += "• Voitat ottelun tuhoamalla [b]2 tornia[/b] tai [b]1 Muinaiskohteen[/b].\n\n"
	txt += "[b][color=#F5D58A]2. KIERROKSEN KULKU & SANKARIEN SIJOITUS (3 → 1 → 1)[/color][/b]\n"
	txt += "• [b]Sankarien sijoitus (K1–K3):[/b] Kierroksella 1 näet [b]kaikki 5 sankaria[/b] ja valitset niistä [b]3[/b] aloitussankariksi keskipaikoille. Jäljelle jäävät 2 menevät reserviin: kierroksella 2 valitset kumpi niistä saapuu, ja kierroksella 3 saapuu viimeinen.\n"
	txt += "• [b]Sankarien kyvyt & Nimikkoloitsut:[/b] Jokaisella 47 sankarilla on oma toimiva kyky sekä [b]nimikkoloitsu[/b] (2 kpl pakassa / sankari = 10/40 korttia). Esim. Thundergod's Wrath kuuluu Zeukselle.\n"
	txt += "• [b]Aloitus joka kierros:[/b] Maksimimana kasvaa +1 (enintään 10), kumpikin nostaa 2 korttia ja jokaiselle kaistalle ilmestyy ilmainen Melee Creep.\n"
	txt += "• [b]Toimintavaihe:[/b] Pelaajat pelaavat kortteja (Creepit, 116 Loitsua, 38 Kaistaparannusta) vuorotellen. Kun molemmat passaavat peräkkäin, siirrytään taisteluun.\n"
	txt += "• [b]Kaistaparannukset (Improvement):[/b] Asetetaan pysyvästi valitulle kaistalle tornin viereen (esim. Trebuchets, Conflagration, Mist of Avernus, Barracks), ja niiden vaikutus laukeaa automaattisesti.\n"
	txt += "• [b]Taistelu & Kauppa:[/b] Kaistat taistelevat järjestyksessä K1 → K2 → K3. Sen jälkeen voit ostaa kullalla varusteita eläville sankareille tai ohittaa kaupan (+5 kultaa).\n\n"
	txt += "[b][color=#F5D58A]3. VAIKEUSTASOT & LOITSUJEN VÄRIT[/color][/b]\n"
	txt += "• [color=#6FD47E][b]Helppo (Vapaa magia):[/b][/color] Värillisiä kortteja ja loitsuja voi pelata [b]mille tahansa kaistalle ilman värivaatimusta[/b]. Kaistabonus silti toimii. Botti pelaa rennosti eikä käy kaupassa.\n"
	txt += "• [color=#6EB5FF][b]Normaali (Taktinen · Suositus):[/b][/color] Värillisen kortin pelaaminen vaatii vähintään [b]yhden elävän samanvärisen sankarin jollain kaistalla[/b]. Omalla kaistalla saa silti kaistabonuksen. Botti tähtää älykkäästi ja ostaa satunnaisesti esineitä.\n"
	txt += "• [color=#F2746B][b]Vaikea (Mestari · Tiukat kaistavärit):[/b][/color] Klassinen tiukka sääntö: kortti tai loitsu vaatii [b]elävän samanvärisen sankarin juuri kyseisellä kaistalla[/b] (ristikaistaloitsut voivat silti valita kohteen toiselta kaistalta, kunhan ne laukaistaan oikeanvärisen sankarin kaistalta). Botti laskee taisteluennusteet ja varustaa sankareitaan järjestelmällisesti.\n\n"
	txt += "[b][color=#F5D58A]4. MANA & KAISTABONUS[/color][/b]\n"
	txt += "• [b]Kaistabonus (Synergia):[/b] Jos pelaat kortin kaistalle, jossa on samanvärinen oma sankari: [b]Loitsu maksaa -1 manaa (väh. 1)[/b] ja [b]Creep saa +1/+1[/b].\n"
	txt += "• [b]Siniset passiviit:[/b] Sinisten korttien käyttö kerryttää erikoisefektejä (esim. Zeus tekee lisävahinkoa, Crystal Maiden palauttaa manaa).\n\n"
	txt += "[b][color=#F5D58A]5. AVAINSANAT (MTG)[/color][/b]\n"
	txt += "• [b]Ensi-isku:[/b] Lyö taistelussa ennen vastustajaa; jos kohde kuolee, se ei lyö takaisin.\n"
	txt += "• [b]Kuolettava:[/b] Yksikin piste vahinkoa tästä yksiköstä tappaa kohteen.\n"
	txt += "• [b]Lentävä:[/b] Ei-lentävä yksikkö ei pysäytä tätä – isku menee suoraan torniin.\n"
	txt += "• [b]Elämänlinkki:[/b] Parantaa omaa kaistatornia tekemänsä vahingon verran.\n"
	txt += "• [b]Jyrä:[/b] Ylijäävä taisteluvahinko jatkaa läpi puolustajasta torniin.\n"
	txt += "• [b]Jumalallinen Kilpi (Kilpi):[/b] Estää ensimmäisen yksikköön osuvan vahingon kokonaan.\n\n"
	txt += "[b][color=#F5D58A]6. TAISTELUENNUSTE & KAUPPA[/color][/b]\n"
	txt += "• [b]Esinekauppa & HP-tila:[/b] Voit arpoa uuden tarjonnan ([b]2g[/b]) tai päivittää kaupan Tason ([b]1 → 3[/b]), mikä antaa varusteille +ATK/+HP -bonuksen. Kaupassa ja korteissa näet sankareiden elämän muodossa [b]HP/MaxHP[/b].\n"
	txt += "• [b]Taistelu, Loitsut & Peukalo-ohjaus:[/b] Kaistavälilehdet, toimintonapit, sankarien sijoitus ja käsikortit ovat alhaalla peukalon ulottuvilla. Valitse Creep tai loitsu ja paina suoraan isoa toimintonappia, tai napauta pelipaikkaa käsin.\n\n"
	txt += "[b][color=#F5D58A]7. SEIKKAILUTILA (5 / 10 TAISTELUA), KROUVI & AARTEET[/color][/b]\n"
	txt += "• [b]Aloituskokoelma & Avaukset:[/b] Aloitat 8 perussankarilla ja peruspakalla. Retken läpäisystä avaat [b]1 / 3 uutta sankaria[/b], uusia kortteja ja Reliikin.\n"
	txt += "• [b]Oma Pakanrakennus:[/b] Aloitusruudussa voit valita [b]Satunnaispakan[/b] tai rakentaa [b]Oman pakan[/b] (Muokkaa pakkaa: 10 nimikkoloitsua + 30 vapaavalintaista korttia kokoelmastasi). Toimii Pikapelissä, PvP:ssä ja Seikkailussa!\n"
	txt += "• [b]Haarautuva kartta alhaalta ylös:[/b] Lyhyessä retkessä on [b]5 taistelua[/b] ja pitkässä [b]10 taistelua[/b], joiden välissä on [b]Bobin Krouvia[/b], Reliikki-alttareita, Sankaritakomoja, Aarteita ja Voiman Lähteitä. Ennen Pomotaistelua voit säätää pakkaasi penkin avulla (väh. 40 korttia)."
	help_text.text = txt

func _on_start_match_pressed() -> void:
	if _game_mode == "pvp":
		_in_daily_challenge = false
		_open_quickmatch_panel(true)
		return
	_leave_pvp_match()
	_tutorial_active = false
	_in_daily_challenge = false
	_active_puzzle_id = ""
	_daily_submitted = false
	_daily_result_text = ""
	_end_qfb_sent = false
	setup_panel.visible = false
	end_panel.visible = false
	run_map_panel.visible = false
	reward_panel.visible = false
	deck_view_panel.visible = false
	_selected_hand_uid = ""
	_selected_deploy_hero = ""
	_selected_board_unit = null
	inspect_panel.visible = false
	_end_handled_for_round = false
	_end_screen_dismissed = false
	_last_xp_summary = ""

	if _game_mode == "daily":
		_start_daily_challenge()
		return

	if _game_mode == "puzzle":
		_start_puzzle_by_index(_selected_puzzle_idx)
		return

	if _game_mode == "quick":
		_in_run_battle = false
		var heroes: Array[String] = _selected_hero_names()
		var start_opts: Dictionary = {
			"allowedPoolNames": meta.unlocked_cards,
			"heroLevels": meta.all_hero_levels_map(heroes)
		}
		if _use_custom_deck:
			start_opts["customDeckCards"] = meta.build_full_deck_for_heroes(engine, heroes, meta.get_saved_deck_cards(_db_slot), _ui_rng)
		engine.start_match(heroes, _selected_difficulty, start_opts)
		_begin_match_telemetry("quick", _selected_difficulty, "Pikapeli", "")
		_play_sfx(_sfx_zoom_in)
		_switch_view(1, false)
		_sync_all()
		return

	_in_run_battle = false
	var length_stops: int = 10 if _game_mode == "run10" else 5
	var heroes: Array[String] = _selected_hero_names()
	var custom_start: Array = []
	if _use_custom_deck:
		custom_start = meta.build_full_deck_for_heroes(engine, heroes, meta.get_saved_deck_cards(_db_slot), _ui_rng)
	_active_run = RunManager.create_new_run(engine, meta, heroes, _selected_difficulty, length_stops, "", _ui_rng, custom_start)
	_track_event("run_start", {"length": length_stops, "difficulty": _selected_difficulty, "customDeck": _use_custom_deck, "heroes": heroes})
	_active_run["pendingReward"] = "start_relic"
	meta.active_run = _active_run.duplicate(true)
	meta.save_to_disk()
	_reward_queue = [
		{"kind": "relic", "banner": "Aloitussiunaus: Valitse 1 / 3 pysyvä Reliikki retkellesi!"}
	]
	_advance_step_after_rewards = false
	_play_sfx(_sfx_zoom_in)
	_show_next_reward()

func _on_continue_run_pressed() -> void:
	if meta == null or meta.active_run.is_empty():
		return
	setup_panel.visible = false
	end_panel.visible = false
	inspect_panel.visible = false
	deck_view_panel.visible = false
	_end_handled_for_round = false
	_end_screen_dismissed = false
	_active_run = meta.active_run.duplicate(true)
	var pending: String = str(_active_run.get("pendingReward", ""))
	if not pending.is_empty():
		_reward_queue.clear()
		if pending == "start_relic" or pending == "start_blessing":
			_advance_step_after_rewards = false
			_reward_queue.append({"kind": "relic", "banner": "Aloitussiunaus: Valitse 1 / 3 pysyvä Reliikki!"})
		else:
			_advance_step_after_rewards = true
			_enqueue_rewards_for_type(pending)
		_show_next_reward()
	else:
		_open_run_map()

func _open_run_map() -> void:
	setup_panel.visible = false
	reward_panel.visible = false
	end_panel.visible = false
	run_map_panel.visible = true
	_rebuild_run_map()
	_sync_hud_and_panels()

class RouteConnector extends Control:
	var links: Array = [] # Array of {"fromX": float, "toX": float, "state": String}
	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		for lk in links:
			var d: Dictionary = lk
			var x0: float = float(d["fromX"]) * w
			var x1: float = float(d["toX"]) * w
			var st_s: String = str(d.get("state", "dim"))
			var col: Color = Color(0.42, 0.46, 0.40, 0.72)
			var lw: float = 2.2
			var dashed: bool = true
			if st_s == "selected":
				col = Color(1.0, 0.86, 0.30, 0.98)
				lw = 3.6
				dashed = false
			elif st_s == "avail":
				col = Color(0.45, 0.88, 1.0, 0.96)
				lw = 2.8
				dashed = true
			elif st_s == "done":
				col = Color(0.36, 0.82, 0.48, 0.92)
				lw = 3.0
				dashed = false

			var steps := 14
			var pts := PackedVector2Array()
			var curve_sway: float = clampf((x1 - x0) * 0.08, -10.0, 10.0)
			if absf(x1 - x0) < 4.0:
				curve_sway = 5.0
			for si in range(steps + 1):
				var t: float = float(si) / float(steps)
				var sm: float = t * t * (3.0 - 2.0 * t)
				var px: float = lerpf(x0, x1, sm) + sin(t * PI) * curve_sway
				var py: float = lerpf(-2.0, h + 2.0, t)
				pts.append(Vector2(px, py))

			# Dark forest trail outline behind path for readability over terrain
			var shadow_col := Color(0.02, 0.03, 0.03, 0.82)
			for si in range(steps):
				if not dashed or (si % 2 == 0):
					draw_line(pts[si], pts[si + 1], shadow_col, lw + 4.0, true)
			for si in range(steps):
				if not dashed or (si % 2 == 0):
					draw_line(pts[si], pts[si + 1], col, lw, true)
					if st_s == "selected":
						draw_line(pts[si], pts[si + 1], Color(1.0, 0.96, 0.72, 0.85), 1.2, true)

func _rebuild_run_map() -> void:
	if _active_run.is_empty():
		return
	var r_len: int = int(_active_run.get("length", 10))
	var step_idx: int = int(_active_run.get("step", 0))
	var diff_fi: String = str(DIFFICULTY_LABELS.get(str(_active_run.get("difficulty", "normal")), "Normaali"))
	var deck_cnt: int = (_active_run.get("deckCards", []) as Array).size()
	var active_node: Dictionary = RunManager.get_active_node(_active_run)
	var next_is_boss: bool = (str(active_node.get("kind", "")) == "boss")
	var layers_top: Array = _active_run.get("layers", [])
	var total_layers: int = maxi(1, layers_top.size() if not layers_top.is_empty() else r_len)
	run_title_lbl.text = _t("Kartta %d/%d (%d taistelua) · %s", "Map %d/%d (%d battles) · %s") % [
		mini(step_idx + 1, total_layers), total_layers, r_len, GameL10n.diff_label(_lang, str(_active_run.get("difficulty", "normal")))
	]
	view_deck_btn.text = (_t("⚙ Pomo-pakka (%d)", "⚙ Boss Deck (%d)") % deck_cnt) if next_is_boss else (_t("Pakka (%d)", "Deck (%d)") % deck_cnt)
	view_deck_btn.modulate = Color(1.0, 0.88, 0.42) if next_is_boss else Color.WHITE

	var relic_names: Array[String] = []
	for rid in _active_run.get("relics", []):
		var rinfo: Dictionary = MetaProgress.RELICS.get(str(rid), {})
		relic_names.append(GameL10n.relic_name(_lang, str(rid), str(rinfo.get("name", str(rid)))))
	var bonus_hp: int = int(_active_run.get("bonusTowerHp", 0))
	var bonus_g: int = int(_active_run.get("bonusGold", 0))
	var gold_cnt: int = (_active_run.get("goldedCards", []) as Array).size()
	var relic_txt: String = _t("Reliikit: %s", "Relics: %s") % [", ".join(relic_names) if not relic_names.is_empty() else "—"]
	if gold_cnt > 0:
		relic_txt += _t(" · %d Kultakorttia", " · %d Gold Cards") % gold_cnt
	if bonus_hp > 0 or bonus_g > 0:
		relic_txt += " · +%d HP, +%dg" % [bonus_hp, bonus_g]
	run_relics_lbl.text = relic_txt

	for c in run_team_row.get_children():
		c.queue_free()
	var upg_map: Dictionary = _active_run.get("heroUpgrades", {})
	for hn_v in _active_run.get("heroes", []):
		var hn: String = str(hn_v)
		var u: Dictionary = upg_map.get(hn, {})
		var hc: Dictionary = engine.cards_by_name.get(hn, {})
		var lvl: int = meta.get_hero_level(hn) if meta != null else 1
		var lvl_atk: int = 1 if lvl >= 4 else 0
		var lvl_arm: int = 1 if lvl >= 5 else 0
		var lvl_hp: int = 1 if lvl >= 2 else 0
		var max_stat_hp: int = int(hc.get("health", 1)) + int(u.get("hp", 0)) + lvl_hp
		var live_sim := {
			"atk": int(hc.get("attack", 0)) + int(u.get("atk", 0)) + lvl_atk,
			"armor": int(hc.get("armor", 0)) + int(u.get("arm", 0)) + lvl_arm,
			"hp": max_stat_hp,
			"maxHp": max_stat_hp
		}
		var kw_list: Array = u.get("keywords", [])
		var sub: String = ("★ " + str(kw_list.size()) + " kykyä") if not kw_list.is_empty() else ""
		var card := _build_hero_mini_card(hn, live_sim, Vector2(76, 92), false, "Lv.%d" % lvl, sub, func(): pass, false)
		run_team_row.add_child(card)

	for c in run_nodes_list.get_children():
		c.queue_free()

	var layers: Array = _active_run.get("layers", [])
	var visited: Array = _active_run.get("visitedIds", [])
	var avail: Array = _active_run.get("availableNextIds", [])
	var sel_id: String = str(_active_run.get("selectedNextId", ""))

	if not layers.is_empty():
		var top_pad := Control.new()
		top_pad.custom_minimum_size = Vector2(0, 12)
		run_nodes_list.add_child(top_pad)

		var target_scroll_row: Control = null
		# Render bottom-to-top so start (L0) is at bottom near the thumb and Boss is at top
		for li in range(layers.size() - 1, -1, -1):
			var layer_nodes: Array = layers[li]
			var row_hb := HBoxContainer.new()
			row_hb.add_theme_constant_override("separation", 4)
			row_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			run_nodes_list.add_child(row_hb)

			var pill_w: float = 184.0 if layer_nodes.size() == 1 else (142.0 if layer_nodes.size() == 2 else 104.0)
			for n_v in layer_nodes:
				var node: Dictionary = n_v
				var nid: String = str(node.get("id", ""))
				var nkind: String = str(node.get("kind", "battle"))
				var is_done: bool = visited.has(nid)
				var is_avail: bool = avail.has(nid)
				var is_sel: bool = (is_avail and nid == sel_id)
				if is_sel or (is_avail and target_scroll_row == null):
					target_scroll_row = row_hb

				var slot_wrap := PanelContainer.new()
				slot_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				slot_wrap.mouse_filter = Control.MOUSE_FILTER_PASS
				slot_wrap.add_theme_stylebox_override("panel", StyleBoxEmpty.new())

				var vb := VBoxContainer.new()
				vb.alignment = BoxContainer.ALIGNMENT_CENTER
				vb.add_theme_constant_override("separation", 3)
				vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
				slot_wrap.add_child(vb)

				# Circular glowing forest map medallion
				var badge_center := CenterContainer.new()
				badge_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
				vb.add_child(badge_center)

				var badge_sz: int = 48 if nkind == "boss" else 40
				var badge := PanelContainer.new()
				badge.custom_minimum_size = Vector2(badge_sz, badge_sz)
				badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var badge_sb := StyleBoxFlat.new()
				badge_sb.set_corner_radius_all(badge_sz / 2)
				badge_sb.set_border_width_all(3 if is_sel else 2)
				if is_sel:
					badge_sb.bg_color = Color(0.18, 0.14, 0.04, 0.96)
					badge_sb.border_color = Color(1.0, 0.86, 0.30)
					badge_sb.shadow_color = Color(1.0, 0.84, 0.25, 0.55)
					badge_sb.shadow_size = 6
				elif is_avail:
					badge_sb.bg_color = Color(0.05, 0.16, 0.21, 0.95)
					badge_sb.border_color = Color(0.45, 0.90, 1.0)
					badge_sb.shadow_color = Color(0.35, 0.85, 1.0, 0.42)
					badge_sb.shadow_size = 4
				elif is_done:
					badge_sb.bg_color = Color(0.06, 0.15, 0.08, 0.92)
					badge_sb.border_color = Color(0.36, 0.84, 0.48)
					badge_sb.shadow_color = Color(0.22, 0.65, 0.32, 0.30)
					badge_sb.shadow_size = 3
				elif nkind == "boss":
					badge_sb.bg_color = Color(0.16, 0.05, 0.06, 0.94)
					badge_sb.border_color = Color(0.88, 0.34, 0.28)
					badge_sb.shadow_color = Color(0.82, 0.20, 0.18, 0.38)
					badge_sb.shadow_size = 4
				else:
					badge_sb.bg_color = Color(0.06, 0.09, 0.08, 0.90)
					badge_sb.border_color = Color(0.34, 0.46, 0.40, 0.92)
				badge.add_theme_stylebox_override("panel", badge_sb)
				badge_center.add_child(badge)

				var icon_txt := "⚔"
				if is_done: icon_txt = "✓"
				elif nkind == "boss": icon_txt = "👑"
				elif nkind == "altar": icon_txt = "✦"
				elif nkind == "forge": icon_txt = "🔨"
				elif nkind == "tavern": icon_txt = "🍺"
				elif nkind == "treasure": icon_txt = "💎"
				elif nkind == "shrine": icon_txt = "✚"

				var icon_lbl := Label.new()
				icon_lbl.text = icon_txt
				icon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				icon_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				icon_lbl.add_theme_font_size_override("font_size", 21 if nkind == "boss" else 17)
				icon_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55) if is_sel else (Color(0.75, 0.95, 1.0) if is_avail else (Color(0.65, 0.92, 0.68) if is_done else Color(0.86, 0.88, 0.84))))
				badge.add_child(icon_lbl)

				# Compact translucent map nameplate below medallion
				var tag_center := CenterContainer.new()
				tag_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
				vb.add_child(tag_center)

				var tag_p := PanelContainer.new()
				tag_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var tag_sb := StyleBoxFlat.new()
				tag_sb.set_corner_radius_all(6)
				tag_sb.content_margin_left = 6.0
				tag_sb.content_margin_right = 6.0
				tag_sb.content_margin_top = 3.0
				tag_sb.content_margin_bottom = 3.0
				tag_sb.set_border_width_all(1)
				if is_sel:
					tag_sb.bg_color = Color(0.12, 0.10, 0.03, 0.92)
					tag_sb.border_color = Color(1.0, 0.86, 0.30, 0.85)
				elif is_avail:
					tag_sb.bg_color = Color(0.04, 0.11, 0.14, 0.90)
					tag_sb.border_color = Color(0.42, 0.85, 0.98, 0.72)
				elif is_done:
					tag_sb.bg_color = Color(0.04, 0.10, 0.06, 0.84)
					tag_sb.border_color = Color(0.32, 0.72, 0.42, 0.55)
				else:
					tag_sb.bg_color = Color(0.03, 0.06, 0.05, 0.82)
					tag_sb.border_color = Color(0.56, 0.28, 0.24, 0.65) if nkind == "boss" else Color(0.24, 0.34, 0.29, 0.55)
				tag_p.add_theme_stylebox_override("panel", tag_sb)
				tag_center.add_child(tag_p)

				var tag_vb := VBoxContainer.new()
				tag_vb.add_theme_constant_override("separation", 0)
				tag_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
				tag_p.add_child(tag_vb)

				var t_lbl := Label.new()
				t_lbl.text = str(node.get("title", "Etappi"))
				t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				t_lbl.custom_minimum_size = Vector2(pill_w, 0)
				t_lbl.add_theme_font_size_override("font_size", 11 if layer_nodes.size() <= 2 else 10)
				t_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45) if is_sel else (Color(0.68, 0.92, 1.0) if is_avail else (Color(0.62, 0.88, 0.65) if is_done else Color(0.84, 0.88, 0.84))))
				t_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				tag_vb.add_child(t_lbl)

				var d_lbl := Label.new()
				d_lbl.text = _t("✓ Suoritettu", "✓ Done") if is_done else ((_t("★ VALITTU · ", "★ SELECTED · ") + str(node.get("desc", ""))) if is_sel else str(node.get("desc", "")))
				d_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				d_lbl.custom_minimum_size = Vector2(pill_w, 0)
				d_lbl.add_theme_font_size_override("font_size", 9 if layer_nodes.size() <= 2 else 8)
				d_lbl.add_theme_color_override("font_color", Color(0.90, 0.93, 0.96) if (is_avail or is_sel) else Color(0.66, 0.72, 0.70))
				d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				tag_vb.add_child(d_lbl)

				if is_avail:
					var tap_btn := Button.new()
					tap_btn.flat = true
					tap_btn.mouse_filter = Control.MOUSE_FILTER_PASS
					tap_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
					tap_btn.pressed.connect(func():
						if RunManager.select_next_node(_active_run, nid):
							meta.active_run = _active_run.duplicate(true)
							meta.save_to_disk()
							_play_sfx(_sfx_pickup)
							_rebuild_run_map()
					)
					slot_wrap.add_child(tap_btn)

				row_hb.add_child(slot_wrap)

			# Draw curved dashed forest trails from lower layer (li - 1) up to upper layer (li)
			if li - 1 >= 0:
				var lower_nodes: Array = layers[li - 1]
				var conn := RouteConnector.new()
				conn.custom_minimum_size = Vector2(0, 26)
				conn.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var cnt_up: int = layer_nodes.size()
				var cnt_low: int = lower_nodes.size()
				for ci in range(cnt_low):
					var pnode: Dictionary = lower_nodes[ci]
					var pid: String = str(pnode.get("id", ""))
					var bot_x: float = (float(ci) + 0.5) / float(cnt_low)
					for next_id_v in pnode.get("nextIds", []):
						var nxt_id: String = str(next_id_v)
						var nj: int = -1
						for k in range(cnt_up):
							if str((layer_nodes[k] as Dictionary).get("id", "")) == nxt_id:
								nj = k
								break
						if nj >= 0:
							var top_x: float = (float(nj) + 0.5) / float(cnt_up)
							var l_state := "dim"
							if visited.has(pid) and nxt_id == sel_id:
								l_state = "selected"
							elif visited.has(pid) and visited.has(nxt_id):
								l_state = "done"
							elif visited.has(pid) and avail.has(nxt_id):
								l_state = "avail"
							elif pid == sel_id:
								l_state = "avail"
							conn.links.append({"fromX": top_x, "toX": bot_x, "state": l_state})
				run_nodes_list.add_child(conn)

		var bot_pad := Control.new()
		bot_pad.custom_minimum_size = Vector2(0, 14)
		run_nodes_list.add_child(bot_pad)
		_scroll_map_to_row.call_deferred(target_scroll_row)
	else:
		# Legacy linear fallback
		var nodes: Array = _active_run.get("nodes", [])
		for n_v in nodes:
			var node: Dictionary = n_v
			var idx: int = int(node.get("index", 0))
			var row_l := Label.new()
			row_l.text = "%s (%s)" % [str(node.get("title", "")), "✓" if idx < step_idx else str(node.get("desc", ""))]
			run_nodes_list.add_child(row_l)

	if not active_node.is_empty():
		var ck: String = str(active_node.get("kind", "battle"))
		var verb: String = _t("Aloita taistelu: ", "Start Battle: ") if (ck == "battle" or ck == "boss") else _t("Avaa etappi: ", "Open Stage: ")
		run_next_btn.text = verb + str(active_node.get("title", ""))
		run_next_btn.disabled = false
	else:
		run_next_btn.text = _t("Retki valmis!", "Adventure Complete!")
		run_next_btn.disabled = true

func _scroll_map_to_row(target_row: Control) -> void:
	if run_nodes_scroll == null or not is_instance_valid(run_nodes_scroll):
		return
	await get_tree().process_frame
	if not is_instance_valid(run_nodes_scroll):
		return
	if target_row != null and is_instance_valid(target_row):
		var view_h: float = run_nodes_scroll.size.y
		var desired: float = target_row.position.y + target_row.size.y - view_h * 0.72
		run_nodes_scroll.scroll_vertical = maxi(0, int(desired))
	else:
		run_nodes_scroll.scroll_vertical = maxi(0, int(run_nodes_list.size.y - run_nodes_scroll.size.y))

func _on_run_next_stop_pressed() -> void:
	if _active_run.is_empty():
		return
	var node: Dictionary = RunManager.get_active_node(_active_run)
	if node.is_empty():
		return
	var nkind: String = str(node.get("kind", "battle"))

	run_map_panel.visible = false
	inspect_panel.visible = false
	_selected_hand_uid = ""
	_selected_deploy_hero = ""
	_selected_board_unit = null

	if nkind == "battle" or nkind == "boss":
		_in_run_battle = true
		_end_handled_for_round = false
		_end_screen_dismissed = false
		_last_xp_summary = ""
		RunManager.start_node_battle(_active_run, engine, meta)
		var m_mode: String = "run%d" % int(_active_run.get("length", 10))
		var nd_title: String = "%s (%d/%d)" % [str(node.get("title", "Taistelu")).split(" · ")[0], int(_active_run.get("step", 0)) + 1, (_active_run.get("layers", []) as Array).size()]
		_begin_match_telemetry(m_mode, _selected_difficulty, nd_title, str(node.get("bossId", "")))
		_play_sfx(_sfx_zoom_in)
		_switch_view(1, false)
		_sync_all()
	else:
		_in_run_battle = false
		_advance_step_after_rewards = true
		var rtype: String = str(node.get("reward", "relic"))
		_track_event("run_node_pick", {"kind": nkind, "reward": rtype, "step": int(_active_run.get("step", 0)) + 1})
		_active_run["pendingReward"] = rtype
		meta.active_run = _active_run.duplicate(true)
		meta.save_to_disk()
		_reward_queue.clear()
		_enqueue_rewards_for_type(rtype)
		_play_sfx(_sfx_shop_open)
		_show_next_reward()

func _on_end_continue_pressed() -> void:
	_end_screen_dismissed = true
	end_panel.visible = false
	var won: bool = int(engine.state.get("winner", 0)) == 1
	if _in_run_battle and (not won or str(RunManager.get_active_node(_active_run).get("kind", "")) == "boss"):
		_track_event("run_end", {
			"won": won,
			"length": int(_active_run.get("length", 10)),
			"step": int(_active_run.get("step", 0)) + 1,
			"difficulty": _selected_difficulty
		})
	if _pvp_active:
		_leave_pvp_match()
	_in_daily_challenge = false

	if not _in_run_battle or _active_run.is_empty():
		_tutorial_active = false
		setup_panel.visible = true
		_rebuild_setup_ui()
		_sync_hud_and_panels()
		return

	if not won:
		_in_run_battle = false
		_active_run = {}
		meta.active_run = {}
		meta.save_to_disk()
		setup_panel.visible = true
		_rebuild_setup_ui()
		_sync_hud_and_panels()
		return

	var node: Dictionary = RunManager.get_active_node(_active_run)
	var rtype: String = str(node.get("reward", "card"))

	_in_run_battle = false
	_reward_queue.clear()

	if rtype == "final_victory":
		meta.runs_completed += 1
		_track_event("run_complete", {
			"length": int(_active_run.get("length", 10)),
			"difficulty": _selected_difficulty,
			"playerName": _get_saved_player_name()
		})
		var bonus_cards: Array[String] = meta.unlock_random_cards(engine, 6, _ui_rng)
		var bonus_relic: String = meta.unlock_next_relic(_ui_rng)
		_active_run["finished"] = true
		_active_run["won"] = true
		meta.active_run = {}
		meta.save_to_disk()
		var locked_list: Array[String] = meta.get_locked_heroes(engine.all_heroes)
		_advance_step_after_rewards = false
		if not locked_list.is_empty():
			_reward_queue.append({
				"kind": "unlock_hero",
				"unlockedCards": bonus_cards,
				"unlockedRelic": bonus_relic
			})
		else:
			_reward_queue.append({
				"kind": "run_victory_summary",
				"unlockedCards": bonus_cards,
				"unlockedRelic": bonus_relic
			})
		_show_next_reward()
		return

	_advance_step_after_rewards = true
	_active_run["pendingReward"] = rtype
	meta.active_run = _active_run.duplicate(true)
	meta.save_to_disk()
	_enqueue_rewards_for_type(rtype)
	_play_sfx(_sfx_shop_open)
	_show_next_reward()

func _open_deck_view() -> void:
	if _active_run.is_empty():
		return
	for c in deck_list_box.get_children():
		c.queue_free()
	var deck_arr: Array = _active_run.get("deckCards", [])
	var benched_arr: Array = _active_run.get("benchedCards", [])
	var golded: Array = _active_run.get("goldedCards", [])
	var active_node: Dictionary = RunManager.get_active_node(_active_run)
	var next_is_boss: bool = (str(active_node.get("kind", "")) == "boss")

	var sig_map := {}
	for h_v in _active_run.get("heroes", []):
		sig_map[engine.hero_signature_name(str(h_v))] = true

	var counts := {}
	for cn_v in deck_arr:
		var cn: String = str(cn_v)
		counts[cn] = int(counts.get(cn, 0)) + 1
	var unique_names: Array[String] = []
	for k in counts.keys():
		unique_names.append(str(k))
	unique_names.sort_custom(func(a, b):
		var ca: Dictionary = engine.cards_by_name.get(a, {})
		var cb: Dictionary = engine.cards_by_name.get(b, {})
		var ma: int = engine.base_mana_cost(ca)
		var mb: int = engine.base_mana_cost(cb)
		if ma != mb:
			return ma < mb
		return a < b
	)

	if next_is_boss:
		deck_title_lbl.text = "Pomopakan säätö (%d pakassa · %d penkissä)" % [deck_arr.size(), benched_arr.size()]
		deck_sub_lbl.text = "Ennen pomotaistelua voit penkittää ylimääräisiä kortteja tai vaihtaa niitä takaisin (väh. 40 pakassa)."
	else:
		deck_title_lbl.text = "Retkipakka (%d korttia · %d kultausta)" % [deck_arr.size(), golded.size()]
		deck_sub_lbl.text = "Nykyisen retken aktiivipakka (järjestetty manan mukaan). Pomojen edellä voit säätää kokoonpanoa."

	for cn in unique_names:
		var card_d: Dictionary = engine.cards_by_name.get(cn, {})
		var ctype: String = str(card_d.get("type", "Spell"))
		var col_name: String = str(card_d.get("color", "None"))
		var accent: Color = COLOR_HEX.get(col_name, COLOR_HEX["None"])
		var is_gold: bool = golded.has(cn)
		var is_treasure: bool = MatchEngine.TREASURE_CARDS.has(cn)
		var mana_c: int = engine.base_mana_cost(card_d)
		if is_gold and ctype != "Creep":
			mana_c = maxi(1, mana_c - 2)
		var tag_parts: Array[String] = ["%d×" % int(counts[cn]), "%dM" % mana_c]
		if is_gold:
			tag_parts.append(_t("★ KULTA", "★ GOLD"))
		if is_treasure:
			tag_parts.append(_t("★ AARRE", "★ TREASURE"))
		if sig_map.has(cn):
			tag_parts.append(_t("Nimikko", "Signature"))
		var desc: String = ""
		if ctype == "Creep":
			var atk_s: int = int(card_d.get("attack", 0)) + (3 if is_gold else 0)
			var hp_s: int = int(card_d.get("health", 1)) + (3 if is_gold else 0)
			desc = "Creep · ⚔%d %s%d ♥%d" % [atk_s, _t("P", "A"), int(card_d.get("armor", 0)), hp_s]
		elif ctype == "Improvement":
			desc = _t("Parannus · ", "Improvement · ") + engine.improvement_short(cn, _lang)
		else:
			desc = _t("Loitsu · ", "Spell · ") + engine.spell_short(cn, _lang)

		var row_p := PanelContainer.new()
		row_p.mouse_filter = Control.MOUSE_FILTER_PASS
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.24, 0.19, 0.08, 0.94) if is_gold else accent.darkened(0.80)
		sb.border_width_left = 4
		sb.border_color = Color(1.0, 0.86, 0.28) if is_gold else accent.lightened(0.25)
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(6)
		row_p.add_theme_stylebox_override("panel", sb)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)
		row_p.add_child(hb)

		var txt_vb := VBoxContainer.new()
		txt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(txt_vb)

		var nm_l := Label.new()
		nm_l.text = "%s (%s)" % [engine.display_card_name(cn, _lang), " · ".join(tag_parts)]
		nm_l.add_theme_font_size_override("font_size", 12)
		nm_l.add_theme_color_override("font_color", Color(1.0, 0.90, 0.44) if is_gold else Color(0.95, 0.96, 0.98))
		txt_vb.add_child(nm_l)

		var d_l := Label.new()
		d_l.text = desc
		d_l.add_theme_font_size_override("font_size", 10)
		d_l.add_theme_color_override("font_color", Color(0.80, 0.86, 0.94))
		d_l.clip_text = true
		txt_vb.add_child(d_l)

		if next_is_boss and not sig_map.has(cn):
			var bench_btn := Button.new()
			bench_btn.text = "Penkkiin →"
			bench_btn.custom_minimum_size = Vector2(82, 30)
			bench_btn.add_theme_font_size_override("font_size", 10)
			bench_btn.disabled = (deck_arr.size() <= 40)
			bench_btn.pressed.connect(func():
				var pos: int = deck_arr.find(cn)
				if pos >= 0 and deck_arr.size() > 40:
					deck_arr.remove_at(pos)
					benched_arr.append(cn)
					_active_run["deckCards"] = deck_arr
					_active_run["benchedCards"] = benched_arr
					meta.active_run = _active_run.duplicate(true)
					meta.save_to_disk()
					_play_sfx(_sfx_pickup)
					_rebuild_run_map()
					_open_deck_view()
			)
			hb.add_child(bench_btn)
		deck_list_box.add_child(row_p)

	if not benched_arr.is_empty():
		var sep_lbl := Label.new()
		sep_lbl.text = "PENKKI / SIDEBOARD (%d korttia):" % benched_arr.size()
		sep_lbl.add_theme_font_size_override("font_size", 12)
		sep_lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.48))
		deck_list_box.add_child(sep_lbl)
		for bi in range(benched_arr.size()):
			var bname: String = str(benched_arr[bi])
			var bp := PanelContainer.new()
			bp.mouse_filter = Control.MOUSE_FILTER_PASS
			var bsb := StyleBoxFlat.new()
			bsb.bg_color = Color(0.12, 0.13, 0.18, 0.90)
			bsb.border_width_left = 3
			bsb.border_color = Color(0.55, 0.62, 0.72)
			bsb.set_corner_radius_all(6)
			bsb.set_content_margin_all(6)
			bp.add_theme_stylebox_override("panel", bsb)
			var bhb := HBoxContainer.new()
			bp.add_child(bhb)
			var blbl := Label.new()
			blbl.text = bname
			blbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			blbl.add_theme_font_size_override("font_size", 12)
			bhb.add_child(blbl)
			if next_is_boss:
				var restore_btn := Button.new()
				restore_btn.text = "← Pakkaan"
				restore_btn.custom_minimum_size = Vector2(82, 28)
				restore_btn.add_theme_font_size_override("font_size", 10)
				restore_btn.pressed.connect(func():
					var p2: int = benched_arr.find(bname)
					if p2 >= 0:
						benched_arr.remove_at(p2)
						deck_arr.append(bname)
						_active_run["deckCards"] = deck_arr
						_active_run["benchedCards"] = benched_arr
						meta.active_run = _active_run.duplicate(true)
						meta.save_to_disk()
						_play_sfx(_sfx_pickup)
						_rebuild_run_map()
						_open_deck_view()
				)
				bhb.add_child(restore_btn)
			deck_list_box.add_child(bp)

	deck_view_panel.visible = true

func _open_deck_builder() -> void:
	deck_builder_panel.visible = true
	db_slot1_btn.button_pressed = (_db_slot == 0)
	db_slot2_btn.button_pressed = (_db_slot == 1)
	db_slot3_btn.button_pressed = (_db_slot == 2)
	db_team_col_toggle.button_pressed = _db_team_only
	_rebuild_deck_builder()

func _save_close_deck_builder() -> void:
	deck_builder_panel.visible = false
	if meta != null:
		var has_cards: bool = not meta.get_saved_deck_cards(_db_slot).is_empty()
		_select_deck_mode(has_cards)
		meta.active_deck_slot = _db_slot if has_cards else -1
		meta.save_to_disk()
		_track_event("deck_saved", {"slot": _db_slot + 1, "cards": meta.get_saved_deck_cards(_db_slot).size()})
	_rebuild_setup_ui()

func _on_db_autofill_pressed() -> void:
	if meta == null:
		return
	var cur: Array[String] = meta.get_saved_deck_cards(_db_slot)
	var heroes: Array[String] = _selected_hero_names()
	var filled: Array[String] = meta.autofill_custom_cards(engine, heroes, cur, _ui_rng)
	meta.set_saved_deck_cards(_db_slot, filled)
	_select_deck_mode(true)
	_play_sfx(_sfx_shop_open)
	_rebuild_deck_builder()

func _on_db_clear_pressed() -> void:
	if meta == null:
		return
	meta.set_saved_deck_cards(_db_slot, [])
	_play_sfx(_sfx_pickup)
	_rebuild_deck_builder()

func _rebuild_deck_builder(reset_scroll: bool = false) -> void:
	if meta == null:
		return
	var prev_scroll: int = 0 if reset_scroll else (db_scroll.scroll_vertical if db_scroll != null else 0)
	for c in db_cards_list.get_children():
		c.queue_free()

	var heroes: Array[String] = _selected_hero_names()
	var hero_cols := {}
	for hn in heroes:
		var hc: Dictionary = engine.cards_by_name.get(hn, {})
		if hc.has("color"):
			hero_cols[str(hc["color"])] = true

	var cur_cards: Array[String] = meta.get_saved_deck_cards(_db_slot)
	var counts := {}
	var creep_cnt := 0
	var spell_cnt := 0
	var imp_cnt := 0
	var mana_sum := 0.0
	for cn in cur_cards:
		counts[cn] = int(counts.get(cn, 0)) + 1
		var cd_stat: Dictionary = engine.cards_by_name.get(cn, {})
		mana_sum += float(engine.base_mana_cost(cd_stat))
		var t_stat := str(cd_stat.get("type", "Spell"))
		if t_stat == "Creep":
			creep_cnt += 1
		elif t_stat == "Improvement":
			imp_cnt += 1
		else:
			spell_cnt += 1

	db_title_lbl.text = _t("Pakka %d · 10 + %d/30 (%d/40)", "Deck %d · 10 + %d/30 (%d/40)") % [_db_slot + 1, cur_cards.size(), 10 + cur_cards.size()]
	if db_progress != null:
		db_progress.value = cur_cards.size()
	if db_stats_lbl != null:
		var avg_m: float = (mana_sum / float(cur_cards.size())) if not cur_cards.is_empty() else 0.0
		db_stats_lbl.text = _t("Creep: %d · Loitsu: %d · Parannus: %d · Keskimana: %.1f", "Creeps: %d · Spells: %d · Impr.: %d · Avg Mana: %.1f") % [creep_cnt, spell_cnt, imp_cnt, avg_m]
	if db_picked_btn != null:
		db_picked_btn.text = _t("Valitut (%d)", "Picked (%d)") % cur_cards.size()
	if db_autofill_btn != null:
		var need_cnt := maxi(0, 30 - cur_cards.size())
		db_autofill_btn.text = (_t("Täytä loput (+%d)", "Fill Rest (+%d)") % need_cnt) if need_cnt > 0 else _t("Pakka täynnä (40)", "Deck Full (40)")
		db_autofill_btn.disabled = (need_cnt == 0)

	var sig_names: Array[String] = []
	for hn in heroes:
		var sn: String = engine.hero_signature_name(hn)
		if not sn.is_empty():
			sig_names.append("%s (2×)" % sn)
	db_sub_lbl.text = _t("Nimikot mukana autom.: ", "Signatures auto-included: ") + ", ".join(sig_names)

	var pool: Array[String] = []
	for cn in meta.unlocked_cards:
		if not engine.cards_by_name.has(cn):
			continue
		var c: Dictionary = engine.cards_by_name[cn]
		var ct: String = str(c.get("type", ""))
		if ct == "Hero" or ct == "Item" or engine.is_signature_spell(cn) or MatchEngine.TREASURE_CARDS.has(cn):
			continue
		if _db_type_filter == "Picked":
			if int(counts.get(cn, 0)) <= 0:
				continue
		elif _db_type_filter != "All" and ct != _db_type_filter:
			continue
		var col_s: String = str(c.get("color", "None"))
		if _db_team_only and _db_type_filter != "Picked" and col_s != "None" and not hero_cols.has(col_s):
			continue
		pool.append(cn)

	# Stable sort by mana cost -> color -> name so tapping + / - never teleports cards away
	pool.sort_custom(func(a, b):
		var ca: Dictionary = engine.cards_by_name.get(a, {})
		var cb: Dictionary = engine.cards_by_name.get(b, {})
		var ma: int = engine.base_mana_cost(ca)
		var mb: int = engine.base_mana_cost(cb)
		if ma != mb:
			return ma < mb
		if str(ca.get("color", "")) != str(cb.get("color", "")):
			return str(ca.get("color", "")) < str(cb.get("color", ""))
		return a < b
	)

	if pool.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = _t("Ei kortteja tällä suodattimella.", "No cards match this filter.")
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.add_theme_font_size_override("font_size", 14)
		empty_lbl.add_theme_color_override("font_color", Color(0.75, 0.82, 0.90))
		db_cards_list.add_child(empty_lbl)

	for cn in pool:
		var card_d: Dictionary = engine.cards_by_name.get(cn, {})
		var ct: String = str(card_d.get("type", "Spell"))
		var col_s: String = str(card_d.get("color", "None"))
		var accent: Color = COLOR_HEX.get(col_s, COLOR_HEX["None"])
		var cnt: int = int(counts.get(cn, 0))
		var mana_c: int = engine.base_mana_cost(card_d)
		var desc: String = ""
		if ct == "Creep":
			desc = "Creep · ⚔%d %s%d ♥%d" % [int(card_d.get("attack", 0)), _t("P", "A"), int(card_d.get("armor", 0)), int(card_d.get("health", 1))]
		elif ct == "Improvement":
			desc = _t("Parannus · ", "Improvement · ") + engine.improvement_short(cn, _lang)
		else:
			desc = _t("Loitsu · ", "Spell · ") + engine.spell_short(cn, _lang)

		var rp := PanelContainer.new()
		rp.mouse_filter = Control.MOUSE_FILTER_PASS
		rp.custom_minimum_size = Vector2(0, 74)
		var sb := StyleBoxFlat.new()
		sb.bg_color = accent.darkened(0.62 if cnt > 0 else 0.82)
		sb.set_border_width_all(1)
		sb.border_width_left = 4
		sb.border_color = Color(1.0, 0.84, 0.34) if cnt > 0 else accent.lightened(0.18)
		sb.set_corner_radius_all(10)
		sb.content_margin_left = 7
		sb.content_margin_right = 7
		sb.content_margin_top = 6
		sb.content_margin_bottom = 6
		rp.add_theme_stylebox_override("panel", sb)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		hb.mouse_filter = Control.MOUSE_FILTER_PASS
		rp.add_child(hb)

		# Artwork thumbnail with mana badge
		var art_wrap := PanelContainer.new()
		art_wrap.custom_minimum_size = Vector2(58, 64)
		art_wrap.mouse_filter = Control.MOUSE_FILTER_PASS
		var aw_sb := StyleBoxFlat.new()
		aw_sb.bg_color = Color(0.05, 0.07, 0.10)
		aw_sb.set_corner_radius_all(6)
		aw_sb.set_content_margin_all(0)
		art_wrap.add_theme_stylebox_override("panel", aw_sb)
		var art_rect := TextureRect.new()
		art_rect.texture = _art_for_card(cn)
		art_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		art_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
		art_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art_rect.mouse_filter = Control.MOUSE_FILTER_PASS
		art_wrap.add_child(art_rect)
		var mb_panel := PanelContainer.new()
		mb_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		mb_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		mb_panel.mouse_filter = Control.MOUSE_FILTER_PASS
		var mb_sb := StyleBoxFlat.new()
		mb_sb.bg_color = Color(0.06, 0.14, 0.28, 0.92)
		mb_sb.set_corner_radius_all(5)
		mb_sb.content_margin_left = 5
		mb_sb.content_margin_right = 5
		mb_sb.content_margin_top = 1
		mb_sb.content_margin_bottom = 1
		mb_panel.add_theme_stylebox_override("panel", mb_sb)
		var mana_badge := Label.new()
		mana_badge.text = str(mana_c)
		mana_badge.add_theme_font_size_override("font_size", 12)
		mana_badge.add_theme_color_override("font_color", Color(0.66, 0.94, 1.0))
		mana_badge.mouse_filter = Control.MOUSE_FILTER_PASS
		mb_panel.add_child(mana_badge)
		art_wrap.add_child(mb_panel)
		hb.add_child(art_wrap)

		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		vb.add_theme_constant_override("separation", 2)
		vb.mouse_filter = Control.MOUSE_FILTER_PASS
		hb.add_child(vb)

		var t_l := Label.new()
		t_l.text = ("%s  (%d×)" % [cn, cnt]) if cnt > 0 else cn
		t_l.add_theme_font_size_override("font_size", 14)
		t_l.add_theme_color_override("font_color", Color(1.0, 0.90, 0.48) if cnt > 0 else Color(0.95, 0.97, 1.0))
		t_l.clip_text = true
		t_l.mouse_filter = Control.MOUSE_FILTER_PASS
		vb.add_child(t_l)

		var b_l := Label.new()
		b_l.text = desc
		b_l.add_theme_font_size_override("font_size", 12)
		b_l.add_theme_color_override("font_color", Color(0.84, 0.90, 0.97))
		b_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b_l.mouse_filter = Control.MOUSE_FILTER_PASS
		vb.add_child(b_l)

		var minus_btn := Button.new()
		minus_btn.text = "−"
		minus_btn.custom_minimum_size = Vector2(42, 46)
		minus_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		minus_btn.disabled = (cnt <= 0)
		_style_button(minus_btn, Color(0.28, 0.14, 0.16, 1.0), Color(0.76, 0.42, 0.40, 0.88), Color(1.0, 0.94, 0.94), 10, 18, 4, 4)
		minus_btn.pressed.connect(func():
			var pos: int = cur_cards.find(cn)
			if pos >= 0:
				cur_cards.remove_at(pos)
				meta.set_saved_deck_cards(_db_slot, cur_cards)
				_play_sfx(_sfx_pickup)
				_rebuild_deck_builder(false)
		)
		hb.add_child(minus_btn)

		var cnt_lbl := Label.new()
		cnt_lbl.text = "%d/3" % cnt
		cnt_lbl.custom_minimum_size = Vector2(30, 0)
		cnt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cnt_lbl.add_theme_font_size_override("font_size", 13)
		cnt_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.40) if cnt > 0 else Color(0.75, 0.82, 0.90))
		hb.add_child(cnt_lbl)

		var plus_btn := Button.new()
		plus_btn.text = "+"
		plus_btn.custom_minimum_size = Vector2(42, 46)
		plus_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		plus_btn.disabled = (cnt >= 3 or cur_cards.size() >= 30)
		_style_button(plus_btn, Color(0.13, 0.40, 0.25, 1.0), Color(0.36, 0.84, 0.54, 0.95), Color(1.0, 1.0, 1.0), 10, 18, 4, 4)
		plus_btn.pressed.connect(func():
			if cnt < 3 and cur_cards.size() < 30:
				cur_cards.append(cn)
				meta.set_saved_deck_cards(_db_slot, cur_cards)
				_select_deck_mode(true)
				_play_sfx(_sfx_drop)
				_rebuild_deck_builder(false)
		)
		hb.add_child(plus_btn)

		db_cards_list.add_child(rp)

	if db_scroll != null:
		db_scroll.set_deferred("scroll_vertical", prev_scroll)

func _enqueue_rewards_for_type(rtype: String) -> void:
	if rtype == "card":
		_reward_queue.append({"kind": "card", "rare_only": false})
	elif rtype == "relic":
		_reward_queue.append({"kind": "relic"})
	elif rtype == "treasure":
		_reward_queue.append({"kind": "treasure"})
	elif rtype == "tavern":
		_reward_queue.append({"kind": "tavern", "actionsLeft": 2})
	elif rtype == "hero_upgrade":
		_reward_queue.append({"kind": "hero_upgrade"})
	elif rtype == "card_and_upgrade":
		_reward_queue.append({"kind": "card", "rare_only": false})
		_reward_queue.append({"kind": "hero_upgrade"})
	elif rtype == "treasure_and_upgrade":
		_reward_queue.append({"kind": "treasure", "banner": "Kenttätaistelu voitettu! Valitse Aktiivinen Aarre pakkaasi:"})
		_reward_queue.append({"kind": "hero_upgrade"})
	elif rtype == "mid_boss":
		_reward_queue.append({"kind": "treasure", "banner": "Välipomo kukistettu! Valitse 1 / 3 Aktiivinen Aarre pakkaasi:"})
		_reward_queue.append({"kind": "relic", "banner": "Välipomon siunaus: Valitse 1 / 3 Reliikki!"})
		_reward_queue.append({"kind": "hero_upgrade"})
	elif rtype == "card_or_trim":
		_reward_queue.append({"kind": "card_or_trim"})
	elif rtype == "shrine_treasure":
		_active_run["bonusTowerHp"] = int(_active_run.get("bonusTowerHp", 0)) + 5
		_reward_queue.append({"kind": "treasure", "banner": "Tornit saivat +5 HP! Valitse 1 / 3 Aktiivinen Aarre:"})
		_reward_queue.append({"kind": "hero_upgrade"})
	elif rtype == "shrine_upgrade":
		_active_run["bonusTowerHp"] = int(_active_run.get("bonusTowerHp", 0)) + 5
		_reward_queue.append({"kind": "hero_upgrade", "banner": "Voiman Lähde: Tornisi saivat +5 HP! Valitse sankarikehitys:"})
	elif rtype == "card_and_gold":
		_active_run["bonusGold"] = int(_active_run.get("bonusGold", 0)) + 8
		_reward_queue.append({"kind": "card", "rare_only": true, "banner": "Sotasaalis (+8 alkukultaa)! Valitse harvinainen kortti:"})
	else:
		_reward_queue.append({"kind": "card", "rare_only": false})

func _show_next_reward() -> void:
	if _reward_queue.is_empty():
		_finish_reward_queue()
		return

	var item: Dictionary = _reward_queue[0]
	var rkind: String = str(item.get("kind", "card"))
	reward_panel.visible = true
	run_map_panel.visible = false
	setup_panel.visible = false

	for c in reward_hero_row.get_children():
		c.queue_free()
	for c in reward_choices_box.get_children():
		c.queue_free()

	var heroes: Array[String] = []
	for h in _active_run.get("heroes", []):
		heroes.append(str(h))
	if _reward_selected_hero.is_empty() or not heroes.has(_reward_selected_hero):
		_reward_selected_hero = heroes[0] if not heroes.is_empty() else "Axe"

	reward_hero_row.visible = (rkind == "hero_upgrade")
	skip_reward_btn.visible = (rkind != "unlock_hero" and rkind != "run_victory_summary")

	if rkind == "card":
		var rare_only: bool = bool(item.get("rare_only", false))
		reward_title_lbl.text = _t("HARVINAINEN KORTTIPALKINTO" if rare_only else "VALITSE KORTTI PAKKAAN (1 / 3)", "RARE CARD REWARD" if rare_only else "ADD A CARD TO DECK (1 / 3)")
		var default_sub: String = _t(
			"Lisää uusi kortti tämän retken pakkaasi (pakka nyt %d korttia).",
			"Add a new card to this run's deck (now %d cards)."
		) % (_active_run.get("deckCards", []) as Array).size()
		reward_sub_lbl.text = default_sub if _lang == "en" else str(item.get("banner", default_sub))
		var choices: Array[String] = RunManager.roll_card_choices(engine, meta, heroes, rare_only, _ui_rng)
		for cn in choices:
			var card_d: Dictionary = engine.cards_by_name.get(cn, {})
			var ctype: String = str(card_d.get("type", "Spell"))
			var col_name: String = str(card_d.get("color", "None"))
			var col: Color = COLOR_HEX.get(col_name, COLOR_HEX["None"])
			var mana_c: int = engine.base_mana_cost(card_d)
			var desc_txt: String = ""
			if ctype == "Creep":
				desc_txt = "Creep · ⚔%d %s%d ♥%d" % [int(card_d.get("attack", 0)), _t("P", "A"), int(card_d.get("armor", 0)), int(card_d.get("health", 1))]
			elif ctype == "Improvement":
				desc_txt = _t("Kaistaparannus · ", "Improvement · ") + engine.improvement_short(cn, _lang)
			else:
				desc_txt = _t("Loitsu · ", "Spell · ") + engine.spell_short(cn, _lang)
			var row_card := _build_reward_option_card(cn, "%d Mana · %s" % [mana_c, col_name], desc_txt, _art_for_card(cn), col, func():
				var deck_arr: Array = _active_run.get("deckCards", [])
				deck_arr.append(cn)
				_active_run["deckCards"] = deck_arr
				_track_event("reward_pick", {"kind": "card", "picked": cn, "offered": choices})
				_play_sfx(_sfx_shop_buy)
				_reward_queue.remove_at(0)
				_show_next_reward()
			)
			reward_choices_box.add_child(row_card)

	elif rkind == "relic":
		reward_title_lbl.text = _t("VALITSE RELIIKKI (1 / 3)", "CHOOSE A RELIC (1 / 3)")
		reward_sub_lbl.text = _t("Reliikki antaa pysyvän tiimibuffin koko lopun retken ajaksi.", str(item.get("banner", "Reliikki antaa pysyvän tiimibuffin koko lopun retken ajaksi.")))
		var owned: Array = _active_run.get("relics", [])
		var rchoices: Array[String] = RunManager.roll_relic_choices(meta, owned, _ui_rng)
		if rchoices.is_empty():
			_reward_queue.remove_at(0)
			_show_next_reward()
			return
		for rid in rchoices:
			var rinfo: Dictionary = MetaProgress.RELICS.get(rid, {})
			var col_s: String = str(rinfo.get("color", "None"))
			var col: Color = COLOR_HEX.get(col_s, Color(0.85, 0.72, 0.35))
			var r_nm: String = GameL10n.relic_name(_lang, rid, str(rinfo.get("name", rid)))
			var r_desc: String = GameL10n.relic_desc(_lang, rid, str(rinfo.get("fi", "")))
			var row_card := _build_reward_option_card(r_nm, _t("Tiimireliikki", "Team Relic"), r_desc, null, col, func():
				var rel_arr: Array = _active_run.get("relics", [])
				if not rel_arr.has(rid):
					rel_arr.append(rid)
				_active_run["relics"] = rel_arr
				_track_event("reward_pick", {"kind": "relic", "picked": str(rinfo.get("name", rid)), "offered": rchoices})
				_play_sfx(_sfx_equip)
				_reward_queue.remove_at(0)
				_show_next_reward()
			)
			reward_choices_box.add_child(row_card)

	elif rkind == "hero_upgrade":
		reward_title_lbl.text = _t("SANKARIKEHITYS (1 / 3)", "HERO UPGRADE (1 / 3)")
		reward_sub_lbl.text = _t("Valitse ensin sankari yltä, ja klikkaa sitten kehitysvaihtoehtoa:", str(item.get("banner", "Valitse ensin sankari yltä, ja klikkaa sitten kehitysvaihtoehtoa:")))
		var upg_map: Dictionary = _active_run.get("heroUpgrades", {})
		var rel_arr: Array = _active_run.get("relics", [])
		for hn in heroes:
			var u: Dictionary = upg_map.get(hn, {})
			var hc: Dictionary = engine.cards_by_name.get(hn, {})
			var lvl: int = meta.get_hero_level(hn) if meta != null else 1
			var lvl_atk: int = (1 if lvl >= 4 else 0) + (1 if rel_arr.has("war_cry") else 0)
			var lvl_arm: int = (1 if lvl >= 5 else 0) + (1 if rel_arr.has("master_forge") else 0)
			var lvl_hp: int = 1 if lvl >= 2 else 0
			var max_hp_r: int = int(hc.get("health", 1)) + int(u.get("hp", 0)) + lvl_hp
			var live_sim := {
				"atk": int(hc.get("attack", 0)) + int(u.get("atk", 0)) + lvl_atk,
				"armor": int(hc.get("armor", 0)) + int(u.get("arm", 0)) + lvl_arm,
				"hp": max_hp_r,
				"maxHp": max_hp_r
			}
			var kw_r: Array = u.get("keywords", [])
			var sub_r: String = ("★ %d kykyä" % kw_r.size()) if not kw_r.is_empty() else ""
			var hcard := _build_hero_mini_card(hn, live_sim, Vector2(74, 88), hn == _reward_selected_hero, "Valittu" if hn == _reward_selected_hero else ("Lv.%d" % lvl), sub_r, func():
				_reward_selected_hero = hn
				_play_sfx(_sfx_pickup)
				_show_next_reward()
			, false)
			reward_hero_row.add_child(hcard)

		var opts: Array[Dictionary] = RunManager.roll_hero_upgrade_options(_ui_rng)
		for opt in opts:
			var opt_d: Dictionary = opt
			var col := Color(0.92, 0.74, 0.34)
			var row_card := _build_reward_option_card(
				"%s → %s" % [_reward_selected_hero, str(opt_d.get("en_title" if _lang == "en" else "title", opt_d.get("title", "")))],
				_t("Pysyvä sankari-buffi tällä retkellä", "Permanent hero buff for this run"),
				str(opt_d.get("en" if _lang == "en" else "fi", opt_d.get("fi", ""))),
				_art_for_card(_reward_selected_hero),
				col,
				func():
					var hu: Dictionary = _active_run.get("heroUpgrades", {})
					var cur: Dictionary = hu.get(_reward_selected_hero, {"atk": 0, "arm": 0, "hp": 0, "keywords": []})
					cur["atk"] = int(cur.get("atk", 0)) + int(opt_d.get("atk", 0))
					cur["arm"] = int(cur.get("arm", 0)) + int(opt_d.get("arm", 0))
					cur["hp"] = int(cur.get("hp", 0)) + int(opt_d.get("hp", 0))
					var kw: String = str(opt_d.get("kw", opt_d.get("keyword", "")))
					if not kw.is_empty():
						var kws: Array = cur.get("keywords", [])
						if not kws.has(kw):
							kws.append(kw)
						cur["keywords"] = kws
					hu[_reward_selected_hero] = cur
					_active_run["heroUpgrades"] = hu
					_play_sfx(_sfx_equip)
					_reward_queue.remove_at(0)
					_show_next_reward()
			)
			reward_choices_box.add_child(row_card)

	elif rkind == "treasure":
		reward_title_lbl.text = _t("AKTIIVINEN AARREKORTTI (1 / 3)", "ACTIVE TREASURE CARD (1 / 3)")
		reward_sub_lbl.text = _t("Supervahva Dungeon Run -aarekortti lisätään pysyvästi tämän retken pakkaasi!", str(item.get("banner", "Supervahva Dungeon Run -aarekortti lisätään pysyvästi tämän retken pakkaasi!")))
		var tchoices: Array[String] = RunManager.roll_treasure_choices(_active_run.get("deckCards", []), _ui_rng)
		for tn in tchoices:
			var card_d: Dictionary = engine.cards_by_name.get(tn, {})
			var mana_c: int = engine.base_mana_cost(card_d)
			var desc_txt: String = GameL10n.treasure_desc(_lang, tn, str(card_d.get("fi", card_d.get("text", ""))))
			var row_card := _build_reward_option_card(
				"★ " + GameL10n.treasure_name(_lang, tn),
				_t("%d Mana · Aktiivinen Aarre", "%d Mana · Active Treasure") % mana_c,
				desc_txt,
				_art_for_card(tn),
				Color(1.0, 0.78, 0.22),
				func():
					var deck_arr: Array = _active_run.get("deckCards", [])
					deck_arr.append(tn)
					_active_run["deckCards"] = deck_arr
					_track_event("reward_pick", {"kind": "treasure", "picked": tn, "offered": tchoices})
					_play_sfx(_sfx_shop_buy)
					_reward_queue.remove_at(0)
					_show_next_reward()
			)
			reward_choices_box.add_child(row_card)

	elif rkind == "tavern":
		var acts_left: int = int(item.get("actionsLeft", 2))
		reward_title_lbl.text = _t("BOBIN KROUVI (%d palvelua jäljellä)", "BOB'S TAVERN (%d visits left)") % acts_left
		reward_sub_lbl.text = _t("Hearthstone-tyylinen krouvipysäkki: tuunaa retkipakkaasi tai vahvista torniasi!", "Upgrade cards, duplicate key spells, trim weak cards, or bolster your towers!")
		var tavern_opts := [
			{"mode": "gold", "title": _t("✨ Kultaa kortti", "✨ Golden Card"), "tag": _t("Krouvi · Pysyvä buffi", "Tavern · Permanent"), "desc": _t("Valitse kortti pakastasi: Loitsu/Parannus maksaa -2 Manaa (väh. 1) tai Creep saa +3/+3!", "Pick a deck card: Spells/Improvements cost -2 Mana (min 1) or Creeps get +3/+3!"), "col": Color(1.0, 0.84, 0.26)},
			{"mode": "copy", "title": _t("📑 Monista kortti", "📑 Duplicate Card"), "tag": _t("Krouvi · Pakan vahvistus", "Tavern · Copy"), "desc": _t("Lisää ylimääräinen kopio valitsemastasi pakan kortista.", "Add an extra copy of a card from your deck."), "col": Color(0.32, 0.72, 0.96)},
			{"mode": "trim", "title": _t("✂ Karsi kortti", "✂ Trim Card"), "tag": _t("Krouvi · Pakan tiivistys", "Tavern · Trim"), "desc": _t("Poista turha tai heikko kortti pakastasi nostojen nopeuttamiseksi.", "Remove a weak card from your deck to draw key cards faster."), "col": Color(0.84, 0.50, 0.42)},
			{"mode": "feast", "title": _t("🍺 Krouvin Kestitys", "🍺 Tavern Feast"), "tag": _t("Krouvi · Tiimiboost", "Tavern · Team Boost"), "desc": _t("Saa +5 Torni-HP ja +5 alkukultaa kaikkiin loppuretken taisteluihin.", "Gain +5 Tower HP and +5 Starting Gold for all remaining battles."), "col": Color(0.42, 0.82, 0.48)}
		]
		for topt in tavern_opts:
			var td: Dictionary = topt
			var mode_s: String = str(td["mode"])
			var row_card := _build_reward_option_card(str(td["title"]), str(td["tag"]), str(td["desc"]), null, td["col"], func():
				_play_sfx(_sfx_pickup)
				if mode_s == "feast":
					_active_run["bonusTowerHp"] = int(_active_run.get("bonusTowerHp", 0)) + 5
					_active_run["bonusGold"] = int(_active_run.get("bonusGold", 0)) + 5
					_reward_queue.remove_at(0)
					if acts_left > 1:
						_reward_queue.push_front({"kind": "tavern", "actionsLeft": acts_left - 1})
					_show_next_reward()
				else:
					_reward_queue[0] = {"kind": "tavern_pick", "mode": mode_s, "actionsLeft": acts_left}
					_show_next_reward()
			)
			reward_choices_box.add_child(row_card)

	elif rkind == "tavern_pick":
		var mode_s: String = str(item.get("mode", "gold"))
		var acts_left: int = int(item.get("actionsLeft", 1))
		var golded: Array = _active_run.get("goldedCards", [])
		var deck_arr: Array = _active_run.get("deckCards", [])
		if mode_s == "gold":
			reward_title_lbl.text = _t("KULTAA KORTTI PAKASTASI", "MAKE A CARD GOLDEN")
			reward_sub_lbl.text = _t("Loitsu/Parannus saa -2 Manaa (väh. 1), Creep saa +3/+3:", "Spells/Improvements cost -2 Mana (min 1), Creeps get +3/+3:")
		elif mode_s == "copy":
			reward_title_lbl.text = _t("MONISTA KORTTI PAKASTASI", "DUPLICATE A CARD")
			reward_sub_lbl.text = _t("Valitse kortti, josta lisätään ylimääräinen kopio pakkaasi:", "Pick a card to add an extra copy to your deck:")
		else:
			reward_title_lbl.text = _t("KARSI KORTTI PAKASTASI", "TRIM A CARD")
			reward_sub_lbl.text = _t("Valitse kortti, jonka 1 kopio poistetaan pakastasi:", "Pick a card to remove 1 copy from your deck:")

		var back_btn_card := _build_reward_option_card(_t("← Takaisin Krouviin", "← Back to Tavern"), _t("Peruuta", "Cancel"), _t("Valitse toinen Krouvipalvelu.", "Pick another Tavern service."), null, Color(0.55, 0.58, 0.64), func():
			_reward_queue[0] = {"kind": "tavern", "actionsLeft": acts_left}
			_show_next_reward()
		)
		reward_choices_box.add_child(back_btn_card)

		var seen := {}
		var unique_list: Array[String] = []
		for cn_v in deck_arr:
			var cn: String = str(cn_v)
			if not seen.has(cn):
				seen[cn] = true
				unique_list.append(cn)
		unique_list.sort()

		for cn in unique_list:
			if mode_s == "gold" and golded.has(cn):
				continue
			var card_d: Dictionary = engine.cards_by_name.get(cn, {})
			var ctype: String = str(card_d.get("type", "Spell"))
			var col_name: String = str(card_d.get("color", "None"))
			var mana_c: int = engine.base_mana_cost(card_d)
			var body_txt: String = "Kultaus: +3 ATK/+3 HP" if (mode_s == "gold" and ctype == "Creep") else ("Kultaus: -2 Manaa" if mode_s == "gold" else ("Kopioi pakkaan" if mode_s == "copy" else "Poista 1 kpl pakasta"))
			var row_card := _build_reward_option_card(cn, "%d Mana · %s" % [mana_c, col_name], body_txt, _art_for_card(cn), COLOR_HEX.get(col_name, COLOR_HEX["None"]), func():
				if mode_s == "gold":
					var ga: Array = _active_run.get("goldedCards", [])
					if not ga.has(cn):
						ga.append(cn)
					_active_run["goldedCards"] = ga
					_play_sfx(_sfx_equip)
				elif mode_s == "copy":
					var da: Array = _active_run.get("deckCards", [])
					da.append(cn)
					_active_run["deckCards"] = da
					_play_sfx(_sfx_shop_buy)
				elif mode_s == "trim":
					var da: Array = _active_run.get("deckCards", [])
					var pos: int = da.find(cn)
					if pos >= 0 and da.size() > 15:
						da.remove_at(pos)
					_active_run["deckCards"] = da
					_play_sfx(_sfx_pickup)
				_reward_queue.remove_at(0)
				if acts_left > 1:
					_reward_queue.push_front({"kind": "tavern", "actionsLeft": acts_left - 1})
				_show_next_reward()
			)
			reward_choices_box.add_child(row_card)

	elif rkind == "card_or_trim":
		reward_title_lbl.text = "AARREKÄTKÖ: POIMI TAI KARSI"
		reward_sub_lbl.text = "Ota harvinainen kortti tai poista 2 heikointa peruskorttia pakastasi (nopeuttaa avainkorttien nostoa):"
		var choices: Array[String] = RunManager.roll_card_choices(engine, meta, heroes, true, _ui_rng)
		for i in range(mini(2, choices.size())):
			var cn: String = choices[i]
			var card_d: Dictionary = engine.cards_by_name.get(cn, {})
			var ctype: String = str(card_d.get("type", "Spell"))
			var col_name: String = str(card_d.get("color", "None"))
			var desc_txt: String = engine.improvement_short_fi(cn) if ctype == "Improvement" else (engine.spell_short_fi(cn) if ctype == "Spell" else "Creep ⚔%d ♥%d" % [int(card_d.get("attack", 0)), int(card_d.get("health", 1))])
			var row_card := _build_reward_option_card(cn, "%d Mana · %s" % [engine.base_mana_cost(card_d), col_name], desc_txt, _art_for_card(cn), COLOR_HEX.get(col_name, COLOR_HEX["None"]), func():
				var deck_arr: Array = _active_run.get("deckCards", [])
				deck_arr.append(cn)
				_active_run["deckCards"] = deck_arr
				_play_sfx(_sfx_shop_buy)
				_reward_queue.remove_at(0)
				_show_next_reward()
			)
			reward_choices_box.add_child(row_card)

		var trim_targets: Array[String] = _find_weak_deck_cards_to_trim(2)
		var trim_desc: String = "Poistetaan: " + (", ".join(trim_targets) if not trim_targets.is_empty() else "ei poistettavaa")
		var trim_card := _build_reward_option_card("Karsi pakkaa (-%d korttia)" % trim_targets.size(), "Pakan tiivistys", trim_desc, null, Color(0.55, 0.72, 0.90), func():
			var deck_arr: Array = _active_run.get("deckCards", [])
			for tname in trim_targets:
				var pos: int = deck_arr.find(tname)
				if pos >= 0 and deck_arr.size() > 15:
					deck_arr.remove_at(pos)
			_active_run["deckCards"] = deck_arr
			_play_sfx(_sfx_pickup)
			_reward_queue.remove_at(0)
			_show_next_reward()
		)
		reward_choices_box.add_child(trim_card)

	elif rkind == "unlock_hero":
		var ucards: Array = item.get("unlockedCards", [])
		var urelic: String = str(item.get("unlockedRelic", ""))
		reward_title_lbl.text = "RETKI SUORITETTU! AVAA UUSI SANKARI (1 / 3)"
		var sub_parts: Array[String] = []
		if not ucards.is_empty():
			sub_parts.append("+%d uutta korttia (%s...)" % [ucards.size(), str(ucards[0])])
		if not urelic.is_empty():
			var rinfo: Dictionary = MetaProgress.RELICS.get(urelic, {})
			sub_parts.append("Reliikki: %s" % str(rinfo.get("name", urelic)))
		reward_sub_lbl.text = "Pysyvät palkinnot: " + (" · ".join(sub_parts) if not sub_parts.is_empty() else "XP & kokoelma päivitetty!") + "\nValitse 1 uusi sankari pysyvään kokoelmaasi:"

		var locked: Array[String] = meta.get_locked_heroes(engine.all_heroes)
		var pool := locked.duplicate()
		var pick_heroes: Array[String] = []
		for _i in range(3):
			if pool.is_empty():
				break
			var idx: int = _ui_rng.randi_range(0, pool.size() - 1)
			pick_heroes.append(str(pool[idx]))
			pool.remove_at(idx)

		for hn in pick_heroes:
			var hc: Dictionary = engine.cards_by_name.get(hn, {})
			var col_name: String = str(hc.get("color", "None"))
			var sig_name: String = engine.hero_signature_name(hn)
			var desc_txt: String = "⚔%d P%d ♥%d · %s\nNimikko: %s" % [
				int(hc.get("attack", 0)), int(hc.get("armor", 0)), int(hc.get("health", 1)),
				engine.hero_passive_fi(hn), sig_name
			]
			var row_card := _build_reward_option_card(hn, "Uusi Sankari · %s" % col_name, desc_txt, _art_for_card(hn), COLOR_HEX.get(col_name, COLOR_HEX["None"]), func():
				meta.unlock_hero(hn)
				meta.save_to_disk()
				_inspected_setup_hero = hn
				_play_sfx(_sfx_equip)
				_reward_queue.clear()
				_active_run = {}
				reward_panel.visible = false
				setup_panel.visible = true
				_rebuild_setup_ui()
				_sync_hud_and_panels()
			)
			reward_choices_box.add_child(row_card)

	elif rkind == "run_victory_summary":
		var ucards: Array = item.get("unlockedCards", [])
		var urelic: String = str(item.get("unlockedRelic", ""))
		reward_title_lbl.text = _t("RETKI SUORITETTU!", "ADVENTURE COMPLETE!")
		reward_sub_lbl.text = _t("Kaikki 47 sankaria on jo avattu! Sait lisäksi %d korttia%s.", "All 47 heroes already unlocked! Bonus: %d cards%s.") % [
			ucards.size(), (_t(" ja reliikin ", " + Relic ") + urelic) if not urelic.is_empty() else ""
		]
		var done_btn := _build_reward_option_card(_t("Palaa päävalikkoon", "Back to Menu"), _t("Voitto tallennettu", "Victory Saved"), _t("Valitse uusi tiimi ja lähde uudelle retkelle!", "Pick a new team and start another run!"), null, Color(0.92, 0.78, 0.36), func():
			_reward_queue.clear()
			_active_run = {}
			reward_panel.visible = false
			setup_panel.visible = true
			_rebuild_setup_ui()
			_sync_hud_and_panels()
		)
		reward_choices_box.add_child(done_btn)

func _build_reward_option_card(title: String, tag_text: String, body_text: String, art: Texture2D, accent: Color, on_pick: Callable) -> PanelContainer:
	var card_p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = accent.darkened(0.78)
	sb.border_width_left = 4
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = accent.lightened(0.28)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(8)
	card_p.mouse_filter = Control.MOUSE_FILTER_PASS
	card_p.add_theme_stylebox_override("panel", sb)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	card_p.add_child(hb)

	if art != null:
		var art_r := TextureRect.new()
		art_r.texture = art
		art_r.custom_minimum_size = Vector2(54, 54)
		art_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		hb.add_child(art_r)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 2)
	hb.add_child(vb)

	var top_hb := HBoxContainer.new()
	var t_lbl := Label.new()
	t_lbl.text = title
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_lbl.add_theme_font_size_override("font_size", 14)
	t_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
	var tag_l := Label.new()
	tag_l.text = tag_text
	tag_l.add_theme_font_size_override("font_size", 11)
	tag_l.add_theme_color_override("font_color", accent.lightened(0.45))
	top_hb.add_child(t_lbl)
	top_hb.add_child(tag_l)
	vb.add_child(top_hb)

	var b_lbl := Label.new()
	b_lbl.text = body_text
	b_lbl.add_theme_font_size_override("font_size", 11)
	b_lbl.add_theme_color_override("font_color", Color(0.88, 0.92, 0.97))
	b_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(b_lbl)

	var pick_btn := Button.new()
	pick_btn.text = "Valitse"
	pick_btn.custom_minimum_size = Vector2(72, 42)
	pick_btn.pressed.connect(on_pick)
	hb.add_child(pick_btn)
	return card_p

func _find_weak_deck_cards_to_trim(max_count: int) -> Array[String]:
	var out: Array[String] = []
	var heroes: Array = _active_run.get("heroes", [])
	var sigs := {}
	for h in heroes:
		sigs[engine.hero_signature_name(str(h))] = true
	for cn_v in _active_run.get("deckCards", []):
		var cn: String = str(cn_v)
		if sigs.has(cn):
			continue
		var c: Dictionary = engine.cards_by_name.get(cn, {})
		var rar: String = str(c.get("rarity", "Common"))
		if rar == "Basic" or rar == "Common":
			out.append(cn)
			if out.size() >= max_count:
				break
	return out

func _finish_reward_queue() -> void:
	reward_panel.visible = false
	if _active_run.is_empty():
		setup_panel.visible = true
		_rebuild_setup_ui()
		_sync_hud_and_panels()
		return
	if _advance_step_after_rewards:
		RunManager.advance_after_node_completed(_active_run)
		_advance_step_after_rewards = false
	_active_run["pendingReward"] = ""
	meta.active_run = _active_run.duplicate(true)
	meta.save_to_disk()
	_open_run_map()

func _on_skip_reward_pressed() -> void:
	if _reward_queue.is_empty():
		_finish_reward_queue()
		return
	_reward_queue.remove_at(0)
	_play_sfx(_sfx_pickup)
	_show_next_reward()

func _sync_all() -> void:
	_sync_board_units()
	_sync_towers_and_mana()
	_sync_improvements_3d()
	_sync_hud_and_panels()
	_sync_slot_highlights()

func _sync_improvements_3d() -> void:
	if _imp_containers.size() < 3 or engine == null or engine.state.is_empty():
		return
	for lane in range(3):
		var imps_pair: Array = engine.state["lanes"][lane].get("improvements", [[], []])
		for side in [0, 1]:
			var container: Node3D = _imp_containers[lane][side]
			for ch in container.get_children():
				ch.queue_free()
			var list: Array = imps_pair[side]
			var step_z: float = 0.092 if side == 1 else -0.092
			for idx in range(mini(4, list.size())):
				var imp: Dictionary = list[idx]
				var cname: String = str(imp.get("name", ""))
				var col: Color = COLOR_HEX.get(str(imp.get("color", "Yellow")), COLOR_HEX["Yellow"])
				var x_off: float = (0.12 if idx >= 2 else 0.0) * (1.0 if side == 1 else -1.0)
				var z_off: float = float(idx % 2) * step_z
				var plaque := MeshInstance3D.new()
				var box := BoxMesh.new()
				box.size = Vector3(0.24, 0.020, 0.078)
				plaque.mesh = box
				plaque.position = Vector3(x_off, 0.012, z_off)
				plaque.rotation_degrees = Vector3(-28.0 if side == 1 else 28.0, 0.0, 0.0)
				var mat := StandardMaterial3D.new()
				mat.albedo_color = col.darkened(0.30)
				mat.emission_enabled = true
				mat.emission = col
				mat.emission_energy_multiplier = 0.60
				plaque.material_override = mat
				container.add_child(plaque)

				var lbl := Label3D.new()
				lbl.text = cname.left(15)
				lbl.font_size = 22
				lbl.pixel_size = 0.0012
				lbl.outline_size = 8
				lbl.modulate = Color(1.0, 0.97, 0.86)
				lbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
				lbl.position = Vector3(0.0, 0.015, 0.0)
				plaque.add_child(lbl)

func _sync_board_units() -> void:
	var alive_uids := {}
	var preview: Dictionary = engine.compute_combat_preview() if str(engine.state.get("phase", "")) == "action" else {"units": {}, "towerDamage": [[0,0],[0,0],[0,0]]}
	var unit_prev: Dictionary = preview.get("units", {})

	for lane in range(3):
		var sc: float = _lane_card_scale(lane)
		for side in [0, 1]:
			var row: Array = engine.state["lanes"][lane]["units"][side]
			for slot in range(row.size()):
				var u = row[slot]
				if u == null:
					continue
				var uid := str(u["uid"])
				alive_uids[uid] = true
				var card_node: CardUnit3D = _unit_nodes.get(uid, null)
				var z := -0.197 if side == 0 else 0.210
				var target_pos := Vector3(LANE_X[lane] + _lane_slot_x(lane, slot), 0.025, z)
				if card_node == null:
					card_node = CardUnit3D.new()
					card_node.position = target_pos
					_units_container.add_child(card_node)
					var meta: Dictionary = engine.cards_by_name.get(str(u["name"]), {})
					card_node.setup(u, meta, lane, slot, side == 0, _art_for_card(str(u["name"])))
					card_node.set_board_scale(sc)
					card_node.animate_spawn()
					_unit_nodes[uid] = card_node
				else:
					card_node.unit_data = u
					card_node.lane_index = lane
					card_node.slot_index = slot
					card_node._base_pos = target_pos
					card_node.position.x = target_pos.x
					card_node.position.z = target_pos.z
					card_node.set_board_scale(sc)
				var atk_val := engine.unit_attack(u, lane, side, slot)
				var arm_val := engine.unit_armor(u, lane, side, slot)
				card_node.refresh_stats(atk_val, arm_val, int(u["hp"]), engine.unit_keywords_l10n(u, _lang))
				_sync_unit_equipment(card_node, u)
				var pinfo: Dictionary = unit_prev.get(uid, {})
				card_node.set_combat_preview(int(pinfo.get("incoming", 0)), bool(pinfo.get("dies", false)))

	_sync_combat_arrows(unit_prev)

	var to_remove: Array = []
	for uid in _unit_nodes.keys():
		if not alive_uids.has(uid):
			to_remove.append(uid)
	for uid in to_remove:
		var dead_node: CardUnit3D = _unit_nodes[uid]
		if _selected_board_unit == dead_node:
			_selected_board_unit = null
		_unit_nodes.erase(uid)
		if not dead_node._is_dying:
			dead_node.queue_free()

func _sync_unit_equipment(card_node: CardUnit3D, u: Dictionary) -> void:
	if card_node == null or not bool(u.get("isHero", false)):
		return
	var slot_texs: Array = [null, null, null]
	var slot_cnts: Array = [0, 0, 0]
	for eq_v in u.get("equipment", []):
		if not (eq_v is Dictionary):
			continue
		var eq_d: Dictionary = eq_v
		var s_idx: int = MatchEngine.item_slot_index(eq_d)
		slot_cnts[s_idx] = int(slot_cnts[s_idx]) + 1
		var tex := _get_art_tex(str(eq_d.get("art", "")))
		if tex == null:
			tex = _art_for_card(str(eq_d.get("name", "")))
		if tex != null:
			slot_texs[s_idx] = tex
	card_node.refresh_equipment(slot_texs, slot_cnts)

func _sync_towers_and_mana() -> void:
	var mana_val := int(engine.state["mana"][1])
	var enemy_mana := int(engine.state["mana"][0])
	var preview: Dictionary = engine.compute_combat_preview() if str(engine.state.get("phase", "")) == "action" else {"towerDamage": [[0,0],[0,0],[0,0]]}
	var tdmg: Array = preview.get("towerDamage", [[0,0],[0,0],[0,0]])

	for lane in range(3):
		for side in [0, 1]:
			var p: Dictionary = engine.state["players"][side]
			var anc_hp := int(p["ancients"][lane])
			var is_ancient := anc_hp >= 0
			var hp := anc_hp if is_ancient else int(p["towers"][lane])
			var lbl: Label3D = _tower_hp_labels[lane][side]
			if lbl:
				var inc := int(tdmg[lane][side])
				lbl.text = "%d (-%d)" % [hp, inc] if inc > 0 else "%d" % hp
				lbl.modulate = Color(1.0, 0.72, 0.35) if is_ancient else Color(1.0, 0.94, 0.72)
			var mlbl: Label3D = _tower_mana_labels[lane][side]
			if mlbl:
				mlbl.text = "%d" % (mana_val if side == 1 else enemy_mana)
			var tn: Dictionary = _tower_nodes[lane][side]
			if tn.get("intact") != null:
				tn["intact"].visible = not is_ancient
			if tn.get("ancient") != null:
				tn["ancient"].visible = is_ancient

	var c_short_map: Dictionary = COLOR_SHORT_EN if _lang == "en" else COLOR_SHORT
	for i in range(3):
		var r_hp := _effective_lane_hp(1, i)
		var d_hp := _effective_lane_hp(0, i)
		var cols := engine.lane_hero_colors(1, i)
		var tag := ""
		for c in cols:
			tag += str(c_short_map.get(c, ""))
		var badge := (" [%s]" % tag) if not tag.is_empty() else ""
		lane_buttons[i].text = "%s%d %d:%d%s" % [_t("K", "L"), i + 1, r_hp, d_hp, badge]

func _effective_lane_hp(side: int, lane: int) -> int:
	var p: Dictionary = engine.state["players"][side]
	var a := int(p["ancients"][lane])
	return a if a >= 0 else int(p["towers"][lane])

func _sync_hud_and_panels() -> void:
	var st := engine.state
	var phase := str(st["phase"])
	var round_n := int(st["round"])
	var view_txt := _t("Kaikki 3" if _active_view == 3 else "Kaista %d/3" % (_active_view + 1), "All 3" if _active_view == 3 else "Lane %d/3" % (_active_view + 1))

	var phase_fi := _t("Sankarien sijoitus", "Hero Deployment")
	if phase == "action":
		phase_fi = _t("Sinun vuorosi" if int(st["turn"]) == 1 else "Vastustaja miettii...", "Your Turn" if int(st["turn"]) == 1 else "Opponent thinking...")
	elif phase == "combat":
		phase_fi = _t("Taistelu käynnissä", "Combat")
	elif phase == "shop":
		phase_fi = _t("Esinekauppa", "Item Shop")
	elif phase == "finished":
		phase_fi = _t("Ottelu päättyi", "Match Finished")

	var diff_fi: String = GameL10n.diff_label(_lang, engine.get_difficulty())
	var boss_title: String = str(st.get("bossTitle", ""))
	if _in_run_battle and not _active_run.is_empty():
		var act_node: Dictionary = RunManager.get_active_node(_active_run)
		var act_title: String = str(act_node.get("title", "Seikkailu"))
		turn_label.text = "%s · %s %d · %s" % [act_title.split(" · ")[0], _t("KR", "R"), round_n, view_txt]
	else:
		turn_label.text = "%s %d · %s · %s" % [_t("KR", "R"), round_n, view_txt, diff_fi]
	var bauth_top: Dictionary = preload("res://scripts/BootLoader.gd").get_beta_auth()
	var blbl_top := str(bauth_top.get("label", "")).strip_edges()
	var wmark := (" · %s" % blbl_top) if not blbl_top.is_empty() else ""
	if _pvp_active and not _pvp_opp_name.is_empty():
		round_label.text = "%s · vs %s%s" % [phase_fi, _pvp_opp_name, wmark]
	else:
		round_label.text = (("%s · %s" % [phase_fi, boss_title]) if not boss_title.is_empty() else phase_fi) + wmark
	mana_label.text = "%d/%d" % [int(st["mana"][1]), int(st["maxMana"])]
	gold_label.text = "%dg" % int(st["players"][1]["gold"])
	hint_label.text = _loc_engine_msg(str(st.get("message", "")))

	for i in range(lane_buttons.size()):
		lane_buttons[i].button_pressed = (i == _active_view)

	var overlay_open: bool = setup_panel.visible or run_map_panel.visible or reward_panel.visible or deck_view_panel.visible or deck_builder_panel.visible or quickmatch_panel.visible or feedback_panel.visible or (_leaderboard_panel != null and _leaderboard_panel.visible) or (_settings_panel != null and _settings_panel.visible) or (_puzzle_panel != null and _puzzle_panel.visible) or (_tutorial_prompt_panel != null and _tutorial_prompt_panel.visible) or (_nickname_prompt_panel != null and _nickname_prompt_panel.visible)
	if phase != "action" or overlay_open:
		_dismiss_opp_card_reveal()
	if bottom_area != null:
		bottom_area.visible = (phase != "shop" and phase != "finished" and not overlay_open)
	deploy_panel.visible = (phase == "deployment" and not overlay_open)
	if action_row != null:
		action_row.visible = (phase == "action")
	if hand_scroll != null:
		hand_scroll.visible = (phase != "deployment")
	if deploy_panel.visible:
		_rebuild_deploy_choices()

	shop_panel.visible = (phase == "shop" and not _is_busy and not overlay_open)
	if shop_panel.visible:
		_rebuild_shop_ui()

	end_panel.visible = (phase == "finished" and not _is_busy and not _end_screen_dismissed and not overlay_open)
	if end_panel.visible:
		var won := int(st["winner"]) == 1
		if not _sfx_end_played:
			_sfx_end_played = true
			_play_sfx(_sfx_victory_stinger if won else _sfx_defeat_stinger)
	else:
		_sfx_end_played = false
	_update_music_playback()
	_sync_video_backdrops()
	if end_panel.visible:
		var won := int(st["winner"]) == 1
		if not _end_handled_for_round and meta != null:
			_end_handled_for_round = true
			var team: Array[String] = []
			for hn_v in st["players"][1].get("heroNames", []):
				team.append(str(hn_v))
			var xp_amt: int = 35 if won else 15
			if not _in_run_battle:
				xp_amt = 20 if won else 10
			elif not boss_title.is_empty() and won:
				xp_amt = 50
			var level_ups: Array[String] = meta.add_xp_for_team(team, xp_amt)
			if won:
				meta.battles_won += 1
				if not _active_puzzle_id.is_empty() and not meta.completed_puzzles.has(_active_puzzle_id):
					meta.completed_puzzles.append(_active_puzzle_id)
					_refresh_puzzle_button_labels()
			meta.save_to_disk()
			_match_in_progress = false
			var p1_end: Dictionary = st["players"][1]
			var p0_end: Dictionary = st["players"][0]
			_track_event("match_end", {
				"matchId": _match_id_str,
				"mode": "tutorial" if _tutorial_active else ("puzzle" if not _active_puzzle_id.is_empty() else ("daily" if _in_daily_challenge else ("pvp" if _pvp_active else (("run%d" % int(_active_run.get("length", 10))) if _in_run_battle else "quick")))),
				"difficulty": engine.get_difficulty() if _in_daily_challenge else _selected_difficulty,
				"won": won,
				"round": round_n,
				"durationSec": maxi(1, int((Time.get_ticks_msec() - _match_started_msec) / 1000)),
				"playerName": _get_saved_player_name(),
				"playerTowers": p1_end.get("towers", [40, 40, 40]),
				"aiTowers": p0_end.get("towers", [40, 40, 40]),
				"towersDestroyed": int(p1_end["towersDestroyed"]),
				"heroes": team,
				"deckSource": _match_deck_source,
				"deckCounts": _match_deck_counts,
				"relics": st.get("playerRelics", []),
				"shopBuys": _match_shop_buys,
				"cardsPlayed": _match_cards_played,
				"nodeTitle": _match_node_title,
				"boss": boss_title
			})
			if _in_daily_challenge and not _daily_submitted:
				_daily_submitted = true
				var d_sc := _compute_daily_score(won, round_n, p1_end)
				_daily_result_text = _t("📅 Päivähaaste: %d p (Lähetetään...)", "📅 Daily Challenge: %d pts (Submitting...)") % d_sc
				_submit_daily_score(d_sc, won, round_n, int(p1_end["towersDestroyed"]))
			_end_qfb_sent = false
			if _end_qfb_up_btn != null:
				_end_qfb_up_btn.disabled = false
			if _end_qfb_down_btn != null:
				_end_qfb_down_btn.disabled = false
			if _end_qfb_status_lbl != null:
				_end_qfb_status_lbl.text = ""
			if _tutorial_active and not meta.tutorial_done:
				meta.tutorial_done = true
				meta.save_to_disk()
			_last_xp_summary = _t("Sankari-XP +%d", "Hero XP +%d") % xp_amt
			if not level_ups.is_empty():
				_last_xp_summary += _t(" · TASO NOUSI: ", " · LEVEL UP: ") + ", ".join(level_ups)
		end_title.text = _t("VOITIT OTTELUN!" if won else "VASTUSTAJA VOITTI", "VICTORY!" if won else "DEFEAT")
		var sub_txt := _t("Tuhosit %d tornia · Kierros %d", "Destroyed %d towers · Round %d") % [int(st["players"][1]["towersDestroyed"]), round_n]
		if not _daily_result_text.is_empty():
			sub_txt += "\n" + _daily_result_text
		if not _active_puzzle_id.is_empty() and won and meta != null:
			sub_txt += "\n" + (_t("🧩 Puzzle ratkaistu! (%d/%d)", "🧩 Puzzle Solved! (%d/%d)") % [meta.completed_puzzles.size(), maxi(1, _puzzles_list.size())])
		if not _last_xp_summary.is_empty():
			sub_txt += "\n" + _last_xp_summary
		end_sub.text = sub_txt
		restart_btn.text = _t("Jatka palkintoihin ->", "Continue to Rewards ->") if (_in_run_battle and won) else _t("Palaa päävalikkoon", "Back to Menu")

	_update_tutorial_banner()

	pass_btn.disabled = _is_busy or phase != "action" or int(st["turn"]) != 1
	pass_btn.text = _t("Passaa vuoro", "Pass Turn")
	var show_cast := false
	var can_cast_btn := false
	if phase == "action" and int(st["turn"]) == 1 and not _selected_hand_uid.is_empty():
		var sel_card := _get_selected_hand_card_dict()
		var sc_type: String = str(sel_card.get("type", ""))
		var c_lane: int = _resolve_cast_lane_for_card(sel_card)
		var can_cast_here: bool = engine.can_cast_in_lane(1, c_lane, sel_card) and engine.can_afford(1, c_lane, sel_card)
		if sc_type == "Creep":
			show_cast = true
			var free_s: int = _find_preferred_free_slot(c_lane)
			can_cast_btn = can_cast_here and free_s >= 0
			cast_btn.text = "Kutsu %s (K%d)" % [str(sel_card["name"]), c_lane + 1]
		elif sc_type == "Spell":
			var spec := engine.get_spell_spec(str(sel_card.get("name", "")))
			if not spec.is_empty():
				if spec.get("kind") == "summon":
					show_cast = true
					var free_s2: int = _find_preferred_free_slot(c_lane)
					can_cast_btn = can_cast_here and free_s2 >= 0
					cast_btn.text = "Kutsu %s (K%d)" % [str(sel_card["name"]), c_lane + 1]
				elif spec.has("target"):
					if _selected_board_unit != null:
						show_cast = true
						can_cast_btn = can_cast_here
						cast_btn.text = "Käytä %s (K%d)" % [str(sel_card["name"]), c_lane + 1]
				else:
					show_cast = true
					can_cast_btn = can_cast_here
					cast_btn.text = "Käytä %s (K%d)" % [str(sel_card["name"]), c_lane + 1]
		elif sc_type == "Improvement":
			show_cast = true
			can_cast_btn = can_cast_here
			cast_btn.text = "Aseta %s (K%d)" % [str(sel_card["name"]), c_lane + 1]
	cast_btn.visible = show_cast
	cast_btn.disabled = _is_busy or not can_cast_btn

	_rebuild_hand_ui()

func _rebuild_deploy_choices() -> void:
	for c in deploy_choices.get_children():
		c.queue_free()
	var queue: Array = engine.state["deployQueue"][1]
	if queue.is_empty():
		_selected_deploy_hero = ""
		return
	var names_in_q: Array[String] = []
	for entry in queue:
		var nm := str(entry["name"]) if entry is Dictionary else str(entry)
		names_in_q.append(nm)
	if not names_in_q.has(_selected_deploy_hero):
		_selected_deploy_hero = names_in_q[0]

	var later: bool = engine.state["deployLater"]
	var res_left: int = int(engine.state.get("reservePicksLeft", 0))
	var rem_pick: int = int(engine.state.get("deployRemainingCount", 3))
	if not later:
		deploy_title.text = _t("Aloitussankarit (%d / 3 valittavana 5:stä) — napauta keskipaikkaa (2–4)", "Starting Heroes (%d / 3 of 5) — tap a center slot (2–4)") % rem_pick
	elif res_left > 0:
		deploy_title.text = _t("Valitse 1 reservistä (%d jäljellä) — napauta hehkuvaa paikkaa", "Pick 1 from Reserve (%d left) — tap a glowing slot") % queue.size()
	else:
		deploy_title.text = _t("Sijoita sankari (%d jonossa) — napauta hehkuvaa paikkaa laudalla", "Deploy Hero (%d in queue) — tap a glowing slot on board") % queue.size()
	for entry in queue:
		var nm: String = str(entry["name"]) if entry is Dictionary else str(entry)
		var is_res: bool = (entry is Dictionary and bool(entry.get("fromReserve", false)))
		var snap: Dictionary = entry.get("snapshot", {}) if entry is Dictionary else {}
		var hc: Dictionary = engine.cards_by_name.get(nm, {})
		var base_preview: Dictionary = engine.preview_player_hero_stats(nm)
		var live_proxy := {}
		if not snap.is_empty():
			live_proxy = {
				"atk": int(snap.get("atk", base_preview.get("atk", 0))),
				"attackBonus": int(snap.get("attackBonus", base_preview.get("attackBonus", 0))),
				"armor": int(snap.get("maxArmor", base_preview.get("armor", 0))),
				"hp": int(snap.get("maxHp", base_preview.get("maxHp", 1)) if entry.get("fromFountain", false) else snap.get("hp", base_preview.get("hp", 1))),
				"maxHp": int(snap.get("maxHp", base_preview.get("maxHp", 1))),
				"keywords": base_preview.get("keywords", [])
			}
		else:
			live_proxy = base_preview.duplicate(true)
		var kw_list: Array = live_proxy.get("keywords", [])
		var kw_names: Array[String] = []
		for kw in kw_list:
			kw_names.append(GameL10n.keyword_label(_lang, str(kw)))
		var pass_txt: String = engine.hero_passive(nm, _lang)
		if not kw_names.is_empty():
			pass_txt = "★ %s · %s" % [", ".join(kw_names), pass_txt]
		var badge_txt: String = (_t("Reservi · ", "Reserve · ") + str(hc.get("color", ""))) if is_res else str(hc.get("color", ""))
		var card_ctrl := _build_hero_mini_card(nm, live_proxy, Vector2(126, 114), nm == _selected_deploy_hero, badge_txt, pass_txt, func():
			_selected_deploy_hero = nm
			_play_sfx(_sfx_pickup)
			_show_inspect_card_dict(hc, live_proxy)
			_sync_hud_and_panels()
			_sync_slot_highlights()
		)
		deploy_choices.add_child(card_ctrl)

func _rebuild_hand_ui() -> void:
	for c in hand_container.get_children():
		c.queue_free()
	var hand: Array = engine.state["players"][1]["hand"]
	var lane := _active_view if _active_view < 3 else 1
	var can_act: bool = (not _is_busy and str(engine.state["phase"]) == "action" and int(engine.state["turn"]) == 1)

	for ref in hand:
		var uid := str(ref["uid"])
		var card: Dictionary = engine.cards_by_name.get(str(ref["name"]), {})
		var ctype := str(card.get("type", "Creep"))
		var col_name := str(card.get("color", "None"))
		var cost: int = engine.mana_cost_in_lane(1, lane, card)
		var base_cost: int = engine.base_mana_cost(card)
		var has_synergy: bool = col_name != "None" and engine.has_hero_color_in_lane(1, lane, col_name)
		var affordable: bool = engine.can_afford(1, lane, card)
		var color_ok: bool = engine.can_cast_in_lane(1, lane, card)
		var playable_now: bool = can_act and affordable and color_ok

		var col: Color = COLOR_HEX.get(col_name, COLOR_HEX["None"])
		var cname: String = str(card.get("name", ""))
		var is_golded: bool = engine.is_card_golded(cname)
		var is_treasure: bool = MatchEngine.TREASURE_CARDS.has(cname)
		var panel := PanelContainer.new()
		panel.mouse_filter = Control.MOUSE_FILTER_PASS
		panel.custom_minimum_size = Vector2(124, 134)
		var sb := StyleBoxFlat.new()
		if is_golded:
			sb.bg_color = Color(0.28, 0.22, 0.08) if playable_now else Color(0.18, 0.14, 0.06)
		else:
			sb.bg_color = col.darkened(0.68) if playable_now else col.darkened(0.84)
		sb.border_width_top = 5
		sb.border_width_left = 3 if uid == _selected_hand_uid else 2
		sb.border_width_right = 3 if uid == _selected_hand_uid else 2
		sb.border_width_bottom = 3 if uid == _selected_hand_uid else 2
		sb.border_color = Color(1.0, 0.90, 0.48) if (uid == _selected_hand_uid or is_golded) else (Color(1.0, 0.72, 0.22) if is_treasure else col.lightened(0.15))
		sb.set_corner_radius_all(8)
		sb.set_content_margin_all(5)
		panel.add_theme_stylebox_override("panel", sb)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 2)
		panel.add_child(vb)

		var top_row := HBoxContainer.new()
		var cost_lbl := Label.new()
		cost_lbl.text = "%d%s" % [cost, "⚡" if (cost < base_cost) else ""]
		cost_lbl.add_theme_color_override("font_color", Color(0.58, 0.90, 1.0) if affordable else Color(1.0, 0.45, 0.45))
		cost_lbl.add_theme_font_size_override("font_size", 13)
		var type_lbl := Label.new()
		var sig_owner: String = str(ref.get("signatureHero", ""))
		if sig_owner.is_empty() and ctype == "Spell":
			sig_owner = engine.signature_owner_for_spell(cname)
		if is_golded:
			type_lbl.text = _t("★ KULTA", "★ GOLD")
			type_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.36))
		elif is_treasure:
			type_lbl.text = _t("★ AARRE", "★ TREASURE")
			type_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.30))
		elif not sig_owner.is_empty():
			type_lbl.text = "★ %s" % sig_owner.split(" ")[0]
			type_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
		elif ctype == "Improvement":
			type_lbl.text = _t("Parannus", "Improvement")
			type_lbl.add_theme_color_override("font_color", Color(0.98, 0.82, 0.48))
		else:
			type_lbl.text = ("Creep" if ctype == "Creep" else _t("Loitsu", "Spell")) + (" ★" if (ctype == "Creep" and has_synergy) else "")
			type_lbl.add_theme_color_override("font_color", Color(0.95, 0.88, 0.65) if has_synergy else Color(0.85, 0.88, 0.90))
		type_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		type_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		type_lbl.add_theme_font_size_override("font_size", 10)
		type_lbl.clip_text = true
		top_row.add_child(cost_lbl)
		var icon_key := "type_creep" if ctype == "Creep" else ("type_improvement" if ctype == "Improvement" else "type_spell")
		if _ui_icons.has(icon_key):
			var t_ico := TextureRect.new()
			t_ico.texture = _ui_icons[icon_key]
			t_ico.custom_minimum_size = Vector2(14, 14)
			t_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			t_ico.modulate = Color(1.0, 0.96, 0.85, 0.92)
			top_row.add_child(t_ico)
		top_row.add_child(type_lbl)
		vb.add_child(top_row)

		var art_rect := TextureRect.new()
		art_rect.texture = _art_for_card(str(card.get("name", "")))
		art_rect.custom_minimum_size = Vector2(0, 50)
		art_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		vb.add_child(art_rect)

		var nm_lbl := Label.new()
		nm_lbl.text = engine.display_card_name(cname, _lang)
		nm_lbl.add_theme_font_size_override("font_size", 11)
		nm_lbl.clip_text = true
		vb.add_child(nm_lbl)

		var stat_lbl := Label.new()
		if ctype == "Creep":
			var kw_arr: Array = MatchEngine.KEYWORD_UNITS.get(cname, [])
			var kw_tag := ""
			if kw_arr.has("divineShield"): kw_tag += _t(" · Kilpi", " · Shield")
			if kw_arr.has("firstStrike"): kw_tag += _t(" · Ensi-isku", " · First Strike")
			elif kw_arr.has("deathtouch"): kw_tag += _t(" · Kuol.", " · Deadly")
			elif kw_arr.has("flying"): kw_tag += _t(" · Lent.", " · Flying")
			elif kw_arr.has("lifelink"): kw_tag += _t(" · Linkki", " · Lifelink")
			elif kw_arr.has("trample"): kw_tag += _t(" · Jyrä", " · Trample")
			var gb: int = 3 if is_golded else 0
			stat_lbl.text = "⚔%d %s%d ♥%d%s" % [int(card.get("attack", 0)) + gb, _t("P", "A"), int(card.get("armor", 0)), int(card.get("health", 1)) + gb, kw_tag]
			stat_lbl.add_theme_color_override("font_color", Color(0.98, 0.88, 0.62))
		else:
			var desc_s := engine.improvement_short(cname, _lang) if ctype == "Improvement" else engine.spell_short(cname, _lang)
			stat_lbl.text = desc_s if not desc_s.is_empty() else col_name
			stat_lbl.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
		stat_lbl.add_theme_font_size_override("font_size", 10)
		stat_lbl.clip_text = true
		vb.add_child(stat_lbl)

		var click_btn := Button.new()
		click_btn.flat = true
		click_btn.mouse_filter = Control.MOUSE_FILTER_PASS
		click_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		click_btn.pressed.connect(_on_hand_card_tapped.bind(uid))
		panel.add_child(click_btn)
		hand_container.add_child(panel)

func _item_effect_fi(item: Dictionary) -> String:
	var iname: String = str(item.get("name", ""))
	var l_desc: String = engine.shop_item_desc(iname, _lang)
	if not l_desc.is_empty():
		return l_desc
	var txt: String = str(item.get("text", "")).strip_edges()
	var atk_b: int = engine._extract_stat(txt, "\\+(\\d+) Attack")
	var arm_b: int = engine._extract_stat(txt, "\\+(\\d+) Armor")
	var hp_b: int = engine._extract_stat(txt, "\\+(\\d+) Health")
	var parts: Array[String] = []
	if atk_b > 0: parts.append(_t("+%d Hyökkäys", "+%d Attack") % atk_b)
	if arm_b > 0: parts.append(_t("+%d Panssari", "+%d Armor") % arm_b)
	if hp_b > 0: parts.append(_t("+%d Elämä", "+%d Health") % hp_b)
	if not parts.is_empty():
		return ", ".join(parts)
	return _t("+2 Hyökkäys (%s)", "+2 Attack (%s)") % (txt.left(34) if not txt.is_empty() else _t("Perusvaruste", "Basic Gear"))

func _rebuild_shop_ui() -> void:
	var gold: int = int(engine.state["players"][1]["gold"])
	var tier: int = int(engine.state.get("shopTier", 1))
	var pvp_done: bool = _pvp_active and bool((engine.state.get("pvpShopDone", [false, false]) as Array)[1])
	shop_title_lbl.text = _t("Esinekauppa · Taso %d/3", "Item Shop · Tier %d/3") % tier
	shop_gold_label.text = _t("Kultaa: %dg", "Gold: %dg") % gold
	shop_reroll_btn.text = _t("Uusi tarjonta (2g)", "Reroll (2g)")
	shop_reroll_btn.disabled = pvp_done or (gold < 2)
	var ucost: int = engine.shop_upgrade_cost()
	if ucost <= 0:
		shop_upgrade_btn.text = _t("Maksimitaso (T3)", "Max Tier (T3)")
		shop_upgrade_btn.disabled = true
	else:
		shop_upgrade_btn.text = _t("Taso %d (%dg · +%d/+%d)", "Tier %d (%dg · +%d/+%d)") % [tier + 1, ucost, tier, tier * 2]
		shop_upgrade_btn.disabled = pvp_done or (gold < ucost)
	shop_skip_btn.disabled = pvp_done
	shop_skip_btn.text = _t("Odotetaan vastustajaa...", "Waiting for opponent...") if pvp_done else _t("Jatka taisteluun (Ohita = +5g)", "Continue to Combat (Skip = +5g)")
	for c in shop_hero_cards.get_children():
		c.queue_free()

	var living_units := {}
	var first_alive: String = ""
	for li in range(3):
		for u in engine.state["lanes"][li]["units"][1]:
			if u != null and bool(u.get("isHero", false)):
				var unm: String = str(u["name"])
				living_units[unm] = {"unit": u, "lane": li}
				if first_alive.is_empty():
					first_alive = unm

	if not living_units.has(_shop_selected_hero):
		_shop_selected_hero = first_alive

	var fountain_map := {}
	for fh in engine.state["players"][1].get("heroFountain", []):
		var fdict: Dictionary = fh
		fountain_map[str(fdict.get("name", ""))] = int(fdict.get("readyRound", 0))

	for hn in engine.state["players"][1]["heroNames"]:
		var hero_name: String = str(hn)
		var is_alive: bool = living_units.has(hero_name)
		var live_dict: Dictionary = living_units[hero_name]["unit"] if is_alive else {}
		var lane_txt: String = (_t("K%d", "L%d") % (int(living_units[hero_name]["lane"]) + 1)) if is_alive else _t("Poissa", "Away")
		var eq_cnt: int = int(live_dict.get("equipment", []).size()) if is_alive else 0
		var sub_txt: String = ""
		if is_alive:
			var cur_h: int = int(live_dict.get("hp", 1))
			var max_h: int = int(live_dict.get("maxHp", cur_h))
			if cur_h < max_h:
				sub_txt = _t("Haavoittunut (-%d)", "Injured (-%d)") % (max_h - cur_h)
			elif eq_cnt > 0:
				sub_txt = _t("%d varustetta", "%d items") % eq_cnt
			else:
				sub_txt = _t("Täysi HP", "Full HP")
		elif fountain_map.has(hero_name):
			sub_txt = _t("Fountain (KR %d)", "Fountain (R %d)") % int(fountain_map[hero_name])
		else:
			sub_txt = _t("Reservissä", "Reserve")
		var h_card := _build_hero_mini_card(hero_name, live_dict, Vector2(108, 120), is_alive and hero_name == _shop_selected_hero, lane_txt, sub_txt, func():
			if is_alive:
				_shop_selected_hero = hero_name
				_play_sfx(_sfx_pickup)
				_rebuild_shop_ui()
		, not is_alive)
		shop_hero_cards.add_child(h_card)

	for c in shop_items_box.get_children():
		c.queue_free()
	for item in engine.state["shopOptions"]:
		var idict: Dictionary = item
		var iname: String = str(idict["name"])
		var cost: int = int(idict.get("shopCost", 10))
		var can_buy: bool = (gold >= cost and not _shop_selected_hero.is_empty())

		var card_panel := PanelContainer.new()
		card_panel.mouse_filter = Control.MOUSE_FILTER_PASS
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.14, 0.12, 0.08, 0.96) if can_buy else Color(0.10, 0.10, 0.12, 0.85)
		sb.border_width_left = 3
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		sb.border_color = Color(0.88, 0.72, 0.34) if can_buy else Color(0.38, 0.36, 0.32)
		sb.set_corner_radius_all(8)
		sb.set_content_margin_all(6)
		card_panel.add_theme_stylebox_override("panel", sb)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card_panel.add_child(row)

		var art_rect := TextureRect.new()
		art_rect.texture = _art_for_card(iname)
		art_rect.custom_minimum_size = Vector2(56, 56)
		art_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		row.add_child(art_rect)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 2)
		row.add_child(info_vb)

		var title_hb := HBoxContainer.new()
		var nm_lbl := Label.new()
		nm_lbl.text = iname
		nm_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm_lbl.add_theme_font_size_override("font_size", 13)
		nm_lbl.add_theme_color_override("font_color", Color(0.96, 0.86, 0.56))
		nm_lbl.clip_text = true
		var cost_lbl := Label.new()
		cost_lbl.text = "%dg" % cost
		cost_lbl.add_theme_font_size_override("font_size", 13)
		cost_lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.34) if gold >= cost else Color(0.95, 0.42, 0.42))
		title_hb.add_child(nm_lbl)
		title_hb.add_child(cost_lbl)
		info_vb.add_child(title_hb)

		var eff_lbl := Label.new()
		var tier_b: int = maxi(0, int(idict.get("shopTier", 1)) - 1)
		eff_lbl.text = _item_effect_fi(idict) + ((_t(" · Mestarilisä +%d ATK / +%d HP", " · Master Bonus +%d ATK / +%d HP") % [tier_b, tier_b * 2]) if tier_b > 0 else "")
		eff_lbl.add_theme_font_size_override("font_size", 11)
		eff_lbl.add_theme_color_override("font_color", Color(0.84, 0.94, 0.86))
		eff_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info_vb.add_child(eff_lbl)

		var buy_btn := Button.new()
		buy_btn.text = _t("Osta", "Buy")
		buy_btn.custom_minimum_size = Vector2(58, 44)
		var shop_locked: bool = _pvp_active and bool((engine.state.get("pvpShopDone", [false, false]) as Array)[1])
		buy_btn.disabled = shop_locked or (not can_buy)
		buy_btn.pressed.connect(func():
			if _shop_selected_hero.is_empty():
				return
			if _pvp_active:
				_pvp_send_action("shop", {"sub": "buy", "itemId": int(idict["id"]), "hero": _shop_selected_hero})
				return
			var res := engine.buy_shop_item(int(idict["id"]), _shop_selected_hero)
			if res.get("ok", false):
				_match_shop_buys.append({"item": str(idict.get("name", "")), "hero": _shop_selected_hero, "cost": int(idict.get("cost", 0))})
				_play_sfx(_sfx_shop_buy if _sfx_shop_buy else _sfx_equip)
				_sync_all()
			else:
				engine.state["message"] = str(res.get("reason", ""))
				_sync_hud_and_panels()
		)
		row.add_child(buy_btn)
		shop_items_box.add_child(card_panel)

func _on_shop_reroll_pressed() -> void:
	if _pvp_active:
		_pvp_send_action("shop", {"sub": "reroll"})
		return
	var res := engine.reroll_shop()
	if res.get("ok", false):
		_play_sfx(_sfx_pickup)
		_sync_hud_and_panels()
	else:
		engine.state["message"] = str(res.get("reason", ""))
		_sync_hud_and_panels()

func _on_shop_upgrade_pressed() -> void:
	if _pvp_active:
		_pvp_send_action("shop", {"sub": "upgrade"})
		return
	var res := engine.upgrade_shop_tier()
	if res.get("ok", false):
		_play_sfx(_sfx_shop_open)
		_sync_hud_and_panels()
	else:
		engine.state["message"] = str(res.get("reason", ""))
		_sync_hud_and_panels()

func _on_skip_shop_pressed() -> void:
	if _pvp_active:
		_pvp_send_action("shop", {"sub": "done"})
		return
	engine.finish_shop_and_start_next_round()
	_play_sfx(_sfx_zoom_in)
	_sync_all()
	if engine.state["phase"] == "action" and int(engine.state["turn"]) == 0:
		_run_bot_loop()

func _get_selected_hand_card_dict() -> Dictionary:
	if _selected_hand_uid.is_empty():
		return {}
	for ref in engine.state["players"][1]["hand"]:
		if ref["uid"] == _selected_hand_uid:
			return engine.cards_by_name.get(str(ref["name"]), {})
	return {}

func _resolve_cast_lane_for_card(card: Dictionary) -> int:
	if _active_view < 3:
		return _active_view
	for l in [1, 0, 2]:
		if engine.can_cast_in_lane(1, l, card) and engine.can_afford(1, l, card):
			return l
	for l in [1, 0, 2]:
		if engine.can_cast_in_lane(1, l, card):
			return l
	return 1

func _on_hand_card_tapped(uid: String) -> void:
	if _is_busy:
		return
	if _selected_hand_uid == uid:
		_selected_hand_uid = ""
		inspect_panel.visible = false
		engine.state["message"] = "Korttivalinta poistettu."
		_sync_hud_and_panels()
		_sync_slot_highlights()
		return

	_selected_hand_uid = uid
	_play_sfx(_sfx_pickup)
	var card := _get_selected_hand_card_dict()
	_show_inspect_card_dict(card)

	var lane: int = _resolve_cast_lane_for_card(card)
	if not engine.can_cast_in_lane(1, lane, card):
		if engine.get_difficulty() == "hard":
			engine.state["message"] = _t("%s vaatii %s-sankarin kaistalle %d.", "%s requires a %s hero in Lane %d.") % [card["name"], card["color"], lane + 1]
		else:
			engine.state["message"] = _t("%s vaatii %s-sankarin laudalle.", "%s requires a %s hero on the board.") % [card["name"], card["color"]]
	elif not engine.can_afford(1, lane, card):
		engine.state["message"] = _t("%s maksaa %d manaa.", "%s costs %d mana.") % [card["name"], engine.mana_cost_in_lane(1, lane, card)]
	else:
		var ctype := str(card.get("type", ""))
		if ctype == "Creep":
			var syn := engine.has_hero_color_in_lane(1, lane, str(card.get("color", "None")))
			engine.state["message"] = _t("%s valittu%s — paina 'Kutsu' tai napauta laudan paikkaa!", "%s selected%s — tap 'Summon' or a board slot!") % [card["name"], " (+1/+1!)" if syn else ""]
		elif ctype == "Improvement":
			engine.state["message"] = _t("%s (%s) — paina 'Aseta %s'.", "%s (%s) — tap 'Place %s'.") % [card["name"], engine.improvement_short(str(card["name"]), _lang), card["name"]]
		else:
			var spec := engine.get_spell_spec(str(card["name"]))
			var sp_desc := engine.spell_short(str(card["name"]), _lang)
			if spec.has("target"):
				engine.state["message"] = _t("%s (%s) — napauta kohdeyksikköä.", "%s (%s) — tap a target unit.") % [card["name"], sp_desc]
			elif spec.get("kind") == "summon":
				engine.state["message"] = _t("%s (%s) — paina 'Kutsu' tai napauta paikkaa.", "%s (%s) — tap 'Summon' or a board slot.") % [card["name"], sp_desc]
			else:
				engine.state["message"] = _t("%s (%s) — paina 'Käytä %s'.", "%s (%s) — tap 'Cast %s'.") % [card["name"], sp_desc, card["name"]]

	_sync_hud_and_panels()
	_sync_slot_highlights()

func _find_preferred_free_slot(lane: int) -> int:
	if engine == null or engine.state.is_empty():
		return -1
	var row: Array = engine.state["lanes"][lane]["units"][1]
	for si in [2, 1, 3, 0, 4]:
		if si < row.size() and row[si] == null:
			return si
	for si in range(5, row.size()):
		if row[si] == null:
			return si
	return row.size()

func _on_cast_selected_pressed() -> void:
	if _selected_hand_uid.is_empty() or _is_busy:
		return
	_dismiss_opp_card_reveal()
	var sel_card := _get_selected_hand_card_dict()
	var lane: int = _resolve_cast_lane_for_card(sel_card)
	var sc_type: String = str(sel_card.get("type", ""))
	var target_dict: Dictionary = {}
	if sc_type == "Creep" or (sc_type == "Spell" and engine.get_spell_spec(str(sel_card.get("name", ""))).get("kind") == "summon"):
		var free_s: int = _find_preferred_free_slot(lane)
		if free_s < 0:
			engine.state["message"] = _t("Kaistalla %d ei ole vapaata paikkaa.", "No free slot in Lane %d.") % (lane + 1)
			_sync_hud_and_panels()
			return
		target_dict = {"lane": lane, "side": 1, "slot": free_s}
	elif sc_type == "Spell" and engine.get_spell_spec(str(sel_card.get("name", ""))).has("target") and _selected_board_unit != null:
		target_dict = {"lane": _selected_board_unit.lane_index, "side": 0 if _selected_board_unit.is_enemy else 1, "slot": _selected_board_unit.slot_index}

	if _pvp_active:
		var sent_uid: String = _selected_hand_uid
		_selected_hand_uid = ""
		inspect_panel.visible = false
		_pvp_send_action("play", {"uid": sent_uid, "lane": lane, "target": target_dict})
		return
	var res := engine.play_card(1, _selected_hand_uid, lane, target_dict)
	if not res.get("ok", false):
		engine.state["message"] = str(res.get("reason", ""))
		_sync_hud_and_panels()
		return
	_match_cards_played += 1
	_selected_hand_uid = ""
	inspect_panel.visible = false
	_dismiss_opp_card_reveal()
	_play_sfx(_sfx_drop)
	await _animate_action_events(res.get("events", []))
	if res.get("combatStarted", false):
		await _play_combat_sequence(res.get("combatEvents", []))
		return
	_sync_all()
	if engine.state["phase"] == "action" and int(engine.state["turn"]) == 0:
		_run_bot_loop()

func _on_pass_pressed() -> void:
	if _is_busy:
		return
	_selected_hand_uid = ""
	inspect_panel.visible = false
	_dismiss_opp_card_reveal()
	if _pvp_active:
		_pvp_send_action("pass", {})
		return
	var res := engine.pass_turn(1)
	if not res.get("ok", false):
		return
	if res.get("combatStarted", false):
		await _play_combat_sequence(res.get("events", []))
		return
	_sync_all()
	if engine.state["phase"] == "action" and int(engine.state["turn"]) == 0:
		_run_bot_loop()

func _run_bot_loop() -> void:
	_is_busy = true
	_sync_hud_and_panels()
	while engine.state["phase"] == "action" and int(engine.state["turn"]) == 0:
		await get_tree().create_timer(0.45).timeout
		var res := engine.run_bot_turn()
		if not res.get("acted", false):
			break
		if not res.get("passed", false):
			var bot_lane := int(res.get("lane", 1))
			if _active_view != bot_lane and _active_view < 3:
				_switch_view(bot_lane, true)
			_play_sfx(_sfx_drop)
			engine.state["message"] = _t("Vastustaja pelasi: %s (kaista %d).", "Opponent played: %s (Lane %d).") % [str(res.get("cardName", "")), bot_lane + 1]
			await _animate_action_events(res.get("events", []))
			if res.get("combatStarted", false):
				await _play_combat_sequence(res.get("combatEvents", []))
				break
			_sync_all()
		else:
			engine.state["message"] = _t("Vastustaja passasi.", "Opponent passed.")
			if res.get("combatStarted", false):
				await _play_combat_sequence(res.get("events", []))
				break
			_sync_all()
	_is_busy = false
	_sync_all()

func _show_spell_toast(side: int, lane: int, card_name: String, ctype: String, col_name: String, desc_txt: String) -> void:
	if spell_toast == null:
		return
	_toast_seq += 1
	var my_seq: int = _toast_seq
	var col: Color = COLOR_HEX.get(col_name, COLOR_HEX["None"])
	var sb := StyleBoxFlat.new()
	sb.bg_color = col.darkened(0.76)
	sb.bg_color.a = 0.94
	sb.border_width_left = 4
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.98, 0.42, 0.36) if side == 0 else Color(0.48, 0.84, 1.0)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(8)
	spell_toast.add_theme_stylebox_override("panel", sb)

	toast_art.texture = _art_for_card(card_name)
	var actor: String = _t("VASTUSTAJA" if side == 0 else "SINÄ", "OPPONENT" if side == 0 else "YOU")
	var verb: String
	if _lang == "en":
		verb = "PLACED IMPROVEMENT" if ctype == "Improvement" else ("SUMMONED" if ctype == "Creep" else "CAST SPELL")
	else:
		verb = "ASETTI PARANNUKSEN" if ctype == "Improvement" else ("KUTSUIVAT" if ctype == "Creep" and side == 0 else ("KUTSUI" if ctype == "Creep" else "KÄYTTI LOITSUN"))
	toast_who.text = "%s %s · %s%d" % [actor, verb, _t("K", "L"), lane + 1]
	toast_who.add_theme_color_override("font_color", Color(1.0, 0.56, 0.48) if side == 0 else Color(0.62, 0.90, 1.0))
	toast_card.text = engine.display_card_name(card_name, _lang)
	toast_desc.clip_text = false
	toast_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var resolved_toast_desc: String = desc_txt
	if _lang == "en":
		if ctype == "Spell":
			resolved_toast_desc = engine.spell_short(card_name, _lang)
		elif ctype == "Improvement":
			resolved_toast_desc = engine.improvement_short(card_name, _lang)
	toast_desc.text = resolved_toast_desc if not resolved_toast_desc.is_empty() else desc_txt
	spell_toast.visible = true
	spell_toast.modulate.a = 1.0
	await get_tree().create_timer(1.45).timeout
	if my_seq == _toast_seq and is_instance_valid(spell_toast):
		spell_toast.visible = false

func _dismiss_opp_card_reveal() -> void:
	_opp_reveal_dismissed = true
	_opp_reveal_seq += 1
	if _opp_reveal_panel != null and is_instance_valid(_opp_reveal_panel):
		_opp_reveal_panel.visible = false

func _wait_or_dismiss_opp_reveal(hold_sec: float) -> void:
	var elapsed: float = 0.0
	while elapsed < hold_sec and not _opp_reveal_dismissed:
		var step: float = minf(0.10, hold_sec - elapsed)
		await get_tree().create_timer(step).timeout
		elapsed += step

func _show_opp_card_reveal(ev: Dictionary) -> void:
	if _opp_reveal_panel == null:
		return
	if spell_toast != null:
		_toast_seq += 1
		spell_toast.visible = false

	_opp_reveal_seq += 1
	var my_seq: int = _opp_reveal_seq
	_opp_reveal_dismissed = false

	var card_name: String = str(ev.get("card", ""))
	var ctype: String = str(ev.get("ctype", "Spell"))
	var col_name: String = str(ev.get("color", "Blue"))
	var lane: int = int(ev.get("lane", 1))
	var col: Color = COLOR_HEX.get(col_name, COLOR_HEX["None"])
	var card_meta: Dictionary = engine.cards_by_name.get(card_name, {})
	var mana_val: int = int(ev.get("mana", engine.base_mana_cost(card_meta) if not card_meta.is_empty() else 0))

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.07, 0.11, 0.96).lerp(col.darkened(0.75), 0.35)
	sb.border_width_left = 4
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.96, 0.42, 0.34, 0.96)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(12)
	sb.shadow_size = 8
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	sb.shadow_offset = Vector2(0, 4)
	_opp_reveal_panel.add_theme_stylebox_override("panel", sb)

	var af_sb := StyleBoxFlat.new()
	af_sb.bg_color = Color(0.05, 0.06, 0.09, 1.0)
	af_sb.border_color = col.lightened(0.18)
	af_sb.set_border_width_all(3)
	af_sb.set_corner_radius_all(9)
	af_sb.set_content_margin_all(2)
	_opp_reveal_art_frame.add_theme_stylebox_override("panel", af_sb)

	_opp_reveal_art.texture = _art_for_card(card_name)
	_opp_reveal_mana_lbl.text = "%d" % maxi(0, mana_val)

	if ctype == "Creep" and not card_meta.is_empty():
		var atk_v: int = int(card_meta.get("attack", 0))
		var arm_v: int = int(card_meta.get("armor", 0) if card_meta.get("armor") != null else 0)
		var hp_v: int = int(card_meta.get("health", 1))
		_opp_reveal_stats_lbl.text = "⚔%d  🛡%d  ♥%d" % [atk_v, arm_v, hp_v] if arm_v > 0 else "⚔%d  ♥%d" % [atk_v, hp_v]
		_opp_reveal_stats_bar.visible = true
	else:
		_opp_reveal_stats_bar.visible = false

	var col_fi_map := {"Red": "Punainen", "Green": "Vihreä", "Blue": "Sininen", "Black": "Musta", "Yellow": "Kulta", "None": "Neutraali"}
	var ctype_fi_map := {"Creep": "YKSIKKÖ", "Improvement": "PARANNUS", "Spell": "LOITSU"}
	var ctype_en_map := {"Creep": "CREEP", "Improvement": "IMPROVEMENT", "Spell": "SPELL"}
	var verb_fi: String = "ASETTI PARANNUKSEN" if ctype == "Improvement" else ("KUTSUI YKSIKÖN" if ctype == "Creep" else "PELASI KORTIN")
	var verb_en: String = "PLACED IMPROVEMENT" if ctype == "Improvement" else ("SUMMONED A CREEP" if ctype == "Creep" else "PLAYED A CARD")
	_opp_reveal_who_lbl.text = _t("VASTUSTAJA %s · KAISTA %d", "OPPONENT %s · LANE %d") % [_t(verb_fi, verb_en), lane + 1]
	var ctype_lbl_s: String = str((ctype_en_map if _lang == "en" else ctype_fi_map).get(ctype, ctype.to_upper()))
	var col_lbl_s: String = col_name if _lang == "en" else str(col_fi_map.get(col_name, col_name))
	_opp_reveal_type_lbl.text = "%s · %s" % [ctype_lbl_s, col_lbl_s]
	_opp_reveal_type_lbl.add_theme_color_override("font_color", col.lightened(0.45))
	_opp_reveal_card_lbl.text = engine.display_card_name(card_name, _lang)

	var desc_txt: String = str(ev.get("fi", "")).strip_edges()
	if ctype == "Creep":
		var extra_parts: Array[String] = []
		var kws: Array = MatchEngine.KEYWORD_UNITS.get(card_name, [])
		if not kws.is_empty():
			var kw_loc: Array[String] = []
			for k in kws:
				kw_loc.append(GameL10n.keyword_label(_lang, str(k)))
			extra_parts.append(_t("Avainsanat: ", "Keywords: ") + ", ".join(kw_loc))
		var raw_t: String = str(card_meta.get("text", "")).strip_edges()
		if raw_t.is_empty() or raw_t == ":":
			raw_t = str(card_meta.get("abilities", "")).strip_edges()
		if not raw_t.is_empty() and raw_t != ":" and raw_t.length() > 2:
			extra_parts.append(raw_t)
		if not extra_parts.is_empty():
			desc_txt = " · ".join(extra_parts)
		else:
			desc_txt = _t("Kutsuttiin kaistalle %d.", "Summoned to lane %d.") % (lane + 1)
	elif ctype == "Spell":
		var sp_d: String = engine.spell_short(card_name, _lang)
		if not sp_d.is_empty():
			desc_txt = sp_d
	elif ctype == "Improvement":
		var im_d: String = engine.improvement_short(card_name, _lang)
		if not im_d.is_empty():
			desc_txt = im_d
	_opp_reveal_desc_lbl.text = desc_txt if not desc_txt.is_empty() else (_t("Pelattiin kaistalle %d.", "Played on lane %d.") % (lane + 1))

	var tgt_nm: String = str(ev.get("targetName", "")).strip_edges()
	var tgt_side: int = int(ev.get("targetSide", -1))
	if not tgt_nm.is_empty():
		var owner_tag: String = _t(" (omasi)", " (yours)") if tgt_side == 1 else (_t(" (vihollisen)", " (enemy)") if tgt_side == 0 else "")
		_opp_reveal_target_lbl.text = _t("🎯 Kohde: %s%s", "🎯 Target: %s%s") % [tgt_nm, owner_tag]
		_opp_reveal_target_lbl.visible = true
	elif ctype == "Creep" and str(ev.get("fi", "")).find("+1/+1") >= 0:
		_opp_reveal_target_lbl.text = _t("✨ Kaistabonus: +1 ATK / +1 HP", "✨ Lane Bonus: +1 ATK / +1 HP")
		_opp_reveal_target_lbl.visible = true
	else:
		_opp_reveal_target_lbl.visible = false

	_opp_reveal_hint_lbl.text = _t("Napauta sulkeaksesi", "Tap to dismiss")
	_opp_reveal_panel.visible = true
	_opp_reveal_panel.modulate.a = 0.0
	_opp_reveal_panel.pivot_offset = _opp_reveal_panel.size * 0.5
	_opp_reveal_panel.scale = Vector2(0.93, 0.93)
	var tw_in := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw_in.tween_property(_opp_reveal_panel, "modulate:a", 1.0, 0.16)
	tw_in.tween_property(_opp_reveal_panel, "scale", Vector2.ONE, 0.18)

	var total_sec: float = 2.0 if _fast_combat else 3.2
	await get_tree().create_timer(total_sec).timeout
	if my_seq == _opp_reveal_seq and not _opp_reveal_dismissed and is_instance_valid(_opp_reveal_panel):
		var tw_out := create_tween()
		tw_out.tween_property(_opp_reveal_panel, "modulate:a", 0.0, 0.22)
		await tw_out.finished
		if my_seq == _opp_reveal_seq and is_instance_valid(_opp_reveal_panel):
			_opp_reveal_panel.visible = false

func _spawn_projectile_vfx(from_pos: Vector3, to_pos: Vector3, col: Color) -> void:
	var orb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.048
	sm.height = 0.096
	orb.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col.lightened(0.35)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 3.2
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	orb.material_override = mat
	orb.position = from_pos
	_vfx_container.add_child(orb)

	var mid_pos := (from_pos + to_pos) * 0.5 + Vector3(0.0, 0.36, 0.0)
	var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(orb, "position", mid_pos, 0.11)
	tw.tween_property(orb, "position", to_pos, 0.12)
	tw.tween_property(orb, "scale", Vector3(2.4, 2.4, 2.4), 0.10)
	tw.tween_callback(orb.queue_free)

func _spawn_spell_vfx(lane: int, side: int, slot: int, col_name: String, label_txt: String) -> void:
	var col: Color = COLOR_HEX.get(col_name, Color(0.45, 0.78, 1.0))
	var px: float = LANE_X[lane] + (_lane_slot_x(lane, slot) if slot >= 0 else 0.0)
	var pz: float = 0.0
	if slot >= 0:
		pz = -0.197 if side == 0 else 0.210
	else:
		pz = -0.4775 if side == 0 else 0.4775
	var target_pos := Vector3(px, 0.12, pz)
	var source_z: float = 0.46 if side == 0 else -0.46
	if label_txt.find("-") >= 0 or label_txt.find("Torni") >= 0 or label_txt.find("Tuho") >= 0 or label_txt.find("Salama") >= 0 or label_txt.find("Tuli") >= 0:
		_spawn_projectile_vfx(Vector3(LANE_X[lane], 0.38, source_z), target_pos, col)

	var vfx_root := Node3D.new()
	vfx_root.position = Vector3(px, 0.04, pz)
	_vfx_container.add_child(vfx_root)

	var ring := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.12
	cyl.bottom_radius = 0.24
	cyl.height = 0.62
	ring.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(col.r, col.g, col.b, 0.65)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.6
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = mat
	ring.position = Vector3(0.0, 0.30, 0.0)
	vfx_root.add_child(ring)

	if _ui_icons.has("bokeh"):
		var glow_sp := Sprite3D.new()
		glow_sp.texture = _ui_icons["bokeh"]
		glow_sp.pixel_size = 0.0024
		glow_sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		glow_sp.modulate = Color(col.r, col.g, col.b, 0.92)
		glow_sp.position = Vector3(0.0, 0.20, 0.0)
		glow_sp.no_depth_test = true
		vfx_root.add_child(glow_sp)
		var gtw := create_tween()
		gtw.tween_property(glow_sp, "scale", Vector3(2.2, 2.2, 2.2), 0.38)
		gtw.parallel().tween_property(glow_sp, "modulate:a", 0.0, 0.42)

	# 4 radial burst sparks on impact
	for si in range(4):
		var spark := MeshInstance3D.new()
		var sbox := BoxMesh.new()
		sbox.size = Vector3(0.032, 0.032, 0.032)
		spark.mesh = sbox
		spark.material_override = mat
		var ang: float = float(si) * PI * 0.5 + 0.4
		spark.position = Vector3(0.0, 0.12, 0.0)
		vfx_root.add_child(spark)
		var stw := create_tween()
		stw.tween_property(spark, "position", Vector3(cos(ang) * 0.22, 0.32, sin(ang) * 0.22), 0.36)

	var pop := Label3D.new()
	pop.text = label_txt
	pop.font_size = 40
	pop.pixel_size = 0.00145
	pop.outline_size = 12
	pop.modulate = col.lightened(0.45)
	pop.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pop.position = Vector3(0.0, 0.32, 0.0)
	vfx_root.add_child(pop)

	var tw := create_tween()
	tw.tween_property(ring, "scale", Vector3(1.65, 1.45, 1.65), 0.44)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.44)
	tw.parallel().tween_property(pop, "position:y", 0.68, 0.62)
	tw.parallel().tween_property(pop, "modulate:a", 0.0, 0.62)
	tw.tween_callback(vfx_root.queue_free)

func _animate_action_events(events: Array) -> void:
	var has_banner_spell: bool = false
	var has_opp_banner: bool = false
	var has_spawn: bool = false
	for ev in events:
		var t := str(ev.get("type", ""))
		if t == "cast_banner":
			var b_ctype: String = str(ev.get("ctype", "Spell"))
			var b_lane: int = int(ev.get("lane", 1))
			var b_side: int = int(ev.get("side", 1))
			if b_side == 0:
				has_opp_banner = true
				has_banner_spell = (b_ctype != "Creep")
				if _active_view != b_lane and _active_view < 3:
					_switch_view(b_lane, true)
				_show_opp_card_reveal(ev)
			elif b_ctype != "Creep":
				has_banner_spell = true
				if _active_view != b_lane and _active_view < 3:
					_switch_view(b_lane, true)
				_show_spell_toast(b_side, b_lane, str(ev.get("card", "")), b_ctype, str(ev.get("color", "Blue")), str(ev.get("fi", "")))
		elif t == "spawn":
			has_spawn = true
			_spawn_spell_vfx(int(ev.get("lane", 1)), int(ev.get("side", 0)), int(ev.get("slot", 2)), str(ev.get("color", "None")), _t("Kutsu!", "Summon!"))
		elif t == "spell_vfx":
			has_banner_spell = true
			_spawn_spell_vfx(int(ev["lane"]), int(ev["side"]), int(ev["slot"]), str(ev.get("color", "Blue")), str(ev.get("label", "")))
			_play_sfx(_sfx_equip)
		elif t == "tower_hit":
			var t_lane: int = int(ev["lane"])
			var t_def: int = int(ev["defender"])
			var th_dmg: int = int(ev.get("damage", 0))
			_play_sfx(_sfx_tower_hit)
			if th_dmg >= 5 or int(ev.get("hpLeft", 1)) <= 0:
				_shake_camera(0.055 if int(ev.get("hpLeft", 1)) <= 0 else 0.028)
			_spawn_spell_vfx(t_lane, t_def, -1, "Red", _t("-%d Torni", "-%d Tower") % th_dmg)
			_update_tower_label_live(t_lane, t_def, int(ev.get("hpLeft", 0)), bool(ev.get("isAncient", false)))
	if has_spawn:
		_sync_board_units()
	# Let projectile fly (~0.24s) before applying unit hit/death visuals
	await get_tree().create_timer(_anim_delay(0.28 if (has_banner_spell or has_opp_banner) else 0.10)).timeout
	for ev in events:
		var t := str(ev.get("type", ""))
		if t == "damage":
			var duid: String = str(ev.get("uid", ""))
			var d_node: CardUnit3D = _unit_nodes.get(duid, null)
			if d_node != null:
				d_node.apply_combat_damage_visual(int(ev["amount"]), int(ev.get("hpAfter", 0)))
			else:
				_show_damage_on_unit(int(ev["lane"]), int(ev["side"]), int(ev["slot"]), int(ev["amount"]))
		elif t == "death":
			var death_uid: String = str(ev.get("uid", ""))
			_play_sfx(_sfx_death)
			if not death_uid.is_empty() and _unit_nodes.has(death_uid):
				var dead_card: CardUnit3D = _unit_nodes[death_uid]
				_unit_nodes.erase(death_uid)
				if _selected_board_unit == dead_card:
					_selected_board_unit = null
				dead_card.animate_death_flip()
	await get_tree().create_timer(_anim_delay(0.46 if (has_banner_spell or has_opp_banner) else 0.22)).timeout
	if has_opp_banner:
		await _wait_or_dismiss_opp_reveal(0.75 if _fast_combat else 1.55)

func _update_tower_label_live(lane: int, side: int, new_hp: int, is_ancient: bool) -> void:
	if lane < 0 or lane >= _tower_hp_labels.size():
		return
	var lbl: Label3D = _tower_hp_labels[lane][side]
	if lbl:
		lbl.text = "%d" % maxi(0, new_hp)
		lbl.modulate = Color(1.0, 0.72, 0.35) if is_ancient else Color(1.0, 0.94, 0.72)
	var tn: Dictionary = _tower_nodes[lane][side]
	if tn.get("intact") != null:
		tn["intact"].visible = not is_ancient
	if tn.get("ancient") != null:
		tn["ancient"].visible = is_ancient

func _play_combat_sequence(events: Array) -> void:
	_is_busy = true
	if _arrows_container != null:
		for ch in _arrows_container.get_children():
			ch.queue_free()
	_play_sfx(_sfx_horn)
	_sync_hud_and_panels()
	for ev in events:
		var t := str(ev.get("type", ""))
		if t == "lane_focus":
			var l := int(ev["lane"])
			_switch_view(l, true)
			engine.state["message"] = _t("Kaista %d taistelee...", "Lane %d in combat...") % (l + 1)
			_sync_hud_and_panels()
			await get_tree().create_timer(_anim_delay(0.40)).timeout
		elif t == "attack":
			var l := int(ev["lane"])
			var aside := int(ev["attackerSide"])
			var aslot := int(ev.get("attackerSlot", ev["slot"]))
			var slot := int(ev["slot"])
			var a_uid := str(ev.get("attackerUid", ""))
			var t_uid := str(ev.get("targetUid", ""))
			var target_z := -0.04 if aside == 1 else 0.04
			var atk_card: CardUnit3D = _unit_nodes.get(a_uid, null)
			if atk_card == null:
				for c in _unit_nodes.values():
					if c.lane_index == l and (c.is_enemy == (aside == 0)) and c.slot_index == aslot:
						atk_card = c
						break
			if atk_card != null:
				atk_card.animate_lunge(target_z)
			# Wait until lunge connects before dropping target HP!
			await get_tree().create_timer(_anim_delay(0.13)).timeout
			var tgt_card: CardUnit3D = _unit_nodes.get(t_uid, null)
			var dmg_amt: int = int(ev["damage"])
			_spawn_combat_hit_vfx(l, int(ev["targetSide"]), slot, Color(1.0, 0.42, 0.25) if dmg_amt > 0 else Color(0.65, 0.85, 1.0))
			if tgt_card != null:
				tgt_card.apply_combat_damage_visual(dmg_amt, int(ev.get("targetHpAfter", 0)))
			else:
				_show_damage_on_unit(l, int(ev["targetSide"]), slot, dmg_amt)
			var ret_dmg: int = int(ev.get("retDmg", 0))
			if ret_dmg > 0 and atk_card != null:
				atk_card.apply_combat_damage_visual(ret_dmg, int(ev.get("attackerHpAfter", 0)))
			await get_tree().create_timer(_anim_delay(0.16)).timeout
		elif t == "attack_tower":
			var l := int(ev["lane"])
			var aside := int(ev["attackerSide"])
			var slot := int(ev["slot"])
			var target_z := -0.38 if aside == 1 else 0.38
			for c in _unit_nodes.values():
				if c.lane_index == l and (c.is_enemy == (aside == 0)) and c.slot_index == slot:
					c.animate_lunge(target_z)
					break
			await get_tree().create_timer(_anim_delay(0.15)).timeout
		elif t == "tower_hit":
			var tl: int = int(ev.get("lane", 1))
			var td: int = int(ev.get("defender", 0))
			var th_d: int = int(ev.get("damage", 0))
			_play_sfx(_sfx_tower_hit)
			if th_d >= 5 or int(ev.get("hpLeft", 1)) <= 0:
				_shake_camera(0.055 if int(ev.get("hpLeft", 1)) <= 0 else 0.026)
			_spawn_spell_vfx(tl, td, -1, "Red", "-%d" % th_d)
			_update_tower_label_live(tl, td, int(ev.get("hpLeft", 0)), bool(ev.get("isAncient", false)))
			await get_tree().create_timer(_anim_delay(0.16)).timeout
		elif t == "death":
			var duid: String = str(ev.get("uid", ""))
			_play_sfx(_sfx_death, _sfx_death_alt)
			if not duid.is_empty() and _unit_nodes.has(duid):
				var dead_card: CardUnit3D = _unit_nodes[duid]
				_unit_nodes.erase(duid)
				if _selected_board_unit == dead_card:
					_selected_board_unit = null
				dead_card.animate_death_flip()
			else:
				_sync_board_units()
			await get_tree().create_timer(_anim_delay(0.28)).timeout
		elif t == "tower_destroyed" or t == "ancient_destroyed":
			var dl: int = int(ev.get("lane", 1))
			var dd: int = int(ev.get("defender", 0))
			var is_anc: bool = (t == "tower_destroyed")
			_play_sfx(_sfx_death)
			_update_tower_label_live(dl, dd, 80 if is_anc else 0, is_anc)
			await get_tree().create_timer(_anim_delay(0.45)).timeout

	_is_busy = false
	if str(engine.state["phase"]) == "shop":
		_play_sfx(_sfx_shop_open)
	_sync_all()

func _show_damage_on_unit(lane: int, side: int, slot: int, dmg: int) -> void:
	for c in _unit_nodes.values():
		if c.lane_index == lane and (c.is_enemy == (side == 0)) and c.slot_index == slot:
			c.show_floating_number("-%d" % dmg, Color(1.0, 0.38, 0.34))
			break

func _sync_slot_highlights() -> void:
	var phase := str(engine.state["phase"])
	var active_lane := _active_view if _active_view < 3 else -1
	var sel_card := _get_selected_hand_card_dict()
	var sel_spec := engine.get_spell_spec(str(sel_card.get("name", ""))) if str(sel_card.get("type", "")) == "Spell" else {}
	var can_act: bool = (not _is_busy and phase == "action" and int(engine.state["turn"]) == 1)

	for lane in range(3):
		var base_cols: int = _lane_col_count(lane)
		var wants_expand_pad := false
		if phase == "deployment" and not _selected_deploy_hero.is_empty() and bool(engine.state.get("deployLater", false)):
			if not (engine.state["lanes"][lane]["units"][1] as Array).has(null):
				wants_expand_pad = true
		elif can_act and not sel_card.is_empty() and (active_lane < 0 or active_lane == lane):
			if engine.can_afford(1, lane, sel_card) and engine.can_cast_in_lane(1, lane, sel_card):
				if str(sel_card.get("type", "")) == "Creep" or sel_spec.get("kind", "") == "summon":
					if not (engine.state["lanes"][lane]["units"][1] as Array).has(null):
						wants_expand_pad = true
		var show_cols: int = base_cols + (1 if wants_expand_pad else 0)
		_ensure_slot_pads_for_lane(lane, show_cols)
		for side in [0, 1]:
			var pads_s: Array = _slot_pads[lane][side]
			var row_u: Array = engine.state["lanes"][lane]["units"][side]
			for slot in range(pads_s.size()):
				var pad: MeshInstance3D = pads_s[slot]
				var occ = row_u[slot] if slot < row_u.size() else null
				var show_pad := false
				if slot < show_cols:
					if phase == "deployment" and side == 1 and not _selected_deploy_hero.is_empty():
						if engine.state["deployLater"]:
							show_pad = true
						else:
							show_pad = (occ == null and slot >= 1 and slot <= 3)
					elif can_act and side == 1 and not sel_card.is_empty():
						var lane_ok := (active_lane < 0 or active_lane == lane)
						if lane_ok and engine.can_afford(1, lane, sel_card) and engine.can_cast_in_lane(1, lane, sel_card):
							if (str(sel_card.get("type", "")) == "Creep" or sel_spec.get("kind", "") == "summon") and occ == null:
								show_pad = true
				pad.visible = show_pad
				if pad.has_meta("col_shape"):
					var cs: CollisionShape3D = pad.get_meta("col_shape")
					if cs:
						cs.disabled = not show_pad

	for c in _unit_nodes.values():
		var hl := false
		if can_act and not sel_spec.is_empty() and sel_spec.has("target"):
			var cast_lane: int = active_lane if active_lane >= 0 else int(c.lane_index)
			if engine.can_afford(1, cast_lane, sel_card) and engine.can_cast_in_lane(1, cast_lane, sel_card):
				hl = engine.spell_target_allowed(sel_spec, 1, c.unit_data, c.lane_index, cast_lane)
		c.set_target_highlight(hl)

func _sync_combat_arrows(unit_prev: Dictionary) -> void:
	if _arrows_container == null:
		return
	for ch in _arrows_container.get_children():
		ch.queue_free()
	if engine == null or engine.state.is_empty() or str(engine.state.get("phase", "")) != "action":
		return
	for lane in range(3):
		var sc: float = _lane_card_scale(lane)
		var rows: Array = engine.state["lanes"][lane]["units"]
		var ncols: int = mini(rows[0].size(), rows[1].size())
		for slot in range(ncols):
			var px_base: float = LANE_X[lane] + _lane_slot_x(lane, slot)
			var u0 = rows[0][slot]
			var u1 = rows[1][slot]
			var both_fight := (u0 != null and u1 != null)
			for side in [0, 1]:
				var u = rows[side][slot]
				if u == null or bool(u.get("stunned", false)) or bool(u.get("disarmed", false)):
					continue
				var atk_v: int = engine.unit_attack(u, lane, side, slot)
				if atk_v <= 0:
					continue
				var opp = rows[1 - side][slot]
				var flying_over: bool = (opp != null and bool(u.get("flying", false)) and not bool(opp.get("flying", false)))
				var hits_tower: bool = (opp == null) or flying_over
				var col := Color(0.95, 0.76, 0.28, 0.86) if hits_tower else Color(0.42, 0.78, 0.96, 0.84)
				if not hits_tower and opp != null:
					var op_prev: Dictionary = unit_prev.get(str(opp.get("uid", "")), {})
					if bool(op_prev.get("dies", false)):
						col = Color(0.94, 0.28, 0.24, 0.90)
				# Stay strictly clear of front card borders (card front edges sit around z = +0.070 and -0.057)
				var offset_x: float = ((0.022 if side == 1 else -0.022) * sc) if (both_fight and not hits_tower) else 0.0
				var start_z: float = 0.054 if side == 1 else -0.044
				var end_z: float = (-0.33 if side == 1 else 0.33) if hits_tower else (-0.044 if side == 1 else 0.054)
				var arc_h: float = 0.046 if flying_over else (0.012 if hits_tower else 0.0)
				_spawn_combat_arrow_mesh(Vector3(px_base + offset_x, 0.028, start_z), Vector3(px_base + offset_x, 0.028, end_z), col, sc, arc_h)

func _spawn_combat_arrow_mesh(p_from: Vector3, p_to: Vector3, col: Color, sc: float, arc_h: float = 0.0) -> void:
	var diff: Vector3 = p_to - p_from
	var total_len: float = diff.length()
	if total_len < 0.02:
		return
	var dir_z: float = 1.0 if diff.z >= 0.0 else -1.0
	var head_len: float = clampf(0.028 * sc, 0.014, total_len * 0.42)
	var notch_len: float = head_len * 0.28
	var tail_hw: float = 0.0036 * sc
	var neck_hw: float = 0.0056 * sc
	var wing_hw: float = 0.0155 * sc
	var shaft_len: float = maxf(0.01, total_len - head_len + notch_len)
	var segs: int = 8 if arc_h > 0.005 else 1

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for si in range(segs):
		var t0: float = float(si) / float(segs)
		var t1: float = float(si + 1) / float(segs)
		var z0: float = p_from.z + dir_z * (shaft_len * t0)
		var z1: float = p_from.z + dir_z * (shaft_len * t1)
		var y0: float = p_from.y + sin(t0 * PI * 0.85) * arc_h
		var y1: float = p_from.y + sin(t1 * PI * 0.85) * arc_h
		var hw0: float = lerpf(tail_hw, neck_hw, t0)
		var hw1: float = lerpf(tail_hw, neck_hw, t1)
		var p_l0 := Vector3(p_from.x - hw0, y0, z0)
		var p_r0 := Vector3(p_from.x + hw0, y0, z0)
		var p_l1 := Vector3(p_from.x - hw1, y1, z1)
		var p_r1 := Vector3(p_from.x + hw1, y1, z1)
		st.add_vertex(p_l0); st.add_vertex(p_r0); st.add_vertex(p_r1)
		st.add_vertex(p_l0); st.add_vertex(p_r1); st.add_vertex(p_l1)

	# Sleek swept chevron arrowhead
	var z_neck: float = p_from.z + dir_z * shaft_len
	var z_wings: float = z_neck - dir_z * notch_len
	var z_tip: float = p_to.z
	var y_neck: float = p_from.y + sin(0.85 * PI) * arc_h
	var y_tip: float = p_to.y
	var tip_p := Vector3(p_to.x, y_tip, z_tip)
	var neck_p := Vector3(p_from.x, y_neck, z_neck)
	var wing_l := Vector3(p_to.x - wing_hw, (y_neck + y_tip) * 0.5, z_wings)
	var wing_r := Vector3(p_to.x + wing_hw, (y_neck + y_tip) * 0.5, z_wings)
	st.add_vertex(tip_p); st.add_vertex(wing_l); st.add_vertex(neck_p)
	st.add_vertex(tip_p); st.add_vertex(neck_p); st.add_vertex(wing_r)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 0.55
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	_arrows_container.add_child(mi)

func _spawn_combat_hit_vfx(lane: int, side: int, slot: int, col: Color) -> void:
	if _vfx_container == null:
		return
	var px: float = LANE_X[lane] + (_lane_slot_x(lane, slot) if slot >= 0 else 0.0)
	var pz: float = (-0.197 if side == 0 else 0.210) if slot >= 0 else (-0.4775 if side == 0 else 0.4775)
	var burst := Node3D.new()
	burst.position = Vector3(px, 0.08, pz)
	_vfx_container.add_child(burst)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.8
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in range(6):
		var sp := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.022, 0.022, 0.022)
		sp.mesh = box
		sp.material_override = mat
		burst.add_child(sp)
		var ang: float = float(i) * (TAU / 6.0) + 0.2
		var stw := create_tween()
		stw.tween_property(sp, "position", Vector3(cos(ang) * 0.16, 0.18, sin(ang) * 0.16), 0.26)
	if _ui_icons.has("particle_flare"):
		var flare := Sprite3D.new()
		flare.texture = _ui_icons["particle_flare"]
		flare.pixel_size = 0.0022
		flare.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		flare.modulate = col.lightened(0.2)
		flare.position = Vector3(0.0, 0.10, 0.0)
		flare.no_depth_test = true
		burst.add_child(flare)
		var fltw := create_tween()
		fltw.tween_property(flare, "scale", Vector3(1.85, 1.85, 1.85), 0.22)
		fltw.parallel().tween_property(flare, "modulate:a", 0.0, 0.26)
	var ftw := create_tween()
	ftw.tween_property(mat, "albedo_color:a", 0.0, 0.28)
	ftw.tween_callback(burst.queue_free)

func _shake_camera(intensity: float) -> void:
	if camera == null or DisplayServer.get_name() == "headless":
		return
	var tw := create_tween()
	for i in range(5):
		var ox := _ui_rng.randf_range(-intensity, intensity)
		var oy := _ui_rng.randf_range(-intensity, intensity)
		tw.tween_property(camera, "h_offset", ox, 0.04)
		tw.parallel().tween_property(camera, "v_offset", oy, 0.04)
	tw.tween_property(camera, "h_offset", 0.0, 0.06)
	tw.parallel().tween_property(camera, "v_offset", 0.0, 0.06)

func _build_video_backdrops() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if setup_panel != null and _menu_video_wrap == null and ResourceLoader.exists("res://assets/video/openingscreen.ogv"):
		var mv := Control.new()
		mv.name = "MenuVideoBackdrop"
		mv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mv.size_flags_vertical = Control.SIZE_EXPAND_FILL
		mv.clip_contents = true
		var vp := VideoStreamPlayer.new()
		vp.set_anchors_preset(Control.PRESET_FULL_RECT)
		vp.expand = true
		vp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vp.volume_db = -80.0
		vp.stream = load("res://assets/video/openingscreen.ogv")
		vp.finished.connect(func():
			if _menu_video_wrap != null and _menu_video_wrap.visible and setup_panel != null and setup_panel.visible:
				vp.play()
		)
		mv.add_child(vp)
		var dim := ColorRect.new()
		dim.set_anchors_preset(Control.PRESET_FULL_RECT)
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dim.color = Color(0.03, 0.05, 0.09, 0.62)
		mv.add_child(dim)
		setup_panel.add_child(mv)
		setup_panel.move_child(mv, 0)
		_menu_video_wrap = mv
		_menu_video_player = vp

	if end_panel != null and _end_video_wrap == null:
		var ev := Control.new()
		ev.name = "EndVideoBackdrop"
		ev.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ev.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ev.size_flags_vertical = Control.SIZE_EXPAND_FILL
		ev.clip_contents = true
		var evp := VideoStreamPlayer.new()
		evp.set_anchors_preset(Control.PRESET_FULL_RECT)
		evp.expand = true
		evp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		evp.volume_db = -80.0
		evp.finished.connect(func():
			if _end_video_wrap != null and _end_video_wrap.visible and end_panel != null and end_panel.visible:
				evp.play()
		)
		ev.add_child(evp)
		var edim := ColorRect.new()
		edim.set_anchors_preset(Control.PRESET_FULL_RECT)
		edim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		edim.color = Color(0.04, 0.06, 0.10, 0.56)
		ev.add_child(edim)
		end_panel.add_child(ev)
		end_panel.move_child(ev, 0)
		_end_video_wrap = ev
		_end_video_player = evp

func _sync_video_backdrops() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _menu_video_wrap != null and _menu_video_player != null:
		var show_menu: bool = (setup_panel != null and setup_panel.visible)
		_menu_video_wrap.visible = show_menu
		if show_menu:
			if not _menu_video_player.is_playing():
				_menu_video_player.play()
		else:
			if _menu_video_player.is_playing():
				_menu_video_player.stop()

	if _end_video_wrap != null and _end_video_player != null:
		var show_end: bool = (end_panel != null and end_panel.visible)
		_end_video_wrap.visible = show_end
		if show_end and not engine.state.is_empty():
			var won_i: int = 1 if int(engine.state.get("winner", 0)) == 1 else 0
			if won_i != _end_video_last_won or _end_video_player.stream == null:
				_end_video_last_won = won_i
				var vpath := "res://assets/video/victory_loop.ogv" if won_i == 1 else "res://assets/video/endgame_win_red.ogv"
				if ResourceLoader.exists(vpath):
					_end_video_player.stream = load(vpath)
			if _end_video_player.stream != null and not _end_video_player.is_playing():
				_end_video_player.play()
		else:
			if _end_video_player.is_playing():
				_end_video_player.stop()

func _show_inspect_card_dict(card: Dictionary, live_unit: Dictionary = {}) -> void:
	if card.is_empty():
		return
	inspect_panel.visible = true
	var col_name := str(card.get("color", ""))
	inspect_title.text = "%s · %s (%s)" % [str(card.get("name", "")), str(card.get("type", "")), col_name]
	inspect_title.add_theme_color_override("font_color", COLOR_HEX.get(col_name, COLOR_HEX["None"]).lightened(0.35))
	var lane := _active_view if _active_view < 3 else 1
	var eff_cost := engine.mana_cost_in_lane(1, lane, card)
	if not live_unit.is_empty():
		var l_atk: int = int(live_unit.get("atk", 0)) + int(live_unit.get("attackBonus", 0))
		var l_arm: int = int(live_unit.get("armor", 0))
		var l_hp: int = int(live_unit.get("hp", 1))
		var l_max: int = int(live_unit.get("maxHp", l_hp))
		inspect_stats.text = "ATK %d  ·  ARM %d  ·  HP %d/%d" % [l_atk, l_arm, maxi(0, l_hp), l_max]
	elif card.get("attack") != null:
		inspect_stats.text = "Mana %d  ·  ATK %d  ·  ARM %d  ·  HP %d" % [eff_cost, int(card["attack"]), int(card.get("armor", 0) if card.get("armor") != null else 0), int(card.get("health", 1))]
	else:
		inspect_stats.text = "Mana %d" % eff_cost

	var txt := ""
	var c_type: String = str(card.get("type", ""))
	var c_name: String = str(card.get("name", ""))
	if c_type == "Spell":
		txt = engine.spell_short(c_name, _lang)
		var sig_own: String = engine.signature_owner_for_spell(c_name)
		if not sig_own.is_empty():
			txt = (_t("★ %s -nimikkoloitsu\n", "★ %s Signature Spell\n") % sig_own) + txt
	elif c_type == "Improvement":
		txt = engine.improvement_short(c_name, _lang)
	elif c_type == "Hero":
		txt = engine.hero_passive(c_name, _lang)
		var lu_kws: Array = live_unit.get("keywords", []) if live_unit.has("keywords") else (engine.unit_keywords_l10n(live_unit, _lang) if not live_unit.is_empty() else [])
		if not lu_kws.is_empty():
			var kw_loc_arr: Array[String] = []
			for k in lu_kws:
				kw_loc_arr.append(GameL10n.keyword_label(_lang, str(k)))
			txt = (_t("★ Avainsanat: %s\n", "★ Keywords: %s\n") % ", ".join(kw_loc_arr)) + txt
		var sig_nm: String = engine.hero_signature_name(c_name)
		if not sig_nm.is_empty():
			txt += _t("\nNimikkokortti: %s (%s)", "\nSignature Card: %s (%s)") % [sig_nm, engine.spell_short(sig_nm, _lang)]
		if not live_unit.is_empty():
			var eq_arr: Array = live_unit.get("equipment", [])
			if not eq_arr.is_empty():
				var eq_names: Array[String] = []
				for eq_d in eq_arr:
					if eq_d is Dictionary:
						eq_names.append(str(eq_d.get("name", "")))
				if not eq_names.is_empty():
					txt += _t("\nVarusteet: ", "\nEquipment: ") + ", ".join(eq_names)
	if txt.is_empty():
		txt = str(card.get("text", "")).strip_edges()
	if txt.is_empty():
		txt = str(card.get("abilities", "")).strip_edges()
	var kws: Array = MatchEngine.KEYWORD_UNITS.get(c_name, [])
	if not kws.is_empty() and c_type != "Hero":
		var kws_loc: Array[String] = []
		for k in kws:
			kws_loc.append(GameL10n.keyword_label(_lang, str(k)))
		txt = (_t("Avainsanat: %s\n", "Keywords: %s\n") % ", ".join(kws_loc)) + txt
	inspect_text.text = txt if not txt.is_empty() else _t("Perusyksikkö.", "Basic unit.")
	var ivb := inspect_panel.get_node_or_null("VBox")
	if ivb != null:
		if _inspect_fx_row == null:
			_inspect_fx_row = HBoxContainer.new()
			_inspect_fx_row.name = "InspectFxRow"
			_inspect_fx_row.add_theme_constant_override("separation", 6)
			ivb.add_child(_inspect_fx_row)
		for ch in _inspect_fx_row.get_children():
			ch.queue_free()
		var fx_checks: Array = []
		if not live_unit.is_empty():
			if int(live_unit.get("cleave", 0)) > 0: fx_checks.append(["eff_cleave", "+%d %s" % [int(live_unit["cleave"]), _t("Halkaisu", "Cleave")]])
			if int(live_unit.get("siege", 0)) > 0: fx_checks.append(["eff_siege", "+%d %s" % [int(live_unit["siege"]), "Siege"]])
			if int(live_unit.get("retaliate", 0)) > 0: fx_checks.append(["eff_retaliate", "+%d %s" % [int(live_unit["retaliate"]), _t("Kosto", "Retaliate")]])
			if bool(live_unit.get("piercing", false)): fx_checks.append(["eff_piercing", _t("Läpäisevä", "Piercing")])
			if bool(live_unit.get("immune", false)): fx_checks.append(["eff_immunity", _t("Vahinkosuoja", "Immune")])
			if bool(live_unit.get("deathShield", false)) or bool(live_unit.get("divineShield", false)): fx_checks.append(["eff_death_shield", _t("Kilpi", "Shield")])
		_inspect_fx_row.visible = not fx_checks.is_empty()
		for fx in fx_checks:
			var ico := TextureRect.new()
			ico.texture = _ui_icons.get(fx[0], null)
			ico.custom_minimum_size = Vector2(18, 18)
			ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			var flbl := Label.new()
			flbl.text = str(fx[1])
			flbl.add_theme_font_size_override("font_size", 11)
			flbl.add_theme_color_override("font_color", Color(0.84, 0.93, 1.0))
			_inspect_fx_row.add_child(ico)
			_inspect_fx_row.add_child(flbl)

func _switch_view(view_idx: int, play_sound: bool) -> void:
	var prev := _active_view
	_active_view = clampi(view_idx, 0, 3)

	if play_sound and prev != _active_view:
		if _active_view == 3: _play_sfx(_sfx_zoom_out)
		elif prev == 3: _play_sfx(_sfx_zoom_in)
		elif _active_view < prev: _play_sfx(_sfx_left)
		else: _play_sfx(_sfx_right)

	var target_pos: Vector3
	var target_look: Vector3
	var target_fov: float = 56.0
	if _active_view == 3:
		target_pos = Vector3(0.0, 8.6, 5.2)
		target_look = Vector3(0.0, 0.0, 0.0)
		target_fov = 50.0
	else:
		var lx: float = LANE_X[_active_view]
		target_pos = Vector3(lx, 2.85, 1.75)
		target_look = Vector3(lx, 0.0, 0.05)
		target_fov = 56.0

	var target_basis := Transform3D(Basis.IDENTITY, target_pos).looking_at(target_look, Vector3.UP).basis
	if _cam_tween and _cam_tween.is_valid():
		_cam_tween.kill()
	_cam_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_cam_tween.tween_property(camera, "position", target_pos, 0.36)
	_cam_tween.parallel().tween_property(camera, "basis", target_basis, 0.36)
	_cam_tween.parallel().tween_property(camera, "fov", target_fov, 0.36)

	if engine and not engine.state.is_empty():
		_sync_hud_and_panels()
		_sync_slot_highlights()

func _unhandled_input(event: InputEvent) -> void:
	if help_panel.visible or setup_panel.visible or run_map_panel.visible or reward_panel.visible or deck_view_panel.visible or deck_builder_panel.visible or shop_panel.visible or end_panel.visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_drag_active = true
			_drag_start = event.position
			_drag_moved = false
		else:
			if _drag_active and not _drag_moved:
				_try_pick_3d(event.position)
			_drag_active = false
	elif event is InputEventScreenDrag and _drag_active:
		var drag := event as InputEventScreenDrag
		var dx: float = drag.position.x - _drag_start.x
		if absf(dx) > 65.0:
			_drag_moved = true
			_drag_active = false
			if _active_view < 3:
				if dx < 0 and _active_view < 2:
					_switch_view(_active_view + 1, true)
				elif dx > 0 and _active_view > 0:
					_switch_view(_active_view - 1, true)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_switch_view(1 if _active_view == 3 else _active_view, true)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_switch_view(3, true)

func _try_pick_3d(screen_pos: Vector2) -> void:
	if _is_busy:
		return
	var from := camera.project_ray_origin(screen_pos)
	var to := from + camera.project_ray_normal(screen_pos) * 25.0
	var query := PhysicsRayQueryParameters3D.create(from, to)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		if _selected_board_unit != null:
			_selected_board_unit.set_selected(false)
			_selected_board_unit = null
		inspect_panel.visible = false
		return

	var collider = hit.get("collider")
	if collider and collider.has_meta("slot_info"):
		var sinfo: Dictionary = collider.get_meta("slot_info")
		_on_slot_tapped(int(sinfo["lane"]), int(sinfo["side"]), int(sinfo["slot"]))
		return

	if collider and collider.has_meta("card_node"):
		var picked: CardUnit3D = collider.get_meta("card_node")
		if engine.state["phase"] == "deployment" and not picked.is_enemy and not _selected_deploy_hero.is_empty():
			_on_slot_tapped(picked.lane_index, 1, picked.slot_index)
			return
		if engine.state["phase"] == "action" and int(engine.state["turn"]) == 1 and not _selected_hand_uid.is_empty():
			var sel_card := _get_selected_hand_card_dict()
			if str(sel_card.get("type", "")) == "Spell":
				var spec := engine.get_spell_spec(str(sel_card["name"]))
				if spec.has("target"):
					var cast_lane := _active_view if _active_view < 3 else picked.lane_index
					var tgt_dict := {"lane": picked.lane_index, "side": 0 if picked.is_enemy else 1, "slot": picked.slot_index}
					if _pvp_active:
						var sent_u: String = _selected_hand_uid
						_selected_hand_uid = ""
						inspect_panel.visible = false
						_pvp_send_action("play", {"uid": sent_u, "lane": cast_lane, "target": tgt_dict})
						return
					var res := engine.play_card(1, _selected_hand_uid, cast_lane, tgt_dict)
					if res.get("ok", false):
						_match_cards_played += 1
						_selected_hand_uid = ""
						inspect_panel.visible = false
						_dismiss_opp_card_reveal()
						_play_sfx(_sfx_drop)
						await _animate_action_events(res.get("events", []))
						_sync_all()
						if engine.state["phase"] == "action" and int(engine.state["turn"]) == 0:
							_run_bot_loop()
						return
					else:
						engine.state["message"] = str(res.get("reason", ""))
						_sync_hud_and_panels()
						return

		if _selected_board_unit != null and _selected_board_unit != picked:
			_selected_board_unit.set_selected(false)
		_selected_board_unit = picked
		picked.set_selected(true)
		_play_sfx(_sfx_pickup)
		_show_inspect_card_dict(picked.card_meta, picked.unit_data)

func _on_slot_tapped(lane: int, side: int, slot: int) -> void:
	if engine.state["phase"] == "deployment" and side == 1 and not _selected_deploy_hero.is_empty():
		if _pvp_active:
			_pvp_send_action("deploy", {"hero": _selected_deploy_hero, "lane": lane, "slot": slot})
			return
		var res := engine.deploy_player_hero(_selected_deploy_hero, lane, slot)
		if res.get("ok", false):
			_play_sfx(_sfx_drop)
			_sync_all()
			if engine.state["phase"] == "action" and int(engine.state["turn"]) == 0:
				_run_bot_loop()
		else:
			engine.state["message"] = str(res.get("reason", ""))
			_sync_hud_and_panels()
	elif engine.state["phase"] == "action" and int(engine.state["turn"]) == 1 and side == 1 and not _selected_hand_uid.is_empty():
		var cast_lane := _active_view if _active_view < 3 else lane
		if _pvp_active:
			var sent_u: String = _selected_hand_uid
			_selected_hand_uid = ""
			inspect_panel.visible = false
			_pvp_send_action("play", {"uid": sent_u, "lane": cast_lane, "target": {"lane": lane, "side": 1, "slot": slot}})
			return
		var res := engine.play_card(1, _selected_hand_uid, cast_lane, {"lane": lane, "side": 1, "slot": slot})
		if res.get("ok", false):
			_match_cards_played += 1
			_selected_hand_uid = ""
			inspect_panel.visible = false
			_dismiss_opp_card_reveal()
			_play_sfx(_sfx_drop)
			await _animate_action_events(res.get("events", []))
			_sync_all()
			if engine.state["phase"] == "action" and int(engine.state["turn"]) == 0:
				_run_bot_loop()
		else:
			engine.state["message"] = str(res.get("reason", ""))
			_sync_hud_and_panels()

# --- Online Quickmatch, Beta Telemetry & Feedback ---

var _telemetry_inflight: int = 0
var _fb_sending: bool = false

func _begin_match_telemetry(mode_str: String, diff_str: String, node_title: String, boss_str: String) -> void:
	_match_id_str = "%d-%d" % [Time.get_unix_time_from_system(), _ui_rng.randi_range(1000, 9999)]
	_match_started_msec = Time.get_ticks_msec()
	_match_in_progress = true
	_match_shop_buys = []
	_match_cards_played = 0
	_match_node_title = node_title
	if _in_run_battle and not _use_custom_deck:
		_match_deck_source = "Retkipakka"
	elif _use_custom_deck:
		_match_deck_source = "Oma pakka #%d" % (_db_slot + 1)
	else:
		_match_deck_source = "Satunnaispakka"
	var p1: Dictionary = engine.state["players"][1]
	var counts := {}
	for arr_name in ["deck", "hand"]:
		for item in p1.get(arr_name, []):
			var nm := str((item as Dictionary).get("name", "")) if item is Dictionary else str(item)
			if not nm.is_empty():
				counts[nm] = int(counts.get(nm, 0)) + 1
	_match_deck_counts = counts
	var heroes_arr: Array = p1.get("heroNames", _selected_hero_names())
	var h_lvls := meta.all_hero_levels_map(_selected_hero_names()) if meta != null else {}
	_track_event("match_start", {
		"matchId": _match_id_str,
		"mode": mode_str,
		"difficulty": diff_str,
		"nodeTitle": node_title,
		"boss": boss_str,
		"deckSource": _match_deck_source,
		"deckCounts": _match_deck_counts,
		"heroes": heroes_arr,
		"heroLevels": h_lvls,
		"relics": engine.state.get("playerRelics", [])
	})

func _track_event(event_name: String, data: Dictionary = {}) -> void:
	if DisplayServer.get_name() == "headless" and not OS.get_cmdline_user_args().has("--track-test"):
		return
	var ba: Dictionary = preload("res://scripts/BootLoader.gd").get_beta_auth()
	if ba.is_empty() or _telemetry_inflight >= 6:
		return
	var url := _get_server_base_url().rstrip("/") + "/api/event"
	var hdrs := PackedStringArray([
		"Content-Type: application/json",
		"X-Beta-Code: %s" % str(ba.get("code", "")),
		"X-Device-Id: %s" % str(ba.get("deviceId", "")),
		"X-Beta-Token: %s" % str(ba.get("token", ""))
	])
	var http := HTTPRequest.new()
	http.timeout = 6.0
	add_child(http)
	_telemetry_inflight += 1
	http.request_completed.connect(func(_res: int, _code: int, _hdrs: PackedStringArray, _body: PackedByteArray):
		_telemetry_inflight = maxi(0, _telemetry_inflight - 1)
		http.queue_free()
	)
	var payload := JSON.stringify({"event": event_name, "data": data})
	var err := http.request(url, hdrs, HTTPClient.METHOD_POST, payload)
	if err != OK:
		_telemetry_inflight = maxi(0, _telemetry_inflight - 1)
		http.queue_free()

func _current_context_dict() -> Dictionary:
	var screen := "Taistelu"
	if setup_panel.visible:
		screen = "Päävalikko"
	elif deck_builder_panel.visible:
		screen = "Pakanrakennin"
	elif run_map_panel.visible:
		screen = "Seikkailukartta"
	elif reward_panel.visible:
		screen = "Palkinto/Krouvi"
	elif end_panel.visible:
		screen = "Ottelun loppu"
	elif str(engine.state.get("phase", "")) == "shop":
		screen = "Kauppa"
	var vp_sz := get_viewport().get_visible_rect().size if get_viewport() != null else Vector2.ZERO
	return {
		"version": APP_VERSION,
		"screen": screen,
		"mode": "pvp" if _pvp_active else _game_mode,
		"difficulty": _selected_difficulty,
		"round": int(engine.state.get("round", 0)),
		"heroes": _selected_hero_names(),
		"viewport": "%dx%d" % [int(vp_sz.x), int(vp_sz.y)]
	}

func _open_feedback_panel() -> void:
	var ctx := _current_context_dict()
	fb_status_lbl.text = ""
	fb_send_btn.disabled = false
	fb_ctx_lbl.text = "Mukana: %s · %s · %s · KR %d · %s" % [
		str(ctx["version"]), str(ctx["screen"]), str(ctx["difficulty"]), int(ctx["round"]), str(ctx["viewport"])
	]
	feedback_panel.visible = true
	_sync_hud_and_panels()
	fb_text_edit.grab_focus()

func _on_send_feedback_pressed() -> void:
	if _fb_sending:
		return
	var msg_txt := fb_text_edit.text.strip_edges()
	var rating := "up" if fb_up_btn.button_pressed else "down"
	if msg_txt.is_empty() and fb_up_btn.button_pressed:
		fb_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.45))
		fb_status_lbl.text = "Kirjoita lyhyt viesti tai valitse 👎 jos jokin meni pieleen."
		return
	var cat := "Yleinen"
	if fb_cat_bug_btn.button_pressed:
		cat = "Bugi"
	elif fb_cat_bal_btn.button_pressed:
		cat = "Tasapaino"
	elif fb_cat_ui_btn.button_pressed:
		cat = "UI"
	var ba: Dictionary = preload("res://scripts/BootLoader.gd").get_beta_auth()
	if ba.is_empty():
		fb_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.56, 0.56))
		fb_status_lbl.text = "Palaute vaatii aktivoidun beta-koodin."
		return

	_fb_sending = true
	fb_send_btn.disabled = true
	fb_status_lbl.add_theme_color_override("font_color", Color(0.84, 0.92, 1.0))
	fb_status_lbl.text = "Lähetetään palautetta..."

	var url := _get_server_base_url().rstrip("/") + "/api/feedback"
	var hdrs := PackedStringArray([
		"Content-Type: application/json",
		"X-Beta-Code: %s" % str(ba.get("code", "")),
		"X-Device-Id: %s" % str(ba.get("deviceId", "")),
		"X-Beta-Token: %s" % str(ba.get("token", ""))
	])
	var http := HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	http.request_completed.connect(func(res: int, code: int, _hdrs: PackedStringArray, _body: PackedByteArray):
		http.queue_free()
		_fb_sending = false
		fb_send_btn.disabled = false
		if res == HTTPRequest.RESULT_SUCCESS and code == 200:
			fb_status_lbl.add_theme_color_override("font_color", Color(0.54, 0.96, 0.68))
			fb_status_lbl.text = "Kiitos! Palaute lähetetty palvelimelle."
			fb_text_edit.text = ""
			get_tree().create_timer(0.85).timeout.connect(func():
				if is_instance_valid(feedback_panel):
					feedback_panel.visible = false
					_sync_hud_and_panels()
			)
		else:
			fb_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.56, 0.56))
			fb_status_lbl.text = "Lähetys epäonnistui (%d). Yritä kohta uudelleen." % code
	)
	var body := JSON.stringify({"rating": rating, "category": cat, "message": msg_txt, "context": _current_context_dict()})
	var err := http.request(url, hdrs, HTTPClient.METHOD_POST, body)
	if err != OK:
		http.queue_free()
		_fb_sending = false
		fb_send_btn.disabled = false
		fb_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.56, 0.56))
		fb_status_lbl.text = "Yhteysvirhe (%d)." % err

func _get_server_base_url() -> String:
	var boot_script := preload("res://scripts/BootLoader.gd")
	return boot_script.load_server_url_static()

func _get_saved_player_name() -> String:
	if FileAccess.file_exists("user://player_name.txt"):
		var f := FileAccess.open("user://player_name.txt", FileAccess.READ)
		if f != null:
			var t := f.get_as_text().strip_edges()
			if not t.is_empty():
				return t
	return "Pelaaja"

func _to_ws_url(base_url: String) -> String:
	var u := base_url.strip_edges().rstrip("/")
	if u.begins_with("https://"):
		u = "wss://" + u.substr(8)
	elif u.begins_with("http://"):
		u = "ws://" + u.substr(7)
	elif not u.begins_with("ws://") and not u.begins_with("wss://"):
		u = "ws://" + u
	if not u.ends_with("/ws"):
		u += "/ws"
	return u

func _open_quickmatch_panel(auto_queue: bool) -> void:
	server_url_edit.text = _get_server_base_url()
	player_name_edit.text = _get_saved_player_name()
	_pvp_auto_queue = auto_queue
	_pvp_queued = false
	quickmatch_panel.visible = true
	queue_action_btn.text = "Peruuta jonotus" if _pvp_queued else "Hae Quickmatch-vastustaja"
	_pvp_connect()

func _on_save_server_url_pressed() -> void:
	var new_url := server_url_edit.text.strip_edges().rstrip("/")
	if new_url.is_empty():
		return
	var f := FileAccess.open("user://server_url.txt", FileAccess.WRITE)
	if f != null:
		f.store_string(new_url)
		f.close()
	var nm := player_name_edit.text.strip_edges()
	if not nm.is_empty():
		var fn := FileAccess.open("user://player_name.txt", FileAccess.WRITE)
		if fn != null:
			fn.store_string(nm.substr(0, 24))
			fn.close()
	_pvp_auto_queue = false
	_pvp_connect()

func _on_queue_action_pressed() -> void:
	var nm := player_name_edit.text.strip_edges()
	if not nm.is_empty():
		var fn := FileAccess.open("user://player_name.txt", FileAccess.WRITE)
		if fn != null:
			fn.store_string(nm.substr(0, 24))
			fn.close()
	if _pvp_queued:
		_pvp_queued = false
		_pvp_send_json({"t": "cancel_queue"})
		queue_action_btn.text = "Hae Quickmatch-vastustaja"
		qm_status_lbl.text = "Jonotus peruttu."
		return
	if _ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		_pvp_auto_queue = true
		_pvp_connect()
		return
	_send_queue_request()

func _send_queue_request() -> void:
	var heroes: Array[String] = _selected_hero_names()
	var deck_arr: Array = []
	if _use_custom_deck and meta != null:
		deck_arr = meta.build_full_deck_for_heroes(engine, heroes, meta.get_saved_deck_cards(_db_slot), _ui_rng)
	_pvp_queued = true
	_pvp_queue_elapsed = 0.0
	queue_action_btn.text = "Peruuta jonotus"
	var d_fi := str(DIFFICULTY_LABELS.get(_selected_difficulty, "Normaali"))
	_pvp_queue_base_txt = "Etsitään %s-vastustajaa jonosta" % d_fi
	qm_status_lbl.text = _pvp_queue_base_txt + "..."
	_pvp_send_json({
		"t": "queue",
		"name": player_name_edit.text.strip_edges(),
		"difficulty": _selected_difficulty,
		"heroes": heroes,
		"deck": deck_arr
	})

func _on_close_qm_pressed() -> void:
	if _pvp_queued:
		_pvp_send_json({"t": "cancel_queue"})
		_pvp_queued = false
	_pvp_queue_elapsed = 0.0
	_pvp_auto_queue = false
	if not _pvp_active and _ws.get_ready_state() != WebSocketPeer.STATE_CLOSED:
		_ws.close()
	_pvp_connecting = false
	quickmatch_panel.visible = false

func _pvp_connect() -> void:
	if _ws.get_ready_state() != WebSocketPeer.STATE_CLOSED:
		_ws.close()
	_ws = WebSocketPeer.new()
	var ws_url := _to_ws_url(server_url_edit.text if quickmatch_panel.visible else _get_server_base_url())
	if quickmatch_panel.visible:
		qm_status_lbl.text = "Yhdistetään: " + ws_url
	var err := _ws.connect_to_url(ws_url)
	if err != OK:
		_pvp_connecting = false
		if quickmatch_panel.visible:
			qm_status_lbl.text = "Yhteys epäonnistui (%d). Tarkista osoite tai VPN." % err
	else:
		_pvp_connecting = true

func _pvp_send_json(d: Dictionary) -> void:
	if _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_ws.send_text(JSON.stringify(d))

func _pvp_send_action(act: String, payload: Dictionary = {}) -> void:
	if not _pvp_active:
		return
	_pvp_send_json({"t": "action", "act": act, "payload": payload})

func _leave_pvp_match() -> void:
	if _pvp_active:
		_pvp_send_json({"t": "leave_room"})
	_pvp_active = false
	_pvp_queued = false
	_pvp_auto_queue = false
	_pvp_reconnecting = false
	_pvp_reconnect_elapsed = 0.0
	_pvp_reconnect_retry_t = 0.0
	_pvp_queue_elapsed = 0.0
	_pvp_opp_name = ""
	_pvp_pending_syncs.clear()
	_pvp_animating = false
	if _ws.get_ready_state() != WebSocketPeer.STATE_CLOSED:
		_ws.close()
	_pvp_connecting = false

func _process(delta: float) -> void:
	if _pvp_queued and quickmatch_panel.visible:
		var prev_s := int(_pvp_queue_elapsed)
		_pvp_queue_elapsed += delta
		if int(_pvp_queue_elapsed) != prev_s and not _pvp_queue_base_txt.is_empty():
			qm_status_lbl.text = "%s · %d s" % [_pvp_queue_base_txt, int(_pvp_queue_elapsed)]

	var st := _ws.get_ready_state()
	if st == WebSocketPeer.STATE_CLOSED:
		if _pvp_active and str(engine.state.get("phase", "")) != "finished":
			if not _pvp_reconnecting:
				_pvp_reconnecting = true
				_pvp_reconnect_elapsed = 0.0
				_pvp_reconnect_retry_t = 0.35
				_pvp_connecting = false
				engine.state["message"] = "Yhteys pätkii — yhdistetään uudelleen..."
				_sync_hud_and_panels()
			_pvp_reconnect_elapsed += delta
			_pvp_reconnect_retry_t -= delta
			if _pvp_reconnect_elapsed >= 62.0:
				_pvp_reconnecting = false
				_pvp_active = false
				engine.state["message"] = "Yhteys pelipalvelimeen katkesi."
				_sync_hud_and_panels()
			elif _pvp_reconnect_retry_t <= 0.0 and not _pvp_connecting:
				_pvp_reconnect_retry_t = 2.0
				_pvp_connect()
		elif _pvp_connecting:
			_pvp_connecting = false
			if quickmatch_panel.visible:
				qm_status_lbl.text = "Palvelimeen ei saatu yhteyttä."
		return

	_ws.poll()
	st = _ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN:
		if _pvp_connecting:
			_pvp_connecting = false
			var ba: Dictionary = preload("res://scripts/BootLoader.gd").get_beta_auth()
			_pvp_send_json({
				"t": "hello",
				"name": _get_saved_player_name(),
				"ver": 1,
				"betaCode": str(ba.get("code", "")),
				"deviceId": str(ba.get("deviceId", "")),
				"betaToken": str(ba.get("token", ""))
			})
		while _ws.get_available_packet_count() > 0:
			var raw := _ws.get_packet().get_string_from_utf8()
			var msg = JSON.parse_string(raw)
			if msg is Dictionary:
				_handle_pvp_msg(msg)

func _handle_pvp_msg(msg: Dictionary) -> void:
	var t: String = str(msg.get("t", ""))
	if t == "auth_error":
		_pvp_queued = false
		_pvp_auto_queue = false
		_pvp_connecting = false
		_pvp_reconnecting = false
		_track_event("pvp_error", {"reason": str(msg.get("reason", "auth_error"))})
		if quickmatch_panel.visible:
			qm_status_lbl.text = str(msg.get("reason", "Beta-tunnistus epäonnistui."))
	elif t == "welcome" or t == "pong":
		var online_c: int = int(msg.get("online", 1))
		var q_c: int = int(msg.get("queued", 0))
		if _pvp_reconnecting:
			_pvp_reconnecting = false
			_pvp_active = false
			engine.state["message"] = "Ottelu ehti päättyä katkon aikana."
			_sync_hud_and_panels()
		if quickmatch_panel.visible and not _pvp_queued:
			qm_status_lbl.text = "Yhdistetty palvelimeen! Pelaajia paikalla: %d · Jonossa: %d" % [online_c, q_c]
		if _pvp_auto_queue:
			_pvp_auto_queue = false
			_send_queue_request()
	elif t == "queued":
		var q_diff_fi := str(DIFFICULTY_LABELS.get(str(msg.get("difficulty", _selected_difficulty)), "Normaali"))
		var same_q := int(msg.get("sameDiffQueued", msg.get("pos", 1)))
		_pvp_queue_base_txt = "Jonossa (%s · %d samalla tasolla · Paikalla: %d)" % [q_diff_fi, same_q, int(msg.get("online", 1))]
		qm_status_lbl.text = "%s · %d s" % [_pvp_queue_base_txt, int(_pvp_queue_elapsed)]
	elif t == "match_found" or t == "match_rejoined":
		var was_rejoin := (t == "match_rejoined")
		_pvp_queued = false
		_pvp_queue_elapsed = 0.0
		_pvp_reconnecting = false
		_pvp_reconnect_elapsed = 0.0
		_pvp_active = true
		_tutorial_active = false
		_in_run_battle = false
		_pvp_opp_name = str(msg.get("oppName", "Vastustaja"))
		_end_handled_for_round = false
		_end_screen_dismissed = false
		_last_xp_summary = ""
		_selected_hand_uid = ""
		_selected_deploy_hero = ""
		_selected_board_unit = null
		_pvp_pending_syncs.clear()
		_pvp_animating = false
		_is_busy = false
		quickmatch_panel.visible = false
		setup_panel.visible = false
		run_map_panel.visible = false
		reward_panel.visible = false
		deck_view_panel.visible = false
		deck_builder_panel.visible = false
		inspect_panel.visible = false
		end_panel.visible = false
		engine.state = msg.get("state", {})
		if was_rejoin:
			engine.state["message"] = "Yhteys palautettu! Ottelu jatkuu."
			_sync_all()
		else:
			var matched_diff := str(msg.get("difficulty", engine.state.get("difficulty", _selected_difficulty)))
			_begin_match_telemetry("pvp", matched_diff, "PvP Quickmatch", "")
			_play_sfx(_sfx_zoom_in)
			_switch_view(1, false)
			_sync_all()
	elif t == "opp_reconnecting":
		if _pvp_active:
			var sec_left := int(msg.get("seconds", 60))
			engine.state["message"] = "Vastustajan yhteys katkesi — odotetaan (%d s)..." % sec_left
			_sync_hud_and_panels()
	elif t == "opp_reconnected":
		if _pvp_active:
			engine.state["message"] = "Vastustaja palasi otteluun!"
			_sync_hud_and_panels()
	elif t == "state_sync":
		_pvp_pending_syncs.append(msg)
		_process_next_pvp_sync()
	elif t == "action_rejected":
		engine.state["message"] = str(msg.get("reason", "Toiminto hylätty."))
		_sync_hud_and_panels()
	elif t == "opp_left":
		if _pvp_active:
			engine.state["message"] = str(msg.get("reason", "Vastustaja poistui."))
			engine.state["winner"] = 1
			engine.state["phase"] = "finished"
			_sync_all()

func _process_next_pvp_sync() -> void:
	if _pvp_animating or _is_busy or _pvp_pending_syncs.is_empty():
		return
	_pvp_animating = true
	while not _pvp_pending_syncs.is_empty():
		var msg: Dictionary = _pvp_pending_syncs.pop_front()
		var evs: Array = msg.get("events", [])
		if bool(msg.get("combatStarted", false)):
			await _play_combat_sequence(evs)
			engine.state = msg.get("state", {})
			_sync_all()
		else:
			engine.state = msg.get("state", {})
			_sync_all()
			if not evs.is_empty():
				_is_busy = true
				_sync_hud_and_panels()
				await _animate_action_events(evs)
				_is_busy = false
				_sync_all()
	_pvp_animating = false

func _beta_headers_json() -> PackedStringArray:
	var ba: Dictionary = preload("res://scripts/BootLoader.gd").get_beta_auth()
	if ba.is_empty():
		return PackedStringArray()
	return PackedStringArray([
		"Content-Type: application/json",
		"X-Beta-Code: %s" % str(ba.get("code", "")),
		"X-Device-Id: %s" % str(ba.get("deviceId", "")),
		"X-Beta-Token: %s" % str(ba.get("token", ""))
	])

func _anim_delay(base_sec: float) -> float:
	return base_sec * (0.55 if _fast_combat else 1.0)

func _load_user_settings() -> void:
	_is_muted = true
	_music_muted = false
	_fast_combat = false
	_lang = "fi" if OS.get_locale_language().to_lower().begins_with("fi") else "en"
	if not FileAccess.file_exists("user://settings.json"):
		return
	var f := FileAccess.open("user://settings.json", FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		_is_muted = bool(parsed.get("muted", true))
		_music_muted = bool(parsed.get("musicMuted", false))
		_fast_combat = bool(parsed.get("fastCombat", false))
		var sl := str(parsed.get("lang", "")).to_lower()
		_lang = sl if (sl == "fi" or sl == "en") else "fi"

func _save_user_settings() -> void:
	var f := FileAccess.open("user://settings.json", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({
			"muted": _is_muted,
			"musicMuted": _music_muted,
			"fastCombat": _fast_combat,
			"lang": _lang
		}))
		f.close()

func _has_custom_player_name() -> bool:
	return FileAccess.file_exists("user://player_name.txt") and _get_saved_player_name() != "Pelaaja"

func _save_player_name_local(nm: String) -> void:
	var clean := nm.strip_edges().substr(0, 24)
	if clean.is_empty():
		return
	var fn := FileAccess.open("user://player_name.txt", FileAccess.WRITE)
	if fn != null:
		fn.store_string(clean)
		fn.close()
	if player_name_edit != null:
		player_name_edit.text = clean
	if _settings_name_edit != null:
		_settings_name_edit.text = clean

func _on_meta_saved() -> void:
	_sync_cloud_save_push()

func _sync_cloud_save_pull() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var hdrs := _beta_headers_json()
	if hdrs.is_empty() or meta == null:
		return
	var url := _get_server_base_url().rstrip("/") + "/api/save"
	var http := HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	http.request_completed.connect(func(res: int, code: int, _hdrs: PackedStringArray, body: PackedByteArray):
		http.queue_free()
		if res != HTTPRequest.RESULT_SUCCESS or code != 200:
			_cloud_sync_label = "Pilvi: offline"
			_refresh_settings_labels()
			return
		var parsed = JSON.parse_string(body.get_string_from_utf8())
		if not (parsed is Dictionary) or not bool(parsed.get("ok", false)):
			return
		var has_save := bool(parsed.get("hasSave", false))
		var cloud: Dictionary = parsed.get("save", {}) if parsed.get("save") is Dictionary else {}
		if has_save and not cloud.is_empty():
			var c_name := str(cloud.get("playerName", "")).strip_edges()
			if not c_name.is_empty() and c_name != "Pelaaja" and not _has_custom_player_name():
				_save_player_name_local(c_name)
				if _nickname_prompt_panel != null and _nickname_prompt_panel.visible:
					_nickname_prompt_panel.visible = false
					_maybe_show_tutorial_prompt()
			if meta.should_accept_cloud(cloud):
				meta.apply_save_dict(cloud)
				meta.save_to_disk(false)
				if _tutorial_prompt_panel != null and meta.tutorial_done:
					_tutorial_prompt_panel.visible = false
				_rebuild_setup_ui()
				_sync_all()
			elif meta.updated_ts > int(cloud.get("updatedTs", 0)):
				_sync_cloud_save_push()
			_cloud_sync_label = "Pilvi synkattu"
			_refresh_settings_labels()
		else:
			_sync_cloud_save_push()
	)
	if http.request(url, hdrs, HTTPClient.METHOD_GET) != OK:
		http.queue_free()

func _sync_cloud_save_push() -> void:
	if DisplayServer.get_name() == "headless" or meta == null:
		return
	var hdrs := _beta_headers_json()
	if hdrs.is_empty():
		return
	if _cloud_push_inflight:
		_cloud_push_dirty = true
		return
	_cloud_push_inflight = true
	_cloud_push_dirty = false
	var url := _get_server_base_url().rstrip("/") + "/api/save"
	var http := HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	http.request_completed.connect(func(res: int, code: int, _hdrs: PackedStringArray, body: PackedByteArray):
		http.queue_free()
		_cloud_push_inflight = false
		if res == HTTPRequest.RESULT_SUCCESS and code == 200:
			var parsed = JSON.parse_string(body.get_string_from_utf8())
			if parsed is Dictionary and bool(parsed.get("conflict", false)) and parsed.get("save") is Dictionary:
				meta.apply_save_dict(parsed["save"])
				meta.save_to_disk(false)
				_rebuild_setup_ui()
				_sync_all()
			_cloud_sync_label = "Pilvi synkattu"
			_refresh_settings_labels()
		if _cloud_push_dirty:
			_sync_cloud_save_push()
	)
	var body_str := JSON.stringify({
		"playerName": _get_saved_player_name(),
		"save": meta.to_save_dict()
	})
	if http.request(url, hdrs, HTTPClient.METHOD_POST, body_str) != OK:
		http.queue_free()
		_cloud_push_inflight = false

func _build_extra_overlays() -> void:
	var hud := get_node_or_null("MobileHud")
	if hud == null:
		return

	_build_video_backdrops()

	# Leaderboard modal (clean rankings only)
	_leaderboard_panel = PanelContainer.new()
	_leaderboard_panel.name = "LeaderboardPanel"
	_leaderboard_panel.visible = false
	_leaderboard_panel.anchors_preset = Control.PRESET_FULL_RECT
	_leaderboard_panel.anchor_right = 1.0
	_leaderboard_panel.anchor_bottom = 1.0
	_leaderboard_panel.offset_left = 14.0
	_leaderboard_panel.offset_top = 42.0
	_leaderboard_panel.offset_right = -14.0
	_leaderboard_panel.offset_bottom = -28.0
	_leaderboard_panel.add_theme_stylebox_override("panel", _make_styled_btn_box(Color(0.06, 0.09, 0.14, 0.98), Color(0.78, 0.62, 0.33, 0.95), 2, 14, 14, 14))
	hud.add_child(_leaderboard_panel)

	var lb_vb := VBoxContainer.new()
	lb_vb.add_theme_constant_override("separation", 10)
	_leaderboard_panel.add_child(lb_vb)

	var lb_hdr := HBoxContainer.new()
	lb_vb.add_child(lb_hdr)
	_lb_title_lbl = Label.new()
	_lb_title_lbl.text = "🏆 Beta-tulostaulukko"
	_lb_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lb_title_lbl.add_theme_color_override("font_color", Color(0.96, 0.84, 0.54))
	_lb_title_lbl.add_theme_font_size_override("font_size", 20)
	lb_hdr.add_child(_lb_title_lbl)
	_lb_close_btn = Button.new()
	_lb_close_btn.text = "Sulje"
	_lb_close_btn.custom_minimum_size = Vector2(90, 44)
	_style_button(_lb_close_btn, Color(0.24, 0.16, 0.18, 1.0), Color(0.72, 0.40, 0.42, 0.9), Color(1.0, 0.92, 0.92), 11, 15, 8, 14)
	_lb_close_btn.pressed.connect(func():
		_leaderboard_panel.visible = false
		_sync_hud_and_panels()
	)
	lb_hdr.add_child(_lb_close_btn)

	var lb_tabs := HBoxContainer.new()
	lb_tabs.add_theme_constant_override("separation", 8)
	lb_vb.add_child(lb_tabs)
	var lb_tab_bg := Color(0.11, 0.16, 0.24, 0.96)
	var lb_tab_brd := Color(0.32, 0.43, 0.58, 0.78)
	_lb_tab_overall_btn = Button.new()
	_lb_tab_overall_btn.toggle_mode = true
	_lb_tab_overall_btn.button_pressed = true
	_lb_tab_overall_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lb_tab_overall_btn.custom_minimum_size = Vector2(0, 46)
	_style_button(_lb_tab_overall_btn, lb_tab_bg, lb_tab_brd, Color.WHITE, 11, 14, 8, 10)
	_lb_tab_overall_btn.pressed.connect(func():
		_lb_tab = "overall"
		_lb_tab_overall_btn.button_pressed = true
		if _lb_tab_daily_btn != null:
			_lb_tab_daily_btn.button_pressed = false
		_fetch_leaderboard()
	)
	lb_tabs.add_child(_lb_tab_overall_btn)

	_lb_tab_daily_btn = Button.new()
	_lb_tab_daily_btn.toggle_mode = true
	_lb_tab_daily_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lb_tab_daily_btn.custom_minimum_size = Vector2(0, 46)
	_style_button(_lb_tab_daily_btn, lb_tab_bg, lb_tab_brd, Color.WHITE, 11, 14, 8, 10)
	_lb_tab_daily_btn.pressed.connect(func():
		_lb_tab = "daily"
		_lb_tab_daily_btn.button_pressed = true
		if _lb_tab_overall_btn != null:
			_lb_tab_overall_btn.button_pressed = false
		_fetch_leaderboard()
	)
	lb_tabs.add_child(_lb_tab_daily_btn)

	_lb_status_lbl = Label.new()
	_lb_status_lbl.add_theme_color_override("font_color", Color(0.75, 0.86, 0.96))
	_lb_status_lbl.add_theme_font_size_override("font_size", 13)
	_lb_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lb_status_lbl.text = "Haetaan tuloksia..."
	lb_vb.add_child(_lb_status_lbl)

	var lb_scroll := ScrollContainer.new()
	lb_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lb_vb.add_child(lb_scroll)
	_lb_list_box = VBoxContainer.new()
	_lb_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lb_list_box.add_theme_constant_override("separation", 7)
	lb_scroll.add_child(_lb_list_box)

	_lb_refresh_btn = Button.new()
	_lb_refresh_btn.text = "Päivitä tulostaulukko"
	_lb_refresh_btn.custom_minimum_size = Vector2(0, 56)
	_style_button(_lb_refresh_btn, Color(0.14, 0.24, 0.36, 1.0), Color(0.45, 0.64, 0.88, 0.9), Color.WHITE, 13, 16, 11, 14)
	_lb_refresh_btn.pressed.connect(_fetch_leaderboard)
	lb_vb.add_child(_lb_refresh_btn)

	# Daily Challenge mode row inside SetupPanel right below ModeButtons
	var setup_vb := hud.get_node_or_null("SetupPanel/VBox")
	var hdr_row := hud.get_node_or_null("SetupPanel/VBox/HeaderRow")
	if hdr_row != null:
		_lang_setup_btn = Button.new()
		_lang_setup_btn.custom_minimum_size = Vector2(68, 36)
		_style_button(_lang_setup_btn, Color(0.12, 0.19, 0.29, 1.0), Color(0.48, 0.65, 0.88, 0.85), Color.WHITE, 10, 13, 6, 8)
		_lang_setup_btn.pressed.connect(func(): _set_language("en" if _lang == "fi" else "fi"))
		hdr_row.add_child(_lang_setup_btn)
		if setup_feedback_btn != null:
			hdr_row.move_child(_lang_setup_btn, setup_feedback_btn.get_index())

	if setup_vb != null and mode_buttons_row != null:
		var daily_row := HBoxContainer.new()
		daily_row.name = "DailyRow"
		daily_row.add_theme_constant_override("separation", 7)
		_daily_mode_btn = Button.new()
		_daily_mode_btn.toggle_mode = true
		if run10_btn != null and run10_btn.button_group != null:
			_daily_mode_btn.button_group = run10_btn.button_group
		_daily_mode_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_daily_mode_btn.custom_minimum_size = Vector2(0, 54)
		_style_button(_daily_mode_btn, Color(0.12, 0.18, 0.28, 0.98), Color(0.84, 0.66, 0.30, 0.90), Color(0.98, 0.94, 0.82), 13, 15, 10, 10)
		_daily_mode_btn.pressed.connect(_select_game_mode.bind("daily"))
		daily_row.add_child(_daily_mode_btn)

		_daily_lb_btn = Button.new()
		_daily_lb_btn.custom_minimum_size = Vector2(138, 54)
		_style_button(_daily_lb_btn, Color(0.14, 0.21, 0.32, 1.0), Color(0.45, 0.64, 0.88, 0.88), Color.WHITE, 13, 14, 10, 8)
		_daily_lb_btn.pressed.connect(func():
			_open_leaderboard_panel("daily")
		)
		daily_row.add_child(_daily_lb_btn)
		setup_vb.add_child(daily_row)
		setup_vb.move_child(daily_row, mode_buttons_row.get_index() + 1)

		var puzzle_row := HBoxContainer.new()
		puzzle_row.name = "PuzzleRow"
		puzzle_row.add_theme_constant_override("separation", 7)
		_puzzle_mode_btn = Button.new()
		_puzzle_mode_btn.toggle_mode = true
		if run10_btn != null and run10_btn.button_group != null:
			_puzzle_mode_btn.button_group = run10_btn.button_group
		_puzzle_mode_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_puzzle_mode_btn.custom_minimum_size = Vector2(0, 50)
		_style_button(_puzzle_mode_btn, Color(0.14, 0.16, 0.28, 0.98), Color(0.56, 0.52, 0.92, 0.90), Color(0.95, 0.94, 1.0), 13, 15, 10, 10)
		_puzzle_mode_btn.pressed.connect(_select_game_mode.bind("puzzle"))
		puzzle_row.add_child(_puzzle_mode_btn)

		_puzzle_pick_btn = Button.new()
		_puzzle_pick_btn.custom_minimum_size = Vector2(138, 50)
		_style_button(_puzzle_pick_btn, Color(0.16, 0.21, 0.34, 1.0), Color(0.52, 0.66, 0.94, 0.88), Color.WHITE, 13, 14, 10, 8)
		_puzzle_pick_btn.pressed.connect(_open_puzzle_panel)
		puzzle_row.add_child(_puzzle_pick_btn)
		setup_vb.add_child(puzzle_row)
		setup_vb.move_child(puzzle_row, daily_row.get_index() + 1)

	# Puzzles browser modal
	_puzzle_panel = PanelContainer.new()
	_puzzle_panel.name = "PuzzlePanel"
	_puzzle_panel.visible = false
	_puzzle_panel.anchors_preset = Control.PRESET_FULL_RECT
	_puzzle_panel.anchor_right = 1.0
	_puzzle_panel.anchor_bottom = 1.0
	_puzzle_panel.offset_left = 14.0
	_puzzle_panel.offset_top = 42.0
	_puzzle_panel.offset_right = -14.0
	_puzzle_panel.offset_bottom = -28.0
	_puzzle_panel.add_theme_stylebox_override("panel", _make_styled_btn_box(Color(0.06, 0.09, 0.14, 0.98), Color(0.56, 0.52, 0.92, 0.95), 2, 14, 14, 14))
	if _radiance_theme != null:
		_puzzle_panel.theme = _radiance_theme
	hud.add_child(_puzzle_panel)

	var pz_vb := VBoxContainer.new()
	pz_vb.add_theme_constant_override("separation", 10)
	_puzzle_panel.add_child(pz_vb)

	var pz_hdr := HBoxContainer.new()
	pz_vb.add_child(pz_hdr)
	_puzzle_title_lbl = Label.new()
	_puzzle_title_lbl.text = "🧩 Classic-haasteet (Puzzles)"
	_puzzle_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_puzzle_title_lbl.add_theme_color_override("font_color", Color(0.96, 0.84, 0.54))
	_puzzle_title_lbl.add_theme_font_size_override("font_size", 20)
	pz_hdr.add_child(_puzzle_title_lbl)
	_puzzle_close_btn = Button.new()
	_puzzle_close_btn.text = "Sulje"
	_puzzle_close_btn.custom_minimum_size = Vector2(90, 44)
	_style_button(_puzzle_close_btn, Color(0.24, 0.16, 0.18, 1.0), Color(0.72, 0.40, 0.42, 0.9), Color(1.0, 0.92, 0.92), 11, 15, 8, 14)
	_puzzle_close_btn.pressed.connect(func():
		_puzzle_panel.visible = false
		_sync_hud_and_panels()
	)
	pz_hdr.add_child(_puzzle_close_btn)

	_puzzle_prog_lbl = Label.new()
	_puzzle_prog_lbl.add_theme_color_override("font_color", Color(0.78, 0.88, 0.98))
	_puzzle_prog_lbl.add_theme_font_size_override("font_size", 13)
	pz_vb.add_child(_puzzle_prog_lbl)

	var pz_scroll := ScrollContainer.new()
	pz_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pz_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pz_vb.add_child(pz_scroll)
	_puzzle_list_box = VBoxContainer.new()
	_puzzle_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_puzzle_list_box.add_theme_constant_override("separation", 8)
	pz_scroll.add_child(_puzzle_list_box)

	# 1-tap quick feedback bar right inside EndPanel/VBox
	var end_vb := hud.get_node_or_null("EndPanel/VBox")
	if end_vb != null:
		_end_qfb_status_lbl = Label.new()
		_end_qfb_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_end_qfb_status_lbl.add_theme_color_override("font_color", Color(0.76, 0.92, 0.84))
		_end_qfb_status_lbl.add_theme_font_size_override("font_size", 13)
		_end_qfb_row = HBoxContainer.new()
		_end_qfb_row.add_theme_constant_override("separation", 8)
		_end_qfb_up_btn = Button.new()
		_end_qfb_up_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_end_qfb_up_btn.custom_minimum_size = Vector2(0, 48)
		_style_button(_end_qfb_up_btn, Color(0.13, 0.36, 0.23, 1.0), Color(0.40, 0.86, 0.56, 0.95), Color.WHITE, 12, 15, 8, 10)
		_end_qfb_up_btn.pressed.connect(func(): _send_quick_end_feedback("up"))
		_end_qfb_row.add_child(_end_qfb_up_btn)

		_end_qfb_down_btn = Button.new()
		_end_qfb_down_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_end_qfb_down_btn.custom_minimum_size = Vector2(0, 48)
		_style_button(_end_qfb_down_btn, Color(0.32, 0.15, 0.18, 1.0), Color(0.84, 0.44, 0.44, 0.95), Color.WHITE, 12, 15, 8, 10)
		_end_qfb_down_btn.pressed.connect(func(): _send_quick_end_feedback("down"))
		_end_qfb_row.add_child(_end_qfb_down_btn)

		end_vb.add_child(_end_qfb_row)
		end_vb.add_child(_end_qfb_status_lbl)
		if end_feedback_btn != null:
			var fb_idx := end_feedback_btn.get_index()
			end_vb.move_child(_end_qfb_row, fb_idx)
			end_vb.move_child(_end_qfb_status_lbl, fb_idx + 1)

	# Settings modal
	_settings_panel = PanelContainer.new()
	_settings_panel.name = "SettingsPanel"
	_settings_panel.visible = false
	_settings_panel.anchors_preset = Control.PRESET_FULL_RECT
	_settings_panel.anchor_right = 1.0
	_settings_panel.anchor_bottom = 1.0
	_settings_panel.offset_left = 14.0
	_settings_panel.offset_top = 42.0
	_settings_panel.offset_right = -14.0
	_settings_panel.offset_bottom = -28.0
	_settings_panel.add_theme_stylebox_override("panel", _make_styled_btn_box(Color(0.06, 0.09, 0.14, 0.98), Color(0.45, 0.58, 0.78, 0.95), 2, 14, 16, 14))
	hud.add_child(_settings_panel)

	var set_vb := VBoxContainer.new()
	set_vb.add_theme_constant_override("separation", 12)
	_settings_panel.add_child(set_vb)

	var set_hdr := HBoxContainer.new()
	set_vb.add_child(set_hdr)
	_settings_title_lbl = Label.new()
	_settings_title_lbl.text = "⚙ Asetukset"
	_settings_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_title_lbl.add_theme_color_override("font_color", Color(0.96, 0.84, 0.54))
	_settings_title_lbl.add_theme_font_size_override("font_size", 21)
	set_hdr.add_child(_settings_title_lbl)
	_settings_close_btn = Button.new()
	_settings_close_btn.text = "Sulje"
	_settings_close_btn.custom_minimum_size = Vector2(90, 44)
	_style_button(_settings_close_btn, Color(0.24, 0.16, 0.18, 1.0), Color(0.72, 0.40, 0.42, 0.9), Color(1.0, 0.92, 0.92), 11, 15, 8, 14)
	_settings_close_btn.pressed.connect(func():
		_settings_panel.visible = false
		_sync_hud_and_panels()
	)
	set_hdr.add_child(_settings_close_btn)

	var set_scroll := ScrollContainer.new()
	set_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	set_vb.add_child(set_scroll)
	var set_list := VBoxContainer.new()
	set_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	set_list.add_theme_constant_override("separation", 14)
	set_scroll.add_child(set_list)

	# 1. Nickname
	_settings_nm_hdr = Label.new()
	_settings_nm_hdr.text = "Pelaajan nimimerkki (näkyy PvP:ssä ja tulostaulukossa)"
	_settings_nm_hdr.add_theme_color_override("font_color", Color(0.94, 0.82, 0.52))
	_settings_nm_hdr.add_theme_font_size_override("font_size", 14)
	_settings_nm_hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	set_list.add_child(_settings_nm_hdr)

	var set_nm_row := HBoxContainer.new()
	set_nm_row.add_theme_constant_override("separation", 8)
	set_list.add_child(set_nm_row)
	_settings_name_edit = LineEdit.new()
	_settings_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_name_edit.custom_minimum_size = Vector2(0, 48)
	_settings_name_edit.max_length = 24
	_settings_name_edit.placeholder_text = "Kirjoita nimimerkki..."
	_settings_name_edit.add_theme_font_size_override("font_size", 16)
	set_nm_row.add_child(_settings_name_edit)
	_settings_nm_save_btn = Button.new()
	_settings_nm_save_btn.text = "Tallenna"
	_settings_nm_save_btn.custom_minimum_size = Vector2(110, 48)
	_style_button(_settings_nm_save_btn, Color(0.13, 0.44, 0.26, 1.0), Color(0.38, 0.88, 0.56, 1.0), Color.WHITE, 12, 15, 10, 12)
	_settings_nm_save_btn.pressed.connect(func():
		var chosen := _settings_name_edit.text.strip_edges()
		if chosen.is_empty():
			return
		_save_player_name_local(chosen)
		_track_event("profile_name", {"playerName": _get_saved_player_name()})
		_sync_cloud_save_push()
		if _settings_cloud_lbl != null:
			_settings_cloud_lbl.text = _t("Nimimerkki '%s' tallennettu & synkattu!", "Nickname '%s' saved & synced!") % _get_saved_player_name()
	)
	set_nm_row.add_child(_settings_nm_save_btn)

	# 2. Language, Audio & Battle Speed
	_settings_av_hdr = Label.new()
	_settings_av_hdr.text = "Kieli, äänet & pelinopeus"
	_settings_av_hdr.add_theme_color_override("font_color", Color(0.94, 0.82, 0.52))
	_settings_av_hdr.add_theme_font_size_override("font_size", 14)
	set_list.add_child(_settings_av_hdr)

	_settings_lang_btn = Button.new()
	_settings_lang_btn.custom_minimum_size = Vector2(0, 56)
	_style_button(_settings_lang_btn, Color(0.12, 0.19, 0.29, 0.98), Color(0.48, 0.68, 0.90, 0.90), Color.WHITE, 13, 16, 11, 12)
	_settings_lang_btn.pressed.connect(func():
		_set_language("en" if _lang == "fi" else "fi")
	)
	set_list.add_child(_settings_lang_btn)

	_settings_mute_btn = Button.new()
	_settings_mute_btn.toggle_mode = true
	_settings_mute_btn.custom_minimum_size = Vector2(0, 56)
	_style_button(_settings_mute_btn, Color(0.12, 0.17, 0.25, 0.98), Color(0.45, 0.58, 0.78, 0.88), Color.WHITE, 13, 16, 11, 12)
	_settings_mute_btn.toggled.connect(func(on: bool):
		_apply_mute(not on)
		_save_user_settings()
	)
	set_list.add_child(_settings_mute_btn)

	_settings_music_btn = Button.new()
	_settings_music_btn.toggle_mode = true
	_settings_music_btn.custom_minimum_size = Vector2(0, 56)
	_style_button(_settings_music_btn, Color(0.12, 0.17, 0.25, 0.98), Color(0.45, 0.58, 0.78, 0.88), Color.WHITE, 13, 16, 11, 12)
	_settings_music_btn.toggled.connect(func(on: bool):
		_apply_music_mute(not on)
		_save_user_settings()
	)
	set_list.add_child(_settings_music_btn)

	_settings_speed_btn = Button.new()
	_settings_speed_btn.toggle_mode = true
	_settings_speed_btn.custom_minimum_size = Vector2(0, 56)
	_style_button(_settings_speed_btn, Color(0.12, 0.17, 0.25, 0.98), Color(0.45, 0.58, 0.78, 0.88), Color.WHITE, 13, 16, 11, 12)
	_settings_speed_btn.toggled.connect(func(fast_on: bool):
		_fast_combat = fast_on
		_save_user_settings()
		_refresh_settings_labels()
	)
	set_list.add_child(_settings_speed_btn)

	# 3. Tutorial & Help
	_settings_guide_hdr = Label.new()
	_settings_guide_hdr.text = "Opastus & ohjeet"
	_settings_guide_hdr.add_theme_color_override("font_color", Color(0.94, 0.82, 0.52))
	_settings_guide_hdr.add_theme_font_size_override("font_size", 14)
	set_list.add_child(_settings_guide_hdr)

	var guide_row := HBoxContainer.new()
	guide_row.add_theme_constant_override("separation", 10)
	set_list.add_child(guide_row)
	_settings_tut_btn = Button.new()
	_settings_tut_btn.text = "🎓 Pikaharjoitus"
	_settings_tut_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_tut_btn.custom_minimum_size = Vector2(0, 56)
	_style_button(_settings_tut_btn, Color(0.14, 0.24, 0.28, 1.0), Color(0.42, 0.74, 0.80, 0.85), Color.WHITE, 13, 15, 11, 10)
	_settings_tut_btn.pressed.connect(func():
		_settings_panel.visible = false
		_start_tutorial_match()
	)
	guide_row.add_child(_settings_tut_btn)

	_settings_help_btn = Button.new()
	_settings_help_btn.text = "? Pelin ohjeet"
	_settings_help_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_help_btn.custom_minimum_size = Vector2(0, 56)
	_style_button(_settings_help_btn, Color(0.14, 0.22, 0.34, 1.0), Color(0.45, 0.62, 0.86, 0.88), Color.WHITE, 13, 15, 11, 10)
	_settings_help_btn.pressed.connect(func():
		_settings_panel.visible = false
		help_panel.visible = true
		_sync_hud_and_panels()
	)
	guide_row.add_child(_settings_help_btn)

	# 4. Cloud & Server
	_settings_srv_hdr = Label.new()
	_settings_srv_hdr.text = "Pilvitallennus & palvelin"
	_settings_srv_hdr.add_theme_color_override("font_color", Color(0.94, 0.82, 0.52))
	_settings_srv_hdr.add_theme_font_size_override("font_size", 14)
	set_list.add_child(_settings_srv_hdr)

	_settings_cloud_lbl = Label.new()
	_settings_cloud_lbl.add_theme_color_override("font_color", Color(0.75, 0.88, 0.96))
	_settings_cloud_lbl.add_theme_font_size_override("font_size", 13)
	_settings_cloud_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	set_list.add_child(_settings_cloud_lbl)

	var srv_row := HBoxContainer.new()
	srv_row.add_theme_constant_override("separation", 10)
	set_list.add_child(srv_row)
	_settings_sync_btn = Button.new()
	_settings_sync_btn.text = "☁️ Synkkaa pilvestä"
	_settings_sync_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_sync_btn.custom_minimum_size = Vector2(0, 54)
	_style_button(_settings_sync_btn, Color(0.14, 0.24, 0.36, 1.0), Color(0.45, 0.64, 0.88, 0.9), Color.WHITE, 13, 14, 10, 10)
	_settings_sync_btn.pressed.connect(func():
		if _settings_cloud_lbl != null:
			_settings_cloud_lbl.text = _t("Synkronoidaan pilvitallennusta...", "Syncing cloud save...")
		_sync_cloud_save_pull()
	)
	srv_row.add_child(_settings_sync_btn)

	_settings_srv_btn = Button.new()
	_settings_srv_btn.text = "🌐 Palvelinosoite"
	_settings_srv_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_srv_btn.custom_minimum_size = Vector2(0, 54)
	_style_button(_settings_srv_btn, Color(0.14, 0.20, 0.30, 1.0), Color(0.42, 0.54, 0.72, 0.86), Color.WHITE, 13, 14, 10, 10)
	_settings_srv_btn.pressed.connect(func():
		_settings_panel.visible = false
		_open_quickmatch_panel(false)
	)
	srv_row.add_child(_settings_srv_btn)

	_settings_fb_btn = Button.new()
	_settings_fb_btn.text = "💬 Lähetä palautetta kehittäjälle"
	_settings_fb_btn.custom_minimum_size = Vector2(0, 52)
	_style_button(_settings_fb_btn, Color(0.17, 0.25, 0.38, 1.0), Color(0.46, 0.72, 0.96, 0.90), Color(0.94, 0.98, 1.0), 13, 15, 10, 12)
	_settings_fb_btn.pressed.connect(func():
		_settings_panel.visible = false
		_open_feedback_panel()
	)
	set_list.add_child(_settings_fb_btn)

	# Non-blocking tutorial banner during guided match
	_tutorial_banner = PanelContainer.new()
	_tutorial_banner.name = "TutorialBanner"
	_tutorial_banner.visible = false
	_tutorial_banner.mouse_filter = Control.MOUSE_FILTER_PASS
	_tutorial_banner.anchors_preset = Control.PRESET_TOP_WIDE
	_tutorial_banner.anchor_right = 1.0
	_tutorial_banner.offset_left = 10.0
	_tutorial_banner.offset_top = 86.0
	_tutorial_banner.offset_right = -10.0
	_tutorial_banner.offset_bottom = 148.0
	_tutorial_banner.add_theme_stylebox_override("panel", _make_styled_btn_box(Color(0.08, 0.14, 0.22, 0.94), Color(0.95, 0.78, 0.34, 0.95), 2, 11, 8, 10))
	hud.add_child(_tutorial_banner)

	var tb_hb := HBoxContainer.new()
	tb_hb.add_theme_constant_override("separation", 8)
	_tutorial_banner.add_child(tb_hb)
	_tutorial_banner_lbl = Label.new()
	_tutorial_banner_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tutorial_banner_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tutorial_banner_lbl.add_theme_color_override("font_color", Color(0.98, 0.95, 0.84))
	_tutorial_banner_lbl.add_theme_font_size_override("font_size", 13)
	tb_hb.add_child(_tutorial_banner_lbl)
	var tb_skip := Button.new()
	tb_skip.text = "Ohita"
	tb_skip.custom_minimum_size = Vector2(74, 40)
	_style_button(tb_skip, Color(0.24, 0.16, 0.18, 1.0), Color(0.70, 0.42, 0.44, 0.85), Color.WHITE, 9, 13, 6, 8)
	tb_skip.pressed.connect(func():
		_tutorial_active = false
		_tutorial_banner.visible = false
		if meta != null and not meta.tutorial_done:
			meta.tutorial_done = true
			meta.save_to_disk()
	)
	tb_hb.add_child(tb_skip)

	# Startup Nickname prompt (top-aligned above mobile keyboard)
	_nickname_prompt_panel = PanelContainer.new()
	_nickname_prompt_panel.name = "NicknamePromptPanel"
	_nickname_prompt_panel.visible = false
	_nickname_prompt_panel.anchors_preset = Control.PRESET_TOP_WIDE
	_nickname_prompt_panel.anchor_right = 1.0
	_nickname_prompt_panel.offset_left = 24.0
	_nickname_prompt_panel.offset_top = 84.0
	_nickname_prompt_panel.offset_right = -24.0
	_nickname_prompt_panel.offset_bottom = 340.0
	_nickname_prompt_panel.add_theme_stylebox_override("panel", _make_styled_btn_box(Color(0.07, 0.10, 0.16, 0.98), Color(0.95, 0.78, 0.34, 0.98), 2, 16, 20, 18))
	hud.add_child(_nickname_prompt_panel)

	var np_vb := VBoxContainer.new()
	np_vb.add_theme_constant_override("separation", 12)
	_nickname_prompt_panel.add_child(np_vb)
	_nick_title_lbl = Label.new()
	_nick_title_lbl.text = "👤 Valitse nimimerkki"
	_nick_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nick_title_lbl.add_theme_color_override("font_color", Color(0.96, 0.84, 0.54))
	_nick_title_lbl.add_theme_font_size_override("font_size", 20)
	np_vb.add_child(_nick_title_lbl)
	_nick_desc_lbl = Label.new()
	_nick_desc_lbl.text = "Tämä nimi näkyy PvP-vastustajille ja beta-tulostaulukossa (voit muuttaa sen myöhemmin Asetuksista)."
	_nick_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nick_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_nick_desc_lbl.add_theme_color_override("font_color", Color(0.86, 0.91, 0.98))
	_nick_desc_lbl.add_theme_font_size_override("font_size", 14)
	np_vb.add_child(_nick_desc_lbl)
	_nick_prompt_edit = LineEdit.new()
	_nick_prompt_edit.custom_minimum_size = Vector2(0, 50)
	_nick_prompt_edit.max_length = 24
	_nick_prompt_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nick_prompt_edit.placeholder_text = "Kirjoita nimimerkkisi..."
	_nick_prompt_edit.add_theme_font_size_override("font_size", 17)
	np_vb.add_child(_nick_prompt_edit)
	_nick_save_btn = Button.new()
	_nick_save_btn.text = "Tallenna ja jatka"
	_nick_save_btn.custom_minimum_size = Vector2(0, 56)
	_style_button(_nick_save_btn, Color(0.13, 0.44, 0.26, 1.0), Color(0.38, 0.88, 0.56, 1.0), Color.WHITE, 13, 16, 11, 14)
	var submit_nick := func():
		var chosen := _nick_prompt_edit.text.strip_edges()
		if chosen.is_empty():
			return
		_save_player_name_local(chosen)
		_track_event("profile_name", {"playerName": _get_saved_player_name()})
		_sync_cloud_save_push()
		_nickname_prompt_panel.visible = false
		_sync_hud_and_panels()
		_maybe_show_tutorial_prompt()
	_nick_save_btn.pressed.connect(submit_nick)
	_nick_prompt_edit.text_submitted.connect(func(_t: String): submit_nick.call())
	np_vb.add_child(_nick_save_btn)

	# First-launch tutorial prompt overlay
	_tutorial_prompt_panel = PanelContainer.new()
	_tutorial_prompt_panel.name = "TutorialPromptPanel"
	_tutorial_prompt_panel.visible = false
	_tutorial_prompt_panel.anchors_preset = Control.PRESET_CENTER
	_tutorial_prompt_panel.anchor_left = 0.5
	_tutorial_prompt_panel.anchor_top = 0.5
	_tutorial_prompt_panel.anchor_right = 0.5
	_tutorial_prompt_panel.anchor_bottom = 0.5
	_tutorial_prompt_panel.offset_left = -220.0
	_tutorial_prompt_panel.offset_top = -120.0
	_tutorial_prompt_panel.offset_right = 220.0
	_tutorial_prompt_panel.offset_bottom = 120.0
	_tutorial_prompt_panel.add_theme_stylebox_override("panel", _make_styled_btn_box(Color(0.07, 0.10, 0.16, 0.98), Color(0.95, 0.78, 0.34, 0.98), 2, 16, 18, 18))
	hud.add_child(_tutorial_prompt_panel)

	var tp_vb := VBoxContainer.new()
	tp_vb.add_theme_constant_override("separation", 12)
	_tutorial_prompt_panel.add_child(tp_vb)
	_tut_title_lbl = Label.new()
	_tut_title_lbl.text = "🎓 Tervetuloa peliin!"
	_tut_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tut_title_lbl.add_theme_color_override("font_color", Color(0.96, 0.84, 0.54))
	_tut_title_lbl.add_theme_font_size_override("font_size", 20)
	tp_vb.add_child(_tut_title_lbl)
	_tut_desc_lbl = Label.new()
	_tut_desc_lbl.text = "Haluatko pelata lyhyen 2 min pikaharjoituksen oppiaksesi sankarien sijoituksen, kaistat ja kaupan?"
	_tut_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tut_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tut_desc_lbl.add_theme_color_override("font_color", Color(0.88, 0.92, 0.98))
	_tut_desc_lbl.add_theme_font_size_override("font_size", 14)
	tp_vb.add_child(_tut_desc_lbl)
	var tp_row := HBoxContainer.new()
	tp_row.add_theme_constant_override("separation", 10)
	tp_vb.add_child(tp_row)
	_tut_skip_btn = Button.new()
	_tut_skip_btn.text = "Osaan jo"
	_tut_skip_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tut_skip_btn.custom_minimum_size = Vector2(0, 56)
	_style_button(_tut_skip_btn, Color(0.18, 0.22, 0.30, 1.0), Color(0.45, 0.54, 0.68, 0.85), Color.WHITE, 13, 15, 10, 10)
	_tut_skip_btn.pressed.connect(func():
		_tutorial_prompt_panel.visible = false
		if meta != null and not meta.tutorial_done:
			meta.tutorial_done = true
			meta.save_to_disk()
		_sync_hud_and_panels()
	)
	tp_row.add_child(_tut_skip_btn)
	_tut_go_btn = Button.new()
	_tut_go_btn.text = "Aloita harjoitus"
	_tut_go_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tut_go_btn.custom_minimum_size = Vector2(0, 56)
	_style_button(_tut_go_btn, Color(0.13, 0.44, 0.26, 1.0), Color(0.38, 0.88, 0.56, 1.0), Color.WHITE, 13, 15, 10, 10)
	_tut_go_btn.pressed.connect(func():
		_tutorial_prompt_panel.visible = false
		_start_tutorial_match()
	)
	tp_row.add_child(_tut_go_btn)

	# Clear, prominent Opponent Played Card Spotlight (tap to dismiss)
	_opp_reveal_panel = PanelContainer.new()
	_opp_reveal_panel.name = "OppCardReveal"
	_opp_reveal_panel.visible = false
	_opp_reveal_panel.z_index = 25
	_opp_reveal_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_opp_reveal_panel.anchors_preset = Control.PRESET_TOP_WIDE
	_opp_reveal_panel.anchor_right = 1.0
	_opp_reveal_panel.offset_left = 14.0
	_opp_reveal_panel.offset_top = 72.0
	_opp_reveal_panel.offset_right = -14.0
	_opp_reveal_panel.offset_bottom = 228.0
	_opp_reveal_panel.custom_minimum_size = Vector2(0, 146)
	_opp_reveal_panel.gui_input.connect(func(ev_in: InputEvent):
		if (ev_in is InputEventMouseButton and ev_in.pressed) or (ev_in is InputEventScreenTouch and ev_in.pressed):
			_dismiss_opp_card_reveal()
	)
	hud.add_child(_opp_reveal_panel)

	var or_hb := HBoxContainer.new()
	or_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	or_hb.add_theme_constant_override("separation", 12)
	_opp_reveal_panel.add_child(or_hb)

	_opp_reveal_art_frame = PanelContainer.new()
	_opp_reveal_art_frame.custom_minimum_size = Vector2(96, 128)
	_opp_reveal_art_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_opp_reveal_art_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	or_hb.add_child(_opp_reveal_art_frame)

	var art_overlay := Control.new()
	art_overlay.custom_minimum_size = Vector2(90, 122)
	art_overlay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art_overlay.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_opp_reveal_art_frame.add_child(art_overlay)

	_opp_reveal_art = TextureRect.new()
	_opp_reveal_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	_opp_reveal_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_opp_reveal_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_opp_reveal_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_overlay.add_child(_opp_reveal_art)

	var mana_badge := PanelContainer.new()
	mana_badge.position = Vector2(4, 4)
	mana_badge.custom_minimum_size = Vector2(26, 26)
	mana_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mb_sb := StyleBoxFlat.new()
	mb_sb.bg_color = Color(0.08, 0.24, 0.56, 0.94)
	mb_sb.border_color = Color(0.56, 0.84, 1.0, 0.98)
	mb_sb.set_border_width_all(2)
	mb_sb.set_corner_radius_all(13)
	mb_sb.set_content_margin_all(2)
	mana_badge.add_theme_stylebox_override("panel", mb_sb)
	art_overlay.add_child(mana_badge)

	_opp_reveal_mana_lbl = Label.new()
	_opp_reveal_mana_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_opp_reveal_mana_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_opp_reveal_mana_lbl.add_theme_color_override("font_color", Color.WHITE)
	_opp_reveal_mana_lbl.add_theme_font_size_override("font_size", 13)
	_opp_reveal_mana_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mana_badge.add_child(_opp_reveal_mana_lbl)

	_opp_reveal_stats_bar = PanelContainer.new()
	_opp_reveal_stats_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_opp_reveal_stats_bar.anchor_top = 1.0
	_opp_reveal_stats_bar.offset_top = -24.0
	_opp_reveal_stats_bar.offset_bottom = 0.0
	_opp_reveal_stats_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st_sb := StyleBoxFlat.new()
	st_sb.bg_color = Color(0.05, 0.07, 0.11, 0.90)
	st_sb.set_content_margin_all(2)
	_opp_reveal_stats_bar.add_theme_stylebox_override("panel", st_sb)
	art_overlay.add_child(_opp_reveal_stats_bar)

	_opp_reveal_stats_lbl = Label.new()
	_opp_reveal_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_opp_reveal_stats_lbl.add_theme_color_override("font_color", Color(0.98, 0.95, 0.82))
	_opp_reveal_stats_lbl.add_theme_font_size_override("font_size", 11)
	_opp_reveal_stats_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_opp_reveal_stats_bar.add_child(_opp_reveal_stats_lbl)

	var or_vb := VBoxContainer.new()
	or_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	or_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	or_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	or_vb.add_theme_constant_override("separation", 4)
	or_hb.add_child(or_vb)

	var or_top := HBoxContainer.new()
	or_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	or_top.add_theme_constant_override("separation", 8)
	or_vb.add_child(or_top)

	_opp_reveal_who_lbl = Label.new()
	_opp_reveal_who_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_opp_reveal_who_lbl.add_theme_color_override("font_color", Color(1.0, 0.56, 0.48))
	_opp_reveal_who_lbl.add_theme_font_size_override("font_size", 11)
	_opp_reveal_who_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	or_top.add_child(_opp_reveal_who_lbl)

	_opp_reveal_type_lbl = Label.new()
	_opp_reveal_type_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_opp_reveal_type_lbl.add_theme_font_size_override("font_size", 11)
	_opp_reveal_type_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	or_top.add_child(_opp_reveal_type_lbl)

	_opp_reveal_card_lbl = Label.new()
	_opp_reveal_card_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_opp_reveal_card_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
	_opp_reveal_card_lbl.add_theme_font_size_override("font_size", 19)
	_opp_reveal_card_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	or_vb.add_child(_opp_reveal_card_lbl)

	_opp_reveal_desc_lbl = Label.new()
	_opp_reveal_desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_opp_reveal_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_opp_reveal_desc_lbl.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	_opp_reveal_desc_lbl.add_theme_font_size_override("font_size", 13)
	_opp_reveal_desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	or_vb.add_child(_opp_reveal_desc_lbl)

	_opp_reveal_target_lbl = Label.new()
	_opp_reveal_target_lbl.visible = false
	_opp_reveal_target_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_opp_reveal_target_lbl.add_theme_color_override("font_color", Color(1.0, 0.80, 0.56))
	_opp_reveal_target_lbl.add_theme_font_size_override("font_size", 12)
	_opp_reveal_target_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	or_vb.add_child(_opp_reveal_target_lbl)

	_opp_reveal_hint_lbl = Label.new()
	_opp_reveal_hint_lbl.text = "Napauta sulkeaksesi"
	_opp_reveal_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_opp_reveal_hint_lbl.add_theme_color_override("font_color", Color(0.68, 0.76, 0.86, 0.85))
	_opp_reveal_hint_lbl.add_theme_font_size_override("font_size", 10)
	_opp_reveal_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	or_vb.add_child(_opp_reveal_hint_lbl)

func _maybe_show_startup_prompts() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not _has_custom_player_name() and _nickname_prompt_panel != null:
		var bauth := preload("res://scripts/BootLoader.gd").get_beta_auth()
		var suggested := str(bauth.get("label", "")).strip_edges()
		if _nick_prompt_edit != null:
			_nick_prompt_edit.text = suggested if not suggested.is_empty() else ""
			_nick_prompt_edit.grab_focus()
		_nickname_prompt_panel.visible = true
		_sync_hud_and_panels()
		return
	_maybe_show_tutorial_prompt()

func _maybe_show_tutorial_prompt() -> void:
	if DisplayServer.get_name() == "headless" or meta == null or _tutorial_prompt_panel == null:
		return
	if _nickname_prompt_panel != null and _nickname_prompt_panel.visible:
		return
	if not meta.tutorial_done and meta.battles_won == 0 and meta.active_run.is_empty():
		_tutorial_prompt_panel.visible = true
		_sync_hud_and_panels()

func _open_settings_panel() -> void:
	if _settings_panel == null:
		return
	if _settings_name_edit != null:
		_settings_name_edit.text = _get_saved_player_name()
	_refresh_settings_labels()
	_settings_panel.visible = true
	_sync_hud_and_panels()

func _refresh_settings_labels() -> void:
	if _settings_lang_btn != null:
		_settings_lang_btn.text = "🌐 Kieli: Suomi (Vaihda: English)" if _lang == "fi" else "🌐 Language: English (Switch: Suomi)"
	if _settings_mute_btn != null:
		_settings_mute_btn.button_pressed = not _is_muted
		_settings_mute_btn.text = _t("🔊 Äänet: Päällä" if not _is_muted else "🔇 Äänet: Mykistetty", "🔊 Sound: On" if not _is_muted else "🔇 Sound: Muted")
	if _settings_music_btn != null:
		_settings_music_btn.button_pressed = not _music_muted
		_settings_music_btn.text = _t("🎵 Musiikki: Päällä" if not _music_muted else "🎵 Musiikki: Pois", "🎵 Music: On" if not _music_muted else "🎵 Music: Off")
	if _settings_speed_btn != null:
		_settings_speed_btn.button_pressed = _fast_combat
		_settings_speed_btn.text = _t("⚡ Taistelunopeus: Nopea (2×)" if _fast_combat else "▶ Taistelunopeus: Normaali (1×)", "⚡ Battle Speed: Fast (2×)" if _fast_combat else "▶ Battle Speed: Normal (1×)")
	if _settings_cloud_lbl != null:
		var ba := preload("res://scripts/BootLoader.gd").get_beta_auth()
		var lbl_s := str(ba.get("label", "-"))
		var cl_s := _cloud_sync_label if not _cloud_sync_label.is_empty() else _t("Pilvi valmiina", "Cloud ready")
		_settings_cloud_lbl.text = "%s · %s %s · %s: %s" % [cl_s, _t("Versio", "Version"), APP_VERSION, _t("Tili", "Account"), lbl_s]

func _start_tutorial_match() -> void:
	_leave_pvp_match()
	_active_puzzle_id = ""
	if _tutorial_prompt_panel != null:
		_tutorial_prompt_panel.visible = false
	_tutorial_active = true
	_in_run_battle = false
	setup_panel.visible = false
	end_panel.visible = false
	run_map_panel.visible = false
	reward_panel.visible = false
	deck_view_panel.visible = false
	inspect_panel.visible = false
	_selected_hand_uid = ""
	_selected_deploy_hero = ""
	_selected_board_unit = null
	_end_handled_for_round = false
	_end_screen_dismissed = false
	_last_xp_summary = ""
	var heroes: Array[String] = _selected_hero_names()
	engine.start_match(heroes, "easy", {
		"allowedPoolNames": meta.unlocked_cards if meta != null else [],
		"heroLevels": meta.all_hero_levels_map(heroes) if meta != null else {}
	})
	_begin_match_telemetry("tutorial", "easy", "Pikaharjoitus", "")
	_play_sfx(_sfx_zoom_in)
	_switch_view(1, false)
	_sync_all()

func _update_tutorial_banner() -> void:
	if _tutorial_banner == null or _tutorial_banner_lbl == null:
		return
	var overlay_open := setup_panel.visible or run_map_panel.visible or reward_panel.visible or deck_view_panel.visible or deck_builder_panel.visible or quickmatch_panel.visible or feedback_panel.visible or (_leaderboard_panel != null and _leaderboard_panel.visible)
	if not _tutorial_active or overlay_open:
		_tutorial_banner.visible = false
		return
	_tutorial_banner.visible = true
	var phase := str(engine.state.get("phase", ""))
	if phase == "deployment":
		_tutorial_banner_lbl.text = "1/5 · Sijoitus: Napauta sankaria alhaalta ja napauta sitten tyhjää ruutua (KR 1: 3 sankaria)."
	elif phase == "action":
		if _match_cards_played == 0:
			_tutorial_banner_lbl.text = "2/5 · Kortit: Valitse kortti alhaalta kädestä ja pelaa se vihreällä napilla (tai napauta kohdetta)."
		else:
			_tutorial_banner_lbl.text = "3/5 · Kaistat: Vaihda kaistaa ◀ / ▶ tai pyyhkäisemällä. Paina 'Passaa vuoro' aloittaaksesi taistelun."
	elif phase == "combat":
		_tutorial_banner_lbl.text = "Taistelu käynnissä! Seuraa sankarien ja tornien vahinkoa."
	elif phase == "shop":
		_tutorial_banner_lbl.text = "4/5 · Kauppa: Osta varusteita sankarille kullallasi, ja jatka sitten seuraavaan kierrokseen."
	elif phase == "finished":
		_tutorial_banner_lbl.text = "5/5 · Hienoa! Opastus on valmis — nyt osaat peruspelisilmukan!"

func _open_leaderboard_panel(tab: String = "") -> void:
	if _leaderboard_panel == null:
		return
	if not tab.is_empty():
		_lb_tab = tab
	if _lb_tab_overall_btn != null:
		_lb_tab_overall_btn.button_pressed = (_lb_tab == "overall")
	if _lb_tab_daily_btn != null:
		_lb_tab_daily_btn.button_pressed = (_lb_tab == "daily")
	_leaderboard_panel.visible = true
	_sync_hud_and_panels()
	_fetch_leaderboard()

func _fetch_leaderboard() -> void:
	if _lb_status_lbl == null or _lb_list_box == null:
		return
	var hdrs := _beta_headers_json()
	if hdrs.is_empty():
		_lb_status_lbl.text = _t("Tulostaulukko vaatii aktivoidun beta-koodin.", "Leaderboard requires an activated beta code.")
		return
	_lb_status_lbl.text = _t("Haetaan tulostaulukkoa...", "Loading leaderboard...")
	var is_daily := (_lb_tab == "daily")
	var url := _get_server_base_url().rstrip("/") + ("/api/daily" if is_daily else "/api/leaderboard")
	var http := HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	http.request_completed.connect(func(res: int, code: int, _hdrs: PackedStringArray, body: PackedByteArray):
		http.queue_free()
		if not is_instance_valid(_lb_list_box):
			return
		for ch in _lb_list_box.get_children():
			ch.queue_free()
		if res != HTTPRequest.RESULT_SUCCESS or code != 200:
			_lb_status_lbl.text = _t("Haku epäonnistui (%d).", "Load failed (%d).") % code
			return
		var parsed = JSON.parse_string(body.get_string_from_utf8())
		if not (parsed is Dictionary) or not bool(parsed.get("ok", false)):
			_lb_status_lbl.text = _t("Virheellinen vastaus.", "Invalid response.")
			return
		if is_daily and parsed.get("daily") is Dictionary:
			_daily_spec = (parsed["daily"] as Dictionary).duplicate(true)
			if _game_mode == "daily":
				_select_game_mode("daily")
		var entries: Array = parsed.get("entries", [])
		if entries.is_empty():
			_lb_status_lbl.text = _t("Ei vielä kirjattuja tuloksia — pelaa ensimmäinen ottelu!", "No entries yet — be the first to play!")
			return
		if is_daily:
			var dspec := _effective_daily_spec()
			var dtitle := str(dspec.get("titleEn" if _lang == "en" else "titleFi", ""))
			_lb_status_lbl.text = "📅 %s (%s) · %s: %d" % [dtitle, str(dspec.get("dateKey", "")), _t("Osallistujia", "Players"), entries.size()]
		else:
			_lb_status_lbl.text = _t("Pelaajia taulukossa: %d · Pisteet: PvP-voitto 3p, Retki 2p, Voitto 1p", "Players: %d · Points: PvP Win 3, Run 2, Win 1") % entries.size()
		for row_v in entries:
			if not (row_v is Dictionary):
				continue
			var r: Dictionary = row_v
			var is_self := bool(r.get("isSelf", false))
			var card := PanelContainer.new()
			var bg := Color(0.16, 0.24, 0.18, 0.95) if is_self else Color(0.10, 0.14, 0.21, 0.92)
			var brd := Color(0.95, 0.78, 0.34, 0.95) if is_self else Color(0.28, 0.38, 0.52, 0.75)
			card.add_theme_stylebox_override("panel", _make_styled_btn_box(bg, brd, 2 if is_self else 1, 10, 8, 10))
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 8)
			card.add_child(hb)
			var rk := Label.new()
			rk.text = "#%d" % int(r.get("rank", 1))
			rk.custom_minimum_size = Vector2(34, 0)
			rk.add_theme_color_override("font_color", Color(0.96, 0.84, 0.54))
			rk.add_theme_font_size_override("font_size", 15)
			hb.add_child(rk)
			var nm := Label.new()
			nm.text = str(r.get("name", "Pelaaja")) + (_t(" (Sinä)", " (You)") if is_self else "")
			nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nm.clip_text = true
			nm.add_theme_font_size_override("font_size", 14)
			hb.add_child(nm)
			var st_lbl := Label.new()
			if is_daily:
				var w_tag := _t("Voitto", "Win") if bool(r.get("won", false)) else _t("Tappio", "Loss")
				st_lbl.text = "%d p · %s · %s%d" % [int(r.get("score", 0)), w_tag, _t("KR", "R"), int(r.get("rounds", 1))]
			else:
				st_lbl.text = _t("PvP %d-%d · Retket %d · Voitot %d", "PvP %d-%d · Runs %d · Wins %d") % [
					int(r.get("pvpWins", 0)), int(r.get("pvpLosses", 0)), int(r.get("runsCompleted", 0)), int(r.get("pveWins", 0))
				]
			st_lbl.add_theme_color_override("font_color", Color(0.78, 0.88, 0.98))
			st_lbl.add_theme_font_size_override("font_size", 12)
			hb.add_child(st_lbl)
			_lb_list_box.add_child(card)
	)
	if http.request(url, hdrs, HTTPClient.METHOD_GET) != OK:
		http.queue_free()
		_lb_status_lbl.text = _t("Yhteysvirhe.", "Connection error.")

func _loc_engine_msg(msg: String) -> String:
	if _lang != "en" or msg.is_empty():
		return msg
	var exact := {
		"Valitse 3 / 5 aloitussankaria keskipaikoille (2–4).": "Pick 3 of 5 starting heroes for center slots (2–4).",
		"Sankarit sijoitettu! Toimintavaihe alkaa.": "Heroes deployed! Action phase begins.",
		"Toimintavaihe jatkuu!": "Action phase continues!",
		"Kaikki taistelut ohi — Esinekauppa aukeaa!": "Combat complete — Item Shop opens!",
		"Valitsit passi-vuoron.": "Turn passed.",
		"Odotetaan vastustajaa...": "Waiting for opponent..."
	}
	if exact.has(msg):
		return str(exact[msg])
	if msg.begins_with("Kaista ") and msg.ends_with(" taistelee..."):
		return msg.replace("Kaista ", "Lane ").replace(" taistelee...", " in combat...")
	if msg.begins_with("Kierros ") and msg.find(" alkaa") >= 0:
		return msg.replace("Kierros ", "Round ").replace(" alkaa!", " begins!")
	if msg.begins_with("Kierros ") and msg.find("sijoita") >= 0:
		return msg.replace("Kierros ", "Round ").replace("sijoita saapuvat sankarit.", "deploy arriving heroes.")
	return msg

func _t(fi_txt: String, en_txt: String) -> String:
	return GameL10n.pick(_lang, fi_txt, en_txt)

func _set_language(new_lang: String) -> void:
	_lang = "en" if new_lang == "en" else "fi"
	_save_user_settings()
	_populate_help_text()
	_apply_static_lang()
	_rebuild_setup_ui()
	_select_game_mode(_game_mode)
	_select_difficulty(_selected_difficulty)
	_select_deck_mode(_use_custom_deck)
	_refresh_settings_labels()
	_sync_all()

func _apply_static_lang() -> void:
	_refresh_puzzle_button_labels()
	if _lang_setup_btn != null:
		_lang_setup_btn.text = "🌐 EN" if _lang == "fi" else "🌐 FI"
	if run10_btn != null: run10_btn.text = _t("Seikkailu 10", "Adventure 10")
	if run5_btn != null: run5_btn.text = _t("Lyhyt 5", "Short 5")
	if quick_btn != null: quick_btn.text = _t("Pikapeli", "Quick")
	if pvp_btn != null: pvp_btn.text = _t("PvP Verkko", "PvP Online")
	if _daily_mode_btn != null:
		var dspec := _effective_daily_spec()
		var dt := str(dspec.get("titleEn" if _lang == "en" else "titleFi", _t("Päivähaaste", "Daily")))
		_daily_mode_btn.text = "📅 %s: %s" % [_t("Päivähaaste", "Daily"), dt]
	if _daily_lb_btn != null: _daily_lb_btn.text = _t("🏆 Päivän tulokset", "🏆 Daily Ranks")
	if easy_btn != null: easy_btn.text = GameL10n.diff_label(_lang, "easy")
	if normal_btn != null: normal_btn.text = GameL10n.diff_label(_lang, "normal")
	if hard_btn != null: hard_btn.text = GameL10n.diff_label(_lang, "hard")
	if auto_deck_btn != null: auto_deck_btn.text = _t("Satunnaispakka", "Random Deck")
	if edit_deck_btn != null: edit_deck_btn.text = _t("Muokkaa pakkaa", "Edit Deck")
	if server_btn != null: server_btn.text = _t("Asetukset", "Settings")
	if setup_help_btn != null: setup_help_btn.text = _t("🏆 Tulokset", "🏆 Ranks")
	var sel_lbl := get_node_or_null("MobileHud/SetupPanel/VBox/SelectedLbl") as Label
	if sel_lbl != null: sel_lbl.text = _t("Valittu tiimi (napauta tarkastellaksesi / vaihtaaksesi):", "Selected Team (tap to inspect / swap):")
	if mute_button != null: _apply_mute(_is_muted)
	if help_button != null: help_button.text = _t("Ohje", "Guide")
	if db_slot1_btn != null: db_slot1_btn.text = _t("Pakka 1", "Deck 1")
	if db_slot2_btn != null: db_slot2_btn.text = _t("Pakka 2", "Deck 2")
	if db_slot3_btn != null: db_slot3_btn.text = _t("Pakka 3", "Deck 3")
	if db_all_btn != null: db_all_btn.text = _t("Kaikki", "All")
	if db_creep_btn != null: db_creep_btn.text = _t("Creep", "Creeps")
	if db_spell_btn != null: db_spell_btn.text = _t("Loitsu", "Spells")
	if db_imp_btn != null: db_imp_btn.text = _t("Paran.", "Impr.")
	if db_team_col_toggle != null: db_team_col_toggle.text = _t("Värit", "Colors")
	if db_clear_btn != null: db_clear_btn.text = _t("Tyhjennä", "Clear")
	if db_save_close_btn != null: db_save_close_btn.text = _t("✓ Tallenna & Sulje", "✓ Save & Close")
	if run_menu_btn != null: run_menu_btn.text = _t("Valikko", "Menu")
	if map_feedback_btn != null: map_feedback_btn.text = _t("💬 Palaute", "💬 Feedback")
	if close_deck_top_btn != null: close_deck_top_btn.text = _t("Sulje", "Close")
	if close_deck_bottom_btn != null: close_deck_bottom_btn.text = _t("Sulje pakka", "Close Deck")
	if setup_feedback_btn != null: setup_feedback_btn.text = _t("💬 Palaute", "💬 Feedback")
	if team_done_btn != null: team_done_btn.text = _t("✓ Tiimi valmis (Takaisin)", "✓ Team Done (Back)")
	if filter_all_btn != null: filter_all_btn.text = _t("Kaikki", "All")
	if filter_red_btn != null: filter_red_btn.text = _t("Pun.", "Red")
	if filter_green_btn != null: filter_green_btn.text = _t("Vihr.", "Green")
	if filter_blue_btn != null: filter_blue_btn.text = _t("Sin.", "Blue")
	if filter_black_btn != null: filter_black_btn.text = _t("Musta", "Black")
	if new_game_button != null: new_game_button.text = _t("Valikko", "Menu")
	if lane_buttons.size() >= 4: lane_buttons[3].text = _t("Kaikki", "All")
	if close_help_top_btn != null: close_help_top_btn.text = _t("Sulje", "Close")
	if close_help_bottom_btn != null: close_help_bottom_btn.text = _t("Sulje ohje", "Close Guide")
	if end_feedback_btn != null: end_feedback_btn.text = _t("💬 Kirjoita tarkempi palaute", "💬 Write Detailed Feedback")
	if _end_qfb_up_btn != null: _end_qfb_up_btn.text = _t("👍 Hauska", "👍 Fun")
	if _end_qfb_down_btn != null: _end_qfb_down_btn.text = _t("👎 Ongelma", "👎 Issue")
	if fb_close_btn != null: fb_close_btn.text = _t("Peruuta", "Cancel")
	if fb_send_btn != null: fb_send_btn.text = _t("Lähetä palaute", "Send Feedback")
	if fb_text_edit != null: fb_text_edit.placeholder_text = _t("Kirjoita palaute tai virheraportti...", "Write feedback or bug report...")
	if _lb_title_lbl != null: _lb_title_lbl.text = _t("🏆 Beta-tulostaulukko", "🏆 Beta Leaderboard")
	if _lb_close_btn != null: _lb_close_btn.text = _t("Sulje", "Close")
	if _lb_refresh_btn != null: _lb_refresh_btn.text = _t("Päivitä tulostaulukko", "Refresh Leaderboard")
	if _lb_tab_overall_btn != null: _lb_tab_overall_btn.text = _t("🏆 Kokonaistaulukko", "🏆 Overall Ranks")
	if _lb_tab_daily_btn != null: _lb_tab_daily_btn.text = _t("📅 Päivähaaste", "📅 Daily Challenge")
	if _settings_title_lbl != null: _settings_title_lbl.text = _t("⚙ Asetukset", "⚙ Settings")
	if _settings_close_btn != null: _settings_close_btn.text = _t("Sulje", "Close")
	if _settings_nm_hdr != null: _settings_nm_hdr.text = _t("Pelaajan nimimerkki (näkyy PvP:ssä ja tulostaulukossa)", "Player nickname (shown in PvP & Leaderboard)")
	if _settings_nm_save_btn != null: _settings_nm_save_btn.text = _t("Tallenna", "Save")
	if _settings_av_hdr != null: _settings_av_hdr.text = _t("Kieli, äänet & pelinopeus", "Language, Audio & Battle Speed")
	if _settings_guide_hdr != null: _settings_guide_hdr.text = _t("Opastus & ohjeet", "Tutorial & Guides")
	if _settings_tut_btn != null: _settings_tut_btn.text = _t("🎓 Pikaharjoitus", "🎓 Quick Tutorial")
	if _settings_help_btn != null: _settings_help_btn.text = _t("? Pelin ohjeet", "? Game Rules")
	if _settings_srv_hdr != null: _settings_srv_hdr.text = _t("Pilvitallennus & palvelin", "Cloud Save & Server")
	if _settings_sync_btn != null: _settings_sync_btn.text = _t("☁️ Synkkaa pilvestä", "☁️ Sync Cloud")
	if _settings_srv_btn != null: _settings_srv_btn.text = _t("🌐 Palvelinosoite", "🌐 Server URL")
	if _settings_fb_btn != null: _settings_fb_btn.text = _t("💬 Lähetä palautetta kehittäjälle", "💬 Send Feedback")
	if _nick_title_lbl != null: _nick_title_lbl.text = _t("👤 Valitse nimimerkki", "👤 Choose Nickname")
	if _nick_desc_lbl != null: _nick_desc_lbl.text = _t("Tämä nimi näkyy PvP-vastustajille ja beta-tulostaulukossa (voit muuttaa sen myöhemmin Asetuksista).", "Shown to PvP opponents and on the Beta Leaderboard (can be changed later in Settings).")
	if _nick_save_btn != null: _nick_save_btn.text = _t("Tallenna ja jatka", "Save & Continue")
	if _tut_title_lbl != null: _tut_title_lbl.text = _t("🎓 Tervetuloa peliin!", "🎓 Welcome!")
	if _tut_desc_lbl != null: _tut_desc_lbl.text = _t("Haluatko pelata lyhyen 2 min pikaharjoituksen oppiaksesi sankarien sijoituksen, kaistat ja kaupan?", "Would you like a quick 2-min tutorial covering deployment, lanes, and shop?")
	if _tut_skip_btn != null: _tut_skip_btn.text = _t("Osaan jo", "Skip")
	if _tut_go_btn != null: _tut_go_btn.text = _t("Aloita harjoitus", "Start Tutorial")

func _effective_daily_spec() -> Dictionary:
	if not _daily_spec.is_empty():
		return _daily_spec
	var d := Time.get_date_dict_from_system(true)
	var dk := "%04d-%02d-%02d" % [int(d.get("year", 2026)), int(d.get("month", 12)), int(d.get("day", 18))]
	var seed_val: int = int(abs(dk.hash())) + 101
	return {
		"dateKey": dk,
		"seed": seed_val,
		"titleFi": "Päivähaaste",
		"titleEn": "Daily Challenge",
		"difficulty": "normal",
		"relicId": "master_forge",
		"descFi": "Normaali · Kaikille samat sankarit ja pakka",
		"descEn": "Normal · Same daily heroes & deck for everyone"
	}

func _fetch_daily_info() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var hdrs := _beta_headers_json()
	if hdrs.is_empty():
		return
	var url := _get_server_base_url().rstrip("/") + "/api/daily"
	var http := HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	http.request_completed.connect(func(res: int, code: int, _hdrs: PackedStringArray, body: PackedByteArray):
		http.queue_free()
		if res != HTTPRequest.RESULT_SUCCESS or code != 200:
			return
		var parsed = JSON.parse_string(body.get_string_from_utf8())
		if parsed is Dictionary and bool(parsed.get("ok", false)):
			if parsed.get("daily") is Dictionary:
				_daily_spec = (parsed["daily"] as Dictionary).duplicate(true)
			if parsed.get("entries") is Array:
				_daily_entries = parsed["entries"]
			_apply_static_lang()
			if _game_mode == "daily":
				_select_game_mode("daily")
	)
	if http.request(url, hdrs, HTTPClient.METHOD_GET) != OK:
		http.queue_free()

func _start_daily_challenge() -> void:
	var spec := _effective_daily_spec()
	var d_seed: int = maxi(1, int(spec.get("seed", 20261218)))
	var d_diff: String = str(spec.get("difficulty", "normal"))
	var d_relic: String = str(spec.get("relicId", "master_forge"))
	var d_title: String = str(spec.get("titleEn" if _lang == "en" else "titleFi", "Päivähaaste"))

	var d_rng := RandomNumberGenerator.new()
	d_rng.seed = d_seed

	var sorted_all := engine.all_heroes.duplicate()
	sorted_all.sort_custom(func(a, b): return str(a["name"]) < str(b["name"]))
	for i in range(sorted_all.size() - 1, 0, -1):
		var j := d_rng.randi_range(0, i)
		var tmp = sorted_all[i]
		sorted_all[i] = sorted_all[j]
		sorted_all[j] = tmp

	var heroes: Array[String] = []
	var hero_cols := {}
	for h in sorted_all:
		if heroes.size() >= 5:
			break
		var hn := str(h["name"])
		var col := str(h.get("color", "None"))
		if heroes.size() < 3 and hero_cols.has(col):
			continue
		heroes.append(hn)
		hero_cols[col] = true
	for h in sorted_all:
		if heroes.size() >= 5:
			break
		var hn := str(h["name"])
		if not heroes.has(hn):
			heroes.append(hn)

	var full_deck: Array[String] = []
	for hn in heroes:
		var sig: String = engine.hero_signature_name(hn)
		if not sig.is_empty() and engine.cards_by_name.has(sig):
			full_deck.append(sig)
			full_deck.append(sig)
	var pool: Array[String] = []
	var all_keys := engine.cards_by_name.keys()
	all_keys.sort()
	for cn_v in all_keys:
		var cn: String = str(cn_v)
		var c: Dictionary = engine.cards_by_name[cn]
		var col := str(c.get("color", "None"))
		if not (col == "None" or hero_cols.has(col)):
			continue
		var ct := str(c.get("type", ""))
		if (ct == "Creep" and engine.is_creep_supported(c)) or (ct == "Spell" and MatchEngine.SPELL_EFFECTS.has(cn) and not engine.is_signature_spell(cn)) or (ct == "Improvement" and MatchEngine.IMPROVEMENT_EFFECTS.has(cn)):
			pool.append(cn)
	var counts := {}
	var safety := 0
	while full_deck.size() < 40 and not pool.is_empty() and safety < 400:
		safety += 1
		var pick: String = pool[d_rng.randi_range(0, pool.size() - 1)]
		if int(counts.get(pick, 0)) >= 3:
			continue
		counts[pick] = int(counts.get(pick, 0)) + 1
		full_deck.append(pick)

	_in_daily_challenge = true
	_in_run_battle = false
	_daily_submitted = false
	_daily_result_text = ""
	engine.start_match(heroes, d_diff, {
		"seed": d_seed + 77,
		"customDeckCards": full_deck,
		"playerRelics": [d_relic],
		"bossTitle": "📅 " + d_title
	})
	_begin_match_telemetry("daily", d_diff, d_title, str(spec.get("dateKey", "")))
	_play_sfx(_sfx_zoom_in)
	_switch_view(1, false)
	_sync_all()

func _compute_daily_score(won: bool, round_n: int, p1_end: Dictionary) -> int:
	var towers_dest: int = int(p1_end.get("towersDestroyed", 0))
	var hp_sum: int = 0
	for hp_v in p1_end.get("towers", []):
		hp_sum += maxi(0, int(hp_v))
	if won:
		return 1000 + hp_sum * 2 + maxi(0, 14 - round_n) * 40 + towers_dest * 80
	return towers_dest * 80 + round_n * 15

func _puzzle_display_title(p: Dictionary) -> String:
	var raw: String = str(p.get("label", p.get("id", "Puzzle")))
	raw = raw.replace("puzzle - ", "").replace("puzzle_", "").strip_edges()
	return raw if not raw.is_empty() else str(p.get("id", "Puzzle"))

func _refresh_puzzle_button_labels() -> void:
	var done_cnt: int = meta.completed_puzzles.size() if meta != null else 0
	var total_cnt: int = _puzzles_list.size()
	if _puzzle_mode_btn != null:
		_puzzle_mode_btn.text = _t("🧩 Puzzlet (%d/%d)" % [done_cnt, total_cnt], "🧩 Puzzles (%d/%d)" % [done_cnt, total_cnt])
	if _puzzle_pick_btn != null:
		_puzzle_pick_btn.text = _t("Valitse #%d..." % (_selected_puzzle_idx + 1), "Pick #%d..." % (_selected_puzzle_idx + 1))
	if _puzzle_title_lbl != null:
		_puzzle_title_lbl.text = _t("🧩 Classic-haasteet (Puzzlet)", "🧩 Classic Puzzles")
	if _puzzle_close_btn != null:
		_puzzle_close_btn.text = _t("Sulje", "Close")
	if _puzzle_prog_lbl != null:
		_puzzle_prog_lbl.text = _t("Ratkaistu: %d / %d skenaariota" % [done_cnt, total_cnt], "Solved: %d / %d scenarios" % [done_cnt, total_cnt])

func _open_puzzle_panel() -> void:
	if _puzzle_panel == null:
		return
	_refresh_puzzle_button_labels()
	_rebuild_puzzle_list()
	_puzzle_panel.visible = true
	_sync_hud_and_panels()

func _rebuild_puzzle_list() -> void:
	if _puzzle_list_box == null:
		return
	for ch in _puzzle_list_box.get_children():
		ch.queue_free()
	for i in range(_puzzles_list.size()):
		var pz: Dictionary = _puzzles_list[i]
		var pid: String = str(pz.get("id", ""))
		var solved: bool = (meta != null and meta.completed_puzzles.has(pid))
		var ptow: Array = pz.get("playerTowers", [40, 40, 40])
		var etow: Array = pz.get("enemyTowers", [40, 40, 40])
		var mana_v: int = int(pz.get("initialMana", 3))
		var title_s: String = _puzzle_display_title(pz)
		var pt_s := "%s/%s/%s" % [str(ptow[0]) if ptow.size() > 0 else "40", str(ptow[1]) if ptow.size() > 1 else "40", str(ptow[2]) if ptow.size() > 2 else "40"]
		var et_s := "%s/%s/%s" % [str(etow[0]) if etow.size() > 0 else "40", str(etow[1]) if etow.size() > 1 else "40", str(etow[2]) if etow.size() > 2 else "40"]

		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 62)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = "%s #%d · %s\n   %s: %s vs %s · Mana %d" % [
			"✓" if solved else ("▶" if i == _selected_puzzle_idx else "🧩"),
			i + 1,
			title_s,
			_t("Tornit", "Towers"),
			pt_s,
			et_s,
			mana_v
		]
		var bg := Color(0.11, 0.25, 0.16, 0.96) if solved else (Color(0.22, 0.20, 0.36, 0.98) if i == _selected_puzzle_idx else Color(0.11, 0.15, 0.23, 0.96))
		var brd := Color(0.36, 0.86, 0.52, 0.92) if solved else (Color(0.95, 0.80, 0.36, 0.95) if i == _selected_puzzle_idx else Color(0.36, 0.48, 0.68, 0.80))
		_style_button(btn, bg, brd, Color.WHITE, 10, 13, 8, 12)
		var captured_idx := i
		btn.pressed.connect(func():
			_selected_puzzle_idx = captured_idx
			_puzzle_panel.visible = false
			_refresh_puzzle_button_labels()
			_select_game_mode("puzzle")
			_sync_hud_and_panels()
		)
		_puzzle_list_box.add_child(btn)

func _start_puzzle_by_index(idx: int) -> void:
	if _puzzles_list.is_empty():
		return
	var p_idx: int = clampi(idx, 0, _puzzles_list.size() - 1)
	var pz: Dictionary = _puzzles_list[p_idx]
	_active_puzzle_id = str(pz.get("id", "puzzle_%d" % p_idx))
	_in_daily_challenge = false
	_in_run_battle = false
	_tutorial_active = false
	setup_panel.visible = false
	end_panel.visible = false
	run_map_panel.visible = false
	reward_panel.visible = false
	deck_view_panel.visible = false
	inspect_panel.visible = false
	_selected_hand_uid = ""
	_selected_deploy_hero = ""
	_selected_board_unit = null
	_end_handled_for_round = false
	_end_screen_dismissed = false
	_last_xp_summary = ""

	var p_heroes: Array[String] = []
	for h in pz.get("playerHeroes", []):
		var hn: String = str(h)
		if engine.cards_by_name.has(hn) and not p_heroes.has(hn):
			p_heroes.append(hn)
	if p_heroes.is_empty():
		p_heroes = _selected_hero_names()

	var e_heroes: Array = []
	for h in pz.get("enemyHeroes", []):
		var hn: String = str(h)
		if engine.cards_by_name.has(hn) and not e_heroes.has(hn):
			e_heroes.append(hn)

	var p_deck: Array[String] = []
	for c in pz.get("playerDeck", []):
		var cn: String = str(c)
		if engine.cards_by_name.has(cn):
			var ct := str(engine.cards_by_name[cn].get("type", ""))
			if ct in ["Creep", "Spell", "Improvement"]:
				p_deck.append(cn)

	var e_deck: Array[String] = []
	for c in pz.get("enemyDeck", []):
		var cn: String = str(c)
		if engine.cards_by_name.has(cn):
			var ct := str(engine.cards_by_name[cn].get("type", ""))
			if ct in ["Creep", "Spell", "Improvement"]:
				e_deck.append(cn)

	var p_title := "#%d %s" % [p_idx + 1, _puzzle_display_title(pz)]
	var opts := {
		"seed": 50000 + p_idx * 17,
		"allowFewerHeroes": true,
		"bossHeroes": e_heroes,
		"customDeckCards": p_deck,
		"enemyDeckCards": e_deck,
		"playerTowersArr": pz.get("playerTowers", [40, 40, 40]),
		"enemyTowersArr": pz.get("enemyTowers", [40, 40, 40]),
		"initialMana": int(pz.get("initialMana", 3)),
		"creepsFirstTurnAi": int(pz.get("creepsFirstTurnAi", 1)),
		"creepsPerTurnAi": int(pz.get("creepsPerTurnAi", 1)),
		"aiExtraCreeps": pz.get("aiExtraCreeps", []),
		"cardsFirstTurn": int(pz.get("cardsFirstTurn", 5)),
		"cardsPerTurn": int(pz.get("cardsPerTurn", 2)),
		"puzzleId": _active_puzzle_id,
		"puzzleTitle": p_title
	}
	engine.start_match(p_heroes, "normal", opts)
	_begin_match_telemetry("puzzle", "normal", p_title, _active_puzzle_id)
	_play_sfx(_sfx_zoom_in)
	_switch_view(1, false)
	_sync_all()

func _submit_daily_score(score: int, won: bool, round_n: int, towers_dest: int) -> void:
	var hdrs := _beta_headers_json()
	if hdrs.is_empty():
		return
	var spec := _effective_daily_spec()
	var url := _get_server_base_url().rstrip("/") + "/api/daily/submit"
	var http := HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	http.request_completed.connect(func(res: int, code: int, _hdrs: PackedStringArray, body: PackedByteArray):
		http.queue_free()
		if res == HTTPRequest.RESULT_SUCCESS and code == 200:
			var parsed = JSON.parse_string(body.get_string_from_utf8())
			if parsed is Dictionary and bool(parsed.get("ok", false)):
				var rk: int = int(parsed.get("rank", 0))
				var best_sc: int = int(parsed.get("bestScore", score))
				_daily_result_text = _t("📅 Päivähaaste: %d p (Paras: %d p · Sija #%d)", "📅 Daily: %d pts (Best: %d pts · Rank #%d)") % [score, best_sc, rk]
				if end_panel != null and end_panel.visible:
					_sync_hud_and_panels()
	)
	var body_str := JSON.stringify({
		"dateKey": str(spec.get("dateKey", "")),
		"score": score,
		"won": won,
		"rounds": round_n,
		"towersDestroyed": towers_dest,
		"playerName": _get_saved_player_name()
	})
	if http.request(url, hdrs, HTTPClient.METHOD_POST, body_str) != OK:
		http.queue_free()

func _send_quick_end_feedback(rating: String) -> void:
	if rating == "down":
		if fb_down_btn != null:
			fb_down_btn.button_pressed = true
		if fb_up_btn != null:
			fb_up_btn.button_pressed = false
		if fb_cat_bug_btn != null:
			fb_cat_bug_btn.button_pressed = true
		_open_feedback_panel()
		return
	if _end_qfb_sent:
		return
	var hdrs := _beta_headers_json()
	if hdrs.is_empty():
		return
	_end_qfb_sent = true
	if _end_qfb_up_btn != null:
		_end_qfb_up_btn.disabled = true
	if _end_qfb_down_btn != null:
		_end_qfb_down_btn.disabled = true
	if _end_qfb_status_lbl != null:
		_end_qfb_status_lbl.text = _t("Lähetetään...", "Sending...")
	var url := _get_server_base_url().rstrip("/") + "/api/feedback"
	var http := HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	http.request_completed.connect(func(res: int, code: int, _hdrs: PackedStringArray, _body: PackedByteArray):
		http.queue_free()
		if _end_qfb_status_lbl != null:
			_end_qfb_status_lbl.text = _t("✓ Kiitos palautteesta!", "✓ Thanks for the feedback!") if (res == HTTPRequest.RESULT_SUCCESS and code == 200) else _t("Lähetys epäonnistui.", "Send failed.")
	)
	var body_str := JSON.stringify({
		"rating": "up",
		"category": "Ottelu",
		"message": "1-tap 👍",
		"context": _current_context_dict()
	})
	if http.request(url, hdrs, HTTPClient.METHOD_POST, body_str) != OK:
		http.queue_free()
