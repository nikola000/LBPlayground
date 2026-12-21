extends Node3D
## LBPlayground / LBTanks v0.2: one authoritative headless server, one shared match.
## All damage, movement, cooldowns, respawns and results run on the server.

const ArenaVisuals = preload("res://scripts/arena_visuals.gd")
const HudBuilder = preload("res://scripts/hud_builder.gd")
const BubbleSystem = preload("res://scripts/bubble_system.gd")
const SettingsStore = preload("res://scripts/settings_store.gd")
const MapData = preload("res://scripts/map_data.gd")
const SoundSynth = preload("res://scripts/sound_synth.gd")
const BotAI = preload("res://scripts/bot_ai.gd")
const BarrelSystem = preload("res://scripts/barrel_system.gd")
const CoverSystem = preload("res://scripts/cover_system.gd")
const ModeSystem = preload("res://scripts/mode_system.gd")
const TankClasses = preload("res://scripts/tank_classes.gd")
const TankVisuals = preload("res://scripts/tank_visuals.gd")
const LeaderboardStore = preload("res://scripts/leaderboard_store.gd")
const RoomState = preload("res://scripts/room_state.gd")
const JOYSTICK_SCRIPT: Script = preload("res://scripts/virtual_stick.gd")

const PORT: int = 2456
const APP_VERSION: String = "1.0.18"
const GITHUB_REPO: String = "nikola000/LBPlayground"
const PROTOCOL_VERSION: int = 8
const MAX_CLIENTS: int = 8
const MAX_ROOMS: int = 8
const MAX_TOTAL_PEERS: int = 32
const MAX_INPUT_INTERVAL_MS: int = 10
const NAME_MAX_LEN: int = 14
const DEFAULT_SERVER: String = "87.106.165.69"
const ENV_CONFIG_PATH: String = "res://env.cfg"
const ARENA_HALF: float = 28.0
const TANK_RADIUS: float = 1.03
const MOVE_SPEED: float = 7.8
const TURN_SPEED: float = 2.75
const DASH_DURATION: float = 0.28
const DASH_COOLDOWN: float = 4.5
const DASH_SPEED_MULT: float = 2.55
const SHELL_SPEED: float = 24.0
const SHELL_RADIUS: float = 0.19
const SHELL_DAMAGE: int = 34
const POWER_SHELL_DAMAGE: int = 50
const FIRE_COOLDOWN: float = 0.65
const OVERDRIVE_COOLDOWN: float = 0.40
const OVERHEAT_COOLDOWN: float = 1.15
const RESPAWN_SECONDS: float = 2.5
const AUTO_REMATCH_SECONDS: float = 12.0
const SPAWN_PROTECTION: float = 1.5
const ROUND_LENGTH: float = 300.0
const SCORE_TO_WIN: int = 5
const INPUT_HZ: float = 30.0
const SNAPSHOT_HZ: float = 15.0
const BUBBLE_RADIUS: float = 0.95
const BUBBLE_RESPAWN_SIDE: float = 12.0
const BUBBLE_RESPAWN_CENTER: float = 14.0
const BUBBLE_SPOTS = [
	{"pos": Vector2(0.0, 0.0), "mystery": true, "respawn": BUBBLE_RESPAWN_CENTER},
	{"pos": Vector2(-14.0, -14.0), "mystery": false, "respawn": BUBBLE_RESPAWN_SIDE},
	{"pos": Vector2(14.0, 14.0), "mystery": false, "respawn": BUBBLE_RESPAWN_SIDE},
	{"pos": Vector2(14.0, -14.0), "mystery": false, "respawn": BUBBLE_RESPAWN_SIDE},
	{"pos": Vector2(-14.0, 14.0), "mystery": false, "respawn": BUBBLE_RESPAWN_SIDE}
]
const SIDE_BUFF_KINDS = ["repair", "overdrive", "power", "shield"]
const MYSTERY_OUTCOMES = ["overdrive", "power", "shield", "repair", "slow", "overheat", "slow", "overheat"]
const BUBBLE_META = {
	"repair": {"label": "REPAIR", "color": Color("4ce38a"), "hud": "REPAIR +35 HP"},
	"overdrive": {"label": "OVERDRIVE", "color": Color("4ad7ff"), "hud": "OVERDRIVE"},
	"power": {"label": "POWER", "color": Color("ffae3d"), "hud": "POWER SHOT"},
	"shield": {"label": "SHIELD", "color": Color("8cf0ff"), "hud": "SHIELD"},
	"slow": {"label": "SLOW", "color": Color("b87bff"), "hud": "SLOWED"},
	"overheat": {"label": "OVERHEAT", "color": Color("ff6557"), "hud": "OVERHEAT"},
	"mystery": {"label": "?", "color": Color("ffd859"), "hud": "MYSTERY"}
}

const CAMERA_PRESETS = [
	{"name": "OVER-TURRET", "mode": "turret", "back": 10.5, "height": 8.8, "look_ahead": 5.0, "fov": 64.0},
	{"name": "TOP-DOWN", "mode": "top_down", "offset": Vector3(0.0, 34.0, 0.8), "look_ahead": 3.5, "fov": 60.0},
	{"name": "TACTICAL", "mode": "fixed", "offset": Vector3(0.0, 36.0, 12.0), "fov": 62.0},
	{"name": "ANGLED", "mode": "fixed", "offset": Vector3(0.0, 25.0, 17.0), "fov": 63.0}
]
const TURRET_CAM_AIM_SPEED: float = 2.6
const TURRET_CAM_DEADZONE: float = 0.28  # ~16 deg (~18% screen width) buffer where only turret turns, camera stays steady
const DEADZONE_PRESETS = [
	{"name": "LOW (8%)", "value": 0.08},
	{"name": "NORMAL (12%)", "value": 0.12},
	{"name": "HIGH (20%)", "value": 0.20}
]
const SETTINGS_PATH: String = "user://settings.cfg"

const COLORS = [
	Color("e0b341"), Color("4c8ec2"), Color("cf5c4e"), Color("4ea36b"),
	Color("d8833b"), Color("8769b8"), Color("499ea3"), Color("d5dbd6")
]
const QUICK_CHAT_COOLDOWN_MS: int = 1800
const CHAT_BUBBLE_SECONDS: float = 2.6
const QUICK_CHAT_MESSAGES: Array[Dictionary] = [
	{"label": "GG!", "text": "GG!", "color": "ffd166"},
	{"label": "NICE!", "text": "NICE SHOT!", "color": "74f2ce"},
	{"label": "HELP!", "text": "NEED HELP!", "color": "ff8a7a"},
	{"label": "ZONE!", "text": "PUSH ZONE!", "color": "67d9ff"},
	{"label": "WATCH!", "text": "WATCH OUT!", "color": "ffaa69"},
]
const SPAWNS = [
	Vector2(-22, -21), Vector2(22, 21), Vector2(22, -21), Vector2(-22, 21),
	Vector2(0, -23), Vector2(0, 23), Vector2(-23, 0), Vector2(23, 0)
]
# Shared by server collision and client visualization. Coordinates are X,Z.
const COVER_BOXES = [
	Rect2(-11.0, -10.5, 3.2, 6.2),
	Rect2(7.8, 4.3, 3.2, 6.2),
	Rect2(7.8, -10.5, 3.2, 6.2),
	Rect2(-11.0, 4.3, 3.2, 6.2),
	Rect2(-3.2, -18.5, 6.4, 2.4),
	Rect2(-3.2, 16.1, 6.4, 2.4),
	Rect2(-18.5, -2.8, 2.6, 5.6),
	Rect2(15.9, -2.8, 2.6, 5.6)
]

# Shared map data (loaded from maps/labudovo_brdo.json on both server and client).
var map_data: Dictionary = {}

# Server state only; never authoritative on a client.
var players: Dictionary = {}        # id -> {p,yaw,turret,hp,kills,deaths,slot,respawn,shield,cd,throttle,steer,aim,fire,fx,fx_t}
var shells: Array[Dictionary] = [] # {id,p,dir,owner,life,dmg}
var mines: Array[Dictionary] = []  # {id,pos,owner,arm,life}
var bubbles: Array[Dictionary] = [] # {id,spot,pos,kind,mystery,active,respawn}
var barrels: Array[Dictionary] = [] # {id,pos,active,respawn}
var covers: Array[Dictionary] = [] # {id,pos,kind,hp,max_hp,r}
var bubble_rng := RandomNumberGenerator.new()
var next_shell_id: int = 1
var next_mine_id: int = 1
var next_bubble_id: int = 1
var active_match: bool = false
var finished_match: bool = false
var winner_id: int = 0
var time_left: float = ROUND_LENGTH
var rematch_votes: Dictionary = {}
var rematch_countdown: float = 0.0
var snapshot_clock: float = 0.0
var snapshot_full_counter: int = 0
var state_serial: int = 0
var round_id: int = 0
var bot_target_count: int = 0
var bot_difficulty: int = 2
var bot_brains: Dictionary = {}
var game_mode: String = "ffa"
var powerup_freq: String = "normal"
var match_length: String = "normal"
var class_rule: String = "all"
var friendly_fire: bool = false
var sudden_death_enabled: bool = true
var sudden_death_active: bool = false
var room_time_of_day: int = 0
var minimap_enabled: bool = true
var in_lobby: bool = false
var lobby_ready: Dictionary = {}
var team_scores: Dictionary = {1: 0.0, 2: 0.0}
var capture_zone_pos: Vector2 = Vector2(-2.3, 4.5)
var capture_owner: int = 0
var koth_timer: float = 0.0
var koth_spot_idx: int = 0
var lts_round_timer: float = 0.0
var lts_ring_radius: float = 110.0
var lts_round_pause: float = 0.0
var boss_id: int = 0
var vip_ids: Dictionary = {1: 0, 2: 0}
var ctf_cores: Dictionary = {}
var supply_drop: Dictionary = {}
var supply_drop_next_t: float = 0.0
var mvp_awards: Array[Dictionary] = []
var leaderboard: Dictionary = {}
var leaderboard_path: String = LeaderboardStore.DEFAULT_PATH
var rooms: Dictionary = {}          # code -> RoomState
var peer_room: Dictionary = {}      # peer_id -> code
var active_room_code: String = ""
var active_room_private: bool = false
var active_room_host_id: int = 0
var server_default_bots: int = 0

# Client visuals only.
var is_dedicated: bool = false
var connected: bool = false
var in_room: bool = false
var pending_room_action: String = "quick_play"
var pending_room_code: String = ""
var current_room_code: String = ""
var current_room_private: bool = false
var current_room_host_id: int = 0
var public_rooms_cache: Array = []
var tank_pool: Array[Dictionary] = []
var visual_tanks: Dictionary = {}   # peer -> {root,turret,barrel,health,tag,shield,aim_guide,peer}
var visual_shells: Dictionary = {}  # shell_id -> Node3D
var visual_bubbles: Dictionary = {} # bubble_id -> {root,orb,ring,label,base_y}
var visual_barrels: Dictionary = {} # barrel_id -> Node3D
var visual_covers: Dictionary = {} # cover_id -> Dictionary view
var visual_mines: Dictionary = {}   # mine_id -> Node3D
var capture_zone_view: Dictionary = {}
var targets: Dictionary = {}       # peer -> [Vector2,hull_angle,turret_angle,hp,...]
var tank_motion: Dictionary = {}   # peer -> {pos, yaw, vel, yaw_vel, recv_ms}
var shell_targets: Dictionary = {}
var shell_motion: Dictionary = {}   # shell_id -> {pos, vel, recv_ms}
var shell_launches: Dictionary = {} # Short cosmetic bridge; never used for hits.
var current_result: Dictionary = {}
var last_state_serial: int = -1
var last_lifecycle_serial: int = -1
var lifecycle_count: int = 0
var input_clock: float = 0.0
var my_vote: bool = false
var last_aim: Vector2 = Vector2(0, -1)
var world_root: Node3D
var camera: Camera3D
var local_drive: Control
var local_aim: Control
var menu_panel: PanelContainer
var name_field: LineEdit
var server_field: LineEdit
var server_online_btn: Button
var server_local_btn: Button
var connect_btn: Button
var menu_status: Label
var hud: Control
var scores_panel: Control
var scoreboard: Label
var health_label: Label
var timer_label: Label
var match_label: Label
var end_panel: PanelContainer
var result_label: Label
var rematch_btn: Button
var disconnect_btn: Button
var sound_cache: Dictionary = {}
var sfx_pool: Array[AudioStreamPlayer] = []
var sfx_pool_idx: int = 0
var engine_player: AudioStreamPlayer
var tread_pool: Array[MeshInstance3D] = []
var tread_idx: int = 0
var last_tread_pos: Dictionary = {}
var scorch_pool: Array[MeshInstance3D] = []
var scorch_idx: int = 0
var damage_smoke_clock: float = 0.0
var preferred_color_idx: int = -1
var color_picker_btns: Array[Button] = []
var preferred_class_idx: int = 0
var class_picker_btns: Array[Button] = []
var class_desc_label: Label
var class_stats_row: HBoxContainer
var class_toggle_btn: Button
var preferred_mode: String = "ffa"
var preferred_bots: int = 0
var preferred_powerup_freq: String = "normal"
var menu_mode_touched: bool = false
var menu_bots_touched: bool = false
var mode_picker_btns: Array[Button] = []
var mode_desc_label: Label
var bot_picker_btns: Array[Button] = []
var powerup_picker_btns: Array[Button] = []
var powerup_toggle_btn: Button
var lobby_powerup_btn: Button
var lobby_desc_label: Label
var lobby_fill_bots_btn: Button
var lobby_len_btn: Button
var lobby_crule_btn: Button
var lobby_ff_btn: Button
var lobby_sd_btn: Button
var lobby_tod_btn: Button
var lobby_minimap_btn: Button
var leave_confirm_panel: PanelContainer
var end_mvp_label: Label
var end_mode_btn: Button
var end_bots_btn: Button
var end_bdiff_btn: Button
var end_powerup_btn: Button
var end_class_btn: Button
var end_lobby_btn: Button
var settings_tab_btns: Array[Button] = []
var settings_tab_panels: Array[VBoxContainer] = []
var settings_active_tab: int = 0
var lobby_class_btn: Button
var streak_banner_label: Label
var streak_banner_timer: float = 0.0
var streak_banner_age: float = 0.0
var last_announced_round: int = 0
var killer_banner: PanelContainer
var killer_banner_label: Label
var respawn_class_bar: PanelContainer
var respawn_class_btns: Array[Button] = []
var solo_practice_bar: HBoxContainer
var solo_bot_btn: Button
var solo_diff_btn: Button
var solo_class_btn: Button
var solo_stats_label: Label
var spectate_bar: HBoxContainer
var spectate_label: Label
var spectate_target_id: int = 0
var practice_last_dmg: int = 0
var practice_last_dist: float = 0.0
var practice_hit_log: Array[Dictionary] = []
var chat_button: Button
var quick_chat_bar: PanelContainer
var chat_bubble_timers: Dictionary = {}
var last_local_chat_ms: int = 0
var killer_cam_id: int = 0
var killer_cam_name: String = ""
var killer_cam_class: int = -1
var killer_cam_focus: Vector3 = Vector3.ZERO
var debug_label: Label
var debug_panel: PanelContainer
var debug_button: Button
var hud_safe: Control
var settings_button: Button
var settings_panel: PanelContainer
var camera_mode_btn: Button
var time_of_day_btn: Button
var sound_toggle_btn: Button
var volume_slider: HSlider
var volume_value_label: Label
var haptic_toggle_btn: Button
var minimap_pos_btn: Button
var hud_hand_btn: Button
var hud_scale_slider: HSlider
var hud_scale_label: Label
var hud_opacity_slider: HSlider
var hud_opacity_label: Label
var aim_guide_btn: Button
var deadzone_btn: Button
var shake_toggle_btn: Button
var dev_mode_btn: Button
var bots_toggle_btn: Button
var mode_toggle_btn: Button
var lobby_open_btn: Button
var lobby_panel: PanelContainer
var lobby_meta_label: Label
var lobby_mode_btn: Button
var lobby_bots_btn: Button
var lobby_bdiff_btn: Button
var lobby_swap_btn: Button
var lobby_players_label: Label
var lobby_ready_btn: Button
var lobby_room_label: Label
var lobby_privacy_btn: Button
var lobby_copy_btn: Button
var room_badge_btn: Button
var room_code_field: LineEdit
var private_room_btn: Button
var join_code_btn: Button
var browse_rooms_btn: Button
var rooms_panel: PanelContainer
var rooms_list_box: VBoxContainer
var rooms_empty_label: Label
var menu_tank_preview: Control
var mobile_home_stack: Control
var mobile_loadout_sheet: PanelContainer
var mobile_match_sheet: PanelContainer
var mobile_code_sheet: PanelContainer
var mobile_loadout_summary: Label
var mobile_match_summary: Label
var mobile_color_dot: Panel
var tank_stats_panel: PanelContainer
var tank_stats_select_btns: Array[Button] = []
var tank_stats_cards: Array[PanelContainer] = []
var leaderboard_panel: PanelContainer
var leaderboard_rows: Array[Dictionary] = []
var leaderboard_empty_label: Label
var leaderboard_profile_label: Label
var how_to_play_panel: PanelContainer
var update_modal: PanelContainer
var update_modal_title: Label
var update_modal_body: Label
var update_progress_bar: ProgressBar
var update_status_label: Label
var update_download_btn: Button
var update_close_btn: Button
var update_check_http: HTTPRequest
var update_dl_http: HTTPRequest
var update_downloading: bool = false
var update_latest_version: String = ""
var update_download_url: String = ""
var update_download_path: String = ""
var loading_overlay: Control
var loading_bar: ProgressBar
var loading_status_label: Label
var loading_elapsed: float = 0.0
var loading_active: bool = false
var onboarding_seen: bool = false
var effect_label: Label
var feed_label: Label
var minimap: Control
var minimap_overlay: ColorRect
var minimap_expanded: Control
var scoreboard_overlay: ColorRect
var scoreboard_header_meta: Label
var scoreboard_rows: Array[Dictionary] = []
var scoreboard_empty_label: Label
var scoreboard_tab_held: bool = false
var end_title_label: Label
var end_subtitle_label: Label
var end_rows: Array[Dictionary] = []
var end_ready_label: Label
var reload_bar: ProgressBar
var reload_timer: float = 0.0
var reload_duration: float = FIRE_COOLDOWN
var dash_bar: ProgressBar
var dash_button: Button
var scope_button: Button
var scope_active: bool = false
var scope_blend: float = 0.0
var scope_pitch_offset: float = 0.0
var local_dash_cd: float = 0.0
var combat_overlay: Control
var damage_flash: float = 0.0
var low_hp_pulse: float = 0.0
var low_hp_phase: float = 0.0
var hit_indicators: Array[Dictionary] = []
var minimap_pings: Array[Dictionary] = []
var hit_marker_label: Label
var feed_entries: Array[Dictionary] = []
var hit_marker_timer: float = 0.0
var hit_marker_kill: bool = false
var player_name: String = ""
var camera_preset_index: int = 0
var time_of_day_idx: int = 0
var sound_enabled: bool = true
var master_volume: float = 0.50
var haptic_enabled: bool = true
var minimap_pos_idx: int = 0
var hud_scale: float = 1.0
var hud_opacity: float = 0.92
var left_handed_hud: bool = false
var stick_deadzone: float = 0.12
var aim_guide_enabled: bool = false
var camera_shake_enabled: bool = true
var dev_mode_enabled: bool = false
var camera_shake: float = 0.0
var free_look_offset: float = 0.0
var free_look_touch_id: int = -1
var free_look_rmb: bool = false
var bubble_anim_time: float = 0.0
var connection_label: Label
var health_bar: ProgressBar
var input_sequence: int = 0
var last_input: Vector2 = Vector2.ZERO
var last_snapshot_ms: int = 0
var ping_ms: int = -1
var ping_clock: float = 0.0
var input_focused: bool = true
var camera_follow_target: Vector3 = Vector3.ZERO
var camera_anchor: Vector3 = Vector3.ZERO
var camera_anchor_init: bool = false
var camera_yaw: float = 0.0
var camera_look_offset: Vector3 = Vector3.ZERO
var turret_world_yaws: Dictionary = {}
var local_turret_yaw: float = 0.0
var local_turret_initialized: bool = false
var local_pred_init: bool = false
var local_pred_pos: Vector2 = Vector2.ZERO
var local_pred_yaw: float = 0.0
var local_pred_dash_t: float = 0.0
var local_auth_valid: bool = false
var local_auth_pos: Vector2 = Vector2.ZERO
var local_auth_yaw: float = 0.0
var pending_inputs: Array[Dictionary] = []
var minimap_redraw_clock: float = 0.0
var idle_input_ticks: int = 0
var last_sent_active: bool = false
var local_aim_active: bool = false
var mouse_aim_used: bool = false
var snapshot_count: int = 0
var peak_snapshot_gap_ms: int = 0
var net_snap_interval_ms: float = 67.0
var net_jitter_ms: float = 0.0
var frame_ms: float = 0.0
var peak_frame_ms: float = 0.0
var peak_snapshot_work_us: int = 0

func _ready() -> void:
	map_data = MapData.load_map()
	capture_zone_pos = ModeSystem.get_capture_zone_center(map_data)
	multiplayer.peer_connected.connect(_peer_connected)
	multiplayer.peer_disconnected.connect(_peer_disconnected)
	multiplayer.connected_to_server.connect(_connected_to_server)
	multiplayer.connection_failed.connect(_connection_failed)
	multiplayer.server_disconnected.connect(_server_disconnected)
	is_dedicated = OS.has_feature("dedicated_server") or "--server" in OS.get_cmdline_user_args()
	if is_dedicated:
		_launch_server()
		return
	_configure_input()
	_load_settings()
	_build_world()
	tread_pool = ArenaVisuals.create_tread_pool(world_root, 480)
	scorch_pool = ArenaVisuals.create_scorch_pool(world_root, 64)
	capture_zone_view = ArenaVisuals.create_capture_zone_view(world_root, capture_zone_pos, MapData.get_ground_height(map_data, capture_zone_pos), ModeSystem.CAPTURE_RADIUS)
	_prepare_tank_pool()
	_build_ui()
	_apply_settings()
	_update_safe_area()
	get_viewport().size_changed.connect(_update_safe_area)
	_warm_tank_pool()
	sound_cache = SoundSynth.build_all()
	var master_idx: int = AudioServer.get_bus_index("Master")
	if master_idx >= 0 and AudioServer.get_bus_effect_count(master_idx) == 0:
		var limiter := AudioEffectLimiter.new()
		limiter.ceiling_db = -1.5
		limiter.threshold_db = -4.0
		AudioServer.add_bus_effect(master_idx, limiter)
	for _i in range(16):
		var ap := AudioStreamPlayer.new()
		ap.volume_db = -6.0
		add_child(ap)
		sfx_pool.append(ap)
	if not onboarding_seen and DisplayServer.get_name() != "headless" and is_instance_valid(how_to_play_panel):
		how_to_play_panel.visible = true
	if DisplayServer.get_name() != "headless" and is_instance_valid(loading_overlay):
		loading_overlay.visible = true
		loading_overlay.modulate.a = 1.0
		loading_elapsed = 0.0
		loading_active = true
		if is_instance_valid(loading_bar):
			loading_bar.value = 18.0
		if is_instance_valid(loading_status_label):
			loading_status_label.text = "LOADING LABUDOVO BRDO..."
	if DisplayServer.get_name() != "headless":
		call_deferred("_start_update_check")

func _exit_tree() -> void:
	if is_instance_valid(engine_player):
		engine_player.stop()
		engine_player.stream = null
	for ap in sfx_pool:
		if is_instance_valid(ap):
			ap.stop()
			ap.stream = null
	sound_cache.clear()

# ----------------------------- SERVER ------------------------------

func _launch_server() -> void:
	var enet := ENetMultiplayerPeer.new()
	var err: Error = enet.create_server(PORT, MAX_TOTAL_PEERS)
	if err != OK:
		push_error("Cannot bind UDP %d: %s" % [PORT, error_string(err)])
		get_tree().quit(1)
		return
	enet.host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	multiplayer.multiplayer_peer = enet
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--bots="):
			server_default_bots = clampi(int(arg.trim_prefix("--bots=")), 0, BotAI.MAX_BOTS)
			bot_target_count = server_default_bots
		elif arg.begins_with("--leaderboard="):
			leaderboard_path = arg.trim_prefix("--leaderboard=")
	leaderboard = LeaderboardStore.load_store(leaderboard_path)
	bubble_rng.randomize()
	_reset_bubbles()
	BarrelSystem.reset_barrels(self)
	CoverSystem.reset_covers(self)
	print("LBPLAYGROUND_READY udp=%d max_clients=%d max_rooms=%d physics_fps=%d bots=%d" % [PORT, MAX_CLIENTS, MAX_ROOMS, Engine.physics_ticks_per_second, server_default_bots])

func _bind_room(room: RoomState) -> void:
	active_room_code = room.code
	active_room_private = room.is_private
	active_room_host_id = room.host_id
	players = room.players
	shells = room.shells
	mines = room.mines
	bubbles = room.bubbles
	barrels = room.barrels
	covers = room.covers
	bot_brains = room.bot_brains
	bot_target_count = room.bot_target_count
	bot_difficulty = room.bot_difficulty
	next_shell_id = room.next_shell_id
	next_mine_id = room.next_mine_id
	next_bubble_id = room.next_bubble_id
	active_match = room.active_match
	finished_match = room.finished_match
	winner_id = room.winner_id
	time_left = room.time_left
	rematch_votes = room.rematch_votes
	rematch_countdown = room.rematch_countdown
	snapshot_clock = room.snapshot_clock
	state_serial = room.state_serial
	round_id = room.round_id
	game_mode = room.game_mode
	powerup_freq = room.powerup_freq
	match_length = room.match_length
	class_rule = room.class_rule
	friendly_fire = room.friendly_fire
	sudden_death_enabled = room.sudden_death_enabled
	sudden_death_active = room.sudden_death_active
	room_time_of_day = room.time_of_day
	minimap_enabled = room.minimap_enabled
	in_lobby = room.in_lobby
	lobby_ready = room.lobby_ready
	team_scores = room.team_scores
	capture_owner = room.capture_owner
	capture_zone_pos = room.capture_zone_pos
	koth_timer = room.koth_timer
	koth_spot_idx = room.koth_spot_idx
	lts_round_timer = room.lts_round_timer
	lts_ring_radius = room.lts_ring_radius
	lts_round_pause = room.lts_round_pause
	boss_id = room.boss_id
	vip_ids = room.vip_ids
	ctf_cores = room.ctf_cores
	supply_drop = room.supply_drop
	supply_drop_next_t = room.supply_drop_next_t
	mvp_awards = room.mvp_awards

func _unbind_room(room: RoomState) -> void:
	room.is_private = active_room_private
	room.host_id = active_room_host_id
	room.players = players
	room.shells = shells
	room.mines = mines
	room.bubbles = bubbles
	room.barrels = barrels
	room.covers = covers
	room.bot_brains = bot_brains
	room.bot_target_count = bot_target_count
	room.bot_difficulty = bot_difficulty
	room.next_shell_id = next_shell_id
	room.next_mine_id = next_mine_id
	room.next_bubble_id = next_bubble_id
	room.active_match = active_match
	room.finished_match = finished_match
	room.winner_id = winner_id
	room.time_left = time_left
	room.rematch_votes = rematch_votes
	room.rematch_countdown = rematch_countdown
	room.snapshot_clock = snapshot_clock
	room.state_serial = state_serial
	room.round_id = round_id
	room.game_mode = game_mode
	room.powerup_freq = powerup_freq
	room.match_length = match_length
	room.class_rule = class_rule
	room.friendly_fire = friendly_fire
	room.sudden_death_enabled = sudden_death_enabled
	room.sudden_death_active = sudden_death_active
	room.time_of_day = room_time_of_day
	room.minimap_enabled = minimap_enabled
	room.in_lobby = in_lobby
	room.lobby_ready = lobby_ready
	room.team_scores = team_scores
	room.capture_owner = capture_owner
	room.capture_zone_pos = capture_zone_pos
	room.koth_timer = koth_timer
	room.koth_spot_idx = koth_spot_idx
	room.lts_round_timer = lts_round_timer
	room.lts_ring_radius = lts_ring_radius
	room.lts_round_pause = lts_round_pause
	room.boss_id = boss_id
	room.vip_ids = vip_ids
	room.ctf_cores = ctf_cores
	room.supply_drop = supply_drop
	room.supply_drop_next_t = supply_drop_next_t
	room.mvp_awards = mvp_awards
	active_room_code = ""
	active_room_private = false
	active_room_host_id = 0

func _get_peer_room(peer_id: int) -> RoomState:
	if not peer_room.has(peer_id):
		return null
	var code: String = str(peer_room[peer_id])
	return rooms.get(code, null)

func _generate_room_code() -> String:
	for _attempt in range(64):
		var code: String = "%04d" % bubble_rng.randi_range(1000, 9999)
		if not rooms.has(code):
			return code
	for n in range(1000, 10000):
		var code: String = "%04d" % n
		if not rooms.has(code):
			return code
	return "9999"

func _sanitize_room_code(raw: String) -> String:
	var out: String = ""
	for i in range(raw.length()):
		var ch: String = raw.substr(i, 1)
		var c: int = ch.unicode_at(0)
		if c >= 48 and c <= 57:
			out += ch
			if out.length() >= 4:
				break
	return out

func _create_room_internal(creator_id: int, is_private: bool, mode_name: String, bots: int, pfreq: String = "normal", start_in_lobby: bool = false) -> RoomState:
	if rooms.size() >= MAX_ROOMS:
		return null
	var valid_mode: String = mode_name if ModeSystem.MODES.has(mode_name) else "ffa"
	var valid_pfreq: String = BubbleSystem.sanitize_freq(pfreq)
	var clamped_bots: int = clampi(bots, 0, BotAI.MAX_BOTS)
	var code: String = _generate_room_code()
	var room := RoomState.new(code, is_private, creator_id, valid_mode, clamped_bots, ROUND_LENGTH, valid_pfreq, start_in_lobby)
	room.capture_zone_pos = ModeSystem.get_capture_zone_center(map_data)
	rooms[code] = room
	_bind_room(room)
	_reset_bubbles()
	BarrelSystem.reset_barrels(self)
	CoverSystem.reset_covers(self)
	_unbind_room(room)
	print("ROOM_CREATED code=%s priv=%s mode=%s bots=%d pfreq=%s host=%d rooms=%d" % [code, str(is_private), valid_mode, clamped_bots, valid_pfreq, creator_id, rooms.size()])
	return room

func _find_quick_play_room(preferred_mode_name: String) -> RoomState:
	var best_match: RoomState = null
	var best_match_humans: int = -1
	var best_any: RoomState = null
	var best_any_humans: int = -1
	for code in rooms.keys():
		var r: RoomState = rooms[code]
		if r.is_private:
			continue
		var h: int = r.human_count()
		if h >= MAX_CLIENTS:
			continue
		if r.game_mode == preferred_mode_name and h > best_match_humans:
			best_match = r
			best_match_humans = h
		if h > best_any_humans:
			best_any = r
			best_any_humans = h
	return best_match if best_match != null else best_any

func _build_public_room_list() -> Array:
	var out: Array = []
	for code in rooms.keys():
		var r: RoomState = rooms[code]
		if r.is_private:
			continue
		out.append({
			"code": r.code,
			"mode": r.game_mode,
			"humans": r.human_count(),
			"bots": r.bot_count(),
			"max": MAX_CLIENTS,
			"active": r.active_match,
			"host": r.host_name(),
			"tod": r.time_of_day,
			"bdiff": r.bot_difficulty
		})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["humans"]) > int(b["humans"]))
	return out

func _is_connected_enet_peer(pid: int) -> bool:
	if pid <= 0 or multiplayer.multiplayer_peer == null:
		return false
	var enet: ENetMultiplayerPeer = multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet == null:
		return false
	if not (pid in multiplayer.get_peers()):
		return false
	var peer_obj: ENetPacketPeer = enet.get_peer(pid)
	return peer_obj != null and peer_obj.get_state() == ENetPacketPeer.STATE_CONNECTED

func _room_human_peers() -> Array[int]:
	var out: Array[int] = []
	if not is_dedicated or multiplayer.multiplayer_peer == null:
		return out
	var enet: ENetMultiplayerPeer = multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet == null:
		return out
	var connected_peers: PackedInt32Array = multiplayer.get_peers()
	for id in players.keys():
		var pid: int = int(id)
		if pid > 0 and pid in connected_peers:
			var peer_obj: ENetPacketPeer = enet.get_peer(pid)
			if peer_obj != null and peer_obj.get_state() == ENetPacketPeer.STATE_CONNECTED:
				out.append(pid)
	return out

func _room_combat_event(kind: int, pos: Vector2, owner: int = 0) -> void:
	for pid in _room_human_peers():
		combat_event.rpc_id(pid, kind, pos, owner)

func _room_feed_event(text: String, color_hex: String = "f0f4ec") -> void:
	for pid in _room_human_peers():
		feed_event.rpc_id(pid, text, color_hex)

func _room_streak_event(killer_id: int, killer_name: String, label: String, count: int) -> void:
	for pid in _room_human_peers():
		streak_event.rpc_id(pid, killer_id, killer_name, label, count)

func _room_quick_chat_event(sender_id: int, msg_idx: int) -> void:
	for pid in _room_human_peers():
		quick_chat_event.rpc_id(pid, sender_id, msg_idx)

func _admit_peer_to_room(id: int, room: RoomState, req_name: String = "", req_color: int = -1, req_class: int = 0) -> bool:
	if peer_room.has(id):
		_remove_peer_from_room(id)
	_bind_room(room)
	var slot: int = _available_slot()
	if slot == -1:
		for oid in players.keys():
			if int(oid) < 0:
				BotAI._remove_bot(self, int(oid))
				slot = _available_slot()
				break
	if slot == -1:
		_unbind_room(room)
		return false
	var cidx: int = TankClasses.clamp_class(req_class)
	var fresh: Dictionary = _initial_player(slot, cidx)
	var clean_name: String = _sanitize_name(req_name, slot)
	if not clean_name.is_empty():
		fresh["name"] = clean_name
	if req_color >= 0 and req_color < COLORS.size():
		fresh["color_idx"] = req_color
	if ModeSystem.is_team_mode(game_mode):
		fresh["team"] = ModeSystem.assign_team(self, id)
	if not _place_player_at_free_spawn(fresh, id):
		_unbind_room(room)
		return false
	players[id] = fresh
	peer_room[id] = room.code
	if active_room_host_id == 0:
		active_room_host_id = id
	rematch_votes.clear()
	print("JOIN peer=%d room=%s slot=%d clients=%d" % [id, room.code, slot, players.size()])
	if _is_connected_enet_peer(id):
		room_joined.rpc_id(id, room.code, active_room_private, active_room_host_id)
	if not BotAI.sync_bots(self):
		if players.size() >= 2 and not active_match and not finished_match and not in_lobby:
			_start_round(true)
		else:
			_send_lifecycle()
	_unbind_room(room)
	return true

func _remove_peer_from_room(id: int) -> void:
	var room: RoomState = _get_peer_room(id)
	if room == null:
		return
	peer_room.erase(id)
	_bind_room(room)
	players.erase(id)
	rematch_votes.erase(id)
	lobby_ready.erase(id)
	for i in range(shells.size() - 1, -1, -1):
		if int(shells[i]["owner"]) == id:
			shells.remove_at(i)
	if BotAI.human_count(self) == 0:
		BotAI.clear_bots(self)
		in_lobby = false
		lobby_ready.clear()
		var closed_code: String = room.code
		_unbind_room(room)
		rooms.erase(closed_code)
		print("ROOM_CLOSED code=%s remaining=%d" % [closed_code, rooms.size()])
		return
	if active_room_host_id == id:
		var next_host: int = 0
		for pid in players.keys():
			if int(pid) > 0 and (next_host == 0 or int(pid) < next_host):
				next_host = int(pid)
		active_room_host_id = next_host
		if players.has(next_host):
			_room_feed_event("%s is now the Room Host" % str(players[next_host].get("name", "Player")), "ffd166")
	if players.size() < 2:
		active_match = false
		finished_match = false
		winner_id = 0
		time_left = ROUND_LENGTH
		rematch_votes.clear()
	elif finished_match and _all_humans_voted_rematch():
		_start_round()
	elif in_lobby and _all_humans_ready_lobby():
		_start_round()
	print("LEFT peer=%d room=%s clients=%d" % [id, room.code, players.size()])
	_send_lifecycle()
	_unbind_room(room)

func _peer_connected(id: int) -> void:
	if not is_dedicated:
		return
	print("PEER_CONNECTED peer=%d (awaiting room request)" % id)

func _peer_disconnected(id: int) -> void:
	if not is_dedicated:
		return
	_remove_peer_from_room(id)

@rpc("any_peer", "call_remote", "reliable", 4)
func request_quick_play(_mode_name: String = "ffa", bots: int = 0, req_name: String = "", req_color: int = -1, req_class: int = 0, pfreq: String = "normal") -> void:
	if not is_dedicated or not multiplayer.is_server():
		return
	var id: int = multiplayer.get_remote_sender_id()
	# Quick Play always matches into FFA so players never fragment across modes.
	var valid_mode: String = "ffa"
	var room: RoomState = _find_quick_play_room(valid_mode)
	if room == null:
		var use_bots: int = bots if bots > 0 else server_default_bots
		room = _create_room_internal(id, false, valid_mode, use_bots, pfreq, false)
		if room == null:
			if _is_connected_enet_peer(id):
				room_join_error.rpc_id(id, "Server is full (max %d rooms)." % MAX_ROOMS)
			return
	if not _admit_peer_to_room(id, room, req_name, req_color, req_class):
		if _is_connected_enet_peer(id):
			room_join_error.rpc_id(id, "Room #%s is full." % room.code)

@rpc("any_peer", "call_remote", "reliable", 4)
func request_create_room(is_private: bool = true, mode_name: String = "ffa", bots: int = 0, req_name: String = "", req_color: int = -1, req_class: int = 0, pfreq: String = "normal") -> void:
	if not is_dedicated or not multiplayer.is_server():
		return
	var id: int = multiplayer.get_remote_sender_id()
	# Custom rooms open in Match Lobby so players can configure mode, rules, bots, and teams.
	var room: RoomState = _create_room_internal(id, is_private, mode_name, bots, pfreq, true)
	if room == null:
		if _is_connected_enet_peer(id):
			room_join_error.rpc_id(id, "Server is full (max %d rooms)." % MAX_ROOMS)
		return
	if not _admit_peer_to_room(id, room, req_name, req_color, req_class):
		rooms.erase(room.code)
		if _is_connected_enet_peer(id):
			room_join_error.rpc_id(id, "Could not join created room.")

@rpc("any_peer", "call_remote", "reliable", 4)
func request_join_room(raw_code: String, req_name: String = "", req_color: int = -1, req_class: int = 0) -> void:
	if not is_dedicated or not multiplayer.is_server():
		return
	var id: int = multiplayer.get_remote_sender_id()
	var code: String = _sanitize_room_code(raw_code)
	if code.length() != 4 or not rooms.has(code):
		if _is_connected_enet_peer(id):
			room_join_error.rpc_id(id, "Room #%s not found." % (code if not code.is_empty() else "????"))
		return
	var room: RoomState = rooms[code]
	if room.human_count() >= MAX_CLIENTS:
		if _is_connected_enet_peer(id):
			room_join_error.rpc_id(id, "Room #%s is full (%d/%d)." % [code, room.human_count(), MAX_CLIENTS])
		return
	if not _admit_peer_to_room(id, room, req_name, req_color, req_class):
		if _is_connected_enet_peer(id):
			room_join_error.rpc_id(id, "Could not join room #%s." % code)

@rpc("any_peer", "call_remote", "reliable", 4)
func request_room_list() -> void:
	if not is_dedicated or not multiplayer.is_server():
		return
	var id: int = multiplayer.get_remote_sender_id()
	if _is_connected_enet_peer(id):
		receive_room_list.rpc_id(id, _build_public_room_list())

@rpc("any_peer", "call_remote", "reliable", 4)
func request_set_room_privacy(is_private: bool) -> void:
	if not is_dedicated or not multiplayer.is_server():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	var room: RoomState = _get_peer_room(sender_id)
	if room == null:
		return
	_bind_room(room)
	if active_room_host_id != 0 and sender_id != active_room_host_id:
		if _is_connected_enet_peer(sender_id):
			feed_event.rpc_id(sender_id, "Only the Room Host can change room privacy.", "ffcf70")
		_unbind_room(room)
		return
	if active_room_private != is_private:
		active_room_private = is_private
		var pname: String = str(players[sender_id].get("name", "Host")) if players.has(sender_id) else "Host"
		_room_feed_event("%s set room #%s to %s" % [pname, active_room_code, "PRIVATE" if is_private else "PUBLIC"], "ffd166")
		_send_lifecycle()
	_unbind_room(room)

@rpc("authority", "call_remote", "reliable", 4)
func room_joined(code: String, is_private: bool, host_id: int) -> void:
	if is_dedicated:
		return
	in_room = true
	current_room_code = code
	current_room_private = is_private
	current_room_host_id = host_id
	get_viewport().gui_release_focus()
	if is_instance_valid(menu_panel):
		menu_panel.visible = false
	if is_instance_valid(menu_tank_preview):
		menu_tank_preview.call("set_active", false)
	if is_instance_valid(rooms_panel):
		rooms_panel.visible = false
	if is_instance_valid(settings_panel):
		settings_panel.visible = false
	if is_instance_valid(leave_confirm_panel):
		leave_confirm_panel.visible = false
	if is_instance_valid(tank_stats_panel):
		tank_stats_panel.visible = false
	_close_mobile_sheets()
	if is_instance_valid(settings_button):
		settings_button.button_pressed = false
	if is_instance_valid(hud):
		hud.visible = true
	my_vote = false
	print("CLIENT_JOINED_ROOM code=%s priv=%s host=%d" % [code, str(is_private), host_id])

@rpc("authority", "call_remote", "reliable", 4)
func room_join_error(reason: String) -> void:
	if is_dedicated:
		return
	_reset_connection(reason)

@rpc("authority", "call_remote", "reliable", 4)
func receive_room_list(room_list: Array) -> void:
	if is_dedicated:
		return
	public_rooms_cache = room_list
	HudBuilder.populate_rooms_list(self, room_list)

func _available_slot() -> int:
	for slot in range(MAX_CLIENTS):
		var used: bool = false
		for state in players.values():
			if int(state["slot"]) == slot:
				used = true
				break
		if not used:
			return slot
	return -1

func _map_spawns() -> Array:
	var sp: Array = map_data.get("spawns", [])
	return sp if not sp.is_empty() else SPAWNS

func _map_bubble_spots() -> Array:
	var bs: Array = map_data.get("bubble_spots", [])
	return bs if not bs.is_empty() else BUBBLE_SPOTS

func _initial_player(slot: int, class_idx: int = 0) -> Dictionary:
	var sp_list: Array = _map_spawns()
	var pos: Vector2 = sp_list[slot % sp_list.size()]
	var facing: Vector2 = -pos.normalized() if pos.length_squared() > 0.01 else Vector2(0.0, -1.0)
	var direction_angle: float = atan2(-facing.x, -facing.y)
	var cidx: int = TankClasses.clamp_class(class_idx)
	return {
		"slot": slot, "p": pos, "yaw": direction_angle, "turret": direction_angle,
		"hp": TankClasses.max_hp(cidx), "kills": 0, "deaths": 0, "respawn": 0.0, "shield": SPAWN_PROTECTION,
		"cd": 0.0, "throttle": 0.0, "steer": 0.0, "aim": Vector2.ZERO, "fire": false,
		"seq": -1, "input_ms": 0, "fx": "", "fx_t": 0.0,
		"name": "P%d" % (slot + 1), "last_rpc_ms": 0, "rate_drops": 0,
		"last_name_ms": 0, "last_ping_ms": 0, "ping_ms": -1,
		"dmg_dealt": 0, "dmg_taken": 0, "healed": 0,
		"shots_fired": 0, "shots_hit": 0,
		"color_idx": -1, "streak": 0, "best_streak": 0,
		"dash_t": 0.0, "dash_cd": 0.0,
		"team": 0, "class_idx": cidx, "pending_class_idx": cidx,
		"last_lb_ms": 0
	}

func _pick_smart_spawn(spawning_id: int) -> Dictionary:
	var pool: Array = map_data.get("candidate_spots", [])
	if pool.is_empty():
		pool = _map_spawns()
	var alive_others: Array[Vector2] = []
	for oid in players.keys():
		if oid == spawning_id:
			continue
		var os: Dictionary = players[oid]
		if int(os.get("hp", 0)) > 0:
			alive_others.append(Vector2(os["p"]))
	var safe_candidates: Array[Dictionary] = []
	var fallback_candidates: Array[Dictionary] = []
	for raw_p in pool:
		var p: Vector2 = Vector2(raw_p)
		if _position_blocked(p, spawning_id):
			continue
		if alive_others.is_empty():
			safe_candidates.append({"pos": p, "score": 0.0})
			continue
		var min_dist: float = 1e9
		for ep in alive_others:
			min_dist = minf(min_dist, p.distance_to(ep))
		var band_score: float = min_dist if min_dist <= 75.0 else (75.0 - (min_dist - 75.0) * 0.25)
		if min_dist >= 22.0:
			safe_candidates.append({"pos": p, "score": band_score})
		else:
			fallback_candidates.append({"pos": p, "score": min_dist})
	var chosen_pool: Array[Dictionary] = safe_candidates if not safe_candidates.is_empty() else fallback_candidates
	if chosen_pool.is_empty():
		return {"ok": false, "pos": Vector2.ZERO}
	if not alive_others.is_empty():
		chosen_pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) > float(b["score"]))
	var top_count: int = chosen_pool.size() if alive_others.is_empty() else mini(48, chosen_pool.size())
	var idx: int = bubble_rng.randi_range(0, top_count - 1)
	return {"ok": true, "pos": Vector2(chosen_pool[idx]["pos"])}


func _place_player_at_free_spawn(state: Dictionary, spawning_id: int) -> bool:
	# Prefer a smart unblocked candidate spot with healthy enemy spacing, then fall back to _map_spawns().
	# Strict collision checks here never use movement's overlap-escape exception.
	var pick: Dictionary = _pick_smart_spawn(spawning_id)
	var chosen := Vector2.ZERO
	var found: bool = bool(pick["ok"])
	if found:
		chosen = Vector2(pick["pos"])
	else:
		var sp_list: Array = _map_spawns()
		for offset in range(sp_list.size()):
			var spawn_point: Vector2 = sp_list[(int(state["slot"]) + offset) % sp_list.size()]
			if not _position_blocked(spawn_point, spawning_id):
				chosen = spawn_point
				found = true
				break
	if not found:
		return false
	var facing: Vector2 = -chosen.normalized() if chosen.length_squared() > 0.01 else Vector2(0.0, -1.0)
	var angle: float = atan2(-facing.x, -facing.y)
	state["yaw"] = angle
	state["turret"] = angle
	state["p"] = chosen
	return true

func _start_round(keep_positions: bool = false) -> void:
	round_id += 1
	shells.clear()
	mines.clear()
	_reset_bubbles()
	BarrelSystem.reset_barrels(self)
	CoverSystem.reset_covers(self)
	rematch_votes.clear()
	rematch_countdown = 0.0
	in_lobby = false
	team_scores = {1: 0.0, 2: 0.0}
	capture_owner = 0
	active_match = true
	finished_match = false
	winner_id = 0
	time_left = ModeSystem.match_length_seconds(match_length)
	for id in players.keys():
		var slot: int = int(players[id]["slot"])
		var cidx: int = TankClasses.clamp_class(int(players[id].get("pending_class_idx", players[id].get("class_idx", 0))))
		if game_mode == "evolution":
			cidx = 0
		elif class_rule != "all":
			cidx = ModeSystem.forced_class_for_rule(class_rule, bubble_rng, cidx)
		var fresh: Dictionary = _initial_player(slot, cidx)
		if game_mode == "instagib":
			fresh["hp"] = 1
			fresh["max_hp"] = 1
		else:
			fresh["max_hp"] = TankClasses.max_hp(cidx)
		fresh["mode_pts"] = 0.0
		fresh["zone_t"] = 0.0
		fresh["captures"] = 0
		fresh["longest_kill_m"] = 0.0
		fresh["seq"] = players[id]["seq"]
		fresh["name"] = players[id].get("name", "P%d" % (slot + 1))
		fresh["rate_drops"] = players[id].get("rate_drops", 0)
		fresh["ping_ms"] = int(players[id].get("ping_ms", -1))
		fresh["color_idx"] = int(players[id].get("color_idx", -1))
		fresh["team"] = int(players[id].get("team", 0))
		fresh["is_bot"] = bool(players[id].get("is_bot", int(id) < 0))
		# Joining starts the timer without teleporting or interrupting held input.
		# An explicit rematch still resets tanks to their spawns.
		if keep_positions:
			if int(players[id]["hp"]) > 0:
				for field in ["p", "yaw", "turret", "throttle", "steer", "aim", "fire", "input_ms"]:
					fresh[field] = players[id][field]
			elif not _place_player_at_free_spawn(fresh, id):
				continue
		elif not _place_player_at_free_spawn(fresh, id):
			continue
		players[id] = fresh
		if int(id) < 0:
			bot_brains[id] = BotAI._new_brain(Vector2(fresh["p"]), float(fresh["turret"]), int(id))
	ModeSystem.rebalance_teams(self)
	ModeSystem.init_round_mode_state(self)
	print("ROUND_START mode=%s clients=%d" % [game_mode, players.size()])
	_send_lifecycle()

@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func submit_input(throttle: float, steer: float, aim: Vector2, firing: bool, sequence: int) -> void:
	if not is_dedicated or not multiplayer.is_server():
		return
	var id: int = multiplayer.get_remote_sender_id()
	var room: RoomState = _get_peer_room(id)
	if room == null:
		return
	_bind_room(room)
	if not players.has(id):
		_unbind_room(room)
		return
	if not is_finite(throttle) or not is_finite(steer) or not is_finite(aim.x) or not is_finite(aim.y):
		_unbind_room(room)
		return
	var state: Dictionary = players[id]
	var now_ms: int = Time.get_ticks_msec()
	if int(state.get("last_rpc_ms", 0)) > 0 and now_ms - int(state["last_rpc_ms"]) < MAX_INPUT_INTERVAL_MS:
		state["rate_drops"] = int(state.get("rate_drops", 0)) + 1
		_unbind_room(room)
		return
	if sequence <= int(state["seq"]):
		_unbind_room(room)
		return
	state["last_rpc_ms"] = now_ms
	state["seq"] = sequence
	state["input_ms"] = now_ms
	state["throttle"] = clampf(throttle, -1.0, 1.0)
	state["steer"] = clampf(steer, -1.0, 1.0)
	state["aim"] = aim.limit_length(1.0) if aim.length_squared() > 0.01 else Vector2.ZERO
	state["fire"] = firing
	_unbind_room(room)

func _all_humans_voted_rematch() -> bool:
	var humans: int = BotAI.human_count(self)
	if humans <= 0:
		return false
	var voted: int = 0
	for id in players.keys():
		if int(id) > 0 and rematch_votes.has(id):
			voted += 1
	return voted >= humans

@rpc("any_peer", "call_remote", "reliable")
func request_rematch(voted_round: int) -> void:
	if not is_dedicated:
		return
	var id: int = multiplayer.get_remote_sender_id()
	var room: RoomState = _get_peer_room(id)
	if room == null:
		return
	_bind_room(room)
	if not finished_match or voted_round != round_id or not players.has(id) or rematch_votes.has(id):
		_unbind_room(room)
		return
	rematch_votes[id] = true
	if players.size() >= 2 and _all_humans_voted_rematch():
		_start_round()
	else:
		_send_lifecycle()
	_unbind_room(room)

@rpc("any_peer", "call_remote", "reliable")
func set_bot_count(count: int) -> void:
	if not is_dedicated or not multiplayer.is_server():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	var room: RoomState = _get_peer_room(sender_id)
	if room == null:
		return
	_bind_room(room)
	if not players.has(sender_id):
		_unbind_room(room)
		return
	if active_room_host_id != 0 and sender_id != active_room_host_id:
		if _is_connected_enet_peer(sender_id):
			feed_event.rpc_id(sender_id, "Only the Room Host can change AI bots.", "ffcf70")
		_unbind_room(room)
		return
	var clamped: int = clampi(count, 0, BotAI.MAX_BOTS)
	if clamped == bot_target_count:
		_unbind_room(room)
		return
	bot_target_count = clamped
	BotAI.sync_bots(self)
	if finished_match:
		rematch_countdown = AUTO_REMATCH_SECONDS
		_send_lifecycle()
	var pname: String = str(players[sender_id].get("name", "Player"))
	_room_feed_event("%s set AI Bots: %s" % [pname, "OFF" if clamped == 0 else str(clamped)], "7fd4ff")
	_unbind_room(room)

@rpc("any_peer", "call_remote", "reliable")
func set_bot_difficulty(diff: int) -> void:
	if not is_dedicated or not multiplayer.is_server():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	var room: RoomState = _get_peer_room(sender_id)
	if room == null:
		return
	_bind_room(room)
	if not players.has(sender_id):
		_unbind_room(room)
		return
	if active_room_host_id != 0 and sender_id != active_room_host_id:
		if _is_connected_enet_peer(sender_id):
			feed_event.rpc_id(sender_id, "Only the Room Host can change AI difficulty.", "ffcf70")
		_unbind_room(room)
		return
	var clamped: int = BotAI.clamp_difficulty(diff)
	if clamped == bot_difficulty:
		_unbind_room(room)
		return
	bot_difficulty = clamped
	if finished_match:
		rematch_countdown = AUTO_REMATCH_SECONDS
	var pname: String = str(players[sender_id].get("name", "Player"))
	_room_feed_event("%s set AI Difficulty: %s" % [pname, BotAI.diff_label(bot_difficulty)], "7fd4ff")
	_send_lifecycle()
	_unbind_room(room)

@rpc("any_peer", "call_remote", "reliable")
func set_powerup_freq(freq: String) -> void:
	if not is_dedicated or not multiplayer.is_server():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	var room: RoomState = _get_peer_room(sender_id)
	if room == null:
		return
	_bind_room(room)
	if not players.has(sender_id):
		_unbind_room(room)
		return
	if active_room_host_id != 0 and sender_id != active_room_host_id:
		if _is_connected_enet_peer(sender_id):
			feed_event.rpc_id(sender_id, "Only the Room Host can change powerup frequency.", "ffcf70")
		_unbind_room(room)
		return
	var valid_freq: String = BubbleSystem.sanitize_freq(freq)
	if valid_freq == powerup_freq:
		_unbind_room(room)
		return
	powerup_freq = valid_freq
	_reset_bubbles()
	if finished_match:
		rematch_countdown = AUTO_REMATCH_SECONDS
	var pname: String = str(players[sender_id].get("name", "Player"))
	_room_feed_event("%s set Powerups: %s" % [pname, BubbleSystem.freq_label(powerup_freq)], "ffd859")
	_send_lifecycle()
	_unbind_room(room)

@rpc("any_peer", "call_remote", "reliable")
func request_dash() -> void:
	if not is_dedicated or not multiplayer.is_server():
		return
	var id: int = multiplayer.get_remote_sender_id()
	var room: RoomState = _get_peer_room(id)
	if room == null:
		return
	_bind_room(room)
	if not players.has(id) or finished_match:
		_unbind_room(room)
		return
	var s: Dictionary = players[id]
	if int(s["hp"]) <= 0 or float(s.get("dash_cd", 0.0)) > 0.0:
		_unbind_room(room)
		return
	var cidx: int = int(s.get("class_idx", 0))
	var cdef: Dictionary = TankClasses.get_def(cidx)
	s["dash_t"] = DASH_DURATION
	s["dash_cd"] = float(cdef["dash_cd"])
	_room_combat_event(4, s["p"], id)
	var dash_sp: String = str(cdef.get("dash_special", ""))
	if dash_sp == "mine":
		_drop_sapper_mine(id, Vector2(s["p"]))
	elif dash_sp == "heal":
		_trigger_engineer_heal(id, Vector2(s["p"]))
	_unbind_room(room)

func _drop_sapper_mine(owner_id: int, pos: Vector2) -> void:
	# Cap at 2 active mines per Sapper (remove oldest first).
	var owned: Array[int] = []
	for i in range(mines.size()):
		if int(mines[i]["owner"]) == owner_id:
			owned.append(i)
	while owned.size() >= 2:
		var rm_idx: int = owned[0]
		mines.remove_at(rm_idx)
		owned.remove_at(0)
		for k in range(owned.size()):
			owned[k] -= 1
	mines.append({
		"id": next_mine_id, "pos": pos, "owner": owner_id, "arm": 0.65, "life": 18.0
	})
	next_mine_id += 1

func _trigger_engineer_heal(owner_id: int, center: Vector2) -> void:
	var healed_any: bool = false
	for tid in players.keys():
		var target_id: int = int(tid)
		if target_id != owner_id and ModeSystem.are_hostile(self, owner_id, target_id):
			continue
		var ts: Dictionary = players[target_id]
		if int(ts["hp"]) <= 0:
			continue
		if target_id != owner_id and center.distance_to(Vector2(ts["p"])) > 5.0:
			continue
		var tmax: int = TankClasses.max_hp(int(ts.get("class_idx", 0)))
		var before_hp: int = int(ts["hp"])
		var after_hp: int = mini(tmax, before_hp + 14)
		var delta_hp: int = after_hp - before_hp
		if delta_hp > 0:
			ts["hp"] = after_hp
			players[owner_id]["healed"] = int(players[owner_id].get("healed", 0)) + delta_hp
			healed_any = true
	_room_combat_event(3, center, owner_id)
	if healed_any:
		_send_lifecycle()

func _update_mines(delta: float) -> void:
	if mines.is_empty():
		return
	for i in range(mines.size() - 1, -1, -1):
		var m: Dictionary = mines[i]
		m["life"] = float(m["life"]) - delta
		m["arm"] = maxf(0.0, float(m["arm"]) - delta)
		if float(m["life"]) <= 0.0:
			mines.remove_at(i)
			continue
		if float(m["arm"]) > 0.0:
			continue
		var mpos: Vector2 = m["pos"]
		var owner_id: int = int(m["owner"])
		var triggered_id: int = 0
		for tid in players.keys():
			var target_id: int = int(tid)
			if target_id == owner_id:
				continue
			if not ModeSystem.are_hostile(self, owner_id, target_id):
				continue
			var ts: Dictionary = players[target_id]
			if int(ts["hp"]) <= 0 or float(ts["shield"]) > 0.0:
				continue
			if mpos.distance_squared_to(Vector2(ts["p"])) <= pow(1.85, 2.0):
				triggered_id = target_id
				break
		if triggered_id != 0:
			mines.remove_at(i)
			var my_y: float = MapData.get_ground_height(map_data, mpos) + 0.65
			_room_combat_event(2, mpos, owner_id)
			_damage_tank(triggered_id, owner_id, mpos, 45)
			if finished_match:
				return
			_apply_shell_splash(mpos, my_y, owner_id, 45, 2.4, triggered_id)
			if finished_match:
				return

func _all_humans_ready_lobby() -> bool:
	var humans: int = BotAI.human_count(self)
	if humans <= 0:
		return false
	var ready_cnt: int = 0
	for id in players.keys():
		if int(id) > 0 and lobby_ready.has(id):
			ready_cnt += 1
	return ready_cnt >= humans

@rpc("any_peer", "call_remote", "reliable")
func set_game_mode(mode_name: String) -> void:
	if not is_dedicated or not multiplayer.is_server():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	var room: RoomState = _get_peer_room(sender_id)
	if room == null:
		return
	_bind_room(room)
	if not players.has(sender_id) or not ModeSystem.MODES.has(mode_name):
		_unbind_room(room)
		return
	if active_room_host_id != 0 and sender_id != active_room_host_id:
		if _is_connected_enet_peer(sender_id):
			feed_event.rpc_id(sender_id, "Only the Room Host can change game mode.", "ffcf70")
		_unbind_room(room)
		return
	if mode_name == game_mode:
		_unbind_room(room)
		return
	game_mode = mode_name
	ModeSystem.rebalance_teams(self)
	team_scores = {1: 0.0, 2: 0.0}
	capture_owner = 0
	var pname: String = str(players[sender_id].get("name", "Player"))
	_room_feed_event("%s switched mode to %s" % [pname, ModeSystem.mode_label(game_mode)], "ffcf70")
	if active_match and not in_lobby:
		_start_round()
	else:
		if finished_match:
			rematch_countdown = AUTO_REMATCH_SECONDS
		_send_lifecycle()
	_unbind_room(room)

@rpc("any_peer", "call_remote", "reliable")
func open_lobby() -> void:
	if not is_dedicated or not multiplayer.is_server():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	var room: RoomState = _get_peer_room(sender_id)
	if room == null:
		return
	_bind_room(room)
	if not players.has(sender_id):
		_unbind_room(room)
		return
	if active_room_host_id != 0 and sender_id != active_room_host_id:
		if _is_connected_enet_peer(sender_id):
			feed_event.rpc_id(sender_id, "Only the Room Host can open the Lobby.", "ffcf70")
		_unbind_room(room)
		return
	in_lobby = true
	active_match = false
	finished_match = false
	rematch_votes.clear()
	rematch_countdown = 0.0
	shells.clear()
	mines.clear()
	lobby_ready.clear()
	ModeSystem.rebalance_teams(self)
	var pname: String = str(players[sender_id].get("name", "Host"))
	_room_feed_event("%s opened Match Lobby" % pname, "ffcf70")
	_send_lifecycle()
	_unbind_room(room)

@rpc("any_peer", "call_remote", "reliable")
func toggle_lobby_ready() -> void:
	if not is_dedicated or not multiplayer.is_server():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	var room: RoomState = _get_peer_room(sender_id)
	if room == null:
		return
	_bind_room(room)
	if not in_lobby or not players.has(sender_id):
		_unbind_room(room)
		return
	if lobby_ready.has(sender_id):
		lobby_ready.erase(sender_id)
	else:
		lobby_ready[sender_id] = true
	var req_p: int = ModeSystem.min_players(game_mode)
	if players.size() >= req_p and _all_humans_ready_lobby():
		_start_round()
	else:
		if _all_humans_ready_lobby() and players.size() < req_p:
			_room_feed_event("%s needs %d+ players (%d in room). Click FILL BOTS or wait." % [
				ModeSystem.mode_label(game_mode), req_p, players.size()
			], "ffcf70")
		_send_lifecycle()
	_unbind_room(room)

@rpc("any_peer", "call_remote", "reliable")
func set_match_length(ml: String) -> void:
	if not is_dedicated or not multiplayer.is_server():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	var room: RoomState = _get_peer_room(sender_id)
	if room == null:
		return
	_bind_room(room)
	if active_room_host_id != 0 and sender_id != active_room_host_id:
		_unbind_room(room)
		return
	var valid: String = ModeSystem.sanitize_match_length(ml)
	if valid != match_length:
		match_length = valid
		var pname: String = str(players.get(sender_id, {}).get("name", "Host"))
		_room_feed_event("%s set Match Length: %s" % [pname, ModeSystem.match_length_label(valid)], "ffd166")
		if finished_match:
			rematch_countdown = AUTO_REMATCH_SECONDS
		_send_lifecycle()
	_unbind_room(room)

@rpc("any_peer", "call_remote", "reliable")
func set_class_rule(cr: String) -> void:
	if not is_dedicated or not multiplayer.is_server():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	var room: RoomState = _get_peer_room(sender_id)
	if room == null:
		return
	_bind_room(room)
	if active_room_host_id != 0 and sender_id != active_room_host_id:
		_unbind_room(room)
		return
	var valid: String = ModeSystem.sanitize_class_rule(cr)
	if valid != class_rule:
		class_rule = valid
		var pname: String = str(players.get(sender_id, {}).get("name", "Host"))
		_room_feed_event("%s set Class Rule: %s" % [pname, ModeSystem.class_rule_label(valid)], "ffd166")
		if finished_match:
			rematch_countdown = AUTO_REMATCH_SECONDS
		_send_lifecycle()
	_unbind_room(room)

@rpc("any_peer", "call_remote", "reliable")
func set_friendly_fire(ff: bool) -> void:
	if not is_dedicated or not multiplayer.is_server():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	var room: RoomState = _get_peer_room(sender_id)
	if room == null:
		return
	_bind_room(room)
	if active_room_host_id != 0 and sender_id != active_room_host_id:
		_unbind_room(room)
		return
	if friendly_fire != ff:
		friendly_fire = ff
		var pname: String = str(players.get(sender_id, {}).get("name", "Host"))
		_room_feed_event("%s set Friendly Fire: %s" % [pname, "ON" if ff else "OFF"], "ffd166")
		_send_lifecycle()
	_unbind_room(room)

@rpc("any_peer", "call_remote", "reliable")
func set_sudden_death(sd: bool) -> void:
	if not is_dedicated or not multiplayer.is_server():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	var room: RoomState = _get_peer_room(sender_id)
	if room == null:
		return
	_bind_room(room)
	if active_room_host_id != 0 and sender_id != active_room_host_id:
		_unbind_room(room)
		return
	if sudden_death_enabled != sd:
		sudden_death_enabled = sd
		var pname: String = str(players.get(sender_id, {}).get("name", "Host"))
		_room_feed_event("%s set Sudden Death: %s" % [pname, "ON" if sd else "OFF"], "ffd166")
		_send_lifecycle()
	_unbind_room(room)

@rpc("any_peer", "call_remote", "reliable")
func set_time_of_day(tod_idx: int) -> void:
	if not is_dedicated or not multiplayer.is_server():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	var room: RoomState = _get_peer_room(sender_id)
	if room == null:
		return
	_bind_room(room)
	if active_room_host_id != 0 and sender_id != active_room_host_id:
		_unbind_room(room)
		return
	var valid: int = clampi(tod_idx, 0, ArenaVisuals.TIME_OF_DAY_NAMES.size() - 1)
	if room_time_of_day != valid:
		room_time_of_day = valid
		var pname: String = str(players.get(sender_id, {}).get("name", "Host"))
		_room_feed_event("%s set Time of Day: %s" % [pname, ArenaVisuals.TIME_OF_DAY_NAMES[valid]], "ffd166")
		_send_lifecycle()
	_unbind_room(room)

@rpc("any_peer", "call_remote", "reliable")
func set_minimap_enabled(enabled: bool) -> void:
	if not is_dedicated or not multiplayer.is_server():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	var room: RoomState = _get_peer_room(sender_id)
	if room == null:
		return
	_bind_room(room)
	if active_room_host_id != 0 and sender_id != active_room_host_id:
		_unbind_room(room)
		return
	if minimap_enabled != enabled:
		minimap_enabled = enabled
		var pname: String = str(players.get(sender_id, {}).get("name", "Host"))
		_room_feed_event("%s set Minimap: %s" % [pname, "ON" if enabled else "OFF"], "ffd166")
		_send_lifecycle()
	_unbind_room(room)

@rpc("any_peer", "call_remote", "reliable")
func fill_bots_for_mode() -> void:
	if not is_dedicated or not multiplayer.is_server():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	var room: RoomState = _get_peer_room(sender_id)
	if room == null:
		return
	_bind_room(room)
	if active_room_host_id != 0 and sender_id != active_room_host_id:
		_unbind_room(room)
		return
	var humans: int = BotAI.human_count(self)
	var needed_total: int = ModeSystem.min_players(game_mode)
	if ModeSystem.is_team_mode(game_mode) and needed_total % 2 == 1:
		needed_total += 1
	var target_bots: int = clampi(needed_total - humans, 0, mini(BotAI.MAX_BOTS, MAX_CLIENTS - humans))
	if ModeSystem.is_team_mode(game_mode) and (humans + target_bots) % 2 == 1 and target_bots < BotAI.MAX_BOTS and (humans + target_bots) < MAX_CLIENTS:
		target_bots += 1
	bot_target_count = maxi(bot_target_count, target_bots)
	BotAI.sync_bots(self)
	ModeSystem.rebalance_teams(self)
	_room_feed_event("Filled room with %d bots for %s!" % [BotAI.bot_count(self), ModeSystem.mode_label(game_mode)], "74f2ce")
	_send_lifecycle()
	_unbind_room(room)

@rpc("any_peer", "call_remote", "reliable")
func swap_team() -> void:
	if not is_dedicated or not multiplayer.is_server():
		return
	var sender_id: int = multiplayer.get_remote_sender_id()
	var room: RoomState = _get_peer_room(sender_id)
	if room == null:
		return
	_bind_room(room)
	if not ModeSystem.is_team_mode(game_mode) or not players.has(sender_id):
		_unbind_room(room)
		return
	var cur: int = int(players[sender_id].get("team", 1))
	players[sender_id]["team"] = 2 if cur == 1 else 1
	_send_lifecycle()
	_unbind_room(room)

func _physics_process(delta: float) -> void:
	if is_dedicated:
		_server_tick(delta)
		return
	if not connected or not in_room:
		return
	# Steady 30 Hz while active (zero beat jitter on 30 Hz physics), 10 Hz heartbeat when idle.
	var active_now: bool = (
		absf(last_input.x) > 0.01 or absf(last_input.y) > 0.01
		or local_aim_active or _wants_fire() or local_pred_dash_t > 0.0
		or absf(Input.get_axis("tank_left", "tank_right")) > 0.01
		or absf(Input.get_axis("tank_reverse", "tank_forward")) > 0.01
		or (is_instance_valid(local_drive) and Vector2(local_drive.get("value")).length_squared() > stick_deadzone * stick_deadzone)
	)
	if active_now or last_sent_active:
		idle_input_ticks = 0
		_send_input(delta)
		last_sent_active = active_now
	else:
		idle_input_ticks += 1
		if idle_input_ticks >= 3:
			idle_input_ticks = 0
			_send_input(delta * 3.0)
	ping_clock += delta
	if ping_clock >= 1.0:
		ping_clock = 0.0
		probe_ping.rpc_id(1, Time.get_ticks_msec(), ping_ms)

func _server_tick(delta: float) -> void:
	if rooms.is_empty():
		_server_tick_active_room(delta)
		return
	for code in rooms.keys():
		if not rooms.has(code):
			continue
		var room: RoomState = rooms[code]
		_bind_room(room)
		_server_tick_active_room(delta)
		_unbind_room(room)

func _server_tick_active_room(delta: float) -> void:
	if not in_lobby and (active_match or (players.size() == 1 and not finished_match)):
		if active_match:
			time_left = maxf(0.0, time_left - delta)
		BotAI.update_bots(self, delta)
		for id in players.keys():
			var s: Dictionary = players[id]
			if int(id) > 0 and Time.get_ticks_msec() - int(s["input_ms"]) > 500:
				s["throttle"] = 0.0
				s["steer"] = 0.0
				s["fire"] = false
			s["cd"] = maxf(0.0, float(s["cd"]) - delta)
			s["dash_cd"] = maxf(0.0, float(s.get("dash_cd", 0.0)) - delta)
			s["dash_t"] = maxf(0.0, float(s.get("dash_t", 0.0)) - delta)
			if int(s["hp"]) <= 0:
				if game_mode == "lts":
					continue
				s["respawn"] = maxf(0.0, float(s["respawn"]) - delta)
				if float(s["respawn"]) <= 0.0:
					_respawn(id)
				continue
			s["shield"] = maxf(0.0, float(s["shield"]) - delta)
			if float(s["fx_t"]) > 0.0:
				s["fx_t"] = maxf(0.0, float(s["fx_t"]) - delta)
				if float(s["fx_t"]) <= 0.0:
					s["fx"] = ""
			var fx: String = str(s["fx"])
			var cdef: Dictionary = TankClasses.get_def(int(s.get("class_idx", 0)))
			var speed_mult: float = 1.35 if fx == "overdrive" else (0.60 if fx == "slow" else 1.0)
			if game_mode == "ctf":
				for tm_k in ctf_cores.keys():
					if int(ctf_cores[tm_k].get("carrier", 0)) == int(id):
						speed_mult *= 0.84
						break
			var dashing: bool = float(s.get("dash_t", 0.0)) > 0.0
			if dashing:
				speed_mult *= float(cdef["dash_mult"])
			var steer: float = float(s["steer"])
			var throttle: float = float(s["throttle"])
			if dashing and absf(throttle) < 0.25:
				throttle = 1.0
			var yaw: float = wrapf(float(s["yaw"]) - steer * float(cdef["turn_speed"]) * delta, -PI, PI)
			s["yaw"] = yaw
			var heading: Vector2 = Vector2(-sin(yaw), -cos(yaw))
			var move: Vector2 = heading * throttle * float(cdef["move_speed"]) * speed_mult * delta
			var p: Vector2 = s["p"]
			var candidate: Vector2 = Vector2(p.x + move.x, p.y)
			if not _position_blocked(candidate, id, true) and not MapData.step_blocked(map_data, p, candidate):
				p = candidate
			candidate = Vector2(p.x, p.y + move.y)
			if not _position_blocked(candidate, id, true) and not MapData.step_blocked(map_data, p, candidate):
				p = candidate
			if dashing:
				CoverSystem.check_dash_ram(self, p, TankClasses.hitbox_radius(int(s.get("class_idx", 0))))
			s["p"] = p
			var aim: Vector2 = s["aim"]
			if aim.length_squared() > 0.03:
				var desired_turret: float = atan2(-aim.x, -aim.y)
				var slew: float = TankClasses.turret_turn_speed(int(s.get("class_idx", 0)))
				if slew > 0.0:
					var t_diff: float = angle_difference(float(s["turret"]), desired_turret)
					var max_step: float = slew * delta
					s["turret"] = wrapf(float(s["turret"]) + clampf(t_diff, -max_step, max_step), -PI, PI)
				else:
					s["turret"] = desired_turret
			if bool(s["fire"]) and float(s["cd"]) <= 0.0:
				_fire_shell(id)
		_update_shells(delta)
		_update_mines(delta)
		_update_bubbles(delta)
		BarrelSystem.update_barrels(self, delta)
		ModeSystem.update_mode_tick(self, delta)
		if active_match and time_left <= 0.0 and not sudden_death_active:
			_finish_time_limit()
	elif finished_match and not in_lobby and players.size() >= 2:
		if rematch_countdown > 0.0:
			rematch_countdown = maxf(0.0, rematch_countdown - delta)
			if rematch_countdown <= 0.0:
				_start_round(false)
	snapshot_clock += delta
	if snapshot_clock >= (1.0 / SNAPSHOT_HZ) - 0.0005:
		snapshot_clock = maxf(0.0, snapshot_clock - (1.0 / SNAPSHOT_HZ))
		_send_snapshot()

func _position_blocked(p: Vector2, moving_id: int, allow_escape: bool = false) -> bool:
	var my_r: float = TankClasses.hitbox_radius(int(players[moving_id].get("class_idx", 0))) if players.has(moving_id) else TANK_RADIUS
	if MapData.circle_hits_map(map_data, p, my_r):
		return true
	var esc_from: Variant = players[moving_id]["p"] if (allow_escape and players.has(moving_id)) else null
	if CoverSystem.circle_hits_cover(self, p, my_r, esc_from):
		return true
	for other_id in players.keys():
		if other_id == moving_id:
			continue
		var other: Dictionary = players[other_id]
		var pair_r: float = my_r + TankClasses.hitbox_radius(int(other.get("class_idx", 0)))
		if int(other["hp"]) > 0 and p.distance_squared_to(other["p"]) < pair_r * pair_r:
			# A legacy overlap may move outward, but cannot get deeper or admit
			# a tank that was outside collision range at the start of this tick.
			if allow_escape and players.has(moving_id):
				var old_distance: float = Vector2(players[moving_id]["p"]).distance_squared_to(other["p"])
				if old_distance < pair_r * pair_r and p.distance_squared_to(other["p"]) > old_distance + 0.000001:
					continue
			return true
	return false

func _fire_shell(id: int) -> void:
	var s: Dictionary = players[id]
	var fx: String = str(s["fx"])
	var cidx: int = int(s.get("class_idx", 0))
	var cdef: Dictionary = TankClasses.get_def(cidx)
	s["cd"] = 0.42 if game_mode == "instagib" else TankClasses.fire_cooldown(cidx, fx)
	var dmg: int = 999 if game_mode == "instagib" else TankClasses.shell_damage(cidx, fx)
	if game_mode == "juggernaut" and id == boss_id:
		dmg = int(round(float(dmg) * 1.30))
	var angle: float = float(s["turret"])
	var base_dir: Vector2 = Vector2(-sin(angle), -cos(angle))
	var perp: Vector2 = Vector2(-base_dir.y, base_dir.x)
	var base_p: Vector2 = s["p"] + base_dir * 1.34
	var shell_y: float = MapData.get_ground_height(map_data, s["p"]) + 0.72
	var pellets: int = maxi(1, int(cdef.get("pellets", 1)))
	s["shots_fired"] = int(s.get("shots_fired", 0)) + 1
	var spread_deg: float = float(cdef.get("spread_deg", 0.0))
	var barrel_off: float = float(cdef.get("barrel_offset", 0.0))
	var shell_life: float = float(cdef.get("shell_life", 2.1))
	var max_bounces: int = int(cdef.get("max_bounces", 0))
	var bounce_bonus: int = int(cdef.get("bounce_bonus_dmg", 0))
	for pi in range(pellets):
		var d: Vector2 = base_dir
		var p: Vector2 = base_p
		if pellets > 1 and spread_deg > 0.0:
			var frac: float = (float(pi) / float(pellets - 1)) * 2.0 - 1.0
			d = base_dir.rotated(deg_to_rad(spread_deg * frac))
			p = s["p"] + d * 1.34
		elif pellets == 2 and barrel_off > 0.0:
			var side: float = -1.0 if pi == 0 else 1.0
			p = base_p + perp * (barrel_off * side)
		var shell: Dictionary = {
			"id": next_shell_id, "p": p, "y": shell_y, "dir": d, "owner": id, "life": shell_life,
			"max_life": shell_life, "dmg": dmg, "speed": float(cdef["shell_speed"]),
			"splash": float(cdef["splash_radius"]), "bounces": max_bounces, "bounce_bonus": bounce_bonus
		}
		next_shell_id += 1
		shells.append(shell)
	_room_combat_event(0, base_p, id)

func _apply_shell_splash(center: Vector2, shell_y: float, shooter_id: int, base_dmg: int, radius: float, exclude_id: int) -> void:
	if radius <= 0.0 or finished_match:
		return
	for target_id in players.keys():
		if int(target_id) == shooter_id or int(target_id) == exclude_id:
			continue
		if not ModeSystem.are_hostile(self, shooter_id, int(target_id), true):
			continue
		var target: Dictionary = players[target_id]
		if int(target["hp"]) <= 0 or float(target["shield"]) > 0.0:
			continue
		var dist: float = center.distance_to(Vector2(target["p"]))
		if dist > radius:
			continue
		var tgy: float = MapData.get_ground_height(map_data, target["p"])
		if absf(shell_y - (tgy + 0.65)) > 1.8:
			continue
		var splash_dmg: int = maxi(8, int(round(float(base_dmg) * lerpf(0.55, 0.22, clampf(dist / radius, 0.0, 1.0)))))
		_damage_tank(int(target_id), shooter_id, Vector2(target["p"]), splash_dmg)
		if finished_match:
			return

func _update_shells(delta: float) -> void:
	for i in range(shells.size() - 1, -1, -1):
		var shell: Dictionary = shells[i]
		shell["life"] = float(shell["life"]) - delta
		if float(shell["life"]) <= 0.0:
			shells.remove_at(i)
			continue
		var old: Vector2 = shell["p"]
		var d: Vector2 = shell["dir"]
		var sp: float = float(shell.get("speed", SHELL_SPEED))
		var splash: float = float(shell.get("splash", 0.0))
		var step_count: int = maxi(1, int(ceilf(sp * delta / 0.16)))
		var hit: bool = false
		var bounced: bool = false
		var hit_point: Vector2 = old
		var direct_target_id: int = 0
		var shell_y: float = float(shell.get("y", 0.72))
		var prev_pt: Vector2 = old
		for j in range(step_count):
			var point: Vector2 = old + d * sp * delta * float(j + 1) / float(step_count)
			shell_y = MapData.get_ground_height(map_data, point) + 0.72
			if MapData.circle_hits_map(map_data, point, SHELL_RADIUS):
				var rem_bounces: int = int(shell.get("bounces", 0))
				if rem_bounces > 0:
					var hit_x: bool = MapData.circle_hits_map(map_data, Vector2(point.x, prev_pt.y), SHELL_RADIUS)
					var hit_y: bool = MapData.circle_hits_map(map_data, Vector2(prev_pt.x, point.y), SHELL_RADIUS)
					var new_d: Vector2 = d
					if hit_x and not hit_y:
						new_d.x = -new_d.x
					elif hit_y and not hit_x:
						new_d.y = -new_d.y
					else:
						new_d = -new_d
					shell["dir"] = new_d.normalized()
					shell["bounces"] = rem_bounces - 1
					shell["dmg"] = int(shell.get("dmg", SHELL_DAMAGE)) + int(shell.get("bounce_bonus", 0))
					shell["p"] = prev_pt + shell["dir"] * 0.14
					shell["y"] = shell_y
					_room_combat_event(1, point, 0)
					bounced = true
					break
				_room_combat_event(2 if splash > 0.0 else 1, point, 0)
				hit = true
				hit_point = point
				break
			prev_pt = point
			if BarrelSystem.check_shell_hit(self, point, shell_y, int(shell["owner"])):
				hit = true
				hit_point = point
				break
			if CoverSystem.check_shell_hit(self, point, shell_y, int(shell.get("dmg", SHELL_DAMAGE)), int(shell["owner"])):
				hit = true
				hit_point = point
				break
			for target_id in players.keys():
				if target_id == int(shell["owner"]):
					continue
				if not ModeSystem.are_hostile(self, int(shell["owner"]), int(target_id), true):
					continue
				var target: Dictionary = players[target_id]
				if int(target["hp"]) <= 0 or float(target["shield"]) > 0.0:
					continue
				var target_r: float = TankClasses.hitbox_radius(int(target.get("class_idx", 0)))
				if point.distance_squared_to(target["p"]) <= pow(target_r + SHELL_RADIUS, 2.0):
					var target_gy: float = MapData.get_ground_height(map_data, target["p"])
					if absf(shell_y - (target_gy + 0.65)) > 1.05:
						continue
					direct_target_id = int(target_id)
					hit_point = point
					_damage_tank(target_id, int(shell["owner"]), point, int(shell.get("dmg", SHELL_DAMAGE)))
					hit = true
					break
			if hit:
				break
		if finished_match:
			return  # _finish_match() cleared all projectiles during this impact.
		if hit:
			if splash > 0.0:
				_apply_shell_splash(hit_point, shell_y, int(shell["owner"]), int(shell.get("dmg", SHELL_DAMAGE)), splash, direct_target_id)
				if finished_match:
					return
			shells.remove_at(i)
		elif not bounced:
			shell["p"] = old + d * sp * delta
			shell["y"] = shell_y

func _damage_tank(target_id: int, shooter_id: int, point: Vector2, damage: int = SHELL_DAMAGE) -> void:
	var t: Dictionary = players[target_id]
	var old_hp: int = int(t["hp"])
	var new_hp: int = maxi(0, old_hp - damage)
	var actual_dmg: int = maxi(0, old_hp - new_hp)
	t["hp"] = new_hp
	t["dmg_taken"] = int(t.get("dmg_taken", 0)) + actual_dmg
	if players.has(shooter_id) and shooter_id != target_id:
		players[shooter_id]["dmg_dealt"] = int(players[shooter_id].get("dmg_dealt", 0)) + actual_dmg
		players[shooter_id]["shots_hit"] = int(players[shooter_id].get("shots_hit", 0)) + 1
	if int(t["hp"]) > 0:
		_room_combat_event(1, point, shooter_id)
		_send_lifecycle()
		return
	t["deaths"] = int(t["deaths"]) + 1
	t["streak"] = 0
	t["respawn"] = RESPAWN_SECONDS
	t["fx"] = ""
	t["fx_t"] = 0.0
	_room_combat_event(2, t["p"], shooter_id)
	var victim_name: String = str(t.get("name", "P%d" % (int(t["slot"]) + 1)))
	var cam_killer_name: String = "EXPLOSIVE BARREL" if shooter_id == 0 else ("SELF" if shooter_id == target_id else "")
	var cam_killer_class: int = -1
	if players.has(shooter_id):
		var killer: Dictionary = players[shooter_id]
		var killer_name: String = str(killer.get("name", "P%d" % (int(killer["slot"]) + 1)))
		if shooter_id != target_id:
			cam_killer_name = killer_name
			cam_killer_class = int(killer.get("class_idx", 0))
		var is_ff_kill: bool = shooter_id != target_id and ModeSystem.is_same_team(self, shooter_id, target_id)
		if not is_ff_kill:
			killer["kills"] = int(killer["kills"]) + 1
			var new_streak: int = int(killer.get("streak", 0)) + 1
			killer["streak"] = new_streak
			killer["best_streak"] = maxi(int(killer.get("best_streak", 0)), new_streak)
			var kill_dist: float = Vector2(killer["p"]).distance_to(Vector2(t["p"]))
			killer["longest_kill_m"] = maxf(float(killer.get("longest_kill_m", 0.0)), kill_dist)
			print("KILL shooter=%d target=%d score=%d" % [shooter_id, target_id, int(killer["kills"])])
			var k_tag: String = TankClasses.class_short(int(killer.get("class_idx", 0)))
			var v_tag: String = TankClasses.class_short(int(t.get("class_idx", 0)))
			_room_feed_event("[%s] %s destroyed [%s] %s" % [k_tag, killer_name, v_tag, victim_name], "ff9a62")
			if new_streak >= 2:
				var streak_txt: String = "DOUBLE KILL!" if new_streak == 2 else ("TRIPLE KILL!" if new_streak == 3 else ("RAMPAGE!" if new_streak == 4 else "UNSTOPPABLE!"))
				_room_streak_event(shooter_id, killer_name, streak_txt, new_streak)
		else:
			_room_feed_event("TEAMKILL! %s destroyed teammate %s" % [killer_name, victim_name], "ff6557")
		if _is_connected_enet_peer(target_id):
			killed_by_event.rpc_id(target_id, shooter_id, cam_killer_name, cam_killer_class)
		if ModeSystem.on_kill(self, shooter_id, target_id):
			return
	elif _is_connected_enet_peer(target_id):
		killed_by_event.rpc_id(target_id, shooter_id, cam_killer_name, cam_killer_class)
	_send_lifecycle()

func _respawn(id: int) -> void:
	var state: Dictionary = players[id]
	var slot: int = int(state["slot"])
	var cidx: int = TankClasses.clamp_class(int(state.get("pending_class_idx", state.get("class_idx", 0))))
	if game_mode == "evolution":
		cidx = TankClasses.clamp_class(int(state.get("class_idx", 0)))
	elif class_rule != "all":
		cidx = ModeSystem.forced_class_for_rule(class_rule, bubble_rng, cidx)
	# Preserve kills and deaths, but reset all movement, health and cooldowns.
	var fresh: Dictionary = _initial_player(slot, cidx)
	if not _place_player_at_free_spawn(fresh, id):
		return  # Remain dead and retry next physics tick instead of overlapping.
	if game_mode == "instagib" or sudden_death_active:
		fresh["hp"] = 1
		fresh["max_hp"] = 1
	elif game_mode == "juggernaut" and id == boss_id:
		var bmax: int = int(round(float(TankClasses.max_hp(cidx)) * 3.0))
		fresh["hp"] = bmax
		fresh["max_hp"] = bmax
	else:
		fresh["max_hp"] = TankClasses.max_hp(cidx)
	fresh["seq"] = state["seq"]
	fresh["kills"] = state["kills"]
	fresh["deaths"] = state["deaths"]
	fresh["dmg_dealt"] = int(state.get("dmg_dealt", 0))
	fresh["shots_fired"] = int(state.get("shots_fired", 0))
	fresh["shots_hit"] = int(state.get("shots_hit", 0))
	fresh["dmg_taken"] = int(state.get("dmg_taken", 0))
	fresh["healed"] = int(state.get("healed", 0))
	fresh["best_streak"] = int(state.get("best_streak", 0))
	fresh["mode_pts"] = float(state.get("mode_pts", 0.0))
	fresh["zone_t"] = float(state.get("zone_t", 0.0))
	fresh["captures"] = int(state.get("captures", 0))
	fresh["longest_kill_m"] = float(state.get("longest_kill_m", 0.0))
	fresh["ping_ms"] = int(state.get("ping_ms", -1))
	fresh["color_idx"] = int(state.get("color_idx", -1))
	fresh["team"] = int(state.get("team", 0))
	fresh["name"] = state.get("name", "P%d" % (slot + 1))
	fresh["rate_drops"] = state.get("rate_drops", 0)
	fresh["is_bot"] = bool(state.get("is_bot", int(id) < 0))
	players[id] = fresh
	if int(id) < 0:
		bot_brains[id] = BotAI._new_brain(Vector2(fresh["p"]), float(fresh["turret"]), int(id))
	_send_lifecycle()

func _finish_time_limit() -> void:
	var win_id: int = ModeSystem.finish_time_limit(self)
	if win_id == 0 and ModeSystem.try_trigger_sudden_death(self):
		_send_lifecycle()
		return
	_finish_match(win_id)

func _finish_match(id: int) -> void:
	active_match = false
	finished_match = true
	sudden_death_active = false
	winner_id = id
	rematch_votes.clear()
	rematch_countdown = AUTO_REMATCH_SECONDS
	shells.clear()
	mvp_awards = ModeSystem.compute_mvp_awards(self)
	LeaderboardStore.record_match(self)
	print("ROUND_OVER winner=%d" % winner_id)
	_send_lifecycle()

func _send_snapshot() -> void:
	if not is_dedicated or players.is_empty():
		return
	var targets_list: Array[int] = _room_human_peers()
	if targets_list.is_empty():
		return
	snapshot_full_counter += 1
	var include_meta: bool = (snapshot_full_counter >= 30)
	if include_meta:
		snapshot_full_counter = 0
	var snap: Dictionary = _make_snapshot(false, include_meta)
	for peer in targets_list:
		receive_snapshot.rpc_id(peer, snap)

func _send_lifecycle() -> void:
	if not is_dedicated or players.is_empty():
		return
	# Infrequent full authoritative baselines; never accumulate score on clients.
	var targets_list: Array[int] = _room_human_peers()
	if targets_list.is_empty():
		return
	var snapshot: Dictionary = _make_snapshot(true)
	for peer in targets_list:
		receive_lifecycle.rpc_id(peer, snapshot)

func _reset_bubbles() -> void:
	BubbleSystem.reset_bubbles(self)

func _update_bubbles(delta: float) -> void:
	BubbleSystem.update_bubbles(self, delta)

func _apply_bubble_effect(id: int, effect: String) -> void:
	BubbleSystem.apply_bubble_effect(self, id, effect)

func _announce_bubble(id: int, effect: String) -> void:
	if not players.has(id):
		return
	var s: Dictionary = players[id]
	var pname: String = str(s.get("name", "P%d" % (int(s["slot"]) + 1)))
	var meta: Dictionary = BUBBLE_META.get(effect, BUBBLE_META["mystery"])
	var col: Color = meta["color"]
	_room_feed_event("%s got %s" % [pname, str(meta["hud"])], col.to_html(false))

func _sanitize_name(raw: String, fallback_slot: int = -1) -> String:
	var cleaned: String = ""
	for i in range(raw.length()):
		var ch: String = raw.substr(i, 1)
		var code: int = ch.unicode_at(0)
		var ok: bool = (code >= 48 and code <= 57) or (code >= 65 and code <= 90) or (code >= 97 and code <= 122) or ch == " " or ch == "_" or ch == "-"
		if ok:
			cleaned += ch
	cleaned = cleaned.strip_edges()
	if cleaned.length() > NAME_MAX_LEN:
		cleaned = cleaned.substr(0, NAME_MAX_LEN).strip_edges()
	if cleaned.is_empty() and fallback_slot >= 0:
		return "P%d" % (fallback_slot + 1)
	return cleaned

func _display_name(id: int, entry: Array) -> String:
	var slot_name: String = "P%d" % (int(entry[6]) + 1)
	var custom: String = str(entry[14]) if entry.size() > 14 else ""
	if custom.is_empty() or custom == slot_name:
		return "YOU" if id == multiplayer.get_unique_id() else slot_name
	return custom

func _make_snapshot(include_static: bool = true, include_player_meta: bool = true) -> Dictionary:
	state_serial += 1
	var full_players: bool = include_static or include_player_meta
	var player_data: Dictionary = {}
	for id in players.keys():
		var s: Dictionary = players[id]
		if full_players:
			player_data[id] = [
				s["p"], s["yaw"], s["turret"], s["hp"], s["kills"], s["deaths"], s["slot"],
				s["respawn"], s["shield"], s["seq"], s["throttle"], s["steer"], s["fx"], s["fx_t"],
				s.get("name", "P%d" % (int(s["slot"]) + 1)), (rematch_votes.has(id) or (int(id) < 0 and finished_match)),
				int(s.get("dmg_dealt", 0)), int(s.get("dmg_taken", 0)), int(s.get("healed", 0)),
				int(s.get("ping_ms", -1)), int(s.get("color_idx", -1)),
				float(s.get("dash_cd", 0.0)), int(s.get("team", 0)),
				lobby_ready.has(id), int(s.get("class_idx", 0)),
				(clampi(int(round(100.0 * float(int(s.get("shots_hit", 0))) / float(int(s.get("shots_fired", 0))))), 0, 100) if int(s.get("shots_fired", 0)) > 0 else -1)
			]
		else:
			# Slim 15 Hz dynamic tuple (15 fields); client merges into cached 25-field player record.
			player_data[id] = [
				s["p"], s["yaw"], s["turret"], s["hp"], s["kills"], s["deaths"], s["slot"],
				s["respawn"], s["shield"], s["seq"], s["throttle"], s["steer"], s["fx"], s["fx_t"],
				float(s.get("dash_cd", 0.0))
			]
	var shell_data: Array = []
	for s in shells:
		var ml: float = float(s.get("max_life", 2.1))
		shell_data.append([s["id"], s["p"], s["owner"], ml - float(s["life"]), int(s.get("dmg", SHELL_DAMAGE)) > SHELL_DAMAGE])
	var out: Dictionary = {
		"proto": PROTOCOL_VERSION,
		"serial": state_serial, "round": round_id,
		"p": player_data, "s": shell_data, "active": active_match,
		"finished": finished_match, "winner": winner_id,
		"time": time_left, "votes": rematch_votes.size(),
		"rematch_t": snappedf(rematch_countdown, 0.1) if finished_match else 0.0,
		"lobby": in_lobby
	}
	if full_players:
		out["bots"] = bot_target_count
		out["bdiff"] = bot_difficulty
		out["humans"] = BotAI.human_count(self)
		out["mode"] = game_mode
		out["pfreq"] = powerup_freq
		out["mlen"] = match_length
		out["crule"] = class_rule
		out["ff"] = friendly_fire
		out["sd"] = sudden_death_enabled
		out["tod"] = room_time_of_day
		out["mmap"] = minimap_enabled
		out["room"] = active_room_code
		out["priv"] = active_room_private
		out["host"] = active_room_host_id
	if sudden_death_active:
		out["sda"] = true
	if not mines.is_empty():
		var mine_data: Array = []
		for m in mines:
			mine_data.append([m["id"], m["pos"], m["owner"], float(m["arm"]) <= 0.0])
		out["mn"] = mine_data
	if in_lobby:
		out["lvotes"] = lobby_ready.size()
	if ModeSystem.is_team_mode(game_mode):
		out["ts1"] = float(team_scores.get(1, 0.0))
		out["ts2"] = float(team_scores.get(2, 0.0))
	if game_mode == "capture" or game_mode == "koth":
		out["cz_pos"] = capture_zone_pos
		out["cz_own"] = capture_owner
	if game_mode == "lts":
		out["cz_pos"] = capture_zone_pos
		out["lts_r"] = snappedf(lts_ring_radius, 0.1)
	if game_mode == "juggernaut":
		out["boss"] = boss_id
	if game_mode == "vip":
		out["vip"] = [int(vip_ids.get(1, 0)), int(vip_ids.get(2, 0))]
	if game_mode == "ctf" and not ctf_cores.is_empty():
		var ctf_arr: Array = []
		for tm in [1, 2]:
			if ctf_cores.has(tm):
				var cc: Dictionary = ctf_cores[tm]
				ctf_arr.append([tm, cc["home"], cc["pos"], int(cc.get("carrier", 0))])
		out["ctf"] = ctf_arr
	if game_mode in ["koth", "lts", "juggernaut"]:
		var pts_map: Dictionary = {}
		for id in players.keys():
			pts_map[id] = snappedf(float(players[id].get("mode_pts", 0.0)), 0.1)
		out["pts"] = pts_map
	if not supply_drop.is_empty():
		out["sdrop"] = [supply_drop["pos"], str(supply_drop.get("state", "incoming")), snappedf(float(supply_drop.get("timer", 0.0)), 0.1)]
	if finished_match and not mvp_awards.is_empty():
		out["mvp"] = mvp_awards
	if include_static:
		var bubble_data: Array = []
		for b in bubbles:
			if bool(b["active"]):
				bubble_data.append([b["id"], b["pos"], b["kind"], b["mystery"]])
		var barrel_data: Array = []
		for br in barrels:
			if bool(br["active"]):
				barrel_data.append([br["id"], br["pos"]])
		var cover_data: Array = []
		for cv in covers:
			if int(cv["hp"]) > 0:
				cover_data.append([cv["id"], cv["pos"], cv["kind"], cv["hp"], cv["max_hp"]])
		out["b"] = bubble_data
		out["br"] = barrel_data
		out["cv"] = cover_data
	return out

# ----------------------------- CLIENT NETWORK ------------------------------

func _connected_to_server() -> void:
	connected = true
	peak_frame_ms = 0.0
	peak_snapshot_gap_ms = 0
	net_snap_interval_ms = 67.0
	net_jitter_ms = 0.0
	peak_snapshot_work_us = 0
	if is_instance_valid(name_field):
		player_name = _sanitize_name(name_field.text, -1)
		name_field.text = player_name
		_save_settings()
	hello_client.rpc_id(1, PROTOCOL_VERSION)
	if pending_room_action == "list_rooms":
		if is_instance_valid(rooms_panel):
			rooms_panel.visible = true
		request_room_list.rpc_id(1)
	elif pending_room_action == "create_private":
		request_create_room.rpc_id(1, true, preferred_mode, preferred_bots, player_name, preferred_color_idx, preferred_class_idx, preferred_powerup_freq)
	elif pending_room_action == "create_public":
		request_create_room.rpc_id(1, false, preferred_mode, preferred_bots, player_name, preferred_color_idx, preferred_class_idx, preferred_powerup_freq)
	elif pending_room_action == "join_code":
		request_join_room.rpc_id(1, pending_room_code, player_name, preferred_color_idx, preferred_class_idx)
	else:
		request_quick_play.rpc_id(1, preferred_mode, preferred_bots, player_name, preferred_color_idx, preferred_class_idx, preferred_powerup_freq)
	print("CLIENT_CONNECTED peer=%d action=%s" % [multiplayer.get_unique_id(), pending_room_action])

func _connection_failed() -> void:
	_reset_connection("Connection failed. Check the IP and UDP 2456.")

func _server_disconnected() -> void:
	_reset_connection("Server disconnected. Reconnect to play.")

func _resolve_server_address() -> String:
	var env_host: String = OS.get_environment("LBTANKS_SERVER").strip_edges()
	if not env_host.is_empty():
		return env_host
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--server-host="):
			var cli_host: String = arg.trim_prefix("--server-host=").strip_edges()
			if not cli_host.is_empty():
				return cli_host
	var cfg := ConfigFile.new()
	if cfg.load(ENV_CONFIG_PATH) == OK:
		var cfg_host: String = str(cfg.get_value("server", "host", DEFAULT_SERVER)).strip_edges()
		if not cfg_host.is_empty():
			return cfg_host
	return DEFAULT_SERVER

func _resolve_server_port() -> int:
	var env_port: String = OS.get_environment("LBTANKS_PORT").strip_edges()
	if env_port.is_valid_int():
		return clampi(int(env_port), 1, 65535)
	var cfg := ConfigFile.new()
	if cfg.load(ENV_CONFIG_PATH) == OK:
		return clampi(int(cfg.get_value("server", "port", PORT)), 1, 65535)
	return PORT

func _select_server(address: String) -> void:
	if is_instance_valid(server_field):
		server_field.text = address
	get_viewport().gui_release_focus()

func _connect_or_disconnect() -> void:
	if connected:
		_reset_connection("Disconnected")
		return
	pending_room_action = "quick_play"
	pending_room_code = ""
	_start_client_connect()

func _start_client_connect() -> void:
	if connected:
		if pending_room_action == "list_rooms":
			request_room_list.rpc_id(1)
		elif pending_room_action == "create_private":
			request_create_room.rpc_id(1, true, preferred_mode, preferred_bots, player_name, preferred_color_idx, preferred_class_idx, preferred_powerup_freq)
		elif pending_room_action == "create_public":
			request_create_room.rpc_id(1, false, preferred_mode, preferred_bots, player_name, preferred_color_idx, preferred_class_idx, preferred_powerup_freq)
		elif pending_room_action == "join_code":
			request_join_room.rpc_id(1, pending_room_code, player_name, preferred_color_idx, preferred_class_idx)
		else:
			request_quick_play.rpc_id(1, preferred_mode, preferred_bots, player_name, preferred_color_idx, preferred_class_idx, preferred_powerup_freq)
		return
	var address: String = server_field.text.strip_edges() if is_instance_valid(server_field) else _resolve_server_address()
	if address.is_empty():
		address = _resolve_server_address()
	var port: int = _resolve_server_port()
	var enet := ENetMultiplayerPeer.new()
	var err: Error = enet.create_client(address, port)
	if err != OK:
		menu_status.text = "ENet error: %s" % error_string(err)
		return
	enet.host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	multiplayer.multiplayer_peer = enet
	menu_status.text = "Connecting to %s:%d ..." % [address, port]

func _start_private_room() -> void:
	pending_room_action = "create_private"
	pending_room_code = ""
	_play_sound("ui_click", 0.02)
	_start_client_connect()

func _start_public_room() -> void:
	pending_room_action = "create_public"
	pending_room_code = ""
	if is_instance_valid(rooms_panel):
		rooms_panel.visible = false
	_play_sound("ui_click", 0.02)
	_start_client_connect()

func _join_room_by_code(code_override: String = "") -> void:
	var raw: String = code_override if not code_override.is_empty() else (room_code_field.text if is_instance_valid(room_code_field) else "")
	var code: String = _sanitize_room_code(raw)
	if code.length() != 4:
		if is_instance_valid(menu_status):
			menu_status.text = "Enter a 4-digit room code (e.g. 4829)."
		return
	pending_room_action = "join_code"
	pending_room_code = code
	_play_sound("ui_click", 0.02)
	_start_client_connect()

func _open_rooms_browser() -> void:
	pending_room_action = "list_rooms"
	pending_room_code = ""
	if is_instance_valid(rooms_panel):
		rooms_panel.visible = true
	if is_instance_valid(rooms_empty_label):
		rooms_empty_label.text = "Loading public rooms..."
		rooms_empty_label.visible = true
	_play_sound("ui_click", 0.02)
	_start_client_connect()

func _refresh_rooms_browser() -> void:
	_play_sound("ui_click", 0.02)
	if connected:
		request_room_list.rpc_id(1)
	else:
		_open_rooms_browser()

func _close_rooms_browser() -> void:
	if is_instance_valid(rooms_panel):
		rooms_panel.visible = false
	_play_sound("ui_click", 0.02)
	if connected and not in_room:
		_reset_connection("Select PLAY, create a Private Room, or join by 4-digit code.")

func _copy_room_code() -> void:
	if current_room_code.is_empty():
		return
	DisplayServer.clipboard_set(current_room_code)
	_push_feed("Copied Room Code #%s to clipboard!" % current_room_code, Color("6ef0a8"))
	_play_sound("ui_click", 0.02)

func _toggle_room_privacy() -> void:
	if not connected or not in_room:
		return
	request_set_room_privacy.rpc_id(1, not current_room_private)
	_play_sound("ui_click", 0.02)

func _reset_connection(message: String) -> void:
	connected = false
	in_room = false
	current_room_code = ""
	current_room_private = false
	current_room_host_id = 0
	public_rooms_cache.clear()
	input_sequence = 0
	ping_ms = -1
	last_snapshot_ms = 0
	snapshot_count = 0
	last_state_serial = -1
	last_lifecycle_serial = -1
	lifecycle_count = 0
	_clear_controls()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	for id in visual_tanks.keys():
		_release_tank(int(id))
	for shot in visual_shells.values():
		if is_instance_valid(shot):
			shot.queue_free()
	visual_shells.clear()
	for b in visual_bubbles.values():
		if is_instance_valid(b["root"]):
			b["root"].queue_free()
	visual_bubbles.clear()
	for br in visual_barrels.values():
		if is_instance_valid(br):
			br.queue_free()
	visual_barrels.clear()
	for cv in visual_covers.values():
		var croot: Node3D = cv.get("root") as Node3D
		if is_instance_valid(croot):
			croot.queue_free()
	visual_covers.clear()
	for mn in visual_mines.values():
		if is_instance_valid(mn):
			mn.queue_free()
	visual_mines.clear()
	local_dash_cd = 0.0
	targets.clear()
	tank_motion.clear()
	turret_world_yaws.clear()
	camera_anchor_init = false
	local_turret_initialized = false
	local_pred_init = false
	local_pred_dash_t = 0.0
	local_auth_valid = false
	pending_inputs.clear()
	idle_input_ticks = 0
	last_sent_active = false
	local_aim_active = false
	mouse_aim_used = false
	shell_targets.clear()
	shell_motion.clear()
	shell_launches.clear()
	camera_shake = 0.0
	reload_timer = 0.0
	reload_duration = FIRE_COOLDOWN
	damage_flash = 0.0
	low_hp_pulse = 0.0
	low_hp_phase = 0.0
	hit_indicators.clear()
	minimap_pings.clear()
	if is_instance_valid(combat_overlay):
		combat_overlay.queue_redraw()
	feed_entries.clear()
	hit_marker_timer = 0.0
	hit_marker_kill = false
	if is_instance_valid(feed_label):
		feed_label.text = ""
		feed_label.visible = false
	if is_instance_valid(hit_marker_label):
		hit_marker_label.visible = false
	streak_banner_timer = 0.0
	streak_banner_age = 0.0
	last_announced_round = 0
	if is_instance_valid(streak_banner_label):
		streak_banner_label.visible = false
		streak_banner_label.scale = Vector2.ONE
	killer_cam_id = 0
	killer_cam_name = ""
	killer_cam_class = -1
	killer_cam_focus = Vector3.ZERO
	if is_instance_valid(killer_banner):
		killer_banner.visible = false
	if is_instance_valid(respawn_class_bar):
		respawn_class_bar.visible = false
	if is_instance_valid(solo_practice_bar):
		solo_practice_bar.visible = false
	elif is_instance_valid(solo_bot_btn):
		solo_bot_btn.visible = false
	if is_instance_valid(spectate_bar):
		spectate_bar.visible = false
	spectate_target_id = 0
	practice_last_dmg = 0
	practice_last_dist = 0.0
	practice_hit_log.clear()
	chat_bubble_timers.clear()
	if is_instance_valid(chat_button):
		chat_button.button_pressed = false
	if is_instance_valid(quick_chat_bar):
		quick_chat_bar.visible = false
	if is_instance_valid(engine_player) and engine_player.playing:
		engine_player.stop()
	last_tread_pos.clear()
	for tr in tread_pool:
		if is_instance_valid(tr):
			tr.visible = false
	for sc in scorch_pool:
		if is_instance_valid(sc):
			sc.visible = false
	current_result.clear()
	my_vote = false
	menu_panel.visible = true
	if is_instance_valid(menu_tank_preview):
		menu_tank_preview.call("set_active", true)
	hud.visible = false
	end_panel.visible = false
	if is_instance_valid(settings_panel):
		settings_panel.visible = false
	if is_instance_valid(leave_confirm_panel):
		leave_confirm_panel.visible = false
	if is_instance_valid(tank_stats_panel):
		tank_stats_panel.visible = false
	_close_mobile_sheets()
	if is_instance_valid(settings_button):
		settings_button.button_pressed = false
	if is_instance_valid(minimap_overlay):
		minimap_overlay.visible = false
	if is_instance_valid(minimap):
		minimap.visible = true
	if is_instance_valid(scoreboard_overlay):
		scoreboard_overlay.visible = false
	if is_instance_valid(lobby_panel):
		lobby_panel.visible = false
	if is_instance_valid(rooms_panel):
		rooms_panel.visible = false
	if is_instance_valid(leaderboard_panel):
		leaderboard_panel.visible = false
	ArenaVisuals.update_capture_zone_view(capture_zone_view, false, 0, 0.0)
	scoreboard_tab_held = false
	menu_status.text = message

@rpc("authority", "call_remote", "unreliable_ordered", 2)
func receive_snapshot(snapshot: Dictionary) -> void:
	if is_dedicated:
		return
	var work_started: int = Time.get_ticks_usec()
	var received_ms: int = Time.get_ticks_msec()
	if last_snapshot_ms > 0:
		var snap_gap: int = received_ms - last_snapshot_ms
		peak_snapshot_gap_ms = maxi(peak_snapshot_gap_ms, snap_gap)
		if snap_gap > 0 and snap_gap < 600:
			var dev: float = absf(float(snap_gap) - net_snap_interval_ms)
			net_jitter_ms = lerpf(net_jitter_ms, dev, 0.14)
			net_snap_interval_ms = lerpf(net_snap_interval_ms, clampf(float(snap_gap), 40.0, 140.0), 0.10)
	last_snapshot_ms = received_ms
	snapshot_count += 1
	_apply_state(snapshot)
	peak_snapshot_work_us = maxi(peak_snapshot_work_us, Time.get_ticks_usec() - work_started)

@rpc("authority", "call_remote", "reliable", 4)
func receive_lifecycle(snapshot: Dictionary) -> void:
	if is_dedicated:
		return
	var serial: int = int(snapshot.get("serial", -1))
	if serial <= last_lifecycle_serial:
		return
	last_lifecycle_serial = serial
	lifecycle_count += 1
	_apply_state(snapshot)

func _apply_state(snapshot: Dictionary) -> void:
	var server_proto: int = int(snapshot.get("proto", 0))
	if server_proto != PROTOCOL_VERSION:
		_reset_connection("Version mismatch (client v%d, server v%d). Update LBTanks." % [PROTOCOL_VERSION, server_proto])
		return
	var serial: int = int(snapshot.get("serial", -1))
	if serial <= last_state_serial:
		return
	last_state_serial = serial
	# Carry forward cached static room metadata when receiving slim 15 Hz snapshots.
	if not current_result.is_empty():
		for rk in ["mode", "bots", "bdiff", "humans", "room", "priv", "host", "pfreq", "mlen", "crule", "ff", "sd", "tod", "mmap"]:
			if not snapshot.has(rk) and current_result.has(rk):
				snapshot[rk] = current_result[rk]
	var prev_mmap: bool = bool(current_result.get("mmap", true))
	current_result = snapshot
	var next_mmap: bool = bool(current_result.get("mmap", true))
	if is_instance_valid(minimap) and minimap.visible != next_mmap:
		minimap.visible = next_mmap
	if not next_mmap and is_instance_valid(minimap_overlay) and minimap_overlay.visible:
		_toggle_minimap_expanded(false)
	if prev_mmap != next_mmap:
		SettingsStore.apply_hud_layout(self)
	if snapshot.has("tod"):
		var snap_tod: int = clampi(int(snapshot.get("tod", 0)), 0, ArenaVisuals.TIME_OF_DAY_NAMES.size() - 1)
		if snap_tod != time_of_day_idx:
			time_of_day_idx = snap_tod
			var loc_id: int = multiplayer.get_unique_id() if connected else 0
			ArenaVisuals.apply_time_of_day(world_root, tank_pool, time_of_day_idx, loc_id)
			if is_instance_valid(time_of_day_btn):
				time_of_day_btn.text = "TIME OF DAY: %s" % ArenaVisuals.TIME_OF_DAY_NAMES[time_of_day_idx]
	if snapshot.has("room"):
		current_room_code = str(snapshot.get("room", current_room_code))
	if snapshot.has("priv"):
		current_room_private = bool(snapshot.get("priv", current_room_private))
	if snapshot.has("host"):
		current_room_host_id = int(snapshot.get("host", current_room_host_id))
	var snap_round: int = int(snapshot.get("round", 0))
	var snap_active: bool = bool(snapshot.get("active", false))
	var snap_done: bool = bool(snapshot.get("finished", false))
	if snap_active and not snap_done and snap_round > 0 and snap_round != last_announced_round:
		last_announced_round = snap_round
		var smode: String = str(snapshot.get("mode", "ffa"))
		var mode_tag: String = ModeSystem.mode_label(smode)
		_show_center_banner("ROUND %d  •  FIGHT!" % snap_round, Color("6ef0a8"), 1.55)
		_push_feed("Round %d started (%s)" % [snap_round, mode_tag], Color("6ef0a8"))
		_play_sound("buff", 0.02)
	var raw_players: Dictionary = snapshot.get("p", {})
	var visible_now: Dictionary = {}
	var my_id: int = multiplayer.get_unique_id() if connected else 0
	var now_snap_ms: int = Time.get_ticks_msec()
	for key in raw_players.keys():
		var id: int = int(key)
		var data: Array = raw_players[key]
		if data.size() < 9:
			continue
		var had_prev: bool = targets.has(id)
		# Merge slim 15-element dynamic snapshot tuple into cached 25-element player record.
		if data.size() == 15 and had_prev and targets[id].size() >= 25:
			var merged: Array = targets[id].duplicate()
			for mi in range(14):
				merged[mi] = data[mi]
			merged[21] = data[14]
			data = merged
			raw_players[key] = merged
		var prev_hp: int = int(targets[id][3]) if had_prev else int(data[3])
		visible_now[id] = true
		var new_p: Vector2 = data[0]
		var new_yaw: float = float(data[1])
		if tank_motion.has(id) and had_prev and prev_hp > 0 and int(data[3]) > 0:
			var prev_m: Dictionary = tank_motion[id]
			var dt_s: float = float(now_snap_ms - int(prev_m["recv_ms"])) / 1000.0
			var dp: Vector2 = new_p - Vector2(prev_m["pos"])
			if dt_s > 0.015 and dt_s < 0.50 and dp.length_squared() < 36.0:
				# Guard against WAN packet bursts (two 15 Hz snapshots arriving ~16 ms apart).
				var eff_dt: float = maxf(dt_s, 0.055)
				var raw_vel: Vector2 = (dp / eff_dt).limit_length(26.0)
				var raw_yvel: float = clampf(angle_difference(float(prev_m["yaw"]), new_yaw) / eff_dt, -6.0, 6.0)
				var stopped_srv: bool = data.size() > 11 and absf(float(data[10])) < 0.04 and dp.length_squared() < 0.01
				var vel_alpha: float = 0.72 if stopped_srv else 0.45
				var sm_vel: Vector2 = Vector2(prev_m["vel"]).lerp(Vector2.ZERO if stopped_srv else raw_vel, vel_alpha)
				var sm_yvel: float = lerpf(float(prev_m["yaw_vel"]), raw_yvel, 0.45)
				tank_motion[id] = {"pos": new_p, "yaw": new_yaw, "vel": sm_vel, "yaw_vel": sm_yvel, "recv_ms": now_snap_ms}
			else:
				tank_motion[id] = {"pos": new_p, "yaw": new_yaw, "vel": Vector2.ZERO, "yaw_vel": 0.0, "recv_ms": now_snap_ms}
		else:
			tank_motion[id] = {"pos": new_p, "yaw": new_yaw, "vel": Vector2.ZERO, "yaw_vel": 0.0, "recv_ms": now_snap_ms}
		targets[id] = data
		if id == my_id:
			if int(data[3]) > 0 and not bool(snapshot.get("lobby", false)) and not bool(snapshot.get("finished", false)):
				var ack_seq: int = int(data[9])
				while not pending_inputs.is_empty() and int(pending_inputs[0]["seq"]) <= ack_seq:
					pending_inputs.pop_front()
				var r_pos: Vector2 = new_p
				var r_yaw: float = new_yaw
				var r_cidx: int = int(data[24]) if data.size() > 24 else 0
				var r_fx: String = str(data[12]) if data.size() > 12 else ""
				for inp in pending_inputs:
					var stepped: Array = _step_tank_2d(
						r_pos, r_yaw, float(inp["thr"]), float(inp["str"]),
						r_cidx, r_fx, bool(inp["dash"]), float(inp["dt"])
					)
					r_pos = stepped[0]
					r_yaw = float(stepped[1])
				local_auth_pos = r_pos
				local_auth_yaw = r_yaw
				local_auth_valid = true
			else:
				pending_inputs.clear()
				local_auth_valid = false
				local_pred_dash_t = 0.0
		if not visual_tanks.has(id):
			_create_tank(id, int(data[6]), data[0])
			visual_tanks[id]["root"].rotation.y = float(data[1])
			turret_world_yaws[id] = float(data[2])
			visual_tanks[id]["turret"].rotation.y = wrapf(float(data[2]) - float(data[1]), -PI, PI)
		var disp_tag: String = _display_name(id, data)
		if visual_tanks[id]["tag"].text != disp_tag:
			visual_tanks[id]["tag"].text = disp_tag
		ArenaVisuals.set_tank_color(visual_tanks[id], _tank_color_for(data))
		ArenaVisuals.set_tank_class(visual_tanks[id], int(data[24]) if data.size() > 24 else 0)
		if had_prev and prev_hp > 0:
			var new_hp: int = int(data[3])
			var tpos: Vector2 = data[0]
			var gy: float = MapData.get_ground_height(map_data, tpos)
			if new_hp < prev_hp:
				var dmg_amt: int = prev_hp - new_hp
				var big_hit: bool = dmg_amt >= POWER_SHELL_DAMAGE
				ArenaVisuals.spawn_floating_text(self, world_root, tpos, gy + 2.15, "-%d%s" % [dmg_amt, "!" if big_hit else ""], Color("ffcf54") if big_hit else Color("ff786b"), big_hit)
				if id == my_id:
					damage_flash = maxf(damage_flash, 0.45)
			elif new_hp > prev_hp:
				var heal_amt: int = new_hp - prev_hp
				ArenaVisuals.spawn_floating_text(self, world_root, tpos, gy + 2.15, "+%d HP" % heal_amt, Color("6ef0a8"), false)
	for id in visual_tanks.keys():
		if not visible_now.has(id):
			_release_tank(int(id))
	var seen_shells: Dictionary = {}
	var incoming_shells: Array = snapshot.get("s", [])
	for entry in incoming_shells:
		var shell_id: int = int(entry[0])
		var p: Vector2 = entry[1]
		seen_shells[shell_id] = true
		if shell_motion.has(shell_id):
			var prev_sm: Dictionary = shell_motion[shell_id]
			var s_dt: float = float(now_snap_ms - int(prev_sm["recv_ms"])) / 1000.0
			if s_dt > 0.015 and s_dt < 0.35:
				var eff_s_dt: float = maxf(s_dt, 0.055)
				var s_vel: Vector2 = ((p - Vector2(prev_sm["pos"])) / eff_s_dt).limit_length(44.0)
				var prev_v: Vector2 = Vector2(prev_sm["vel"])
				shell_motion[shell_id] = {
					"pos": p,
					"vel": s_vel if prev_v == Vector2.ZERO else prev_v.lerp(s_vel, 0.65),
					"recv_ms": now_snap_ms
				}
			else:
				shell_motion[shell_id] = {"pos": p, "vel": Vector2.ZERO, "recv_ms": now_snap_ms}
		else:
			shell_motion[shell_id] = {"pos": p, "vel": Vector2.ZERO, "recv_ms": now_snap_ms}
		shell_targets[shell_id] = p
		if not visual_shells.has(shell_id):
			_create_shell(shell_id, p, int(entry[2]) if entry.size() > 2 else 0, float(entry[3]) if entry.size() > 3 else 2.1, bool(entry[4]) if entry.size() > 4 else false)
	for shell_id in visual_shells.keys():
		if not seen_shells.has(shell_id):
			visual_shells[shell_id].queue_free()
			visual_shells.erase(shell_id)
			shell_targets.erase(shell_id)
			shell_motion.erase(shell_id)
			shell_launches.erase(shell_id)
	if snapshot.has("b"):
		var seen_bubbles: Dictionary = {}
		var incoming_bubbles: Array = snapshot.get("b", [])
		for entry in incoming_bubbles:
			var bid: int = int(entry[0])
			var bpos: Vector2 = entry[1]
			var bkind: String = str(entry[2])
			var is_mystery: bool = bool(entry[3]) if entry.size() > 3 else false
			seen_bubbles[bid] = true
			if not visual_bubbles.has(bid):
				_create_bubble(bid, bpos, bkind, is_mystery)
				if is_mystery:
					_add_minimap_ping(bpos, Color("ffd859"), 2.4)
		for bid in visual_bubbles.keys():
			if not seen_bubbles.has(bid):
				if is_instance_valid(visual_bubbles[bid]["root"]):
					visual_bubbles[bid]["root"].queue_free()
				visual_bubbles.erase(bid)
	if snapshot.has("br"):
		var seen_barrels: Dictionary = {}
		var incoming_barrels: Array = snapshot.get("br", [])
		for entry in incoming_barrels:
			var brid: int = int(entry[0])
			var brpos: Vector2 = entry[1]
			seen_barrels[brid] = true
			if not visual_barrels.has(brid):
				visual_barrels[brid] = ArenaVisuals.create_barrel_view(world_root, brpos, MapData.get_ground_height(map_data, brpos))
		for brid in visual_barrels.keys():
			if not seen_barrels.has(brid):
				if is_instance_valid(visual_barrels[brid]):
					visual_barrels[brid].queue_free()
				visual_barrels.erase(brid)
		var seen_covers: Dictionary = {}
		var incoming_covers: Array = snapshot.get("cv", [])
		for centry in incoming_covers:
			var cvid: int = int(centry[0])
			var cvpos: Vector2 = centry[1]
			var cvkind: int = int(centry[2])
			var cvhp: int = int(centry[3])
			var cvmax: int = int(centry[4])
			seen_covers[cvid] = true
			if not visual_covers.has(cvid):
				visual_covers[cvid] = ArenaVisuals.create_cover_view(world_root, cvpos, MapData.get_ground_height(map_data, cvpos), cvkind)
			ArenaVisuals.update_cover_damage(visual_covers[cvid], cvhp, cvmax)
		for cvid in visual_covers.keys():
			if not seen_covers.has(cvid):
				var croot: Node3D = visual_covers[cvid].get("root") as Node3D
				if is_instance_valid(croot):
					croot.queue_free()
				visual_covers.erase(cvid)
	var seen_mines: Dictionary = {}
	var incoming_mines: Array = snapshot.get("mn", [])
	for entry in incoming_mines:
		var mid: int = int(entry[0])
		var mpos: Vector2 = entry[1]
		var armed: bool = bool(entry[3]) if entry.size() > 3 else true
		seen_mines[mid] = true
		if not visual_mines.has(mid):
			visual_mines[mid] = _create_mine_visual(mpos, armed)
		else:
			var mnode: Node3D = visual_mines[mid]
			var led: MeshInstance3D = mnode.get_node_or_null("MineLed") as MeshInstance3D
			if led != null and led.material_override is StandardMaterial3D:
				(led.material_override as StandardMaterial3D).albedo_color = Color("ff3b30") if armed else Color("ffd166")
				(led.material_override as StandardMaterial3D).emission = Color("ff3b30") if armed else Color("ffd166")
	for mid in visual_mines.keys():
		if not seen_mines.has(mid):
			if is_instance_valid(visual_mines[mid]):
				visual_mines[mid].queue_free()
			visual_mines.erase(mid)
	if targets.has(my_id) and targets[my_id].size() > 21:
		local_dash_cd = float(targets[my_id][21])
	_update_hud()

@rpc("authority", "call_remote", "reliable")
func combat_event(kind: int, pos: Vector2, owner: int = 0) -> void:
	if is_dedicated:
		return
	var my_id: int = multiplayer.get_unique_id() if connected else 0
	var ground_y: float = MapData.get_ground_height(map_data, pos)
	if kind == 0:
		var muzzle: Vector3 = _rendered_muzzle(owner, Vector3(pos.x, ground_y + 0.89, pos.y))
		var mp := Vector2(muzzle.x, muzzle.z)
		var powered: bool = targets.has(owner) and targets[owner].size() > 12 and str(targets[owner][12]) == "power"
		if visual_tanks.has(owner) and visual_tanks[owner].has("barrel"):
			visual_tanks[owner]["barrel"].position.z = 0.34 if powered else 0.28
			TankVisuals.kick_recoil(visual_tanks[owner], powered)
		if owner == my_id:
			_add_camera_shake(0.16 if powered else 0.11)
			var my_fx: String = str(targets[my_id][12]) if targets.has(my_id) and targets[my_id].size() > 12 else ""
			var my_cls: int = int(targets[my_id][24]) if targets.has(my_id) and targets[my_id].size() > 24 else preferred_class_idx
			reload_duration = TankClasses.fire_cooldown(my_cls, my_fx)
			reload_timer = reload_duration
		elif owner != 0:
			_add_minimap_ping(pos, Color("ff8c5a"), 1.2)
		var muzzle_yaw: float = float(turret_world_yaws.get(owner, float(targets[owner][2]) if targets.has(owner) else 0.0))
		var muzzle_dir := Vector2(-sin(muzzle_yaw), -cos(muzzle_yaw))
		ArenaVisuals.spawn_muzzle_vfx(self, world_root, mp, muzzle.y, powered, muzzle_dir)
		var owner_cls: int = int(targets[owner][24]) if targets.has(owner) and targets[owner].size() > 24 else 0
		var shoot_key: String = "power_shoot" if powered else _class_shoot_sound(owner_cls)
		_play_sound_at(shoot_key, pos, 0.045, 0.5 if powered else 0.0, owner == my_id and my_id != 0)
		if owner == my_id and my_id != 0:
			_vibrate(14)
	elif kind == 1:
		var is_my_hit: bool = owner == my_id and my_id != 0
		ArenaVisuals.spawn_impact_vfx(self, world_root, pos, ground_y + 0.84, is_my_hit)
		_place_scorch(pos, 1.55 if is_my_hit else 1.25)
		var imp_key: String = "impact_2" if randf() < 0.5 else "impact"
		_play_sound_at(imp_key, pos, 0.06, -0.5, false)
		if is_my_hit:
			_play_sound("hit", 0.03, -5.0)
			_show_hit_marker("HIT", Color("fff0a6"))
			_vibrate(22)
			_record_practice_hit(pos)
		elif owner != 0 and owner != my_id and targets.has(my_id) and Vector2(targets[my_id][0]).distance_to(pos) < 3.2:
			var src_pos: Vector2 = Vector2(targets[owner][0]) if targets.has(owner) else pos
			_add_hit_indicator(src_pos)
			_vibrate(36)
	elif kind == 2:
		ArenaVisuals.spawn_explosion_vfx(self, world_root, pos, ground_y + 0.90)
		_place_scorch(pos, 3.4)
		_add_camera_shake(0.36)
		_play_sound_at("boom", pos, 0.05, 1.0, false)
		if owner == my_id and my_id != 0:
			_play_sound("kill_confirm", 0.02, -4.0)
			_show_hit_marker("ELIMINATED!", Color("ff8057"), true)
			_vibrate(55)
		elif owner != 0 and owner != my_id and targets.has(my_id) and Vector2(targets[my_id][0]).distance_to(pos) < 3.2:
			var src_pos2: Vector2 = Vector2(targets[owner][0]) if targets.has(owner) else pos
			_add_hit_indicator(src_pos2)
			_vibrate(65)
	elif kind == 3:
		var b_fx: String = str(targets[owner][12]) if targets.has(owner) and targets[owner].size() > 12 else ""
		var is_nerf: bool = b_fx in ["slow", "overheat"]
		var bcol: Color = Color("ff786b") if is_nerf else Color("74f2ce")
		ArenaVisuals.spawn_bubble_vfx(self, world_root, pos, bcol, ground_y + 0.95)
		_play_sound("nerf" if is_nerf else "buff", 0.03)
	elif kind == 4:
		ArenaVisuals.spawn_dash_vfx(self, world_root, pos, ground_y + 0.65)
		if owner == my_id:
			_play_sound("dash", 0.04)
			_add_camera_shake(0.10)
			var my_cls2: int = int(targets[my_id][24]) if targets.has(my_id) and targets[my_id].size() > 24 else preferred_class_idx
			local_dash_cd = float(TankClasses.get_def(my_cls2)["dash_cd"])

func _step_tank_2d(pos: Vector2, yaw: float, throttle: float, steer: float, cidx: int, fx_s: String, dashing: bool, dt: float) -> Array:
	var cdef: Dictionary = TankClasses.get_def(cidx)
	var spd_m: float = 1.35 if fx_s == "overdrive" else (0.60 if fx_s == "slow" else 1.0)
	var thr: float = throttle
	if dashing:
		spd_m *= float(cdef["dash_mult"])
		if absf(thr) < 0.25:
			thr = 1.0
	var next_yaw: float = wrapf(yaw - steer * float(cdef["turn_speed"]) * dt, -PI, PI)
	var hdg := Vector2(-sin(next_yaw), -cos(next_yaw))
	var step: Vector2 = hdg * thr * float(cdef["move_speed"]) * spd_m * dt
	var my_r: float = TankClasses.hitbox_radius(cidx)
	var next_pos: Vector2 = pos
	var cand := Vector2(next_pos.x + step.x, next_pos.y)
	if not MapData.circle_hits_map(map_data, cand, my_r) and not MapData.step_blocked(map_data, next_pos, cand):
		next_pos = cand
	cand = Vector2(next_pos.x, next_pos.y + step.y)
	if not MapData.circle_hits_map(map_data, cand, my_r) and not MapData.step_blocked(map_data, next_pos, cand):
		next_pos = cand
	return [next_pos, next_yaw]

func _send_input(step_dt: float = 1.0 / 30.0) -> void:
	var keyboard_steer: float = Input.get_axis("tank_left", "tank_right")
	var keyboard_throttle: float = Input.get_axis("tank_reverse", "tank_forward")
	var drive: Vector2 = local_drive.get("value")
	var drive_intent := Vector2.ZERO
	var my_id: int = multiplayer.get_unique_id()
	var turret_cam: bool = _is_turret_camera()
	if targets.has(my_id):
		var drive_dir: Vector2 = _camera_relative_stick(drive, camera_yaw) if turret_cam else drive
		var drive_yaw: float = local_pred_yaw if local_pred_init else float(targets[my_id][1])
		drive_intent = _directional_drive_intent(drive_dir, drive_yaw)
	var throttle: float = clampf(keyboard_throttle + drive_intent.x, -1.0, 1.0)
	var steer: float = clampf(keyboard_steer + drive_intent.y, -1.0, 1.0)
	var analog_aim: Vector2 = local_aim.get("value")
	var arrows: Vector2 = Vector2(
		float(int(Input.is_physical_key_pressed(KEY_RIGHT)) - int(Input.is_physical_key_pressed(KEY_LEFT))),
		float(int(Input.is_physical_key_pressed(KEY_DOWN)) - int(Input.is_physical_key_pressed(KEY_UP)))
	)
	var aim: Vector2 = Vector2.ZERO
	if local_turret_initialized and local_aim_active:
		aim = Vector2(-sin(local_turret_yaw), -cos(local_turret_yaw))
	elif not turret_cam:
		if analog_aim.length_squared() > stick_deadzone * stick_deadzone:
			aim = analog_aim.normalized()
		elif arrows.length_squared() > 0.01:
			aim = arrows.normalized()
		elif not OS.has_feature("mobile") and mouse_aim_used:
			aim = _mouse_aim()
	if aim.length_squared() > 0.01:
		last_aim = aim
	# Server keeps the last turret angle if the aim stick returns to center.
	var fire: bool = _wants_fire()
	if not input_focused:
		throttle = 0.0
		steer = 0.0
		aim = Vector2.ZERO
		fire = false
	last_input = Vector2(throttle, steer)
	input_sequence += 1
	var cl_dt: float = clampf(step_dt, 0.01, 0.12)
	var is_dashing_pred: bool = local_pred_dash_t > 0.0
	pending_inputs.append({
		"seq": input_sequence,
		"dt": cl_dt,
		"thr": throttle,
		"str": steer,
		"dash": is_dashing_pred
	})
	if pending_inputs.size() > 24:
		pending_inputs.pop_front()
	if local_auth_valid and targets.has(my_id) and int(targets[my_id][3]) > 0:
		var a_cidx: int = int(targets[my_id][24]) if targets[my_id].size() > 24 else 0
		var a_fx: String = str(targets[my_id][12]) if targets[my_id].size() > 12 else ""
		var a_step: Array = _step_tank_2d(local_auth_pos, local_auth_yaw, throttle, steer, a_cidx, a_fx, is_dashing_pred, cl_dt)
		local_auth_pos = a_step[0]
		local_auth_yaw = float(a_step[1])
	submit_input.rpc_id(1, throttle, steer, aim, fire, input_sequence)

func _wants_fire() -> bool:
	if not connected or not input_focused:
		return false
	# Finger ownership keeps firing at the last aim even inside the dead zone.
	var aiming_touch: bool = local_aim.is_visible_in_tree() and int(local_aim.get("touch_index")) != -1
	var firing: bool = aiming_touch or Input.is_action_pressed("tank_fire")
	if not OS.has_feature("mobile") and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not local_drive.get("mouse_active") and not local_aim.get("mouse_active") and get_viewport().gui_get_hovered_control() == null:
		firing = true
	return firing

func _directional_drive_intent(stick: Vector2, hull_yaw: float) -> Vector2:
	# Point in map direction; send bounded throttle/steer intent to the server.
	var strength: float = clampf(stick.length(), 0.0, 1.0)
	if strength <= stick_deadzone:
		return Vector2.ZERO
	var desired_yaw: float = atan2(-stick.x, -stick.y)
	var error: float = angle_difference(hull_yaw, desired_yaw)
	var drive_sign: float = 1.0
	# Reverse when that reaches the direction with less hull rotation.
	if absf(error) > PI * 0.5:
		drive_sign = -1.0
		desired_yaw = wrapf(desired_yaw + PI, -PI, PI)
		error = angle_difference(hull_yaw, desired_yaw)
	var throttle: float = drive_sign * strength * maxf(0.0, cos(error))
	var steer: float = -clampf(error / (TURN_SPEED * 0.30), -1.0, 1.0)
	return Vector2(throttle, steer)

func _mouse_aim() -> Vector2:
	var my_id: int = multiplayer.get_unique_id()
	if not targets.has(my_id):
		return Vector2.ZERO
	var origin: Vector3 = camera.project_ray_origin(get_viewport().get_mouse_position())
	var direction: Vector3 = camera.project_ray_normal(get_viewport().get_mouse_position())
	if absf(direction.y) < 0.0001:
		var flat := Vector2(direction.x, direction.z)
		return flat.normalized() if flat.length_squared() > 0.0001 else Vector2.ZERO
	var mine: Vector2 = targets[my_id][0]
	var aim_plane_y: float = MapData.get_ground_height(map_data, mine) + 0.7
	if visual_tanks.has(my_id):
		var rpos: Vector3 = visual_tanks[my_id]["root"].position
		mine = Vector2(rpos.x, rpos.z)
		aim_plane_y = rpos.y + 0.32
	var t: float = (aim_plane_y - origin.y) / direction.y
	if t <= 0.0:
		var flat := Vector2(direction.x, direction.z)
		return flat.normalized() if flat.length_squared() > 0.0001 else Vector2.ZERO
	var ground_hit: Vector3 = origin + direction * t
	return Vector2(ground_hit.x - mine.x, ground_hit.z - mine.y).normalized()

func _is_touch_ui() -> bool:
	if OS.get_environment("LBTANKS_MOBILE_UI") == "1":
		return true
	return OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()


func _is_turret_camera() -> bool:
	return str(CAMERA_PRESETS[camera_preset_index].get("mode", "fixed")) == "turret"

func _camera_relative_stick(stick: Vector2, cam_yaw: float) -> Vector2:
	if stick == Vector2.ZERO:
		return Vector2.ZERO
	var c: float = cos(cam_yaw)
	var s: float = sin(cam_yaw)
	return Vector2(c * stick.x + s * stick.y, -s * stick.x + c * stick.y)

func _input(event: InputEvent) -> void:
	if is_dedicated or not connected or not input_focused:
		return
	if event is InputEventKey and event.physical_keycode == KEY_ESCAPE and event.pressed and not event.echo:
		if is_instance_valid(leave_confirm_panel) and leave_confirm_panel.visible:
			_cancel_leave_room()
			return
	if event is InputEventKey and event.physical_keycode == KEY_TAB and not event.echo:
		scoreboard_tab_held = event.pressed
		if is_instance_valid(scoreboard_overlay):
			scoreboard_overlay.visible = scoreboard_tab_held
		return
	if event is InputEventKey and event.physical_keycode == KEY_SHIFT and event.pressed and not event.echo:
		_trigger_dash()
		return
	if event is InputEventKey and (event.physical_keycode == KEY_Z or event.physical_keycode == KEY_Q) and event.pressed and not event.echo:
		var scope_ui_open: bool = (is_instance_valid(settings_panel) and settings_panel.visible) or (is_instance_valid(end_panel) and end_panel.visible) or (is_instance_valid(leaderboard_panel) and leaderboard_panel.visible) or (is_instance_valid(lobby_panel) and lobby_panel.visible) or (is_instance_valid(how_to_play_panel) and how_to_play_panel.visible) or (is_instance_valid(update_modal) and update_modal.visible) or (is_instance_valid(leave_confirm_panel) and leave_confirm_panel.visible)
		if not scope_ui_open:
			_toggle_scope()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var qc_ui_open: bool = (is_instance_valid(settings_panel) and settings_panel.visible) or (is_instance_valid(end_panel) and end_panel.visible) or (is_instance_valid(leaderboard_panel) and leaderboard_panel.visible) or (is_instance_valid(lobby_panel) and lobby_panel.visible) or (is_instance_valid(how_to_play_panel) and how_to_play_panel.visible) or (is_instance_valid(update_modal) and update_modal.visible) or (is_instance_valid(leave_confirm_panel) and leave_confirm_panel.visible)
		if not qc_ui_open:
			var kc: int = event.physical_keycode
			if is_instance_valid(respawn_class_bar) and respawn_class_bar.visible and kc >= KEY_1 and kc < KEY_1 + TankClasses.CLASS_COUNT:
				_select_respawn_class(kc - KEY_1)
				return
			if kc >= KEY_1 and kc < KEY_1 + QUICK_CHAT_MESSAGES.size():
				_send_quick_chat(kc - KEY_1)
				return
	if OS.has_feature("mobile"):
		return
	if event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION and not free_look_rmb:
		mouse_aim_used = true

func _unhandled_input(event: InputEvent) -> void:
	if is_dedicated or not connected or not input_focused:
		return
	var ui_open: bool = (is_instance_valid(settings_panel) and settings_panel.visible) or (is_instance_valid(end_panel) and end_panel.visible) or (is_instance_valid(minimap_overlay) and minimap_overlay.visible) or (is_instance_valid(scoreboard_overlay) and scoreboard_overlay.visible) or (is_instance_valid(how_to_play_panel) and how_to_play_panel.visible) or (is_instance_valid(update_modal) and update_modal.visible) or (is_instance_valid(leave_confirm_panel) and leave_confirm_panel.visible)
	if ui_open:
		free_look_touch_id = -1
		free_look_rmb = false
		return
	if event is InputEventScreenTouch:
		var drive_tid: int = int(local_drive.get("touch_index")) if is_instance_valid(local_drive) else -1
		var aim_tid: int = int(local_aim.get("touch_index")) if is_instance_valid(local_aim) else -1
		if event.pressed and free_look_touch_id == -1:
			var on_hud_control: bool = (
				event.index == drive_tid or event.index == aim_tid
				or (is_instance_valid(local_drive) and local_drive.visible and local_drive.get_global_rect().has_point(event.position))
				or (is_instance_valid(local_aim) and local_aim.visible and local_aim.get_global_rect().has_point(event.position))
				or (is_instance_valid(minimap) and minimap.visible and minimap.get_global_rect().has_point(event.position))
				or (is_instance_valid(scores_panel) and scores_panel.get_global_rect().has_point(event.position))
				or (is_instance_valid(chat_button) and chat_button.visible and chat_button.get_global_rect().has_point(event.position))
				or (is_instance_valid(quick_chat_bar) and quick_chat_bar.visible and quick_chat_bar.get_global_rect().has_point(event.position))
				or (is_instance_valid(dash_button) and dash_button.visible and dash_button.get_global_rect().has_point(event.position))
				or (is_instance_valid(scope_button) and scope_button.visible and scope_button.get_global_rect().has_point(event.position))
				or (is_instance_valid(settings_button) and settings_button.visible and settings_button.get_global_rect().has_point(event.position))
				or (is_instance_valid(disconnect_btn) and disconnect_btn.visible and disconnect_btn.get_global_rect().has_point(event.position))
				or (is_instance_valid(room_badge_btn) and room_badge_btn.visible and room_badge_btn.get_global_rect().has_point(event.position))
				or (is_instance_valid(debug_button) and debug_button.visible and debug_button.get_global_rect().has_point(event.position))
				or (is_instance_valid(respawn_class_bar) and respawn_class_bar.visible and respawn_class_bar.get_global_rect().has_point(event.position))
				or (is_instance_valid(spectate_bar) and spectate_bar.visible and spectate_bar.get_global_rect().has_point(event.position))
				or (is_instance_valid(solo_practice_bar) and solo_practice_bar.visible and solo_practice_bar.get_global_rect().has_point(event.position))
				or (is_instance_valid(solo_bot_btn) and solo_bot_btn.visible and solo_bot_btn.get_global_rect().has_point(event.position))
			)
			if not on_hud_control:
				free_look_touch_id = event.index
		elif not event.pressed and event.index == free_look_touch_id:
			free_look_touch_id = -1
	elif event is InputEventScreenDrag:
		if event.index == free_look_touch_id:
			# Touch screen drag outside sticks aims turret + camera directly without firing (like moving PC mouse without LMB).
			var my_id: int = multiplayer.get_unique_id() if connected else 0
			if not local_turret_initialized and targets.has(my_id):
				local_turret_yaw = float(targets[my_id][2])
			local_turret_initialized = true
			var drag_sens: float = lerpf(0.0062, 0.0034, scope_blend)
			local_turret_yaw = wrapf(local_turret_yaw - event.relative.x * drag_sens, -PI, PI)
			if scope_active:
				scope_pitch_offset = clampf(scope_pitch_offset - event.relative.y * 0.0045, -1.0, 1.0)
				if is_instance_valid(combat_overlay):
					combat_overlay.queue_redraw()
			local_aim_active = true
			last_aim = Vector2(-sin(local_turret_yaw), -cos(local_turret_yaw))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed and scope_active:
		scope_pitch_offset = clampf(scope_pitch_offset + 0.16, -1.0, 1.0)
		if is_instance_valid(combat_overlay):
			combat_overlay.queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed and scope_active:
		scope_pitch_offset = clampf(scope_pitch_offset - 0.16, -1.0, 1.0)
		if is_instance_valid(combat_overlay):
			combat_overlay.queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		free_look_rmb = event.pressed
	elif event is InputEventMouseMotion and free_look_rmb:
		free_look_offset = wrapf(free_look_offset - event.relative.x * 0.0058, -PI, PI)

func _update_local_aim(delta: float, my_id: int) -> void:
	if not connected or not targets.has(my_id):
		return
	var my_data: Array = targets[my_id]
	if int(my_data[3]) <= 0:
		local_turret_yaw = float(my_data[2])
		local_turret_initialized = true
		local_aim_active = false
		return
	if not local_turret_initialized:
		local_turret_yaw = float(my_data[2])
		local_turret_initialized = true
	if not input_focused:
		return
	var analog_aim: Vector2 = local_aim.get("value")
	var arrows: Vector2 = Vector2(
		float(int(Input.is_physical_key_pressed(KEY_RIGHT)) - int(Input.is_physical_key_pressed(KEY_LEFT))),
		float(int(Input.is_physical_key_pressed(KEY_DOWN)) - int(Input.is_physical_key_pressed(KEY_UP)))
	)
	var ui_open: bool = (is_instance_valid(settings_panel) and settings_panel.visible) or (is_instance_valid(end_panel) and end_panel.visible) or (is_instance_valid(minimap_overlay) and minimap_overlay.visible) or (is_instance_valid(how_to_play_panel) and how_to_play_panel.visible) or (is_instance_valid(update_modal) and update_modal.visible) or (is_instance_valid(leave_confirm_panel) and leave_confirm_panel.visible)
	var can_mouse_aim: bool = not OS.has_feature("mobile") and mouse_aim_used and not free_look_rmb and not ui_open and not local_drive.get("mouse_active") and not local_aim.get("mouse_active")
	var active_aim: bool = false
	var my_cls: int = int(my_data[24]) if my_data.size() > 24 else preferred_class_idx
	var slew: float = TankClasses.turret_turn_speed(my_cls)
	var prev_yaw: float = local_turret_yaw
	var prev_pitch: float = scope_pitch_offset
	if _is_turret_camera():
		var turn_input: float = analog_aim.x if absf(analog_aim.x) > stick_deadzone else arrows.x
		if absf(turn_input) > 0.01:
			var aim_sens: float = lerpf(1.0, 0.52, scope_blend)
			local_turret_yaw = wrapf(local_turret_yaw - turn_input * TURRET_CAM_AIM_SPEED * aim_sens * delta, -PI, PI)
			active_aim = true
		elif can_mouse_aim:
			var mouse_dir: Vector2 = _mouse_aim()
			if mouse_dir.length_squared() > 0.01:
				local_turret_yaw = lerp_angle(local_turret_yaw, atan2(-mouse_dir.x, -mouse_dir.y), 1.0 - exp(-8.0 * delta))
				active_aim = true
		if scope_active:
			var pitch_input: float = analog_aim.y if absf(analog_aim.y) > stick_deadzone else arrows.y
			if absf(pitch_input) > 0.01:
				scope_pitch_offset = clampf(scope_pitch_offset - pitch_input * 1.45 * delta, -1.0, 1.0)
			elif can_mouse_aim:
				var vp_h: float = maxf(1.0, get_viewport().get_visible_rect().size.y)
				var norm_y: float = clampf((vp_h * 0.5 - get_viewport().get_mouse_position().y) / (vp_h * 0.42), -1.0, 1.0)
				scope_pitch_offset = lerpf(scope_pitch_offset, norm_y, 1.0 - exp(-10.0 * delta))
	else:
		var desired_aim := Vector2.ZERO
		if analog_aim.length_squared() > stick_deadzone * stick_deadzone:
			desired_aim = analog_aim.normalized()
		elif arrows.length_squared() > 0.01:
			desired_aim = arrows.normalized()
		elif can_mouse_aim:
			desired_aim = _mouse_aim()
		if desired_aim.length_squared() > 0.01:
			local_turret_yaw = lerp_angle(local_turret_yaw, atan2(-desired_aim.x, -desired_aim.y), 1.0 - exp(-18.0 * delta))
			active_aim = true
		if scope_active and can_mouse_aim:
			var vp_h2: float = maxf(1.0, get_viewport().get_visible_rect().size.y)
			var norm_y2: float = clampf((vp_h2 * 0.5 - get_viewport().get_mouse_position().y) / (vp_h2 * 0.42), -1.0, 1.0)
			scope_pitch_offset = lerpf(scope_pitch_offset, norm_y2, 1.0 - exp(-10.0 * delta))
	if not scope_active:
		scope_pitch_offset = lerpf(scope_pitch_offset, 0.0, 1.0 - exp(-10.0 * delta))
		if absf(scope_pitch_offset) < 0.002:
			scope_pitch_offset = 0.0
	if absf(scope_pitch_offset - prev_pitch) > 0.001 and is_instance_valid(combat_overlay):
		combat_overlay.queue_redraw()
	if active_aim and slew > 0.0:
		var d_yaw: float = angle_difference(prev_yaw, local_turret_yaw)
		var max_yaw: float = slew * delta
		if absf(d_yaw) > max_yaw:
			local_turret_yaw = wrapf(prev_yaw + signf(d_yaw) * max_yaw, -PI, PI)
	if active_aim:
		local_aim_active = true
		last_aim = Vector2(-sin(local_turret_yaw), -cos(local_turret_yaw))

# ----------------------------- VISUALS ------------------------------

func _process(delta: float) -> void:
	if is_dedicated:
		return
	if loading_active and is_instance_valid(loading_overlay):
		loading_elapsed += delta
		var progress_t: float = clampf(loading_elapsed / 0.95, 0.0, 1.0)
		var eased: float = 1.0 - pow(1.0 - progress_t, 3.0)
		if is_instance_valid(loading_bar):
			loading_bar.value = lerpf(18.0, 100.0, eased)
		if is_instance_valid(loading_status_label):
			if loading_elapsed < 0.35:
				loading_status_label.text = "LOADING LABUDOVO BRDO..."
			elif loading_elapsed < 0.78:
				loading_status_label.text = "PREPARING ARENA..."
			else:
				loading_status_label.text = "READY!"
		if loading_elapsed >= 1.0:
			var fade_t: float = clampf((loading_elapsed - 1.0) / 0.35, 0.0, 1.0)
			loading_overlay.modulate.a = 1.0 - fade_t
			if fade_t >= 1.0:
				loading_overlay.visible = false
				loading_active = false
	if update_downloading and is_instance_valid(update_dl_http):
		var dl_bytes: int = update_dl_http.get_downloaded_bytes()
		var total_bytes: int = update_dl_http.get_body_size()
		if is_instance_valid(update_progress_bar):
			update_progress_bar.visible = true
			if total_bytes > 0:
				update_progress_bar.value = clampf(float(dl_bytes) / float(total_bytes) * 100.0, 0.0, 100.0)
		if is_instance_valid(update_status_label):
			update_status_label.visible = true
			var dl_mb: float = float(dl_bytes) / 1048576.0
			if total_bytes > 0:
				var tot_mb: float = float(total_bytes) / 1048576.0
				update_status_label.text = "Downloading update... %.1f / %.1f MB" % [dl_mb, tot_mb]
			else:
				update_status_label.text = "Downloading update... %.1f MB" % dl_mb
	frame_ms = delta * 1000.0
	if connected:
		peak_frame_ms = maxf(peak_frame_ms, frame_ms)
	_update_debug()
	minimap_redraw_clock += delta
	if minimap_redraw_clock >= 0.05:
		minimap_redraw_clock = 0.0
		if is_instance_valid(minimap) and minimap.visible and hud.visible:
			minimap.queue_redraw()
		if is_instance_valid(minimap_expanded) and is_instance_valid(minimap_overlay) and minimap_overlay.visible:
			minimap_expanded.queue_redraw()
	var my_id: int = multiplayer.get_unique_id() if connected else 0
	_update_local_aim(delta, my_id)
	var jitter_norm: float = clampf(net_jitter_ms / 60.0, 0.0, 1.0)
	var jitter_s: float = clampf(net_jitter_ms / 1000.0, 0.0, 0.08)
	var local_pos_weight: float = 1.0 - exp(-24.0 * delta)
	var remote_pos_weight: float = 1.0 - exp(-lerpf(12.5, 8.5, jitter_norm) * delta)
	var hull_weight: float = 1.0 - exp(-lerpf(15.0, 11.5, jitter_norm) * delta)
	var remote_turret_weight: float = 1.0 - exp(-14.0 * delta)
	var now_frame_ms: int = Time.get_ticks_msec()
	var can_predict_local: bool = (
		connected and in_room
		and not bool(current_result.get("lobby", false))
		and not bool(current_result.get("finished", false))
	)
	for id in visual_tanks.keys():
		if not targets.has(id):
			continue
		var data: Array = targets[id]
		var v: Dictionary = visual_tanks[id]
		var root: Node3D = v["root"]
		var turret: Node3D = v["turret"]
		var target_pos: Vector2 = data[0]
		var target_yaw: float = float(data[1])
		var pos_weight: float = remote_pos_weight
		if id == my_id:
			if int(data[3]) > 0 and can_predict_local:
				local_pred_dash_t = maxf(0.0, local_pred_dash_t - delta)
				if not local_pred_init or local_pred_pos.distance_squared_to(target_pos) > 36.0:
					local_pred_pos = target_pos
					local_pred_yaw = target_yaw
					local_pred_init = true
				else:
					var cidx: int = int(data[24]) if data.size() > 24 else 0
					var fx_s: String = str(data[12]) if data.size() > 12 else ""
					var thr: float = last_input.x if input_focused else 0.0
					var str_v: float = last_input.y if input_focused else 0.0
					var stepped: Array = _step_tank_2d(
						local_pred_pos, local_pred_yaw, thr, str_v,
						cidx, fx_s, local_pred_dash_t > 0.0, delta
					)
					local_pred_pos = stepped[0]
					local_pred_yaw = float(stepped[1])
					var auth_pos: Vector2 = local_auth_pos if local_auth_valid else target_pos
					var auth_yaw: float = local_auth_yaw if local_auth_valid else target_yaw
					var moving_now: bool = absf(thr) > 0.05 or absf(str_v) > 0.05 or local_pred_dash_t > 0.0
					var err_sq: float = local_pred_pos.distance_squared_to(auth_pos)
					var corr_rate: float = 13.0
					if moving_now:
						if err_sq < 0.0225:
							corr_rate = 4.5
						elif err_sq > 1.8:
							corr_rate = 18.0
						else:
							corr_rate = lerpf(9.5, 6.5, jitter_norm)
					local_pred_pos = local_pred_pos.lerp(auth_pos, 1.0 - exp(-corr_rate * delta))
					local_pred_yaw = lerp_angle(local_pred_yaw, auth_yaw, 1.0 - exp(-corr_rate * delta))
				target_pos = local_pred_pos
				target_yaw = local_pred_yaw
				pos_weight = local_pos_weight
			else:
				local_pred_init = false
				local_pred_dash_t = 0.0
		elif int(data[3]) > 0 and tank_motion.has(id):
			var tm: Dictionary = tank_motion[id]
			var raw_age: float = maxf(0.0, float(now_frame_ms - int(tm["recv_ms"])) / 1000.0)
			# Adaptive velocity lead scales gently with measured WAN jitter, with damped tail to prevent freezes.
			var base_lead: float = clampf(0.08 + jitter_s * 0.65, 0.08, 0.13)
			var lead_t: float = raw_age if raw_age <= base_lead else (base_lead + 0.075 * (1.0 - exp(-(raw_age - base_lead) / 0.10)))
			target_pos = Vector2(tm["pos"]) + Vector2(tm["vel"]) * lead_t
			target_yaw = wrapf(float(tm["yaw"]) + float(tm["yaw_vel"]) * lead_t, -PI, PI)
		var ground_y: float = MapData.get_ground_height(map_data, target_pos)
		var target_height: float = (ground_y - 1.3) if int(data[3]) <= 0 else (ground_y + 0.38)
		var target_3d: Vector3 = Vector3(target_pos.x, target_height, target_pos.y)
		if root.position.distance_squared_to(target_3d) > 36.0:
			root.position = target_3d
		else:
			root.position = root.position.lerp(target_3d, pos_weight)
		var cur_hull_yaw: float = lerp_angle(float(v.get("hull_yaw", root.rotation.y)), target_yaw, hull_weight)
		v["hull_yaw"] = cur_hull_yaw
		var target_norm: Vector3 = MapData.get_ground_normal(map_data, target_pos)
		var smooth_norm: Vector3 = v.get("ground_normal", Vector3.UP)
		smooth_norm = smooth_norm.lerp(target_norm, minf(1.0, delta * 10.0)).normalized()
		v["ground_normal"] = smooth_norm
		var fwd_flat := Vector3(-sin(cur_hull_yaw), 0.0, -cos(cur_hull_yaw))
		var hull_fwd: Vector3 = (fwd_flat - smooth_norm * fwd_flat.dot(smooth_norm)).normalized()
		var hull_right: Vector3 = hull_fwd.cross(smooth_norm).normalized()
		root.basis = Basis(hull_right, smooth_norm, -hull_fwd)
		var cur_world_turret: float = float(turret_world_yaws.get(id, float(data[2])))
		if id == my_id and local_turret_initialized and local_aim_active and int(data[3]) > 0:
			cur_world_turret = local_turret_yaw
		else:
			cur_world_turret = lerp_angle(cur_world_turret, float(data[2]), remote_turret_weight)
			if id == my_id and local_turret_initialized and not local_aim_active:
				local_turret_yaw = cur_world_turret
		turret_world_yaws[id] = cur_world_turret
		turret.rotation.y = wrapf(cur_world_turret - cur_hull_yaw, -PI, PI)
		var bar: Label3D = v["health"]
		var alive: bool = int(data[3]) > 0
		var has_shield: bool = float(data[8]) > 0.0 and alive
		var hp_txt: String = ("%d HP SHIELD" % int(data[3])) if (alive and has_shield) else (("%d HP" % int(data[3])) if alive else "RESPAWNING")
		if bar.text != hp_txt:
			bar.text = hp_txt
		var hp_col: Color = Color("a2f3bd") if int(data[3]) > 35 else Color("ff8b79")
		if bar.modulate != hp_col:
			bar.modulate = hp_col
		root.visible = alive
		TankVisuals.animate(v, delta, cur_hull_yaw, alive, int(data[3]))
		var shield_ring: MeshInstance3D = v["shield"]
		shield_ring.visible = has_shield
		if has_shield:
			shield_ring.rotation.y = wrapf(shield_ring.rotation.y + delta * 2.2, -PI, PI)
		var aim_guide: Node3D = v["aim_guide"]
		aim_guide.visible = aim_guide_enabled and alive and id == my_id
		if v.has("barrel"):
			var barrel: Node3D = v["barrel"]
			barrel.position.z = lerpf(barrel.position.z, 0.0, minf(1.0, delta * 14.0))
		if v.has("chat"):
			var clbl: Label3D = v["chat"]
			var cttl: float = float(chat_bubble_timers.get(id, 0.0))
			if cttl > 0.0 and alive:
				cttl = maxf(0.0, cttl - delta)
				if cttl <= 0.0:
					chat_bubble_timers.erase(id)
					clbl.visible = false
				else:
					chat_bubble_timers[id] = cttl
					clbl.visible = true
					clbl.modulate.a = clampf(cttl / 0.45, 0.0, 1.0)
			else:
				if chat_bubble_timers.has(id):
					chat_bubble_timers.erase(id)
				clbl.visible = false
		if alive:
			_maybe_place_tread(id, target_pos, ground_y, cur_hull_yaw)
	_update_damage_smoke(delta)
	_update_engine_audio(delta, my_id)
	bubble_anim_time += delta
	var vmode: String = str(current_result.get("mode", "ffa"))
	var show_zone: bool = connected and (vmode == "capture" or vmode == "koth" or vmode == "lts")
	if show_zone and capture_zone_view.has("root") and is_instance_valid(capture_zone_view["root"]):
		var zpos: Vector2 = Vector2(current_result.get("cz_pos", capture_zone_pos))
		var zroot: Node3D = capture_zone_view["root"]
		var zgy: float = MapData.get_ground_height(map_data, zpos)
		zroot.position = Vector3(zpos.x, zgy + 0.08, zpos.y)
		if vmode == "lts":
			var zscale: float = maxf(0.5, float(current_result.get("lts_r", 95.0)) / ModeSystem.CAPTURE_RADIUS)
			zroot.scale = Vector3(zscale, 1.0, zscale)
		else:
			zroot.scale = Vector3.ONE
	var zone_own_v: int = -1 if vmode == "lts" else int(current_result.get("cz_own", 0))
	ArenaVisuals.update_capture_zone_view(capture_zone_view, show_zone, zone_own_v, bubble_anim_time)
	for b in visual_bubbles.values():
		var broot: Node3D = b["root"]
		broot.position.y = float(b["base_y"]) + sin(bubble_anim_time * 3.0 + float(b["phase"])) * 0.16
		b["ring"].rotation.y = wrapf(b["ring"].rotation.y + delta * 1.9, -PI, PI)
		b["orb"].rotation.y = wrapf(b["orb"].rotation.y - delta * 1.2, -PI, PI)
	var shell_lerp_w: float = 1.0 - exp(-26.0 * delta)
	for shell_id in visual_shells.keys():
		if not shell_targets.has(shell_id):
			continue
		var shot: Node3D = visual_shells[shell_id]
		var p: Vector2 = shell_targets[shell_id]
		if shell_motion.has(shell_id):
			var sm: Dictionary = shell_motion[shell_id]
			var max_shell_lead: float = clampf(0.095 + jitter_s * 0.70, 0.095, 0.15)
			var s_lead: float = clampf(float(now_frame_ms - int(sm["recv_ms"])) / 1000.0, 0.0, max_shell_lead)
			p = Vector2(sm["pos"]) + Vector2(sm["vel"]) * s_lead
		var shell_y: float = MapData.get_ground_height(map_data, p) + 0.85
		var destination := Vector3(p.x, shell_y, p.y)
		var prev_pos: Vector3 = shot.position
		if shell_launches.has(shell_id):
			var launch: Dictionary = shell_launches[shell_id]
			launch["elapsed"] = float(launch["elapsed"]) + delta
			var weight: float = smoothstep(0.0, 0.10, float(launch["elapsed"]))
			shot.position = Vector3(launch["start"]).lerp(destination, weight)
			if float(launch["elapsed"]) >= 0.10:
				shell_launches.erase(shell_id)
		else:
			shot.position = shot.position.lerp(destination, shell_lerp_w)
		var step_dir: Vector3 = shot.position - prev_pos
		if Vector2(step_dir.x, step_dir.z).length_squared() > 0.0001:
			shot.rotation.y = atan2(-step_dir.x, -step_dir.z)
	camera_shake = maxf(0.0, camera_shake - delta * 1.8)
	_update_feed_and_markers(delta)
	var shake_vec := Vector3.ZERO
	if camera_shake_enabled and camera_shake > 0.001:
		shake_vec = Vector3(sin(bubble_anim_time * 55.0), cos(bubble_anim_time * 63.0), sin(bubble_anim_time * 47.0)) * camera_shake * 0.45
	if connected and targets.has(my_id) and visual_tanks.has(my_id):
		var my_alive_cam: bool = int(targets[my_id][3]) > 0
		if my_alive_cam and (killer_cam_id != 0 or spectate_target_id != 0):
			killer_cam_id = 0
			killer_cam_name = ""
			killer_cam_class = -1
			spectate_target_id = 0
		var is_match_done: bool = bool(current_result.get("finished", false))
		var in_lobby_cam: bool = bool(current_result.get("lobby", false))
		var cam_spec_id: int = 0
		if not my_alive_cam and not is_match_done and not in_lobby_cam:
			cam_spec_id = _resolve_spectate_target(my_id)
		var use_killer_cam: bool = (
			cam_spec_id != 0 and cam_spec_id != my_id
			and visual_tanks.has(cam_spec_id) and targets.has(cam_spec_id)
			and int(targets[cam_spec_id][3]) > 0
		)
		if use_killer_cam:
			var killer_root: Node3D = visual_tanks[cam_spec_id]["root"]
			var desired_focus: Vector3 = killer_root.position + Vector3(0.0, 0.75, 0.0)
			if killer_cam_focus == Vector3.ZERO:
				killer_cam_focus = camera_follow_target
			killer_cam_focus = killer_cam_focus.lerp(desired_focus, 1.0 - exp(-6.5 * delta))
			var k_offset := Vector3(0.0, 12.0, 11.2)
			camera.position = camera.position.lerp(killer_cam_focus + k_offset, 1.0 - exp(-5.5 * delta)) + shake_vec
			camera.look_at(killer_cam_focus)
			_update_camera_cutaway(delta, killer_root.position)
		else:
			var rendered_tank: Node3D = visual_tanks[my_id]["root"]
			# Use the exact world turret yaw rather than Euler root.rotation.y, which jitters when hull tilts on terrain slopes.
			var turret_world_yaw: float = float(turret_world_yaws.get(my_id, local_turret_yaw))
			if not camera_anchor_init or camera_anchor.distance_squared_to(rendered_tank.position) > 36.0:
				camera_anchor = rendered_tank.position
				camera_anchor_init = true
			else:
				var cam_xz_w: float = 1.0 - exp(-22.0 * delta)
				var cam_y_w: float = 1.0 - exp(-10.0 * delta)
				camera_anchor.x = lerpf(camera_anchor.x, rendered_tank.position.x, cam_xz_w)
				camera_anchor.z = lerpf(camera_anchor.z, rendered_tank.position.z, cam_xz_w)
				camera_anchor.y = lerpf(camera_anchor.y, rendered_tank.position.y, cam_y_w)
			var cam_preset: Dictionary = CAMERA_PRESETS[camera_preset_index]
			var cam_mode: String = str(cam_preset.get("mode", "fixed"))
			var ui_blocks_scope: bool = (is_instance_valid(settings_panel) and settings_panel.visible) or (is_instance_valid(end_panel) and end_panel.visible) or (is_instance_valid(lobby_panel) and lobby_panel.visible) or (is_instance_valid(leave_confirm_panel) and leave_confirm_panel.visible)
			var want_scope: bool = scope_active and my_alive_cam and not is_match_done and not ui_blocks_scope
			if not my_alive_cam or is_match_done:
				if scope_active:
					_set_scope(false)
			var prev_sb: float = scope_blend
			scope_blend = lerpf(scope_blend, 1.0 if want_scope else 0.0, 1.0 - exp(-10.0 * delta))
			if scope_blend < 0.004 and not want_scope:
				scope_blend = 0.0
			var base_fov: float = float(cam_preset["fov"])
			var scoped_fov: float = base_fov * (0.53 if cam_mode == "turret" else 0.65)
			camera.fov = lerpf(base_fov, scoped_fov, scope_blend)
			if absf(scope_blend - prev_sb) > 0.001 and is_instance_valid(combat_overlay):
				combat_overlay.queue_redraw()
			if cam_mode == "turret":
				var is_free_looking: bool = free_look_rmb
				if not is_free_looking:
					free_look_offset = lerp_angle(free_look_offset, 0.0, 1.0 - exp(-7.5 * delta))
				if is_free_looking or absf(free_look_offset) > 0.015:
					var look_yaw: float = wrapf(turret_world_yaw + free_look_offset, -PI, PI)
					var cam_rate: float = 18.0 if is_free_looking else 8.0
					camera_yaw = lerp_angle(camera_yaw, look_yaw, 1.0 - exp(-cam_rate * delta))
				else:
					if OS.has_feature("mobile") or free_look_touch_id != -1 or scope_blend > 0.25:
						camera_yaw = lerp_angle(camera_yaw, turret_world_yaw, 1.0 - exp(-12.0 * delta))
					else:
						var diff: float = angle_difference(camera_yaw, turret_world_yaw)
						if absf(diff) > TURRET_CAM_DEADZONE:
							var edge_yaw: float = wrapf(turret_world_yaw - signf(diff) * TURRET_CAM_DEADZONE, -PI, PI)
							camera_yaw = lerp_angle(camera_yaw, edge_yaw, 1.0 - exp(-7.5 * delta))
				var forward := Vector3(-sin(camera_yaw), 0.0, -cos(camera_yaw))
				var pitch_look_delta: float = (12.0 if scope_pitch_offset >= 0.0 else 8.0) * scope_pitch_offset * scope_blend
				var eff_look: float = lerpf(float(cam_preset["look_ahead"]), 18.5, scope_blend) + pitch_look_delta
				var eff_back: float = lerpf(float(cam_preset["back"]), 5.0, scope_blend)
				var eff_height: float = lerpf(float(cam_preset["height"]), 5.2, scope_blend)
				var pitch_y_delta: float = scope_pitch_offset * 1.6 * scope_blend
				camera_follow_target = camera_anchor + forward * eff_look + Vector3(0.0, 0.7 + pitch_y_delta, 0.0)
				var desired_pos: Vector3 = camera_anchor - forward * eff_back + Vector3(0.0, eff_height, 0.0)
				camera.position = desired_pos + shake_vec
				camera.look_at(camera_follow_target)
			elif cam_mode == "top_down":
				camera_yaw = 0.0
				var aim_forward := Vector3(-sin(turret_world_yaw), 0.0, -cos(turret_world_yaw))
				var td_look: float = float(cam_preset["look_ahead"]) + (11.5 + scope_pitch_offset * 9.0) * scope_blend
				camera_look_offset = camera_look_offset.lerp(aim_forward * td_look, minf(1.0, delta * 7.0))
				camera_follow_target = camera_anchor + camera_look_offset
				camera.position = camera_follow_target + Vector3(cam_preset["offset"]) + shake_vec
				camera.look_at(camera_follow_target)
			else:
				camera_yaw = 0.0
				var aim_fwd_f := Vector3(-sin(turret_world_yaw), 0.0, -cos(turret_world_yaw))
				camera_look_offset = camera_look_offset.lerp(aim_fwd_f * ((11.5 + scope_pitch_offset * 9.0) * scope_blend), minf(1.0, delta * 7.0))
				camera_follow_target = camera_anchor + camera_look_offset
				camera.position = camera_follow_target + Vector3(cam_preset["offset"]) + shake_vec
				camera.look_at(camera_follow_target)
			_update_camera_cutaway(delta, camera_anchor)


static func _seg_hits_rect2(a: Vector2, b: Vector2, rect: Rect2) -> bool:
	var d: Vector2 = b - a
	var tmin: float = 0.0
	var tmax: float = 1.0
	var min_x: float = rect.position.x
	var max_x: float = rect.position.x + rect.size.x
	var min_y: float = rect.position.y
	var max_y: float = rect.position.y + rect.size.y
	if absf(d.x) < 0.0001:
		if a.x < min_x or a.x > max_x:
			return false
	else:
		var t1: float = (min_x - a.x) / d.x
		var t2: float = (max_x - a.x) / d.x
		if t1 > t2:
			var tmp: float = t1
			t1 = t2
			t2 = tmp
		tmin = maxf(tmin, t1)
		tmax = minf(tmax, t2)
		if tmin > tmax:
			return false
	if absf(d.y) < 0.0001:
		if a.y < min_y or a.y > max_y:
			return false
	else:
		var t1y: float = (min_y - a.y) / d.y
		var t2y: float = (max_y - a.y) / d.y
		if t1y > t2y:
			var tmpy: float = t1y
			t1y = t2y
			t2y = tmpy
		tmin = maxf(tmin, t1y)
		tmax = minf(tmax, t2y)
		if tmin > tmax:
			return false
	return true


func _update_camera_cutaway(delta: float, tank_pos: Vector3) -> void:
	if not is_instance_valid(world_root) or not world_root.has_meta("building_views"):
		return
	var views: Array = world_root.get_meta("building_views")
	var cam_xz := Vector2(camera.position.x, camera.position.z)
	var tank_xz := Vector2(tank_pos.x, tank_pos.z)
	var rate: float = minf(1.0, delta * 10.0)
	for bv in views:
		var aabb: Rect2 = bv["aabb"]
		var occludes: bool = float(bv["top_y"]) > tank_pos.y + 1.4 and _seg_hits_rect2(cam_xz, tank_xz, aabb.grow(0.9))
		var target_alpha: float = 0.24 if occludes else 1.0
		var cur_alpha: float = lerpf(float(bv["alpha"]), target_alpha, rate)
		if absf(cur_alpha - float(bv["alpha"])) < 0.004 and absf(cur_alpha - target_alpha) < 0.01:
			cur_alpha = target_alpha
		if absf(cur_alpha - float(bv["alpha"])) < 0.001:
			continue
		bv["alpha"] = cur_alpha
		var wmat: StandardMaterial3D = bv["wmat"]
		var rmat: StandardMaterial3D = bv["rmat"]
		var use_alpha: bool = cur_alpha < 0.99
		wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if use_alpha else BaseMaterial3D.TRANSPARENCY_DISABLED
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if use_alpha else BaseMaterial3D.TRANSPARENCY_DISABLED
		wmat.albedo_color.a = cur_alpha
		rmat.albedo_color.a = cur_alpha

func _build_world() -> void:
	world_root = Node3D.new()
	world_root.name = "Arena"
	add_child(world_root)
	camera = ArenaVisuals.build_world(world_root, map_data)

func _prepare_tank_pool() -> void:
	for slot in range(MAX_CLIENTS):
		tank_pool.append(_build_tank_view(slot))

func _warm_tank_pool() -> void:
	connect_btn.disabled = true
	if is_instance_valid(private_room_btn):
		private_room_btn.disabled = true
	if is_instance_valid(join_code_btn):
		join_code_btn.disabled = true
	if is_instance_valid(browse_rooms_btn):
		browse_rooms_btn.disabled = true
	menu_status.text = "Preparing visuals & shaders..."
	var prewarm: Node3D = ArenaVisuals.prewarm_vfx(world_root)
	# Draw all slot colors, label glyphs, and alpha/VFX shader variants behind the menu before joining.
	for _frame in range(4):
		await get_tree().process_frame
	if is_instance_valid(prewarm):
		prewarm.queue_free()
	for view in tank_pool:
		var active_view: bool = int(view["peer"]) != 0
		view["root"].visible = active_view
		if not active_view:
			view["shield"].visible = false
			view["aim_guide"].visible = false
	connect_btn.disabled = false
	if is_instance_valid(private_room_btn):
		private_room_btn.disabled = false
	if is_instance_valid(join_code_btn):
		join_code_btn.disabled = false
	if is_instance_valid(browse_rooms_btn):
		browse_rooms_btn.disabled = false
	if menu_status.text == "Preparing visuals & shaders...":
		menu_status.text = "PLAY joins an open public room or starts one. Use PRIVATE ROOM for friends."

func _create_tank(id: int, slot: int, initial: Vector2) -> void:
	var view: Dictionary = tank_pool[slot]
	view["peer"] = id
	var gy: float = MapData.get_ground_height(map_data, initial)
	view["root"].position = Vector3(initial.x, gy + 0.38, initial.y)
	view["root"].visible = true
	view["tag"].text = "YOU" if id == multiplayer.get_unique_id() else "P%d" % (slot + 1)
	view["health"].text = "100 HP"
	visual_tanks[id] = view
	var spot: SpotLight3D = view.get("hl_spot")
	if spot != null:
		spot.visible = (time_of_day_idx == 2 and connected and id == multiplayer.get_unique_id())

func _release_tank(id: int) -> void:
	var view: Dictionary = visual_tanks[id]
	view["root"].visible = false
	view["shield"].visible = false
	view["aim_guide"].visible = false
	if view.has("chat") and is_instance_valid(view["chat"]):
		view["chat"].visible = false
	chat_bubble_timers.erase(id)
	var spot: SpotLight3D = view.get("hl_spot")
	if spot != null:
		spot.visible = false
	view["peer"] = 0
	TankVisuals.reset_anim(view)
	visual_tanks.erase(id)
	targets.erase(id)
	tank_motion.erase(id)
	turret_world_yaws.erase(id)

func _build_tank_view(slot: int) -> Dictionary:
	return ArenaVisuals.build_tank_view(world_root, slot, COLORS)

func _rendered_muzzle(owner: int, fallback: Vector3) -> Vector3:
	if not visual_tanks.has(owner) or not targets.has(owner) or int(targets[owner][3]) <= 0:
		return fallback
	# Turret-local barrel cap reaches 1.90 units; use the actually rendered pose.
	var turret: Node3D = visual_tanks[owner]["turret"]
	return turret.global_transform * Vector3(0, 0, -1.90)

func _create_shell(id: int, p: Vector2, owner: int = 0, age: float = 2.1, powered: bool = false) -> void:
	var shot: Node3D = ArenaVisuals.create_shell_view(world_root, p, powered)
	var sy: float = MapData.get_ground_height(map_data, p) + 0.9
	# Older shells seen on join/reconnect already belong along their path.
	if age <= 0.20 and visual_tanks.has(owner) and targets.has(owner) and int(targets[owner][3]) > 0:
		shot.position = _rendered_muzzle(owner, shot.position)
		sy = shot.position.y
		shell_launches[id] = {"start": shot.position, "elapsed": 0.0}
	else:
		shot.position.y = sy
	shot.set_meta("shell_y", sy)
	visual_shells[id] = shot

func _create_bubble(id: int, p: Vector2, kind: String, is_mystery: bool) -> void:
	var b: Dictionary = ArenaVisuals.create_bubble_view(world_root, id, p, kind, is_mystery, BUBBLE_META)
	var gy: float = MapData.get_ground_height(map_data, p)
	b["base_y"] = gy + 0.85
	b["root"].position.y = b["base_y"]
	visual_bubbles[id] = b

func _create_mine_visual(p: Vector2, armed: bool) -> Node3D:
	var root_n := Node3D.new()
	var gy: float = MapData.get_ground_height(map_data, p)
	root_n.position = Vector3(p.x, gy + 0.08, p.y)
	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.42
	bm.bottom_radius = 0.50
	bm.height = 0.14
	bm.radial_segments = 8
	base.mesh = bm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color("28303b")
	bmat.roughness = 0.45
	bmat.metallic = 0.55
	base.material_override = bmat
	root_n.add_child(base)
	var led := MeshInstance3D.new()
	led.name = "MineLed"
	var lm := CylinderMesh.new()
	lm.top_radius = 0.18
	lm.bottom_radius = 0.22
	lm.height = 0.09
	lm.radial_segments = 8
	led.mesh = lm
	led.position.y = 0.09
	var lmat := StandardMaterial3D.new()
	var lcol: Color = Color("ff3b30") if armed else Color("ffd166")
	lmat.albedo_color = lcol
	lmat.emission_enabled = true
	lmat.emission = lcol
	lmat.emission_energy_multiplier = 2.4
	led.material_override = lmat
	root_n.add_child(led)
	world_root.add_child(root_n)
	return root_n

func _spawn_sparks(p: Vector2, color: Color, count: int, height: float = 0.84) -> void:
	ArenaVisuals.spawn_sparks(self, world_root, p, color, count, height + MapData.get_ground_height(map_data, p))

func _add_camera_shake(amount: float) -> void:
	if camera_shake_enabled:
		camera_shake = minf(0.45, camera_shake + amount)

func _spawn_flash(p: Vector2, color: Color, final_size: float, height: float = 0.84) -> void:
	ArenaVisuals.spawn_flash(self, world_root, p, color, final_size, height + MapData.get_ground_height(map_data, p))

func _play_sound(sound_name: String, pitch_jitter: float = 0.05, volume_db_override: float = -7.0) -> void:
	if not sound_enabled or not sound_cache.has(sound_name) or sound_cache[sound_name] == null or sfx_pool.is_empty():
		return
	var player: AudioStreamPlayer = null
	for i in range(sfx_pool.size()):
		var cand: AudioStreamPlayer = sfx_pool[(sfx_pool_idx + i) % sfx_pool.size()]
		if not cand.playing:
			player = cand
			sfx_pool_idx = (sfx_pool_idx + i + 1) % sfx_pool.size()
			break
	if player == null:
		player = sfx_pool[sfx_pool_idx]
		sfx_pool_idx = (sfx_pool_idx + 1) % sfx_pool.size()
	player.stream = sound_cache[sound_name]
	player.volume_db = volume_db_override
	player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter) if pitch_jitter > 0.0 else 1.0
	player.play()

func _play_sound_at(sound_name: String, world_pos: Vector2, pitch_jitter: float = 0.05, volume_offset_db: float = 0.0, force_close: bool = false) -> void:
	if not sound_enabled:
		return
	var vol_db: float = -6.0 + volume_offset_db
	if not force_close:
		var listener_pos := Vector2(camera_anchor.x, camera_anchor.z)
		var my_id: int = multiplayer.get_unique_id()
		if targets.has(my_id):
			listener_pos = Vector2(targets[my_id][0])
		var dist: float = listener_pos.distance_to(world_pos)
		if dist > 115.0:
			return
		var atten: float = clampf((dist - 8.0) / 88.0, 0.0, 1.0)
		vol_db = lerpf(-6.0, -24.0, atten * atten) + volume_offset_db
	_play_sound(sound_name, pitch_jitter, vol_db)

# ----------------------------- INTERFACE ------------------------------

func _build_ui() -> void:
	HudBuilder.build_ui(self, JOYSTICK_SCRIPT)

func _vote_rematch() -> void:
	if not connected or my_vote:
		return
	my_vote = true
	rematch_btn.disabled = true
	rematch_btn.text = "VOTE SENT"
	request_rematch.rpc_id(1, int(current_result.get("round", -1)))

func _update_hud() -> void:
	HudBuilder.update_hud(self)

func _set_scope(enabled: bool) -> void:
	scope_active = enabled
	if not enabled:
		scope_pitch_offset = 0.0
	if is_instance_valid(scope_button):
		scope_button.set_pressed_no_signal(scope_active)
		scope_button.text = "SCOPE 2x" if scope_active else "SCOPE"
		scope_button.modulate = Color(1.0, 0.94, 0.68, 1.0) if scope_active else Color(1.0, 1.0, 1.0, 0.92)
	if is_instance_valid(combat_overlay):
		combat_overlay.queue_redraw()

func _toggle_scope() -> void:
	if not connected:
		return
	_set_scope(not scope_active)
	_play_sound("ui_click", 0.06 if scope_active else -0.04)

func _clear_controls() -> void:
	if is_instance_valid(local_drive):
		local_drive.call("reset")
	if is_instance_valid(local_aim):
		local_aim.call("reset")
	free_look_touch_id = -1
	free_look_rmb = false
	free_look_offset = 0.0
	_set_scope(false)
	scope_blend = 0.0
	scope_pitch_offset = 0.0

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		input_focused = false
		_clear_controls()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		input_focused = true

@rpc("any_peer", "call_remote", "unreliable", 3)
func probe_ping(sent_ms: int, reported_ping: int = -1) -> void:
	if not is_dedicated:
		return
	var sender: int = multiplayer.get_remote_sender_id()
	var room: RoomState = _get_peer_room(sender)
	if room == null:
		return
	_bind_room(room)
	if not players.has(sender):
		_unbind_room(room)
		return
	var now_ms: int = Time.get_ticks_msec()
	var s: Dictionary = players[sender]
	if int(s.get("last_ping_ms", 0)) > 0 and now_ms - int(s["last_ping_ms"]) < 400:
		_unbind_room(room)
		return
	s["last_ping_ms"] = now_ms
	if reported_ping >= 0:
		s["ping_ms"] = clampi(reported_ping, 0, 999)
	pong.rpc_id(sender, sent_ms)
	_unbind_room(room)

@rpc("authority", "call_remote", "unreliable", 3)
func pong(sent_ms: int) -> void:
	ping_ms = Time.get_ticks_msec() - sent_ms

@rpc("any_peer", "call_remote", "reliable", 4)
func hello_client(client_proto: int) -> void:
	if not is_dedicated or not multiplayer.is_server():
		return
	var id: int = multiplayer.get_remote_sender_id()
	if client_proto != PROTOCOL_VERSION:
		print("PROTO_MISMATCH peer=%d client=%d server=%d" % [id, client_proto, PROTOCOL_VERSION])
		protocol_mismatch.rpc_id(id, PROTOCOL_VERSION)
		var enet: ENetMultiplayerPeer = multiplayer.multiplayer_peer as ENetMultiplayerPeer
		if enet != null:
			enet.disconnect_peer(id)

@rpc("authority", "call_remote", "reliable", 4)
func protocol_mismatch(server_proto: int) -> void:
	if is_dedicated:
		return
	_reset_connection("Update required (client v%s / proto v%d, server proto v%d)." % [APP_VERSION, PROTOCOL_VERSION, server_proto])
	_show_update_modal(server_proto)

func _show_update_modal(server_proto: int) -> void:
	if is_instance_valid(update_modal_title):
		update_modal_title.text = "UPDATE REQUIRED"
		update_modal_title.add_theme_color_override("font_color", Color("ff8a9b"))
	if is_instance_valid(update_modal_body):
		update_modal_body.text = "Your LBTanks client (v%s, protocol v%d) does not match the server (protocol v%d).\n\nTap DOWNLOAD & UPDATE to install the latest version." % [APP_VERSION, PROTOCOL_VERSION, server_proto]
	if is_instance_valid(update_download_btn):
		update_download_btn.disabled = false
		update_download_btn.text = "DOWNLOAD & UPDATE"
	if is_instance_valid(update_close_btn):
		update_close_btn.text = "OK"
	if is_instance_valid(update_progress_bar):
		update_progress_bar.visible = false
	if is_instance_valid(update_status_label):
		update_status_label.visible = false
	if is_instance_valid(update_modal):
		update_modal.visible = true

func _close_update_modal() -> void:
	if update_downloading and is_instance_valid(update_dl_http):
		update_dl_http.cancel_request()
		update_downloading = false
	if is_instance_valid(update_modal):
		update_modal.visible = false
	_play_sound("ui_click", 0.02)

func _default_update_url() -> String:
	var base: String = "https://github.com/%s/releases/latest/download/" % GITHUB_REPO
	if OS.get_name() == "Android":
		return base + "LBTanks-latest-Android.apk"
	if OS.get_name() == "Windows":
		return base + "LBTanks-latest-Windows.exe"
	return "https://github.com/%s/releases/latest" % GITHUB_REPO

func _parse_semver(ver: String) -> Array[int]:
	var clean: String = ver.strip_edges().trim_prefix("v").trim_prefix("V")
	var parts: PackedStringArray = clean.split(".")
	var out: Array[int] = [0, 0, 0]
	for i in range(mini(3, parts.size())):
		out[i] = int(parts[i])
	return out

func _is_newer_version(remote_ver: String, local_ver: String) -> bool:
	var r: Array[int] = _parse_semver(remote_ver)
	var l: Array[int] = _parse_semver(local_ver)
	for i in range(3):
		if r[i] != l[i]:
			return r[i] > l[i]
	return false

func _start_update_check() -> void:
	if is_dedicated or DisplayServer.get_name() == "headless":
		return
	if is_instance_valid(update_check_http):
		update_check_http.queue_free()
	update_check_http = HTTPRequest.new()
	update_check_http.timeout = 8.0
	add_child(update_check_http)
	update_check_http.request_completed.connect(_on_update_check_completed)
	var url: String = "https://api.github.com/repos/%s/releases/latest" % GITHUB_REPO
	var headers: PackedStringArray = ["User-Agent: LBTanks-Updater", "Accept: application/vnd.github+json"]
	update_check_http.request(url, headers)

func _on_update_check_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if is_instance_valid(update_check_http):
		update_check_http.queue_free()
		update_check_http = null
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not (parsed is Dictionary):
		return
	var tag: String = str(parsed.get("tag_name", "")).strip_edges()
	var remote_ver: String = tag.trim_prefix("v").trim_prefix("V")
	if remote_ver.is_empty() or not _is_newer_version(remote_ver, APP_VERSION):
		return
	update_latest_version = remote_ver
	update_download_url = _default_update_url()
	var want_ext: String = ".apk" if OS.get_name() == "Android" else (".exe" if OS.get_name() == "Windows" else "")
	if not want_ext.is_empty():
		for asset in parsed.get("assets", []):
			if asset is Dictionary:
				var aname: String = str(asset.get("name", ""))
				if aname.to_lower().ends_with(want_ext) and "latest" in aname.to_lower():
					update_download_url = str(asset.get("browser_download_url", update_download_url))
					break
	if is_instance_valid(update_modal_title):
		update_modal_title.text = "UPDATE AVAILABLE (v%s)" % remote_ver
		update_modal_title.add_theme_color_override("font_color", Color("ffd859"))
	if is_instance_valid(update_modal_body):
		update_modal_body.text = "A new version of LBTanks is available!\nInstalled: v%s  ->  Latest: v%s\n\nTap DOWNLOAD & UPDATE to get the latest build." % [APP_VERSION, remote_ver]
	if is_instance_valid(update_download_btn):
		update_download_btn.disabled = false
		update_download_btn.text = "DOWNLOAD & UPDATE"
	if is_instance_valid(update_close_btn):
		update_close_btn.text = "LATER"
	if is_instance_valid(update_progress_bar):
		update_progress_bar.visible = false
		update_progress_bar.value = 0.0
	if is_instance_valid(update_status_label):
		update_status_label.visible = false
	if is_instance_valid(update_modal):
		update_modal.visible = true

func _start_update_download() -> void:
	if update_downloading:
		return
	_play_sound("ui_click", 0.02)
	var url: String = update_download_url if not update_download_url.is_empty() else _default_update_url()
	# Android: open direct HTTPS APK link so Android Download Manager + Package Installer handles the upgrade cleanly.
	if OS.get_name() == "Android" or OS.has_feature("editor") or OS.get_name() != "Windows":
		if is_instance_valid(update_status_label):
			update_status_label.text = "Opening download in browser... Tap the downloaded file to install."
			update_status_label.visible = true
		OS.shell_open(url)
		return
	# Standalone Windows EXE: download in-app and self-replace + relaunch!
	var exe_path: String = OS.get_executable_path()
	var exe_dir: String = exe_path.get_base_dir()
	update_download_path = exe_dir.path_join("LBTanks-update.exe")
	if is_instance_valid(update_dl_http):
		update_dl_http.queue_free()
	update_dl_http = HTTPRequest.new()
	update_dl_http.download_file = update_download_path
	update_dl_http.use_threads = true
	add_child(update_dl_http)
	update_dl_http.request_completed.connect(_on_update_download_completed)
	update_downloading = true
	if is_instance_valid(update_download_btn):
		update_download_btn.disabled = true
		update_download_btn.text = "DOWNLOADING..."
	if is_instance_valid(update_progress_bar):
		update_progress_bar.visible = true
		update_progress_bar.value = 0.0
	if is_instance_valid(update_status_label):
		update_status_label.visible = true
		update_status_label.text = "Connecting to GitHub Releases..."
	var headers: PackedStringArray = ["User-Agent: LBTanks-Updater"]
	var err: Error = update_dl_http.request(url, headers)
	if err != OK:
		update_downloading = false
		if is_instance_valid(update_status_label):
			update_status_label.text = "Download failed (err %d). Opening in browser..." % err
		OS.shell_open(url)

func _on_update_download_completed(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	update_downloading = false
	if is_instance_valid(update_dl_http):
		update_dl_http.queue_free()
		update_dl_http = null
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 400 or not FileAccess.file_exists(update_download_path):
		if is_instance_valid(update_download_btn):
			update_download_btn.disabled = false
			update_download_btn.text = "RETRY DOWNLOAD"
		if is_instance_valid(update_status_label):
			update_status_label.text = "Download failed (HTTP %d). Opening in browser..." % response_code
		OS.shell_open(update_download_url if not update_download_url.is_empty() else _default_update_url())
		return
	var f: FileAccess = FileAccess.open(update_download_path, FileAccess.READ)
	var fsize: int = f.get_length() if f != null else 0
	if f != null:
		f.close()
	if fsize < 5000000:
		if is_instance_valid(update_status_label):
			update_status_label.text = "Downloaded file too small. Opening GitHub Releases..."
		OS.shell_open("https://github.com/%s/releases/latest" % GITHUB_REPO)
		return
	_apply_windows_self_update()

func _apply_windows_self_update() -> void:
	var exe_path: String = OS.get_executable_path().replace("/", "\\")
	var new_path: String = update_download_path.replace("/", "\\")
	var bat_path: String = OS.get_executable_path().get_base_dir().path_join("lbtanks_apply_update.bat")
	var bat_win: String = bat_path.replace("/", "\\")
	var bat_body: String = "@echo off\r\n"
	bat_body += "timeout /t 2 /nobreak >nul\r\n"
	bat_body += "move /y \"%s\" \"%s\"\r\n" % [new_path, exe_path]
	bat_body += "start \"\" \"%s\"\r\n" % exe_path
	bat_body += "del \"%~f0\"\r\n"
	var bf: FileAccess = FileAccess.open(bat_path, FileAccess.WRITE)
	if bf == null:
		if is_instance_valid(update_status_label):
			update_status_label.text = "Update saved to: %s" % new_path
		OS.shell_open(OS.get_executable_path().get_base_dir())
		return
	bf.store_string(bat_body)
	bf.close()
	if is_instance_valid(update_progress_bar):
		update_progress_bar.value = 100.0
	if is_instance_valid(update_status_label):
		update_status_label.text = "Installing update and restarting..."
	OS.create_process("cmd.exe", ["/c", bat_win])
	get_tree().quit()

func _open_how_to_play() -> void:
	if is_instance_valid(settings_button) and settings_button.button_pressed:
		settings_button.button_pressed = false
	if is_instance_valid(how_to_play_panel):
		how_to_play_panel.visible = true
	_clear_controls()
	_play_sound("ui_click", 0.02)

func _close_how_to_play() -> void:
	if is_instance_valid(how_to_play_panel):
		how_to_play_panel.visible = false
	if not onboarding_seen:
		onboarding_seen = true
		_save_settings()
	_play_sound("ui_click", 0.02)

func _open_tank_stats() -> void:
	_refresh_tank_stats_ui()
	if is_instance_valid(tank_stats_panel):
		if tank_stats_panel.has_meta("select_tab"):
			var fn: Callable = tank_stats_panel.get_meta("select_tab")
			fn.call(int(preferred_class_idx / 3))
		tank_stats_panel.visible = true
	_play_sound("ui_click", 0.02)

func _close_tank_stats() -> void:
	if is_instance_valid(tank_stats_panel):
		tank_stats_panel.visible = false
	_play_sound("ui_click", 0.02)

func _refresh_tank_stats_ui() -> void:
	for i in range(tank_stats_select_btns.size()):
		var btn: Button = tank_stats_select_btns[i]
		if not is_instance_valid(btn):
			continue
		var selected: bool = (preferred_class_idx == i)
		btn.text = "EQUIPPED" if selected else ("SELECT %s" % TankClasses.class_name_str(i))
		HudBuilder._apply_slice_btn_styles(
			btn,
			"btn_green" if selected else "btn_steel",
			"btn_green_hover" if selected else "btn_steel_hover",
			14.0, 12.0, 4.0
		)
		btn.add_theme_color_override("font_color", Color.WHITE if selected else Color("e4eff8"))
	for i in range(tank_stats_cards.size()):
		var card: PanelContainer = tank_stats_cards[i]
		if not is_instance_valid(card):
			continue
		var st := card.get_theme_stylebox("panel") as StyleBoxFlat
		if st != null:
			var accent: Color = TankClasses.get_def(i).get("accent", Color("ffd166"))
			var selected: bool = (preferred_class_idx == i)
			st.border_color = Color("ffd86b") if selected else Color(accent.r, accent.g, accent.b, 0.45)
			st.bg_color = Color(0.08, 0.155, 0.25, 0.98) if selected else Color(0.055, 0.105, 0.175, 0.94)

@rpc("any_peer", "call_remote", "reliable", 4)
func set_player_name(raw_name: String) -> void:
	if not is_dedicated or not multiplayer.is_server():
		return
	var id: int = multiplayer.get_remote_sender_id()
	var room: RoomState = _get_peer_room(id)
	if room == null:
		return
	_bind_room(room)
	if not players.has(id):
		_unbind_room(room)
		return
	var s: Dictionary = players[id]
	var now_ms: int = Time.get_ticks_msec()
	if int(s.get("last_name_ms", 0)) > 0 and now_ms - int(s["last_name_ms"]) < 1000:
		s["rate_drops"] = int(s.get("rate_drops", 0)) + 1
		_unbind_room(room)
		return
	s["last_name_ms"] = now_ms
	s["name"] = _sanitize_name(raw_name, int(s["slot"]))
	_send_lifecycle()
	_unbind_room(room)

@rpc("authority", "call_remote", "reliable", 4)
func feed_event(text: String, color_hex: String = "f0f4ec") -> void:
	if is_dedicated:
		return
	_push_feed(text, Color(color_hex))

@rpc("any_peer", "call_remote", "reliable", 4)
func send_quick_chat(msg_idx: int) -> void:
	if not is_dedicated or not multiplayer.is_server():
		return
	var id: int = multiplayer.get_remote_sender_id()
	var room: RoomState = _get_peer_room(id)
	if room == null:
		return
	_bind_room(room)
	if not players.has(id) or msg_idx < 0 or msg_idx >= QUICK_CHAT_MESSAGES.size():
		_unbind_room(room)
		return
	var s: Dictionary = players[id]
	var now_ms: int = Time.get_ticks_msec()
	if int(s.get("last_chat_ms", 0)) > 0 and now_ms - int(s["last_chat_ms"]) < QUICK_CHAT_COOLDOWN_MS:
		s["rate_drops"] = int(s.get("rate_drops", 0)) + 1
		_unbind_room(room)
		return
	s["last_chat_ms"] = now_ms
	_room_quick_chat_event(id, msg_idx)
	_unbind_room(room)

@rpc("authority", "call_remote", "reliable", 4)
func quick_chat_event(sender_id: int, msg_idx: int) -> void:
	if is_dedicated:
		return
	if msg_idx < 0 or msg_idx >= QUICK_CHAT_MESSAGES.size():
		return
	var def: Dictionary = QUICK_CHAT_MESSAGES[msg_idx]
	var msg_text: String = str(def["text"])
	var col := Color(str(def["color"]))
	var sender_name: String = "PLAYER"
	if targets.has(sender_id) and targets[sender_id].size() > 14:
		sender_name = str(targets[sender_id][14])
	_push_feed("[%s]: %s" % [sender_name, msg_text], col)
	if visual_tanks.has(sender_id) and visual_tanks[sender_id].has("chat"):
		var clbl: Label3D = visual_tanks[sender_id]["chat"]
		clbl.text = msg_text
		clbl.modulate = col
		clbl.visible = true
		chat_bubble_timers[sender_id] = CHAT_BUBBLE_SECONDS
	_play_sound("ui_click", 0.05)

func _send_quick_chat(msg_idx: int) -> void:
	if not connected or msg_idx < 0 or msg_idx >= QUICK_CHAT_MESSAGES.size():
		return
	var now_ms: int = Time.get_ticks_msec()
	if last_local_chat_ms > 0 and now_ms - last_local_chat_ms < QUICK_CHAT_COOLDOWN_MS:
		return
	last_local_chat_ms = now_ms
	send_quick_chat.rpc_id(1, msg_idx)
	if is_instance_valid(chat_button):
		chat_button.button_pressed = false

@rpc("authority", "call_remote", "reliable", 5)
func killed_by_event(killer_id: int, killer_name: String, killer_class: int) -> void:
	if is_dedicated:
		return
	killer_cam_id = killer_id
	killer_cam_name = killer_name
	killer_cam_class = killer_class
	killer_cam_focus = camera_follow_target
	_update_hud()

@rpc("any_peer", "call_remote", "reliable")
func set_player_color(color_idx: int) -> void:
	if not is_dedicated or not multiplayer.is_server():
		return
	var id: int = multiplayer.get_remote_sender_id()
	var room: RoomState = _get_peer_room(id)
	if room == null:
		return
	_bind_room(room)
	if not players.has(id):
		_unbind_room(room)
		return
	players[id]["color_idx"] = clampi(color_idx, -1, COLORS.size() - 1)
	_send_lifecycle()
	_unbind_room(room)

@rpc("any_peer", "call_remote", "reliable")
func set_player_class(class_idx: int) -> void:
	if not is_dedicated or not multiplayer.is_server():
		return
	var id: int = multiplayer.get_remote_sender_id()
	var room: RoomState = _get_peer_room(id)
	if room == null:
		return
	_bind_room(room)
	if not players.has(id):
		_unbind_room(room)
		return
	var cidx: int = TankClasses.clamp_class(class_idx)
	var s: Dictionary = players[id]
	s["pending_class_idx"] = cidx
	if in_lobby or not active_match or BotAI.human_count(self) <= 1 or int(s["hp"]) <= 0 or float(s.get("shield", 0.0)) > 0.0:
		s["class_idx"] = cidx
		if int(s["hp"]) > 0:
			s["hp"] = TankClasses.max_hp(cidx)
		_send_lifecycle()
	elif _is_connected_enet_peer(id):
		feed_event.rpc_id(id, "Tank class set to %s (applies on respawn)" % TankClasses.class_name_str(cidx), "ffd166")
	_unbind_room(room)

@rpc("any_peer", "call_remote", "reliable")
func request_leaderboard() -> void:
	if not is_dedicated or not multiplayer.is_server():
		return
	var id: int = multiplayer.get_remote_sender_id()
	var room: RoomState = _get_peer_room(id)
	if room == null:
		return
	_bind_room(room)
	if not players.has(id):
		_unbind_room(room)
		return
	var now_ms: int = Time.get_ticks_msec()
	var s: Dictionary = players[id]
	if int(s.get("last_lb_ms", 0)) > 0 and now_ms - int(s["last_lb_ms"]) < 800:
		_unbind_room(room)
		return
	s["last_lb_ms"] = now_ms
	var rows: Array = LeaderboardStore.build_top_rows(leaderboard)
	var prof: Dictionary = LeaderboardStore.build_profile(leaderboard, str(s.get("name", "")))
	if _is_connected_enet_peer(id):
		receive_leaderboard.rpc_id(id, rows, prof)
	_unbind_room(room)

@rpc("authority", "call_remote", "reliable")
func receive_leaderboard(rows: Array, my_profile: Dictionary) -> void:
	if is_dedicated:
		return
	HudBuilder.populate_leaderboard(self, rows, my_profile)

func _open_leaderboard() -> void:
	if not connected:
		return
	if is_instance_valid(settings_button):
		settings_button.button_pressed = false
	if is_instance_valid(leaderboard_panel):
		leaderboard_panel.visible = true
	_clear_controls()
	request_leaderboard.rpc_id(1)
	_play_sound("ui_click", 0.02)

func _close_leaderboard() -> void:
	if is_instance_valid(leaderboard_panel):
		leaderboard_panel.visible = false
	_play_sound("ui_click", 0.02)

@rpc("authority", "call_remote", "reliable", 5)
func streak_event(killer_id: int, killer_name: String, label: String, count: int) -> void:
	if is_dedicated:
		return
	var is_me: bool = killer_id == multiplayer.get_unique_id()
	var banner_col: Color = Color("ffcf54") if count == 2 else (Color("ff8c42") if count == 3 else Color("ff5c77"))
	_push_feed("%s — %s (%dx)" % [killer_name, label, count], banner_col)
	if is_instance_valid(streak_banner_label):
		_show_center_banner("%s  •  %s" % [label, "YOU" if is_me else killer_name], banner_col, 2.1)
	if is_me:
		_play_sound("streak", 0.0)

func _tank_color_for(entry: Array) -> Color:
	var tm: int = int(entry[22]) if entry.size() > 22 else 0
	if tm == 1:
		return Color("0084ff")
	if tm == 2:
		return Color("ff2438")
	var slot: int = int(entry[6]) if entry.size() > 6 else 0
	var cidx: int = int(entry[20]) if entry.size() > 20 else -1
	if cidx >= 0 and cidx < COLORS.size():
		return COLORS[cidx]
	return COLORS[slot % COLORS.size()]

func _select_tank_color(idx: int) -> void:
	preferred_color_idx = clampi(idx, -1, COLORS.size() - 1)
	_refresh_color_picker_ui()
	_save_settings()
	if connected:
		set_player_color.rpc_id(1, preferred_color_idx)
	_play_sound("ui_click", 0.02)

func _refresh_color_picker_ui() -> void:
	if color_picker_btns.is_empty():
		return
	for i in range(color_picker_btns.size()):
		var btn: Button = color_picker_btns[i]
		if not is_instance_valid(btn):
			continue
		var idx_val: int = i - 1
		var selected: bool = (preferred_color_idx == idx_val)
		if idx_val < 0:
			HudBuilder._apply_slice_btn_styles(
				btn,
				"chip_selected" if selected else "chip_default",
				"chip_selected_hover" if selected else "chip_hover",
				10.0, 6.0, 2.0
			)
			btn.add_theme_color_override("font_color", Color("e4fff0") if selected else Color("d4e6f5"))
			continue
		var base_col: Color = COLORS[idx_val]
		var st := StyleBoxFlat.new()
		st.bg_color = base_col
		st.corner_radius_top_left = 7
		st.corner_radius_top_right = 7
		st.corner_radius_bottom_left = 7
		st.corner_radius_bottom_right = 7
		st.border_width_left = 3 if selected else 1
		st.border_width_top = 3 if selected else 1
		st.border_width_right = 3 if selected else 1
		st.border_width_bottom = 3 if selected else 2
		st.border_color = Color("ffffff") if selected else base_col.darkened(0.42)
		st.shadow_color = Color(0.0, 0.0, 0.0, 0.45 if selected else 0.25)
		st.shadow_size = 3 if selected else 1
		var st_hover := st.duplicate() as StyleBoxFlat
		st_hover.bg_color = base_col.lightened(0.12)
		st_hover.border_color = Color("ffffff") if selected else Color(0.85, 0.94, 1.0, 0.75)
		var st_press := st.duplicate() as StyleBoxFlat
		st_press.bg_color = base_col.darkened(0.12)
		btn.add_theme_stylebox_override("normal", st)
		btn.add_theme_stylebox_override("hover", st_hover)
		btn.add_theme_stylebox_override("pressed", st_press)
		btn.text = "✓" if selected else ""
		btn.add_theme_color_override("font_color", Color.WHITE)
		btn.add_theme_constant_override("outline_size", 3)
		btn.add_theme_color_override("font_outline_color", Color(0.03, 0.06, 0.10, 0.92))
	if is_instance_valid(menu_tank_preview):
		var preview_col: Color = COLORS[preferred_color_idx] if (preferred_color_idx >= 0 and preferred_color_idx < COLORS.size()) else COLORS[0]
		menu_tank_preview.call("set_tank_color", preview_col)
	_refresh_mobile_summaries()

func _select_tank_class(idx: int) -> void:
	preferred_class_idx = TankClasses.clamp_class(idx)
	_refresh_class_picker_ui()
	_refresh_respawn_class_ui()
	_save_settings()
	if connected:
		set_player_class.rpc_id(1, preferred_class_idx)
	_play_sound("ui_click", 0.02)

func _select_respawn_class(idx: int) -> void:
	_select_tank_class(idx)

func _refresh_respawn_class_ui() -> void:
	for i in range(respawn_class_btns.size()):
		var btn: Button = respawn_class_btns[i]
		if not is_instance_valid(btn):
			continue
		var selected: bool = (i == preferred_class_idx)
		HudBuilder._apply_slice_btn_styles(
			btn,
			"card_selected" if selected else "chip_default",
			"card_selected_hover" if selected else "chip_hover",
			12.0, 8.0, 4.0
		)
		btn.add_theme_color_override("font_color", Color("fff0b8") if selected else Color("d6e6f0"))

func _quick_add_bot() -> void:
	if not connected:
		return
	set_bot_count.rpc_id(1, 1)
	_play_sound("ui_click", 0.02)

func _cycle_tank_class() -> void:
	_select_tank_class((preferred_class_idx + 1) % TankClasses.CLASS_COUNT)

func _select_menu_mode(mode_id: String) -> void:
	preferred_mode = mode_id if mode_id in ModeSystem.MODES else "ffa"
	menu_mode_touched = true
	_refresh_menu_mode_ui()
	if connected:
		set_game_mode.rpc_id(1, preferred_mode)
	_play_sound("ui_click", 0.02)

func _refresh_menu_mode_ui() -> void:
	if is_instance_valid(mode_desc_label):
		var req_p: int = ModeSystem.min_players(preferred_mode)
		var req_tag: String = (" (%d+ players)" % req_p) if req_p > 2 else ""
		mode_desc_label.text = "%s%s  •  %s" % [ModeSystem.mode_label(preferred_mode), req_tag, ModeSystem.mode_desc(preferred_mode)]
	for i in range(mode_picker_btns.size()):
		var btn: Button = mode_picker_btns[i]
		if not is_instance_valid(btn) or i >= ModeSystem.MODES.size():
			continue
		var selected: bool = (ModeSystem.MODES[i] == preferred_mode)
		HudBuilder._apply_slice_btn_styles(
			btn,
			"card_selected" if selected else "card_default",
			"card_selected_hover" if selected else "card_hover",
			16.0, 8.0, 6.0
		)
		if btn.has_meta("card_label"):
			var clbl: Label = btn.get_meta("card_label")
			if is_instance_valid(clbl):
				clbl.add_theme_color_override("font_color", Color("ffd86b") if selected else Color("eef6ff"))
		if btn.has_meta("selected_badge"):
			var badge: Control = btn.get_meta("selected_badge")
			if is_instance_valid(badge):
				badge.modulate.a = 1.0 if selected else 0.0
	_refresh_mobile_summaries()

func _select_menu_bots(cnt: int) -> void:
	preferred_bots = clampi(cnt, 0, BotAI.MAX_BOTS)
	menu_bots_touched = true
	_refresh_menu_bots_ui()
	if connected:
		set_bot_count.rpc_id(1, preferred_bots)
	_play_sound("ui_click", 0.02)

func _refresh_menu_bots_ui() -> void:
	for i in range(bot_picker_btns.size()):
		var btn: Button = bot_picker_btns[i]
		if not is_instance_valid(btn):
			continue
		var selected: bool = (preferred_bots == i)
		HudBuilder._apply_slice_btn_styles(
			btn,
			"chip_selected" if selected else "chip_default",
			"chip_selected_hover" if selected else "chip_hover",
			12.0, 8.0, 4.0
		)
		btn.add_theme_color_override("font_color", Color("e4fff0") if selected else Color("d8eaf7"))
	_refresh_mobile_summaries()

func _select_menu_powerup_freq(freq: String) -> void:
	preferred_powerup_freq = BubbleSystem.sanitize_freq(freq)
	_refresh_menu_powerup_ui()
	_save_settings()
	if connected:
		set_powerup_freq.rpc_id(1, preferred_powerup_freq)
	_play_sound("ui_click", 0.02)

func _cycle_powerup_freq() -> void:
	var cur: String = BubbleSystem.sanitize_freq(str(current_result.get("pfreq", preferred_powerup_freq))) if connected else preferred_powerup_freq
	var idx: int = BubbleSystem.POWERUP_FREQS.find(cur)
	var next_freq: String = BubbleSystem.POWERUP_FREQS[(idx + 1) % BubbleSystem.POWERUP_FREQS.size()]
	_select_menu_powerup_freq(next_freq)

func _refresh_menu_powerup_ui() -> void:
	for i in range(powerup_picker_btns.size()):
		var btn: Button = powerup_picker_btns[i]
		if not is_instance_valid(btn) or i >= BubbleSystem.POWERUP_FREQS.size():
			continue
		var selected: bool = (BubbleSystem.POWERUP_FREQS[i] == preferred_powerup_freq)
		HudBuilder._apply_slice_btn_styles(
			btn,
			"chip_selected" if selected else "chip_default",
			"chip_selected_hover" if selected else "chip_hover",
			12.0, 8.0, 4.0
		)
		btn.add_theme_color_override("font_color", Color("fff2b8") if selected else Color("d8eaf7"))
	_refresh_mobile_summaries()

func _select_settings_tab(tab_idx: int) -> void:
	settings_active_tab = clampi(tab_idx, 0, maxi(0, settings_tab_panels.size() - 1))
	for i in range(settings_tab_panels.size()):
		if is_instance_valid(settings_tab_panels[i]):
			settings_tab_panels[i].visible = (i == settings_active_tab)
	for i in range(settings_tab_btns.size()):
		var btn: Button = settings_tab_btns[i]
		if not is_instance_valid(btn):
			continue
		var selected: bool = (i == settings_active_tab)
		HudBuilder._apply_slice_btn_styles(
			btn,
			"btn_amber" if selected else "btn_steel",
			"btn_amber_hover" if selected else "btn_steel_hover",
			12.0, 10.0, 4.0
		)
		btn.add_theme_color_override("font_color", Color("fff6dc") if selected else Color("cde2f2"))
	if is_instance_valid(lobby_open_btn):
		lobby_open_btn.disabled = not connected

func _open_menu_settings() -> void:
	if is_instance_valid(settings_panel):
		_select_settings_tab(1)
		settings_panel.visible = true
		_play_sound("ui_click", 0.02)

func _close_settings_panel() -> void:
	if is_instance_valid(settings_button) and settings_button.button_pressed:
		settings_button.button_pressed = false
	elif is_instance_valid(settings_panel):
		settings_panel.visible = false
	_play_sound("ui_click", 0.02)

func _refresh_class_picker_ui() -> void:
	var cname: String = TankClasses.class_name_str(preferred_class_idx)
	if is_instance_valid(class_desc_label):
		class_desc_label.text = TankClasses.class_desc(preferred_class_idx)
	if is_instance_valid(class_toggle_btn):
		class_toggle_btn.text = "TANK CLASS: %s" % cname
	if is_instance_valid(lobby_class_btn):
		lobby_class_btn.text = "CLASS: %s" % cname
	if is_instance_valid(end_class_btn):
		end_class_btn.text = "CLASS: %s" % cname
	for i in range(class_picker_btns.size()):
		var btn: Button = class_picker_btns[i]
		if not is_instance_valid(btn):
			continue
		var selected: bool = (preferred_class_idx == i)
		HudBuilder._apply_slice_btn_styles(
			btn,
			"card_selected" if selected else "card_default",
			"card_selected_hover" if selected else "card_hover",
			16.0, 8.0, 6.0
		)
		if btn.has_meta("card_label"):
			var clbl: Label = btn.get_meta("card_label")
			if is_instance_valid(clbl):
				clbl.add_theme_color_override("font_color", Color("ffd86b") if selected else Color("eef6ff"))
		if btn.has_meta("selected_badge"):
			var badge: Control = btn.get_meta("selected_badge")
			if is_instance_valid(badge):
				badge.modulate.a = 1.0 if selected else 0.0
	_refresh_mobile_summaries()
	_refresh_tank_stats_ui()
	if is_instance_valid(class_stats_row):
		for child in class_stats_row.get_children():
			child.queue_free()
		var stat_bold: Font = HudBuilder._make_body_font()
		var cdef: Dictionary = TankClasses.get_def(preferred_class_idx)
		var hp_val: int = int(cdef["max_hp"])
		var dmg_val: int = int(cdef["shell_dmg"])
		var pel_val: int = int(cdef.get("pellets", 1))
		var spd_val: float = float(cdef["move_speed"])
		var rng_m: int = int(round(TankClasses.shell_range(preferred_class_idx)))
		var splash_val: float = float(cdef.get("splash_radius", 0.0))
		var dmg_txt: String = ("%dx%d DMG" % [pel_val, dmg_val]) if pel_val > 1 else ("%d DMG" % dmg_val)
		var fourth_txt: String = "%dm RNG" % rng_m
		if splash_val > 0.0:
			fourth_txt = "%dm AOE" % rng_m
		elif int(cdef.get("max_bounces", 0)) > 0:
			fourth_txt = "%dm BOUNCE" % rng_m
		elif str(cdef.get("dash_special", "")) == "mine":
			fourth_txt = "%dm MINE" % rng_m
		elif str(cdef.get("dash_special", "")) == "heal":
			fourth_txt = "%dm HEAL" % rng_m
		elif float(cdef["shell_speed"]) >= 34.0:
			fourth_txt = "%dm RAIL" % rng_m
		elif pel_val == 3:
			fourth_txt = "%dm FLAK" % rng_m
		var stat_specs: Array = [
			["res://assets/ui/icon_heart.svg", "%d HP" % hp_val],
			["res://assets/ui/icon_flame.svg", dmg_txt],
			["res://assets/ui/icon_speed.svg", "%.1f SPD" % spd_val],
			["res://assets/ui/icon_turret.svg", fourth_txt],
		]
		var is_mob_stats: bool = _is_touch_ui()
		var stat_ico_px: int = 18 if is_mob_stats else 14
		var stat_font_px: int = 15 if is_mob_stats else 12
		for si in range(stat_specs.size()):
			if si > 0:
				var dot := HudBuilder.make_label("•", stat_font_px, Color(0.65, 0.78, 0.88, 0.65))
				class_stats_row.add_child(dot)
			var chip := HBoxContainer.new()
			chip.add_theme_constant_override("separation", 5 if is_mob_stats else 4)
			var ico := TextureRect.new()
			ico.texture = load(str(stat_specs[si][0])) as Texture2D
			ico.custom_minimum_size = Vector2(stat_ico_px, stat_ico_px)
			ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
			chip.add_child(ico)
			var slbl := HudBuilder.make_label(str(stat_specs[si][1]), stat_font_px, Color("eef6ff"))
			slbl.add_theme_font_override("font", stat_bold)
			slbl.add_theme_constant_override("outline_size", 2)
			slbl.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.09, 0.92))
			chip.add_child(slbl)
			class_stats_row.add_child(chip)
	if is_instance_valid(menu_tank_preview):
		menu_tank_preview.call("set_tank_class", preferred_class_idx)

func _refresh_mobile_summaries() -> void:
	if is_instance_valid(mobile_loadout_summary):
		var cname: String = TankClasses.class_name_str(preferred_class_idx)
		var nick: String = name_field.text.strip_edges() if is_instance_valid(name_field) else player_name
		if nick.is_empty():
			nick = "AUTO NAME"
		mobile_loadout_summary.text = "%s  •  %s" % [cname, nick]
	if is_instance_valid(mobile_color_dot):
		var st := mobile_color_dot.get_theme_stylebox("panel") as StyleBoxFlat
		if st != null:
			st.bg_color = COLORS[preferred_color_idx] if (preferred_color_idx >= 0 and preferred_color_idx < COLORS.size()) else Color("5cc8ff")
	if is_instance_valid(mobile_match_summary):
		var mshort: String = "FFA" if preferred_mode == "ffa" else ("TDM" if preferred_mode == "tdm" else "CAPTURE")
		var btxt: String = "NO BOTS" if preferred_bots == 0 else ("%d BOT%s" % [preferred_bots, "" if preferred_bots == 1 else "S"])
		var ptxt: String = "PU:%s" % BubbleSystem.freq_label(preferred_powerup_freq)
		mobile_match_summary.text = "%s • %s • %s" % [mshort, btxt, ptxt]

func _open_mobile_drawer(target: Control) -> void:
	if is_instance_valid(mobile_home_stack):
		mobile_home_stack.visible = false
	if is_instance_valid(mobile_loadout_sheet):
		mobile_loadout_sheet.visible = (target == mobile_loadout_sheet)
	if is_instance_valid(mobile_match_sheet):
		mobile_match_sheet.visible = (target == mobile_match_sheet)
	if is_instance_valid(mobile_code_sheet):
		mobile_code_sheet.visible = false
	if is_instance_valid(target):
		target.modulate.a = 0.0
		var tw := target.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(target, "modulate:a", 1.0, 0.16)
	_play_sound("ui_click", 0.02)

func _close_mobile_sheets() -> void:
	var was_drawer: bool = (
		(is_instance_valid(mobile_loadout_sheet) and mobile_loadout_sheet.visible)
		or (is_instance_valid(mobile_match_sheet) and mobile_match_sheet.visible)
	)
	if is_instance_valid(mobile_loadout_sheet):
		mobile_loadout_sheet.visible = false
	if is_instance_valid(mobile_match_sheet):
		mobile_match_sheet.visible = false
	if is_instance_valid(mobile_code_sheet):
		mobile_code_sheet.visible = false
	if is_instance_valid(mobile_home_stack):
		mobile_home_stack.visible = true
		if was_drawer:
			mobile_home_stack.modulate.a = 0.0
			var tw := mobile_home_stack.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(mobile_home_stack, "modulate:a", 1.0, 0.14)

func _maybe_place_tread(id: int, pos: Vector2, ground_y: float, hull_yaw: float) -> void:
	if tread_pool.is_empty():
		return
	if last_tread_pos.has(id):
		var prev: Vector2 = last_tread_pos[id]
		if prev.distance_squared_to(pos) < 0.95:
			return
	last_tread_pos[id] = pos
	var right := Vector2(cos(hull_yaw), -sin(hull_yaw))
	for side in [-0.72, 0.72]:
		var mi: MeshInstance3D = tread_pool[tread_idx]
		tread_idx = (tread_idx + 1) % tread_pool.size()
		var tp: Vector2 = pos + right * side
		var ty: float = MapData.get_ground_height(map_data, tp) + 0.045
		mi.position = Vector3(tp.x, ty, tp.y)
		mi.rotation = Vector3(-PI * 0.5, hull_yaw, 0.0)
		mi.visible = true
	if randf() < 0.28:
		var back := Vector2(sin(hull_yaw), cos(hull_yaw))
		var dp: Vector2 = pos + back * 1.15
		ArenaVisuals.spawn_smoke_puffs(self, world_root, dp, Color(0.66, 0.63, 0.56, 0.34), 1, ground_y + 0.20, 0.35, 0.45, 0.38, 0.20, 0.62, back * 0.35)

func _place_scorch(pos: Vector2, size_xz: float) -> void:
	if scorch_pool.is_empty():
		return
	var mi: MeshInstance3D = scorch_pool[scorch_idx]
	scorch_idx = (scorch_idx + 1) % scorch_pool.size()
	var gy: float = MapData.get_ground_height(map_data, pos) + 0.055
	mi.position = Vector3(pos.x, gy, pos.y)
	mi.rotation = Vector3(-PI * 0.5, randf_range(0.0, TAU), 0.0)
	mi.scale = Vector3(size_xz, size_xz, 1.0)
	mi.visible = true

func _update_damage_smoke(delta: float) -> void:
	damage_smoke_clock += delta
	if damage_smoke_clock < 0.24:
		return
	damage_smoke_clock = 0.0
	for id in targets.keys():
		var data: Array = targets[id]
		var hp_val: int = int(data[3])
		var max_hp_val: int = TankClasses.max_hp(int(data[24]) if data.size() > 24 else 0)
		if hp_val <= 0 or hp_val >= int(round(float(max_hp_val) * 0.35)):
			continue
		var p: Vector2 = data[0]
		var gy: float = MapData.get_ground_height(map_data, p)
		ArenaVisuals.spawn_smoke_puffs(self, world_root, p, Color(0.18, 0.19, 0.21, 0.65), 1, gy + 0.85, 0.38, 1.35, 0.65, 0.22, 0.88)
		if randf() < 0.35:
			ArenaVisuals.spawn_sparks(self, world_root, p, Color("ff9e42"), 2, gy + 0.82)

func _update_engine_audio(_delta: float, _my_id: int) -> void:
	# Disabled synthetic buzzing engine loop per user feedback.
	if is_instance_valid(engine_player) and engine_player.playing:
		engine_player.stop()

func _push_feed(text: String, color: Color) -> void:
	feed_entries.append({"text": text, "color": color, "ttl": 5.0})
	while feed_entries.size() > 4:
		feed_entries.remove_at(0)
	_refresh_feed_label()

func _refresh_feed_label() -> void:
	if not is_instance_valid(feed_label):
		return
	if feed_entries.is_empty():
		feed_label.text = ""
		feed_label.visible = false
		return
	var lines: Array[String] = []
	for item in feed_entries:
		lines.append(str(item["text"]))
	feed_label.text = "\n".join(lines)
	feed_label.add_theme_color_override("font_color", feed_entries[feed_entries.size() - 1]["color"])
	feed_label.visible = true

func _show_center_banner(text: String, color: Color, dur: float = 2.0) -> void:
	if not is_instance_valid(streak_banner_label):
		return
	streak_banner_label.text = text
	streak_banner_label.add_theme_color_override("font_color", color)
	streak_banner_label.modulate = Color(1.0, 1.0, 1.0, 1.0)
	streak_banner_label.pivot_offset = streak_banner_label.size * 0.5
	streak_banner_label.scale = Vector2(1.32, 1.32)
	streak_banner_label.visible = true
	streak_banner_timer = dur
	streak_banner_age = 0.0

func _show_hit_marker(text: String, color: Color, is_kill: bool = false) -> void:
	hit_marker_kill = is_kill
	hit_marker_timer = 0.36 if is_kill else 0.26
	if is_instance_valid(combat_overlay):
		combat_overlay.queue_redraw()
	if not is_instance_valid(hit_marker_label):
		return
	hit_marker_label.text = text
	hit_marker_label.add_theme_color_override("font_color", color)
	hit_marker_label.visible = true

func _add_hit_indicator(source_world: Vector2) -> void:
	damage_flash = maxf(damage_flash, 0.55)
	hit_indicators.append({"pos": source_world, "ttl": 0.95, "max_ttl": 0.95})
	while hit_indicators.size() > 6:
		hit_indicators.remove_at(0)
	if is_instance_valid(combat_overlay):
		combat_overlay.queue_redraw()

func _add_minimap_ping(world_pos: Vector2, color: Color, dur: float = 1.2) -> void:
	minimap_pings.append({"pos": world_pos, "color": color, "ttl": dur, "max_ttl": dur})
	while minimap_pings.size() > 14:
		minimap_pings.remove_at(0)

func _update_feed_and_markers(delta: float) -> void:
	if reload_timer > 0.0:
		reload_timer = maxf(0.0, reload_timer - delta)
	if local_dash_cd > 0.0:
		local_dash_cd = maxf(0.0, local_dash_cd - delta)
	if is_instance_valid(dash_bar):
		var my_id_d: int = multiplayer.get_unique_id() if connected else 0
		var my_cls_d: int = int(targets[my_id_d][24]) if targets.has(my_id_d) and targets[my_id_d].size() > 24 else preferred_class_idx
		var max_dash_cd: float = float(TankClasses.get_def(my_cls_d)["dash_cd"])
		var dratio: float = clampf(1.0 - local_dash_cd / maxf(0.1, max_dash_cd), 0.0, 1.0)
		dash_bar.value = dratio * 100.0
		var dfill: StyleBoxFlat = dash_bar.get_theme_stylebox("fill") as StyleBoxFlat
		if dfill != null:
			dfill.bg_color = Color("52e5ff") if dratio >= 0.999 else Color("3b6a7d")
	if is_instance_valid(dash_button):
		var ready_dash: bool = local_dash_cd <= 0.05
		dash_button.text = "DASH" if ready_dash else "%.1fs" % local_dash_cd
		dash_button.modulate = Color(1.0, 1.0, 1.0, 0.96) if ready_dash else Color(0.65, 0.72, 0.78, 0.72)
	if is_instance_valid(reload_bar):
		var ratio: float = 1.0 if reload_timer <= 0.0 or reload_duration <= 0.001 else clampf(1.0 - reload_timer / reload_duration, 0.0, 1.0)
		reload_bar.value = ratio * 100.0
		var rfill: StyleBoxFlat = reload_bar.get_theme_stylebox("fill") as StyleBoxFlat
		if rfill != null:
			rfill.bg_color = Color("ffd859") if ratio >= 0.999 else Color("63b4d1")
	var redraw_combat: bool = false
	if damage_flash > 0.0:
		damage_flash = maxf(0.0, damage_flash - delta * 1.45)
		redraw_combat = true
	var want_low_hp: float = 0.0
	if connected:
		var my_id_hp: int = multiplayer.get_unique_id()
		if targets.has(my_id_hp) and not bool(current_result.get("finished", false)):
			var hp_now: int = int(targets[my_id_hp][3])
			var cls_now: int = int(targets[my_id_hp][24]) if targets[my_id_hp].size() > 24 else preferred_class_idx
			var max_hp_now: int = maxi(1, TankClasses.max_hp(cls_now))
			if hp_now > 0 and float(hp_now) / float(max_hp_now) <= 0.30:
				low_hp_phase += delta
				want_low_hp = 0.45 + 0.55 * (0.5 + 0.5 * sin(low_hp_phase * 5.6))
			else:
				low_hp_phase = 0.0
	var prev_low_hp: float = low_hp_pulse
	low_hp_pulse = lerpf(low_hp_pulse, want_low_hp, minf(1.0, delta * 8.0))
	if low_hp_pulse < 0.004 and want_low_hp == 0.0:
		low_hp_pulse = 0.0
	if absf(low_hp_pulse - prev_low_hp) > 0.002 or low_hp_pulse > 0.005:
		redraw_combat = true
	if not hit_indicators.is_empty():
		for i in range(hit_indicators.size() - 1, -1, -1):
			hit_indicators[i]["ttl"] = float(hit_indicators[i]["ttl"]) - delta
			if float(hit_indicators[i]["ttl"]) <= 0.0:
				hit_indicators.remove_at(i)
		redraw_combat = true
	if not minimap_pings.is_empty():
		for i in range(minimap_pings.size() - 1, -1, -1):
			minimap_pings[i]["ttl"] = float(minimap_pings[i]["ttl"]) - delta
			if float(minimap_pings[i]["ttl"]) <= 0.0:
				minimap_pings.remove_at(i)
	if hit_marker_timer > 0.0:
		hit_marker_timer = maxf(0.0, hit_marker_timer - delta)
		redraw_combat = true
		if hit_marker_timer <= 0.0:
			hit_marker_kill = false
			if is_instance_valid(hit_marker_label):
				hit_marker_label.visible = false
	if redraw_combat and is_instance_valid(combat_overlay):
		combat_overlay.queue_redraw()
	if streak_banner_timer > 0.0:
		streak_banner_timer = maxf(0.0, streak_banner_timer - delta)
		streak_banner_age += delta
		if is_instance_valid(streak_banner_label):
			if streak_banner_timer <= 0.0:
				streak_banner_label.visible = false
				streak_banner_label.scale = Vector2.ONE
			else:
				var pop_w: float = clampf(streak_banner_age / 0.18, 0.0, 1.0)
				var sc: float = lerpf(1.32, 1.0, 1.0 - pow(1.0 - pop_w, 3.0))
				streak_banner_label.pivot_offset = streak_banner_label.size * 0.5
				streak_banner_label.scale = Vector2(sc, sc)
				if streak_banner_timer < 0.5:
					streak_banner_label.modulate = Color(1.0, 1.0, 1.0, streak_banner_timer / 0.5)
	if not feed_entries.is_empty():
		var changed: bool = false
		for i in range(feed_entries.size() - 1, -1, -1):
			feed_entries[i]["ttl"] = float(feed_entries[i]["ttl"]) - delta
			if float(feed_entries[i]["ttl"]) <= 0.0:
				feed_entries.remove_at(i)
				changed = true
		if changed:
			_refresh_feed_label()

func _update_debug() -> void:
	HudBuilder.update_debug(self)

func _configure_input() -> void:
	var bindings: Dictionary = {"tank_forward": KEY_W, "tank_reverse": KEY_S, "tank_left": KEY_A, "tank_right": KEY_D, "tank_fire": KEY_SPACE}
	for action in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var key := InputEventKey.new()
			key.physical_keycode = bindings[action]
			InputMap.action_add_event(action, key)

func _load_settings() -> void:
	SettingsStore.load_settings(self)

func _save_settings() -> void:
	SettingsStore.save_settings(self)

func _apply_settings() -> void:
	SettingsStore.apply_settings(self)

func _deadzone_label() -> String:
	return SettingsStore.deadzone_label(self)

func _cycle_camera_preset() -> void:
	camera_preset_index = (camera_preset_index + 1) % CAMERA_PRESETS.size()
	_apply_settings()
	_save_settings()

func _cycle_time_of_day() -> void:
	if connected:
		_cycle_room_time_of_day()
		return
	time_of_day_idx = (time_of_day_idx + 1) % ArenaVisuals.TIME_OF_DAY_NAMES.size()
	_apply_settings()
	_save_settings()
	_play_sound("ui_click", 0.02)

func _cycle_room_time_of_day() -> void:
	var cur: int = int(current_result.get("tod", time_of_day_idx))
	var nxt: int = (cur + 1) % ArenaVisuals.TIME_OF_DAY_NAMES.size()
	if connected:
		set_time_of_day.rpc_id(1, nxt)
	_play_sound("ui_click", 0.02)

func _request_leave_room() -> void:
	if not connected:
		_connect_or_disconnect()
		return
	if is_instance_valid(leave_confirm_panel):
		leave_confirm_panel.visible = true
		_play_sound("ui_click", 0.0)
	else:
		_connect_or_disconnect()

func _cancel_leave_room() -> void:
	if is_instance_valid(leave_confirm_panel):
		leave_confirm_panel.visible = false
	_play_sound("ui_click", -0.04)

func _confirm_leave_room() -> void:
	if is_instance_valid(leave_confirm_panel):
		leave_confirm_panel.visible = false
	_play_sound("ui_click", -0.06)
	_connect_or_disconnect()

func _class_shoot_sound(cls_idx: int) -> String:
	match cls_idx:
		TankClasses.CLASS_HEAVY, TankClasses.CLASS_ARTILLERY, TankClasses.CLASS_SAPPER:
			return "shoot_heavy"
		TankClasses.CLASS_SNIPER, TankClasses.CLASS_RICOCHET:
			return "shoot_sniper"
		TankClasses.CLASS_SCOUT, TankClasses.CLASS_BRAWLER, TankClasses.CLASS_ENGINEER:
			return "shoot_light"
		_:
			return "shoot_2" if randf() < 0.5 else "shoot"

func _vibrate(duration_ms: int) -> void:
	if not haptic_enabled or is_dedicated or DisplayServer.get_name() == "headless":
		return
	if OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios"):
		Input.vibrate_handheld(duration_ms)

func _toggle_sound() -> void:
	sound_enabled = not sound_enabled
	_apply_settings()
	_save_settings()

func _on_volume_changed(val: float) -> void:
	master_volume = clampf(val / 100.0, 0.0, 1.0)
	if master_volume > 0.001 and not sound_enabled:
		sound_enabled = true
	_apply_settings()
	_save_settings()

func _toggle_haptic() -> void:
	haptic_enabled = not haptic_enabled
	_apply_settings()
	_save_settings()
	if haptic_enabled:
		_vibrate(25)

func _cycle_minimap_pos() -> void:
	minimap_pos_idx = (minimap_pos_idx + 1) % 3
	_apply_settings()
	_save_settings()
	_play_sound("ui_click", 0.02)

func _toggle_left_handed_hud() -> void:
	left_handed_hud = not left_handed_hud
	_apply_settings()
	_save_settings()
	_play_sound("ui_click", 0.02)

func _on_hud_scale_changed(val: float) -> void:
	hud_scale = clampf(val / 100.0, 0.75, 1.30)
	_apply_settings()
	_save_settings()

func _on_hud_opacity_changed(val: float) -> void:
	hud_opacity = clampf(val / 100.0, 0.45, 1.0)
	_apply_settings()
	_save_settings()

func _reset_hud_layout() -> void:
	minimap_pos_idx = 0
	hud_scale = 1.0
	hud_opacity = 0.92
	left_handed_hud = false
	_apply_settings()
	_save_settings()
	_play_sound("ui_click", 0.04)

func _toggle_aim_guide() -> void:
	aim_guide_enabled = not aim_guide_enabled
	_apply_settings()
	_save_settings()

func _toggle_shake() -> void:
	camera_shake_enabled = not camera_shake_enabled
	if not camera_shake_enabled:
		camera_shake = 0.0
	_apply_settings()
	_save_settings()

func _toggle_dev_mode() -> void:
	dev_mode_enabled = not dev_mode_enabled
	_apply_settings()
	if dev_mode_enabled and is_instance_valid(debug_button):
		debug_button.button_pressed = true
	_save_settings()

func _cycle_bot_count() -> void:
	var cur: int = int(current_result.get("bots", 0))
	var nxt: int = (cur + 1) % (BotAI.MAX_BOTS + 1)
	if connected:
		set_bot_count.rpc_id(1, nxt)
	_play_sound("ui_click", 0.02)

func _resolve_spectate_target(my_id: int) -> int:
	if spectate_target_id != 0 and spectate_target_id != my_id and targets.has(spectate_target_id) and int(targets[spectate_target_id][3]) > 0:
		return spectate_target_id
	if killer_cam_id != 0 and killer_cam_id != my_id and targets.has(killer_cam_id) and int(targets[killer_cam_id][3]) > 0:
		spectate_target_id = killer_cam_id
		return spectate_target_id
	var alive_ids: Array[int] = _alive_spectate_ids(my_id)
	if not alive_ids.is_empty():
		spectate_target_id = alive_ids[0]
		return spectate_target_id
	spectate_target_id = 0
	return 0

func _alive_spectate_ids(my_id: int) -> Array[int]:
	var out: Array[int] = []
	for pid in targets.keys():
		var ipid: int = int(pid)
		if ipid != my_id and int(targets[pid][3]) > 0:
			out.append(ipid)
	out.sort()
	return out

func _cycle_spectate(step: int) -> void:
	if not connected:
		return
	var my_id: int = multiplayer.get_unique_id()
	var alive_ids: Array[int] = _alive_spectate_ids(my_id)
	if alive_ids.is_empty():
		spectate_target_id = 0
		return
	var idx: int = alive_ids.find(spectate_target_id)
	if idx == -1:
		idx = 0
	else:
		idx = posmod(idx + step, alive_ids.size())
	spectate_target_id = alive_ids[idx]
	_play_sound("ui_click", 0.02)

func _cycle_bot_difficulty() -> void:
	var cur: int = int(current_result.get("bdiff", BotAI.DIFF_HARD))
	var nxt: int = (cur + 1) % BotAI.DIFF_NAMES.size()
	if connected:
		set_bot_difficulty.rpc_id(1, nxt)
	_play_sound("ui_click", 0.02)

func _record_practice_hit(hit_world: Vector2) -> void:
	var my_id: int = multiplayer.get_unique_id() if connected else 0
	if my_id == 0 or not targets.has(my_id):
		return
	var my_pos := Vector2(targets[my_id][0])
	var my_cls: int = int(targets[my_id][24]) if targets[my_id].size() > 24 else preferred_class_idx
	var my_fx: String = str(targets[my_id][12]) if targets[my_id].size() > 12 else ""
	var cdef: Dictionary = TankClasses.get_def(my_cls)
	var est_dmg: int = int(cdef["power_dmg"]) if my_fx == "power" else int(cdef["shell_dmg"])
	practice_last_dmg = est_dmg
	practice_last_dist = my_pos.distance_to(hit_world)
	var now_s: float = float(Time.get_ticks_msec()) * 0.001
	practice_hit_log.append({"t": now_s, "dmg": est_dmg})
	while practice_hit_log.size() > 0 and now_s - float(practice_hit_log[0]["t"]) > 5.0:
		practice_hit_log.remove_at(0)

func _trigger_dash() -> void:
	if not connected or not input_focused or local_dash_cd > 0.05:
		return
	var my_id: int = multiplayer.get_unique_id()
	if not targets.has(my_id) or int(targets[my_id][3]) <= 0:
		return
	local_pred_dash_t = DASH_DURATION
	request_dash.rpc_id(1)

func _cycle_game_mode() -> void:
	var cur: String = str(current_result.get("mode", "ffa"))
	var idx: int = ModeSystem.MODES.find(cur)
	var nxt: String = ModeSystem.MODES[(idx + 1) % ModeSystem.MODES.size()]
	if connected:
		set_game_mode.rpc_id(1, nxt)
	_play_sound("ui_click", 0.02)

func _cycle_match_length() -> void:
	var cur: String = str(current_result.get("mlen", "normal"))
	var idx: int = ModeSystem.MATCH_LENGTHS.find(cur)
	var nxt: String = ModeSystem.MATCH_LENGTHS[(idx + 1) % ModeSystem.MATCH_LENGTHS.size()]
	if connected:
		set_match_length.rpc_id(1, nxt)
	_play_sound("ui_click", 0.02)

func _cycle_class_rule() -> void:
	var cur: String = str(current_result.get("crule", "all"))
	var idx: int = ModeSystem.CLASS_RULES.find(cur)
	var nxt: String = ModeSystem.CLASS_RULES[(idx + 1) % ModeSystem.CLASS_RULES.size()]
	if connected:
		set_class_rule.rpc_id(1, nxt)
	_play_sound("ui_click", 0.02)

func _toggle_friendly_fire() -> void:
	var cur: bool = bool(current_result.get("ff", false))
	if connected:
		set_friendly_fire.rpc_id(1, not cur)
	_play_sound("ui_click", 0.02)

func _toggle_sudden_death() -> void:
	var cur: bool = bool(current_result.get("sd", true))
	if connected:
		set_sudden_death.rpc_id(1, not cur)
	_play_sound("ui_click", 0.02)

func _toggle_room_minimap() -> void:
	var cur: bool = bool(current_result.get("mmap", true))
	if connected:
		set_minimap_enabled.rpc_id(1, not cur)
	_play_sound("ui_click", 0.02)

func _is_minimap_allowed() -> bool:
	if not connected:
		return true
	return bool(current_result.get("mmap", true))

func _request_fill_bots_for_mode() -> void:
	if connected:
		fill_bots_for_mode.rpc_id(1)
	_play_sound("ui_click", 0.02)

func _request_open_lobby() -> void:
	if is_instance_valid(settings_button):
		settings_button.button_pressed = false
	if connected:
		open_lobby.rpc_id(1)
	_play_sound("ui_click", 0.02)

func _toggle_lobby_ready() -> void:
	if connected:
		toggle_lobby_ready.rpc_id(1)
	_play_sound("ui_click", 0.02)

func _request_swap_team() -> void:
	if connected:
		swap_team.rpc_id(1)
	_play_sound("ui_click", 0.02)

func _toggle_minimap_expanded(force_state: Variant = null) -> void:
	if not is_instance_valid(minimap_overlay):
		return
	var next_open: bool = (not minimap_overlay.visible) if force_state == null else bool(force_state)
	if next_open and not _is_minimap_allowed():
		return
	minimap_overlay.visible = next_open
	if next_open:
		_clear_controls()
		if is_instance_valid(minimap_expanded):
			var vp: Vector2 = get_viewport().get_visible_rect().size
			var side: float = clampf(minf(vp.x, vp.y) * 0.78, 280.0, 560.0)
			var half: float = side * 0.5
			minimap_expanded.offset_left = -half
			minimap_expanded.offset_right = half
			minimap_expanded.offset_top = -half
			minimap_expanded.offset_bottom = half
			minimap_expanded.queue_redraw()
	_play_sound("ui_click", 0.02)

func _toggle_scoreboard_overlay(force_state: Variant = null) -> void:
	if not is_instance_valid(scoreboard_overlay):
		return
	var next_open: bool = (not scoreboard_overlay.visible) if force_state == null else bool(force_state)
	scoreboard_overlay.visible = next_open
	if next_open:
		_clear_controls()
	else:
		scoreboard_tab_held = false
	_play_sound("ui_click", 0.02)

func _cycle_deadzone() -> void:
	var next_index: int = 0
	for i in range(DEADZONE_PRESETS.size()):
		if absf(float(DEADZONE_PRESETS[i]["value"]) - stick_deadzone) < 0.015:
			next_index = (i + 1) % DEADZONE_PRESETS.size()
			break
	stick_deadzone = float(DEADZONE_PRESETS[next_index]["value"])
	_apply_settings()
	_save_settings()

func _update_safe_area() -> void:
	HudBuilder.update_safe_area(self)
