--[[
	Xyclop Ultimate v3.3  (LocalScript)
	Put it in: StarterPlayer > StarterPlayerScripts

	v2.1: bright sky-blue cinematic loader, floating hide/show button (+ Right Shift),
	"Floating button" switch in Settings, resize by dragging the bottom-right corner,
	rounded bottom edge fix (content is now clipped to the rounded window).

	v2.1.1 FIX: "attempt to call a nil value" on run. The script had ~225 top-level
	local variables, but Luau allows max 200 per function, so it failed to compile
	(loadstring returned nil). UI sections are now wrapped in do ... end blocks.
	Nothing else was changed.

	v2.2: Home page (avatar, name, live player + server stats), Update Log tab,
	cinematic tab-switch animation (logo + tab name), 5 selectable loading screens
	(Settings > Loading screen, with Preview), settings saved to a file when the
	executor supports writefile/readfile.

	v2.3: QUICK FLY DIAL. Press and HOLD the floating button: the charge ring fills up,
	then the button morphs into an instant fly button with a circular speed dial around
	the icon.
	  - Tap the icon          = fly on / off immediately
	  - Drag around the ring  = change the speed (synced with the Fly tab slider)
	  - Hold + slide          = keep your finger down and slide in a circle
	  - Hold the icon again   = close the dial
	All new code lives inside the [S:float] block (no new top-level locals).

	v2.4: COMBAT + VISUAL tabs (aim lock, FOV scope, target marker / ESP) and the Combat + Visual
	quick dials.

	v2.5:
	  - PLAYER tab: walk speed, jump power, gravity (+ reset), and a 4th quick dial with three
	    liquid tubes (hold the floating button: Fly -> Combat -> Visual -> Player -> closed).
	  - COMBAT: LOCK ON arms instantly and locks the first target that enters the FOV, NPC lock
	    switch, random body part, nearest / farthest / crosshair priority, FOV idle + locked colors.
	  - MISC tab: Shift Lock button (move, pin, hold-for-size-ring), customizable crosshair,
	    Anti AFK, Auto Execute, Rejoin, smallest server, server hop and a server list.
	    Auto Execute needs your loader line once (paste it in the Misc tab) or set
	    getgenv().XyclopSource before running this script.
	  - SETTINGS: rainbow theme.

	v2.6:
	  - MUSIC PLAYER on the left of the window (note button in the title bar). It plays every
	    .mp3 / .ogg in  workspace/XyclopXR/Music , with loop (off / all / one) and shuffle.
	  - COMBAT: NEXT button (and the arrows on the Combat dial) switch to another target without unlocking.
	  - ATMOSPHERE tab: Fullbright and No Fog.
	  - CREDITS: new cinematic page that shows the maker picture from  workspace/XyclopXR/DvplPF/Profile.png
	  - XyclopXR/Music and XyclopXR/DvplPF/Profile.png are created / downloaded from GitHub automatically.

	v2.7 (Combat):
	  - HITBOX EXPANDER: enlarge other players' hitboxes (Root / Head), size + transparency.
	  - SKIP list: tap SKIP on a player in the Combat list; skipped players are ignored by the lock and the hitbox expander.
	  - A locked target that leaves the FOV (measured from where you really aim) is released and the lock
	    jumps to the next one by the chosen priority (crosshair / nearest / farthest).

	v2.8:
	  - PLAYER tab: Noclip.
	  - MISC tab: Anti Fling (other players stop colliding with you + fling velocity is cancelled).
	  - HOME page rebuilt: animated hero, quick toggles for the main features (shows what is running),
	    live FPS / ping graphs, player vitals, server info with copy buttons.

	v3.0:
	  - NEW LOADING SCREEN: bright cinematic sky, sun rays, light streaks, confetti, sparkles, glossy title,
	    shimmering progress bar, a rising charge-up sound and a final chord. 5 bright palettes (Settings > Loading screen).
	  - NEW CONFIG TAB: every setting of every tab is a registry entry. Save / load / delete profiles, auto-load on start,
	    auto-save, undo, reset to defaults, share codes (export / import), profiles are kept in workspace/XyclopXR/Configs.json

	v3.1:
	  - NEW SCRIPT HUB TAB: search ScriptBlox.com for scripts by name. Shows the title, game, verified /
	    key-system badges and view / like counts, with a COPY LINK button for the script's ScriptBlox page.
	    Browse-only on purpose: it never downloads or runs a script's code, since third-party "hub" scripts
	    are a common way cheat tools end up carrying malware.

	v3.2:
	  - NEW TWEEN TAB: the camera switches to a top-down view over the map, tap it to mark up to 10 points,
	    then travel through them with 5 styles (Linear / Smooth / Sky / Blink / Teleport). Adjustable speed,
	    pause at each point, loop. Works in vehicles: the whole vehicle is moved together with you.
	  - Fixed: the Credits intro now plays when the Credits tab opens.

	v3.3:
	  - The header now reads "Made by Xyclop" and the logo is round.
]]

-------------------------------------------------- SERVICES
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local TS=game:GetService("TweenService")
local Lighting=game:GetService("Lighting")
local CP=game:GetService("ContentProvider")
local Debris=game:GetService("Debris")
local LocService=game:GetService("LocalizationService")
local TextService=game:GetService("TextService")
local player=Players.LocalPlayer
local playerGui=player:WaitForChild("PlayerGui")

for _,n in ipairs({"NeonFlyGui","NeonFlyLoading"}) do
	local o=playerGui:FindFirstChild(n)
	if o then o:Destroy() end
end
local oldBlur=Lighting:FindFirstChild("NeonFlyBlur")
if oldBlur then oldBlur:Destroy() end
for _,o in ipairs(playerGui:GetChildren()) do
	if o.Name=="NeonFlyBB" then o:Destroy() end
end
pcall(function() RunService:UnbindFromRenderStep("NeonFlyAim") end)
pcall(function() RunService:UnbindFromRenderStep("NeonFlySL") end)
pcall(function() RunService:UnbindFromRenderStep("XyTweenCam") end)

-------------------------------------------------- CONFIG
local MIN_SPEED,MAX_SPEED,DEFAULT_SPEED=10,300,60
local W,H_OPEN,H_MIN,TAB_H=340,320,44,42
local MIN_SCALE,MAX_SCALE=0.7,1.6
local C={
	Text=Color3.fromRGB(240,244,255),Muted=Color3.fromRGB(125,133,168),
	Off=Color3.fromRGB(48,52,76),Danger=Color3.fromRGB(255,77,109),
	White=Color3.new(1,1,1),Ink=Color3.fromRGB(10,11,19),
}
-- loading screen palettes (all bright): top / bot = sky gradient, a1 / a2 = accents, deep = text + outline
local LSTYLES={
	{name="Sky",P={top=Color3.fromRGB(110,196,255),bot=Color3.fromRGB(226,214,255),a1=Color3.fromRGB(40,120,255),a2=Color3.fromRGB(0,206,255),deep=Color3.fromRGB(22,52,150),soft=Color3.fromRGB(255,255,255)}},
	{name="Sakura",P={top=Color3.fromRGB(255,176,214),bot=Color3.fromRGB(255,232,206),a1=Color3.fromRGB(255,70,140),a2=Color3.fromRGB(255,150,70),deep=Color3.fromRGB(120,24,80),soft=Color3.fromRGB(255,255,255)}},
	{name="Mint",P={top=Color3.fromRGB(120,235,200),bot=Color3.fromRGB(214,248,255),a1=Color3.fromRGB(0,190,140),a2=Color3.fromRGB(60,170,255),deep=Color3.fromRGB(8,84,86),soft=Color3.fromRGB(255,255,255)}},
	{name="Sunset",P={top=Color3.fromRGB(255,200,110),bot=Color3.fromRGB(255,160,190),a1=Color3.fromRGB(255,100,40),a2=Color3.fromRGB(255,60,140),deep=Color3.fromRGB(130,40,30),soft=Color3.fromRGB(255,255,255)}},
	{name="Lilac",P={top=Color3.fromRGB(196,170,255),bot=Color3.fromRGB(170,225,255),a1=Color3.fromRGB(130,80,255),a2=Color3.fromRGB(255,100,220),deep=Color3.fromRGB(58,30,130),soft=Color3.fromRGB(255,255,255)}},
}

local SFX_IDS={
	click="rbxasset://sounds/button.wav",
	switch="rbxasset://sounds/switch.wav",
	tick="rbxasset://sounds/clickfast.wav",
	ping="rbxasset://sounds/electronicpingshort.wav",
	whoosh="rbxasset://sounds/action_falling.mp3",
	land="rbxasset://sounds/action_jump_land.mp3",
	wind="rbxasset://sounds/action_falling.mp3",
}

local THEMES={
	{"Neon",Color3.fromRGB(0,229,255),Color3.fromRGB(150,90,255)},
	{"Sunset",Color3.fromRGB(255,140,70),Color3.fromRGB(255,60,130)},
	{"Matrix",Color3.fromRGB(170,255,90),Color3.fromRGB(0,200,140)},
	{"Ocean",Color3.fromRGB(64,160,255),Color3.fromRGB(0,230,200)},
	{"Rose",Color3.fromRGB(255,120,200),Color3.fromRGB(190,90,255)},
	{"Gold",Color3.fromRGB(255,214,70),Color3.fromRGB(255,130,40)},
	{"Ice",Color3.fromRGB(190,235,255),Color3.fromRGB(120,150,255)},
	{"Crimson",Color3.fromRGB(255,80,90),Color3.fromRGB(255,160,60)},
}

local LANGS={
	{code="en",name="English"},
	{code="th",name="ไทย"},
	{code="zh",name="简体中文"},
	{code="ja",name="日本語"},
	{code="ko",name="한국어"},
	{code="es",name="Español"},
	{code="pt",name="Português"},
	{code="ru",name="Русский"},
	{code="id",name="Indonesia"},
	{code="vi",name="Tiếng Việt"},
}

local L={
	en={sub="Made by Xyclop",tab_fly="Fly",tab_set="Settings",fly_mode="Fly mode",on="Active",off="Disabled",
		speed="Speed",now="Current",lang="Language",theme="Theme color",hue="Custom hue",grp_fx="Sound & effects",
		sfx="Sound effects",volume="Volume",vfx="Visual effects",
		ld1="Preparing interface",ld2="Loading sounds",ld3="Setting up effects",ld4="Ready!",
		tip1="Space / E to rise · Q / Ctrl to descend · or use ▲ ▼",
		tip2="Pick your colors in Settings",tip3="Drag the title bar to move the window",
		t_on="Fly enabled",t_off="Fly disabled",t_fail="Character not found",
		tab_credit="Credits",cr_thanks="Thanks for using Xyclop Ultimate",
		grp_ui="Interface",float="Floating button",
		tip4="Drag the bottom-right corner to resize the window",
		tip5="Tap the floating X button or press Right Shift to hide / show",
		tab_home="Home",tab_log="Updates",welcome="Welcome back",grp_player="Player",
		grp_server="Server",days="days",st_health="Health",st_walk="Walk speed",
		st_jump="Jump",st_height="Height",st_flyspd="Fly speed",sv_players="Players",
		sv_uptime="Uptime",sv_ping="Ping",sv_fps="FPS",sv_mem="Memory",
		sv_place="Place ID",grp_load="Loading screen",preview="Preview",tip6="Change the loading screen style in Settings",
		tip7="Hold the floating button to open Quick Fly",
		qf_hint="Tap the icon to fly · Drag the ring for speed · Hold for Combat",
		qf_hint3="Tap the icon for ESP on / off · Drag the ring to change color · Hold for Player",
		qf_hint4="Drag a tube: speed · jump · gravity · Tap for mods ON / OFF · Hold to close",
		tab_combat="Combat",tab_visual="Visual",tab_player="Player",tab_misc="Misc",
		tip8="Hold the floating button again: Combat, then Visual, then Player",
		cb_aim="Aim lock",cb_lock="LOCK ON",cb_unlock="UNLOCK",cb_locked="LOCKED",cb_search="SCANNING",cb_ready="READY",
		cb_none="No target inside the FOV",cb_scan="scanning…",
		cb_part="Target part",cb_head="Head",cb_torso="Torso",cb_root="Root",cb_feet="Feet",cb_random="Random",
		cb_prio="Target priority",cb_pcross="Crosshair",cb_pnear="Nearest",cb_pfar="Farthest",
		cb_filters="Filters",cb_wall="Wall check",cb_team="Ignore team",cb_auto="Auto switch on death",
		cb_npc="Lock NPCs",cb_showfov="Show FOV circle",
		cb_fov="FOV",cb_colors="FOV colors",cb_cidle="Idle color",cb_clock="Locked color",
		cb_players="Pick a target",cb_noplayers="No other players",
		vz_sub="See players through walls",vz_feat="ESP features",vz_lines="Lines (tracers)",vz_box="Hitbox (box)",
		vz_hp="Health bar",vz_name="Names",vz_color="ESP color",
		pl_mods="Player mods",pl_sub="Speed · Jump · Gravity",pl_speed="Walk speed",pl_jump="Jump power",pl_grav="Gravity",
		pl_reset="Reset to game default",rainbow="Rainbow theme",
		ms_sl="Shift Lock",ms_slbtn="Shift Lock button",ms_pin="Pin button position",ms_slsize="Button size",
		ms_xh="Crosshair",ms_xhon="Show crosshair",ms_xhsl="Show in Shift Lock",
		ms_style="Crosshair style",ms_shape="Shape",ms_size="Size",ms_thick="Thickness",ms_gap="Center gap",
		ms_op="Opacity",ms_spin="Spin speed",ms_color="Color & effects",ms_hue="Color",ms_rainbow="Rainbow color",
		ms_dot="Center dot",ms_outline="Outline",ms_glow="Glow",ms_react="React to lock-on",
		ms_util="Utilities",ms_afk="Anti AFK",ms_aex="Auto Execute",
		ms_aexhint="Paste your loadstring line (or script URL) once. It runs again after Rejoin / server hop / teleport.",
		ms_nosrc="Paste your loadstring line first",ms_noq="Executor has no queue_on_teleport",
		ms_servers="Servers",ms_rejoin="Rejoin",ms_small="Smallest",ms_hop="Server hop",
		ms_list="Server list",ms_fewest="Fewest",ms_most="Most",ms_refresh="Refresh",ms_join="JOIN",
		ms_busy="Searching…",ms_nohttp="Could not reach Roblox (the executor needs HTTP support)",
		ms_nosrv="No suitable server found",ms_joining="Teleporting…",ms_listhint="Press Refresh to load servers",
		qf_hint2="Tap = lock · ▶▶ = next target · Drag ring = FOV · Hold = Visual",
		mp_title="Music",mp_tracks="tracks",mp_empty="No music found",
		mp_hint="Put .mp3 / .ogg files in workspace/XyclopXR/Music",
		mp_noapi="This executor cannot play local files (needs listfiles + getcustomasset)",mp_pick="Pick a song",
		tab_atmo="Atmosphere",at_fb="Fullbright",at_fbsub="Light up the whole map",at_nf="No Fog",
		at_nfsub="Clear the fog and haze",at_str="Brightness",cb_next="NEXT",
		cb_hitbox="Hitbox expander",cb_hbon="Expand other players' hitboxes",cb_hbsize="Hitbox size",cb_hbtr="Hitbox transparency",
		cb_drop="Drop target outside FOV",cb_ign="SKIP",
		pl_nc="Noclip",pl_ncsub="Walk through walls and objects",
		ms_af="Anti Fling",ms_afdesc="Stops other players flinging you",ms_afblk="Blocked",
		hm_online="ONLINE",hm_session="SESSION",hm_quick="QUICK TOGGLES",hm_perf="PERFORMANCE",hm_player="PLAYER",hm_server="SERVER",
		hm_fly="FLY",hm_lock="LOCK",hm_esp="ESP",hm_light="LIGHT",hm_fog="NO FOG",hm_nc="NOCLIP",hm_af="ANTI FLING",hm_sl="SHIFT",hm_mp="MUSIC",
		hm_paused="PAUSED",hm_nofile="NO FILES",hm_walk="WALK",hm_jump="JUMP",hm_height="HEIGHT",hm_vel="SPEED",hm_flyspd="FLY SPD",hm_grav="GRAVITY",
		hm_place="PLACE",hm_job="JOB",hm_uptime="UPTIME",hm_copy="COPY",hm_copied="Copied",hm_nocb="Clipboard not supported",
		tab_config="Config",cfg_cap="CONFIG",cfg_none="NO PROFILE",cfg_saved="SAVED",cfg_changes="UNSAVED CHANGES",
		cfg_save="SAVE",cfg_saveas="SAVE AS",cfg_reset="RESET",cfg_sure="SURE?",cfg_undo="UNDO",
		cfg_new="NEW PROFILE",cfg_name="Config name",cfg_create="CREATE",cfg_profiles="PROFILES",
		cfg_empty="No saved configs yet. Type a name and press CREATE.",cfg_load="LOAD",cfg_auto="AUTO",
		cfg_overwrite="SAVE",cfg_x="X",cfg_autocap="AUTOMATION",cfg_autoload="Auto-load on start",
		cfg_autosave="Auto-save changes",cfg_off="off",cfg_share="SHARE",cfg_code="Paste a config code here",
		cfg_export="EXPORT",cfg_import="IMPORT",cfg_clear="CLEAR",cfg_copied="Code copied",cfg_bad="Invalid config code",
		cfg_imported="Imported settings",cfg_nocb="Clipboard not supported: copy the code from the box",
		cfg_tools="TOOLS",cfg_reload="RELOAD FILE",cfg_delall="DELETE ALL",cfg_store="Storage",
		cfg_mem="memory only (no file access)",cfg_n="profiles",cfg_savedt="Saved",cfg_loaded="Loaded",cfg_deleted="Deleted",
		tip9="Save your setup in the Config tab and load it any time",
		tab_scripthub="Scripts",sh_title="Script Hub",sh_sub="Search ScriptBlox.com",sh_ph="Search for a script or game…",
		sh_veronly="Verified only",sh_safe="Browse only — links are shown, nothing is downloaded or run.",
		sh_copy="COPY LINK",sh_copied="Link copied",sh_nocb="Clipboard not supported",
		sh_searching="Searching",sh_hint="Type a game or script name and press search",
		sh_none="No results for",sh_results="results",sh_page="page",
		sh_nohttp="Could not reach ScriptBlox (the executor needs HTTP support)",sh_noparse="Unexpected response from ScriptBlox",
		sh_prev="◀ PREV",sh_next="NEXT ▶",
		tab_tween="Tween",tw_title="Tween",tw_sub="Pick points from above, then travel",
		tw_map="MAP VIEW",tw_exitmap="EXIT MAP",tw_go="START",tw_stop="STOP",tw_idle="Idle",tw_moving="Moving",
		tw_pt="Point",tw_mapon="Map view",tw_wp="WAYPOINTS",tw_add="ADD HERE",tw_undo="UNDO",tw_clear="CLEAR",tw_exit="EXIT",
		tw_none="No points yet. Open the map view and tap to place up to 10 points.",tw_full="Maximum of 10 points reached",
		tw_style="STYLE",tw_m1="Linear",tw_m2="Smooth",tw_m3="Sky",tw_m4="Blink",tw_m5="Teleport",
		tw_d1="Straight line at a constant speed.",tw_d2="Eases in and out for a gentle start and stop.",
		tw_d3="Climbs high, cruises over everything, then drops onto the point.",
		tw_d4="Short hops every moment. The speed sets the hop size.",tw_d5="Instant jump to the point.",
		tw_speed="SPEED",tw_pause="PAUSE AT EACH POINT",tw_camh="MAP HEIGHT",tw_loop="Loop route",tw_nc="Noclip while moving",
		tw_stud="studs/s",tw_veh="Works in vehicles too: the whole vehicle moves together with you (best from the driver seat).",
		tw_hint="Tap = add point  ·  Drag = pan  ·  Pinch / wheel = zoom",
		tw_done="Route finished",tw_nochar="Character is not ready",tw_go1="GO",tw_stopped="Stopped",tw_dist="studs",tw_total="Route",
		log_new="NEW"},
	th={sub="Made by Xyclop",tab_fly="บิน",tab_set="ตั้งค่า",fly_mode="โหมดบิน",on="เปิดใช้งาน",off="ปิดอยู่",
		speed="ความเร็ว",now="ตอนนี้",lang="ภาษา",theme="สีธีม",hue="ปรับสีเอง",grp_fx="เสียงและเอฟเฟกต์",
		sfx="เสียงเอฟเฟกต์",volume="ระดับเสียง",vfx="เอฟเฟกต์ภาพ",
		ld1="กำลังเตรียมหน้าจอ",ld2="กำลังโหลดเสียง",ld3="กำลังตั้งค่าเอฟเฟกต์",ld4="พร้อมแล้ว!",
		tip1="Space / E เพื่อขึ้น · Q / Ctrl เพื่อลง · หรือใช้ปุ่ม ▲ ▼",
		tip2="เลือกสีที่ชอบได้ในหน้าตั้งค่า",tip3="ลากแถบชื่อเพื่อย้ายหน้าต่าง",
		t_on="เปิดโหมดบินแล้ว",t_off="ปิดโหมดบินแล้ว",t_fail="ไม่พบตัวละคร",
		tab_credit="เครดิต",cr_thanks="ขอบคุณที่ใช้ Xyclop Ultimate",
		grp_ui="หน้าต่าง",float="ปุ่มลอย",
		tip4="ลากมุมขวาล่างเพื่อปรับขนาดหน้าต่าง",
		tip5="แตะปุ่ม X ลอย หรือกด Right Shift เพื่อซ่อน / แสดง",
		tab_home="หน้าหลัก",tab_log="อัปเดต",welcome="ยินดีต้อนรับกลับมา",grp_player="ผู้เล่น",
		grp_server="เซิร์ฟเวอร์",days="วัน",st_health="พลังชีวิต",st_walk="ความเร็วเดิน",
		st_jump="การกระโดด",st_height="ความสูง",st_flyspd="ความเร็วบิน",sv_players="ผู้เล่น",
		sv_uptime="เวลาเซิร์ฟ",sv_ping="ปิง",sv_fps="FPS",sv_mem="หน่วยความจำ",
		sv_place="Place ID",grp_load="หน้าจอโหลด",preview="พรีวิว",tip6="เปลี่ยนสไตล์หน้าโหลดได้ในหน้าตั้งค่า",
		tip7="กดค้างที่ปุ่มลอยเพื่อเปิด Quick Fly",
		qf_hint="แตะไอคอนเพื่อบิน · ลากวงแหวนเพื่อปรับความเร็ว · กดค้างไป Combat",
		qf_hint3="แตะไอคอนเปิด / ปิด ESP · ลากวงแหวนเปลี่ยนสี · กดค้างไป Player",
		qf_hint4="ลากหลอด: ความเร็ว · กระโดด · แรงโน้มถ่วง · แตะเพื่อ เปิด / ปิด · กดค้างเพื่อปิด",
		tab_combat="ต่อสู้",tab_visual="วิชวล",tab_player="ผู้เล่น",tab_misc="อื่นๆ",
		tip8="กดค้างที่ปุ่มลอยซ้ำเพื่อสลับ Combat แล้ว Visual แล้ว Player",
		cb_aim="ล็อคเป้า",cb_lock="ล็อคเป้า",cb_unlock="ปลดล็อค",cb_locked="ล็อคแล้ว",cb_search="กำลังสแกน",cb_ready="พร้อม",
		cb_none="ไม่มีเป้าหมายใน FOV",cb_scan="กำลังสแกน…",
		cb_part="ส่วนของร่างกาย",cb_head="หัว",cb_torso="ลำตัว",cb_root="กลางตัว",cb_feet="เท้า",cb_random="สุ่ม",
		cb_prio="ลำดับเป้าหมาย",cb_pcross="ใกล้เป้ากลางจอ",cb_pnear="ใกล้สุด",cb_pfar="ไกลสุด",
		cb_filters="ตัวกรอง",cb_wall="เช็คกำแพง",cb_team="ไม่สนใจทีมเดียวกัน",cb_auto="เปลี่ยนเป้าเมื่อตาย",
		cb_npc="ล็อค NPC",cb_showfov="แสดงวง FOV",
		cb_fov="FOV",cb_colors="สีวง FOV",cb_cidle="สีปกติ",cb_clock="สีตอนล็อค",
		cb_players="เลือกเป้าหมาย",cb_noplayers="ไม่มีผู้เล่นอื่น",
		vz_sub="มองเห็นผู้เล่นทะลุกำแพง",vz_feat="ฟีเจอร์ ESP",vz_lines="เส้น (Tracer)",vz_box="กรอบฮิตบ็อกซ์",
		vz_hp="หลอดเลือด",vz_name="ชื่อ",vz_color="สี ESP",
		pl_mods="ปรับค่าผู้เล่น",pl_sub="ความเร็ว · กระโดด · แรงโน้มถ่วง",pl_speed="ความเร็วเดิน",pl_jump="แรงกระโดด",pl_grav="แรงโน้มถ่วง",
		pl_reset="รีเซ็ตเป็นค่าเกม",rainbow="ธีมสีรุ้ง",
		ms_sl="ชิฟท์ล็อค",ms_slbtn="ปุ่มชิฟท์ล็อค",ms_pin="ล็อคตำแหน่งปุ่ม",ms_slsize="ขนาดปุ่ม",
		ms_xh="เป้าเล็ง (Crosshair)",ms_xhon="แสดงเป้าเล็ง",ms_xhsl="แสดงตอนเปิดชิฟท์ล็อค",
		ms_style="สไตล์เป้าเล็ง",ms_shape="รูปทรง",ms_size="ขนาด",ms_thick="ความหนา",ms_gap="ช่องว่างกลาง",
		ms_op="ความโปร่งใส",ms_spin="ความเร็วหมุน",ms_color="สีและเอฟเฟกต์",ms_hue="สี",ms_rainbow="สีรุ้งวิ่ง",
		ms_dot="จุดกลาง",ms_outline="ขอบดำ",ms_glow="แสงเรือง",ms_react="ตอบสนองตอนล็อคเป้า",
		ms_util="เครื่องมือ",ms_afk="กันหลุด (Anti AFK)",ms_aex="รันสคริปต์อัตโนมัติ",
		ms_aexhint="วางบรรทัด loadstring (หรือลิงก์สคริปต์) ไว้ครั้งเดียว สคริปต์จะรันซ้ำหลัง Rejoin / ย้ายเซิร์ฟ",
		ms_nosrc="วางบรรทัด loadstring ก่อน",ms_noq="Executor ไม่รองรับ queue_on_teleport",
		ms_servers="เซิร์ฟเวอร์",ms_rejoin="เข้าใหม่",ms_small="คนน้อยสุด",ms_hop="สุ่มเซิร์ฟ",
		ms_list="รายชื่อเซิร์ฟเวอร์",ms_fewest="คนน้อย",ms_most="คนเยอะ",ms_refresh="รีเฟรช",ms_join="เข้า",
		ms_busy="กำลังค้นหา…",ms_nohttp="เชื่อมต่อ Roblox ไม่ได้ (Executor ต้องรองรับ HTTP)",
		ms_nosrv="ไม่พบเซิร์ฟเวอร์ที่เหมาะสม",ms_joining="กำลังย้ายเซิร์ฟเวอร์…",ms_listhint="กดรีเฟรชเพื่อโหลดรายชื่อเซิร์ฟเวอร์",
		qf_hint2="แตะ = ล็อค · ▶▶ = เป้าถัดไป · ลากวง = FOV · กดค้าง = Visual",
		mp_title="เพลง",mp_tracks="เพลง",mp_empty="ไม่พบไฟล์เพลง",
		mp_hint="ใส่ไฟล์ .mp3 / .ogg ไว้ที่ workspace/XyclopXR/Music",
		mp_noapi="Executor นี้เล่นไฟล์ในเครื่องไม่ได้ (ต้องมี listfiles + getcustomasset)",mp_pick="เลือกเพลง",
		tab_atmo="บรรยากาศ",at_fb="Fullbright",at_fbsub="สว่างทั้งแมพ",at_nf="No Fog",
		at_nfsub="ลบหมอกและความมัว",at_str="ความสว่าง",cb_next="ถัดไป",
		cb_hitbox="ขยายฮิตบ็อกซ์",cb_hbon="ขยายฮิตบ็อกซ์ผู้เล่นอื่น",cb_hbsize="ขนาดฮิตบ็อกซ์",cb_hbtr="ความโปร่งใสฮิตบ็อกซ์",
		cb_drop="เลิกล็อคเมื่อออกนอก FOV",cb_ign="ข้าม",
		pl_nc="ทะลุสิ่งของ (Noclip)",pl_ncsub="เดินทะลุกำแพงและวัตถุ",
		ms_af="กันเหวี่ยง (Anti Fling)",ms_afdesc="กันคนอื่นเหวี่ยงตัวคุณ",ms_afblk="บล็อกแล้ว",
		hm_online="ออนไลน์",hm_session="เล่นมา",hm_quick="สวิตช์ด่วน",hm_perf="ประสิทธิภาพ",hm_player="ผู้เล่น",hm_server="เซิร์ฟเวอร์",
		hm_fly="บิน",hm_lock="ล็อค",hm_esp="ESP",hm_light="สว่าง",hm_fog="ไม่มีหมอก",hm_nc="ทะลุ",hm_af="กันเหวี่ยง",hm_sl="ชิฟท์",hm_mp="เพลง",
		hm_paused="หยุด",hm_nofile="ไม่มีไฟล์",hm_walk="เดิน",hm_jump="กระโดด",hm_height="ความสูง",hm_vel="ความเร็ว",hm_flyspd="ความเร็วบิน",hm_grav="แรงโน้มถ่วง",
		hm_place="สถานที่",hm_job="JOB",hm_uptime="เวลาเซิร์ฟ",hm_copy="คัดลอก",hm_copied="คัดลอกแล้ว",hm_nocb="ไม่รองรับคลิปบอร์ด",
		tab_config="คอนฟิก",cfg_cap="คอนฟิก",cfg_none="ยังไม่มีโปรไฟล์",cfg_saved="บันทึกแล้ว",cfg_changes="รายการยังไม่บันทึก",
		cfg_save="บันทึก",cfg_saveas="บันทึกเป็น",cfg_reset="รีเซ็ต",cfg_sure="แน่ใจ?",cfg_undo="ย้อนกลับ",
		cfg_new="สร้างโปรไฟล์ใหม่",cfg_name="ชื่อคอนฟิก",cfg_create="สร้าง",cfg_profiles="โปรไฟล์",
		cfg_empty="ยังไม่มีคอนฟิกที่บันทึกไว้ พิมพ์ชื่อแล้วกดสร้าง",cfg_load="โหลด",cfg_auto="อัตโนมัติ",
		cfg_overwrite="เซฟ",cfg_x="ลบ",cfg_autocap="อัตโนมัติ",cfg_autoload="โหลดอัตโนมัติตอนเปิด",
		cfg_autosave="บันทึกอัตโนมัติเมื่อแก้ไข",cfg_off="ปิด",cfg_share="แชร์",cfg_code="วางโค้ดคอนฟิกที่นี่",
		cfg_export="ส่งออก",cfg_import="นำเข้า",cfg_clear="ล้าง",cfg_copied="คัดลอกโค้ดแล้ว",cfg_bad="โค้ดคอนฟิกไม่ถูกต้อง",
		cfg_imported="นำเข้าการตั้งค่าแล้ว",cfg_nocb="ไม่รองรับคลิปบอร์ด: คัดลอกโค้ดจากช่องแทน",
		cfg_tools="เครื่องมือ",cfg_reload="โหลดไฟล์ใหม่",cfg_delall="ลบทั้งหมด",cfg_store="ที่เก็บ",
		cfg_mem="ใช้หน่วยความจำเท่านั้น (ไม่มีสิทธิ์ไฟล์)",cfg_n="โปรไฟล์",cfg_savedt="บันทึก",cfg_loaded="โหลดแล้ว",cfg_deleted="ลบแล้ว",
		tip9="บันทึกการตั้งค่าไว้ในแท็บคอนฟิกแล้วโหลดกลับมาได้ทุกเมื่อ",
		tab_scripthub="สคริปต์",sh_title="Script Hub",sh_sub="ค้นหาจาก ScriptBlox.com",sh_ph="พิมพ์ชื่อเกมหรือสคริปต์…",
		sh_veronly="เฉพาะที่ยืนยันแล้ว",sh_safe="ดูได้อย่างเดียว — แสดงลิงก์เท่านั้น ไม่ดาวน์โหลดหรือรันสคริปต์",
		sh_copy="คัดลอกลิงก์",sh_copied="คัดลอกลิงก์แล้ว",sh_nocb="ไม่รองรับคลิปบอร์ด",
		sh_searching="กำลังค้นหา",sh_hint="พิมพ์ชื่อเกมหรือสคริปต์แล้วกดค้นหา",
		sh_none="ไม่พบผลลัพธ์สำหรับ",sh_results="ผลลัพธ์",sh_page="หน้า",
		sh_nohttp="เชื่อมต่อ ScriptBlox ไม่ได้ (Executor ต้องรองรับ HTTP)",sh_noparse="ได้รับข้อมูลที่ไม่คาดคิดจาก ScriptBlox",
		sh_prev="◀ ก่อนหน้า",sh_next="ถัดไป ▶",
		tab_tween="ทวีน",tw_title="Tween",tw_sub="ปักจุดจากมุมสูง แล้วเดินทางไป",
		tw_map="มุมมองแผนที่",tw_exitmap="ออกจากแผนที่",tw_go="เริ่ม",tw_stop="หยุด",tw_idle="ว่าง",tw_moving="กำลังเดินทาง",
		tw_pt="จุด",tw_mapon="มุมมองแผนที่",tw_wp="จุดหมาย",tw_add="เพิ่มตรงนี้",tw_undo="ย้อนกลับ",tw_clear="ล้าง",tw_exit="ออก",
		tw_none="ยังไม่มีจุด เปิดมุมมองแผนที่แล้วแตะเพื่อปักได้สูงสุด 10 จุด",tw_full="ครบ 10 จุดแล้ว",
		tw_style="รูปแบบ",tw_m1="เส้นตรง",tw_m2="นุ่มนวล",tw_m3="ลอยฟ้า",tw_m4="กระโดด",tw_m5="วาร์ป",
		tw_d1="วิ่งเป็นเส้นตรงด้วยความเร็วคงที่",tw_d2="เริ่มและหยุดนุ่มนวล ค่อยๆ เร่งและช้าลง",
		tw_d3="ขึ้นที่สูง บินข้ามทุกอย่าง แล้วลงที่จุดหมาย",
		tw_d4="กระโดดเป็นช่วงสั้นๆ ความเร็วกำหนดระยะกระโดด",tw_d5="วาร์ปไปที่จุดทันที",
		tw_speed="ความเร็ว",tw_pause="หยุดพักที่แต่ละจุด",tw_camh="ความสูงกล้อง",tw_loop="วนซ้ำเส้นทาง",tw_nc="ทะลุสิ่งกีดขวางระหว่างเดินทาง",
		tw_stud="สตั๊ด/วิ",tw_veh="ใช้บนยานพาหนะได้ด้วย: ทั้งคันจะเคลื่อนไปกับคุณ (ดีที่สุดเมื่อนั่งที่นั่งคนขับ)",
		tw_hint="แตะ = เพิ่มจุด  ·  ลาก = เลื่อน  ·  บีบนิ้ว / ล้อเมาส์ = ซูม",
		tw_done="จบเส้นทาง",tw_nochar="ตัวละครยังไม่พร้อม",tw_go1="ไป",tw_stopped="หยุดแล้ว",tw_dist="สตั๊ด",tw_total="เส้นทาง",
		log_new="ใหม่"},
	zh={sub="Made by Xyclop",tab_fly="飞行",tab_set="设置",fly_mode="飞行模式",on="已启用",off="已关闭",
		speed="速度",now="当前",lang="语言",theme="主题颜色",hue="自定义色相",grp_fx="声音与特效",
		sfx="音效",volume="音量",vfx="视觉特效",
		ld1="正在准备界面",ld2="正在加载音效",ld3="正在设置特效",ld4="准备就绪！",
		tip1="按 Space / E 上升 · Q / Ctrl 下降 · 或使用 ▲ ▼",
		tip2="可在设置中选择你喜欢的颜色",tip3="拖动标题栏即可移动窗口",
		t_on="飞行已开启",t_off="飞行已关闭",t_fail="未找到角色",
		tab_credit="致谢",cr_thanks="感谢使用 Xyclop Ultimate",
		grp_ui="界面",float="悬浮按钮",
		tip4="拖动右下角即可调整窗口大小",
		tip5="点击悬浮 X 按钮或按右 Shift 以隐藏 / 显示",
		tab_home="主页",tab_log="更新",welcome="欢迎回来",grp_player="玩家",
		grp_server="服务器",days="天",st_health="生命值",st_walk="行走速度",
		st_jump="跳跃",st_height="高度",st_flyspd="飞行速度",sv_players="玩家数",
		sv_uptime="运行时间",sv_ping="延迟",sv_fps="FPS",sv_mem="内存",
		sv_place="地图 ID",grp_load="加载画面",preview="预览",tip6="可在设置中更改加载画面样式",
		log_new="新"},
	ja={sub="Made by Xyclop",tab_fly="飛行",tab_set="設定",fly_mode="飛行モード",on="有効",off="無効",
		speed="速度",now="現在",lang="言語",theme="テーマカラー",hue="カスタム色相",grp_fx="サウンドとエフェクト",
		sfx="効果音",volume="音量",vfx="視覚エフェクト",
		ld1="インターフェースを準備中",ld2="サウンドを読み込み中",ld3="エフェクトを設定中",ld4="準備完了！",
		tip1="Space / E で上昇 · Q / Ctrl で下降 · ▲ ▼ ボタンも使えます",
		tip2="設定で好きな色を選べます",tip3="タイトルバーをドラッグしてウィンドウを移動",
		t_on="飛行を有効にしました",t_off="飛行を無効にしました",t_fail="キャラクターが見つかりません",
		tab_credit="クレジット",cr_thanks="Xyclop Ultimate をご利用いただきありがとうございます",
		grp_ui="インターフェース",float="フローティングボタン",
		tip4="右下の角をドラッグしてウィンドウのサイズを変更",
		tip5="フローティング X ボタンか Right Shift で表示 / 非表示",
		tab_home="ホーム",tab_log="更新",welcome="おかえりなさい",grp_player="プレイヤー",
		grp_server="サーバー",days="日",st_health="体力",st_walk="歩行速度",
		st_jump="ジャンプ",st_height="高度",st_flyspd="飛行速度",sv_players="人数",
		sv_uptime="稼働時間",sv_ping="Ping",sv_fps="FPS",sv_mem="メモリ",
		sv_place="Place ID",grp_load="ロード画面",preview="プレビュー",tip6="設定でロード画面のスタイルを変更できます",
		log_new="NEW"},
	ko={sub="Made by Xyclop",tab_fly="비행",tab_set="설정",fly_mode="비행 모드",on="활성",off="비활성",
		speed="속도",now="현재",lang="언어",theme="테마 색상",hue="사용자 지정 색조",grp_fx="사운드 및 효과",
		sfx="효과음",volume="볼륨",vfx="시각 효과",
		ld1="인터페이스 준비 중",ld2="사운드 불러오는 중",ld3="효과 설정 중",ld4="준비 완료!",
		tip1="Space / E 상승 · Q / Ctrl 하강 · ▲ ▼ 버튼도 사용 가능",
		tip2="설정에서 원하는 색상을 고르세요",tip3="제목 표시줄을 드래그해 창을 이동하세요",
		t_on="비행 켜짐",t_off="비행 꺼짐",t_fail="캐릭터를 찾을 수 없습니다",
		tab_credit="크레딧",cr_thanks="Xyclop Ultimate를 사용해 주셔서 감사합니다",
		grp_ui="인터페이스",float="플로팅 버튼",
		tip4="오른쪽 아래 모서리를 드래그해 창 크기를 조절하세요",
		tip5="플로팅 X 버튼 또는 Right Shift로 숨기기 / 보이기",
		tab_home="홈",tab_log="업데이트",welcome="다시 오신 것을 환영합니다",grp_player="플레이어",
		grp_server="서버",days="일",st_health="체력",st_walk="걷기 속도",
		st_jump="점프",st_height="높이",st_flyspd="비행 속도",sv_players="인원",
		sv_uptime="가동 시간",sv_ping="핑",sv_fps="FPS",sv_mem="메모리",
		sv_place="Place ID",grp_load="로딩 화면",preview="미리보기",tip6="설정에서 로딩 화면 스타일을 바꿀 수 있어요",
		log_new="NEW"},
	es={sub="Made by Xyclop",tab_fly="Volar",tab_set="Ajustes",fly_mode="Modo vuelo",on="Activo",off="Desactivado",
		speed="Velocidad",now="Actual",lang="Idioma",theme="Color del tema",hue="Tono personalizado",grp_fx="Sonido y efectos",
		sfx="Efectos de sonido",volume="Volumen",vfx="Efectos visuales",
		ld1="Preparando la interfaz",ld2="Cargando sonidos",ld3="Configurando efectos",ld4="¡Listo!",
		tip1="Espacio / E para subir · Q / Ctrl para bajar · o usa ▲ ▼",
		tip2="Elige tus colores en Ajustes",tip3="Arrastra la barra de título para mover la ventana",
		t_on="Vuelo activado",t_off="Vuelo desactivado",t_fail="Personaje no encontrado",
		tab_credit="Créditos",cr_thanks="Gracias por usar Xyclop Ultimate",
		grp_ui="Interfaz",float="Botón flotante",
		tip4="Arrastra la esquina inferior derecha para cambiar el tamaño",
		tip5="Toca el botón X flotante o pulsa Right Shift para ocultar / mostrar",
		tab_home="Inicio",tab_log="Novedades",welcome="Bienvenido de nuevo",grp_player="Jugador",
		grp_server="Servidor",days="días",st_health="Salud",st_walk="Vel. al andar",
		st_jump="Salto",st_height="Altura",st_flyspd="Vel. de vuelo",sv_players="Jugadores",
		sv_uptime="Tiempo activo",sv_ping="Ping",sv_fps="FPS",sv_mem="Memoria",
		sv_place="ID del lugar",grp_load="Pantalla de carga",preview="Vista previa",tip6="Cambia el estilo de la pantalla de carga en Ajustes",
		log_new="NUEVO"},
	pt={sub="Made by Xyclop",tab_fly="Voar",tab_set="Config.",fly_mode="Modo de voo",on="Ativo",off="Desativado",
		speed="Velocidade",now="Atual",lang="Idioma",theme="Cor do tema",hue="Matiz personalizada",grp_fx="Som e efeitos",
		sfx="Efeitos sonoros",volume="Volume",vfx="Efeitos visuais",
		ld1="Preparando a interface",ld2="Carregando sons",ld3="Configurando efeitos",ld4="Pronto!",
		tip1="Espaço / E para subir · Q / Ctrl para descer · ou use ▲ ▼",
		tip2="Escolha suas cores em Configurações",tip3="Arraste a barra de título para mover a janela",
		t_on="Voo ativado",t_off="Voo desativado",t_fail="Personagem não encontrado",
		tab_credit="Créditos",cr_thanks="Obrigado por usar o Xyclop Ultimate",
		grp_ui="Interface",float="Botão flutuante",
		tip4="Arraste o canto inferior direito para redimensionar",
		tip5="Toque no botão X flutuante ou pressione Right Shift para ocultar / mostrar",
		tab_home="Início",tab_log="Novidades",welcome="Bem-vindo de volta",grp_player="Jogador",
		grp_server="Servidor",days="dias",st_health="Vida",st_walk="Vel. de caminhada",
		st_jump="Pulo",st_height="Altura",st_flyspd="Vel. de voo",sv_players="Jogadores",
		sv_uptime="Tempo ativo",sv_ping="Ping",sv_fps="FPS",sv_mem="Memória",
		sv_place="ID do local",grp_load="Tela de carregamento",preview="Prévia",tip6="Mude o estilo da tela de carregamento em Configurações",
		log_new="NOVO"},
	ru={sub="Made by Xyclop",tab_fly="Полёт",tab_set="Настройки",fly_mode="Режим полёта",on="Включён",off="Выключен",
		speed="Скорость",now="Сейчас",lang="Язык",theme="Цвет темы",hue="Свой оттенок",grp_fx="Звук и эффекты",
		sfx="Звуковые эффекты",volume="Громкость",vfx="Визуальные эффекты",
		ld1="Подготовка интерфейса",ld2="Загрузка звуков",ld3="Настройка эффектов",ld4="Готово!",
		tip1="Space / E — вверх · Q / Ctrl — вниз · или кнопки ▲ ▼",
		tip2="Выберите цвета в настройках",tip3="Перетащите заголовок, чтобы переместить окно",
		t_on="Полёт включён",t_off="Полёт выключен",t_fail="Персонаж не найден",
		tab_credit="Авторы",cr_thanks="Спасибо, что используете Xyclop Ultimate",
		grp_ui="Интерфейс",float="Плавающая кнопка",
		tip4="Потяните правый нижний угол, чтобы изменить размер окна",
		tip5="Нажмите плавающую кнопку X или Right Shift, чтобы скрыть / показать",
		tab_home="Главная",tab_log="Обновления",welcome="С возвращением",grp_player="Игрок",
		grp_server="Сервер",days="дн.",st_health="Здоровье",st_walk="Скор. ходьбы",
		st_jump="Прыжок",st_height="Высота",st_flyspd="Скор. полёта",sv_players="Игроки",
		sv_uptime="Аптайм",sv_ping="Пинг",sv_fps="FPS",sv_mem="Память",
		sv_place="ID места",grp_load="Экран загрузки",preview="Просмотр",tip6="Стиль экрана загрузки меняется в настройках",
		log_new="НОВОЕ"},
	id={sub="Made by Xyclop",tab_fly="Terbang",tab_set="Pengaturan",fly_mode="Mode terbang",on="Aktif",off="Nonaktif",
		speed="Kecepatan",now="Saat ini",lang="Bahasa",theme="Warna tema",hue="Rona kustom",grp_fx="Suara & efek",
		sfx="Efek suara",volume="Volume",vfx="Efek visual",
		ld1="Menyiapkan antarmuka",ld2="Memuat suara",ld3="Menyiapkan efek",ld4="Siap!",
		tip1="Space / E untuk naik · Q / Ctrl untuk turun · atau pakai ▲ ▼",
		tip2="Pilih warna favoritmu di Pengaturan",tip3="Seret bilah judul untuk memindahkan jendela",
		t_on="Terbang diaktifkan",t_off="Terbang dinonaktifkan",t_fail="Karakter tidak ditemukan",
		tab_credit="Kredit",cr_thanks="Terima kasih telah memakai Xyclop Ultimate",
		grp_ui="Antarmuka",float="Tombol mengambang",
		tip4="Seret sudut kanan bawah untuk mengubah ukuran jendela",
		tip5="Ketuk tombol X mengambang atau tekan Right Shift untuk sembunyikan / tampilkan",
		tab_home="Beranda",tab_log="Pembaruan",welcome="Selamat datang kembali",grp_player="Pemain",
		grp_server="Server",days="hari",st_health="Nyawa",st_walk="Kec. jalan",
		st_jump="Lompat",st_height="Tinggi",st_flyspd="Kec. terbang",sv_players="Pemain",
		sv_uptime="Waktu aktif",sv_ping="Ping",sv_fps="FPS",sv_mem="Memori",
		sv_place="ID tempat",grp_load="Layar muat",preview="Pratinjau",tip6="Ubah gaya layar muat di Pengaturan",
		log_new="BARU"},
	vi={sub="Made by Xyclop",tab_fly="Bay",tab_set="Cài đặt",fly_mode="Chế độ bay",on="Đang bật",off="Đang tắt",
		speed="Tốc độ",now="Hiện tại",lang="Ngôn ngữ",theme="Màu giao diện",hue="Tùy chỉnh sắc độ",grp_fx="Âm thanh & hiệu ứng",
		sfx="Hiệu ứng âm thanh",volume="Âm lượng",vfx="Hiệu ứng hình ảnh",
		ld1="Đang chuẩn bị giao diện",ld2="Đang tải âm thanh",ld3="Đang thiết lập hiệu ứng",ld4="Sẵn sàng!",
		tip1="Space / E để bay lên · Q / Ctrl để hạ xuống · hoặc dùng ▲ ▼",
		tip2="Chọn màu yêu thích trong Cài đặt",tip3="Kéo thanh tiêu đề để di chuyển cửa sổ",
		t_on="Đã bật chế độ bay",t_off="Đã tắt chế độ bay",t_fail="Không tìm thấy nhân vật",
		tab_credit="Tác giả",cr_thanks="Cảm ơn bạn đã sử dụng Xyclop Ultimate",
		grp_ui="Giao diện",float="Nút nổi",
		tip4="Kéo góc dưới bên phải để đổi kích thước cửa sổ",
		tip5="Chạm nút X nổi hoặc nhấn Right Shift để ẩn / hiện",
		tab_home="Trang chủ",tab_log="Cập nhật",welcome="Chào mừng trở lại",grp_player="Người chơi",
		grp_server="Máy chủ",days="ngày",st_health="Máu",st_walk="Tốc độ đi",
		st_jump="Nhảy",st_height="Độ cao",st_flyspd="Tốc độ bay",sv_players="Người chơi",
		sv_uptime="Thời gian chạy",sv_ping="Ping",sv_fps="FPS",sv_mem="Bộ nhớ",
		sv_place="ID bản đồ",grp_load="Màn hình tải",preview="Xem trước",tip6="Đổi kiểu màn hình tải trong Cài đặt",
		log_new="MỚI"},
}

-------------------------------------------------- HELPERS
local function new(class,props,parent)
	local i=Instance.new(class)
	for k,v in pairs(props) do i[k]=v end
	i.Parent=parent
	return i
end
local function tween(i,t,p,s,d)
	local tw=TS:Create(i,TweenInfo.new(t,s or Enum.EasingStyle.Quad,d or Enum.EasingDirection.Out),p)
	tw:Play()
	return tw
end
local function corner(p,r) return new("UICorner",{CornerRadius=UDim.new(0,r)},p) end
local function stroke(p,c,t,tr) return new("UIStroke",{Color=c,Thickness=t,Transparency=tr,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},p) end
local function grad(p,a,b,r) return new("UIGradient",{Color=ColorSequence.new(a,b),Rotation=r or 0},p) end
local function label(props,p)
	props.BackgroundTransparency=1
	props.Font=props.Font or Enum.Font.GothamBold
	props.TextColor3=props.TextColor3 or C.Text
	props.BorderSizePixel=0
	props.TextTruncate=props.TextTruncate or Enum.TextTruncate.AtEnd
	return new("TextLabel",props,p)
end
-- text outline (starts invisible; use fade() to show)
local function tstroke(l,col,th)
	return new("UIStroke",{Color=col,Thickness=th,Transparency=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Contextual,LineJoinMode=Enum.LineJoinMode.Round},l)
end
local function fade(l,t,tt)
	tween(l,t,{TextTransparency=tt})
	local st=l:FindFirstChildOfClass("UIStroke")
	if st then tween(st,t,{Transparency=(tt>=0.99) and 1 or 0.4}) end
end
local function isPress(i) return i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch end
local function isMove(i) return i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch end
local conns={}
local function connect(sig,fn) local c=sig:Connect(fn) table.insert(conns,c) return c end

-------------------------------------------------- STATE
local alive=true
local flying=false
local speed=DEFAULT_SPEED
local lang="en"
local themeIdx=1
local minimized=false
local touchVert=0
local activeTab=1
local revealed=false
local closing=false
local uiVisible=true
local floatOn=true
local uiScale
local S={sfx=true,vfx=true,volume=80}
local loadGui,blurFx,loadConn,runLoader,loaderStyle

-- settings: kept on the Player (same session) and in a json file when the executor has writefile/readfile
local pref,savePref
do -- [S:prefs]
local HttpService=game:GetService("HttpService")
local FILE="XyclopUltimate_settings.json"
local store={}
pcall(function()
	if isfile and readfile and isfile(FILE) then
		local d=HttpService:JSONDecode(readfile(FILE))
		if type(d)=="table" then store=d end
	end
end)
local saveTok=0
function pref(k,d)
	local v=player:GetAttribute("NeonFly_"..k)
	if v==nil then v=store[k] end
	if v==nil then return d end
	return v
end
function savePref(k,v)
	pcall(function() player:SetAttribute("NeonFly_"..k,v) end)
	store[k]=v
	saveTok=saveTok+1
	local tok=saveTok
	task.delay(1,function()
		if tok~=saveTok then return end
		pcall(function()
			if writefile then writefile(FILE,HttpService:JSONEncode(store)) end
		end)
	end)
end
end -- [E:prefs]

S.sfx=pref("sfx",true)
S.vfx=pref("vfx",true)
S.volume=pref("vol",80)
floatOn=pref("float",true)
speed=math.clamp(pref("speed",DEFAULT_SPEED),MIN_SPEED,MAX_SPEED)
loaderStyle=math.clamp(math.floor(tonumber(pref("loader",1)) or 1),1,#LSTYLES)

-- Settings for the tabs below (the engines, pages and quick dials all read these tables)
S.rainbow=pref("rainbow",false)
-- every tab registers a function here that refreshes its widgets from the state tables (used after a config is applied)
S.sync={}
function S.addSync(fn) S.sync[#S.sync+1]=fn end
function S.runSync()
	for _,fn in ipairs(S.sync) do pcall(fn) end
end
-- Tween tab state (points live only for this session; the settings are saved)
S.tw={
	mode=math.clamp(math.floor(tonumber(pref("twmode",1)) or 1),1,5),
	speed=math.clamp(math.floor(tonumber(pref("twspeed",150)) or 150),20,1000),
	pause=math.clamp(math.floor(tonumber(pref("twpause",0)) or 0),0,50),
	camH=math.clamp(math.floor(tonumber(pref("twcam",300)) or 300),60,1500),
	loop=pref("twloop",false)==true,
	nc=pref("twnc",true)~=false,
	pts={},
}
S.at={fb=pref("atfb",false),nf=pref("atnf",false),str=math.clamp(math.floor(tonumber(pref("atstr",3)) or 3),1,8)}
S.pal={cb1=Color3.fromRGB(255,72,96),cb2=Color3.fromRGB(255,178,64)}
S.cb={lock=false,tgt=nil,blocked=false,dialOpen=false,fovT=0,prevLockT=0,rnd="Head",rndT=0,
	fov=math.clamp(tonumber(pref("cbfov",220)) or 220,30,600),
	part=pref("cbpart","Head"),prio=pref("cbprio","Cross"),
	wall=pref("cbwall",true),team=pref("cbteam",true),auto=pref("cbauto",true),
	npc=pref("cbnpc",false),showFov=pref("cbshow",true),drop=pref("cbdrop",true),outT=0,ign={},
	h1=math.floor(tonumber(pref("cbh1",351)) or 351)%360,h2=math.floor(tonumber(pref("cbh2",354)) or 354)%360}
if not ({Head=1,Torso=1,Root=1,Feet=1,Random=1})[S.cb.part] then S.cb.part="Head" end
if not ({Cross=1,Near=1,Far=1})[S.cb.prio] then S.cb.prio="Cross" end
for id in tostring(pref("cbign","")):gmatch("%d+") do S.cb.ign[tonumber(id)]=true end
S.hb={on=pref("hbon",false),part=pref("hbpart","Root"),
	size=math.clamp(math.floor(tonumber(pref("hbsize",8)) or 8),2,40),
	tr=math.clamp(math.floor(tonumber(pref("hbtr",70)) or 70),0,100)}
if S.hb.part~="Head" then S.hb.part="Root" end
S.vz={on=false,tOn=0,lines=pref("vzlines",true),box=pref("vzbox",true),hp=pref("vzhp",true),
	name=pref("vzname",true),hue=math.floor(tonumber(pref("vzhue",200)) or 200)%360}
S.pl={on=pref("plon",true),nc=pref("plnc",false),defS=16,defJ=50,defG=196.2,
	lo={speed=8,jump=10,grav=10},hi={speed=250,jump=300,grav=400},
	speed=math.clamp(math.floor((tonumber(pref("plspeed",16)) or 16)+0.5),8,250),
	jump=math.clamp(math.floor((tonumber(pref("pljump",50)) or 50)+0.5),10,300),
	grav=math.clamp(tonumber(pref("plgrav",196.2)) or 196.2,10,400)}
S.ms={sl=pref("mssl",false),af=pref("msaf",false),slOn=false,slLock=pref("mslock",false),slOff=1.75,
	slSize=math.clamp(math.floor(tonumber(pref("mssize",58)) or 58),36,120),
	slX=tonumber(pref("mslx",-1)) or -1,slY=tonumber(pref("msly",-1)) or -1,
	afk=pref("msafk",true),aex=pref("msaex",false),asrc=tostring(pref("msasrc",""))}
S.xh={on=pref("xhon",false),withSl=pref("xhsl",true),
	style=math.clamp(math.floor(tonumber(pref("xhstyle",1)) or 1),1,7),
	hue=math.floor(tonumber(pref("xhhue",170)) or 170)%360,rainbow=pref("xhrb",false),
	size=math.clamp(math.floor(tonumber(pref("xhsize",64)) or 64),16,200),
	thick=math.clamp(math.floor(tonumber(pref("xhthick",2)) or 2),1,8),
	gap=math.clamp(math.floor(tonumber(pref("xhgap",8)) or 8),0,60),
	op=math.clamp(math.floor(tonumber(pref("xhop",100)) or 100),20,100),
	spin=math.clamp(math.floor(tonumber(pref("xhspin",0)) or 0),0,240),
	dot=pref("xhdot",true),outline=pref("xhout",true),glow=pref("xhglow",true),react=pref("xhreact",true)}

-------------------------------------------------- THEME SYSTEM
local T={A1=THEMES[1][2],A2=THEMES[1][3]}
local themed={}
local function onTheme(fn) table.insert(themed,fn) fn() end
local function applyTheme() for _,fn in ipairs(themed) do fn() end end
local function tgrad(p,rot)
	local g=new("UIGradient",{Rotation=rot or 0},p)
	onTheme(function() g.Color=ColorSequence.new(T.A1,T.A2) end)
	return g
end
local function hueColors(h)
	return Color3.fromHSV((h%360)/360,0.85,1),Color3.fromHSV(((h+55)%360)/360,0.8,1)
end
local themeTok=0
local function setTheme(a1,a2,instant)
	themeTok=themeTok+1
	local tok=themeTok
	if instant then
		T.A1,T.A2=a1,a2
		applyTheme()
		return
	end
	local f1,f2=T.A1,T.A2
	task.spawn(function()
		local t0=os.clock()
		repeat
			local a=math.clamp((os.clock()-t0)/0.4,0,1)
			local e=a*a*(3-2*a)
			T.A1=f1:Lerp(a1,e)
			T.A2=f2:Lerp(a2,e)
			applyTheme()
			if a>=1 then break end
			RunService.RenderStepped:Wait()
		until tok~=themeTok or not alive
	end)
end

themeIdx=pref("theme",1)
if themeIdx>=1 and THEMES[themeIdx] then
	T.A1,T.A2=THEMES[themeIdx][2],THEMES[themeIdx][3]
else
	themeIdx=0
	T.A1,T.A2=hueColors(pref("hue",190))
end

-------------------------------------------------- LANGUAGE SYSTEM
local langFns,boundLbls={},{}
local function tr(k)
	local t=L[lang]
	return (t and t[k]) or L.en[k] or k
end
local function onLang(fn) table.insert(langFns,fn) fn() end
local function bindText(lbl,k)
	table.insert(boundLbls,lbl)
	onLang(function() lbl.Text=tr(k) end)
	return lbl
end
local function applyLang(pulse)
	for _,fn in ipairs(langFns) do fn() end
	if pulse then
		for _,l in ipairs(boundLbls) do
			l.TextTransparency=1
			tween(l,0.3,{TextTransparency=0})
		end
	end
end

lang=pref("lang",nil)
if not lang then
	local ok,loc=pcall(function() return LocService.RobloxLocaleId end)
	local code="en"
	if ok and type(loc)=="string" then code=loc:lower():sub(1,2) end
	lang="en"
	for _,lg in ipairs(LANGS) do
		if lg.code==code then lang=lg.code end
	end
end

-------------------------------------------------- ROOT GUI + SOUNDS
local gui=new("ScreenGui",{Name="NeonFlyGui",ResetOnSpawn=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,IgnoreGuiInset=true,DisplayOrder=100},playerGui)

local sounds={}
for name,id in pairs(SFX_IDS) do
	sounds[name]=new("Sound",{Name=name,SoundId=id,Volume=0.5},gui)
end
local lastSfx={}
local function sfx(name,vol,pitch)
	if not S.sfx or not alive then return end
	local tpl=sounds[name]
	if not tpl then return end
	local now=os.clock()
	if lastSfx[name] and now-lastSfx[name]<0.04 then return end
	lastSfx[name]=now
	local s=tpl:Clone()
	s.Volume=(vol or 0.5)*(S.volume/100)
	s.PlaybackSpeed=pitch or 1
	s.Parent=gui
	s:Play()
	Debris:AddItem(s,4)
end

-- screen-edge energy glow (shows while flying fast)
local rim={}
local function rimEdge(pos,size,rot)
	local f=new("Frame",{Position=pos,Size=size,BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0,Visible=false,ZIndex=1},gui)
	local g=new("UIGradient",{Rotation=rot,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0.4),NumberSequenceKeypoint.new(1,1)})},f)
	onTheme(function() g.Color=ColorSequence.new(T.A1,T.A2) end)
	table.insert(rim,f)
end
rimEdge(UDim2.fromScale(0,0),UDim2.new(1,0,0.22,0),90)
rimEdge(UDim2.fromScale(0,0.78),UDim2.new(1,0,0.22,0),270)
rimEdge(UDim2.fromScale(0,0),UDim2.new(0.12,0,1,0),0)
rimEdge(UDim2.fromScale(0.88,0),UDim2.new(0.12,0,1,0),180)

-------------------------------------------------- UI FACTORIES
local function makeSwitch(parent,pos,init)
	local sw=new("Frame",{Size=UDim2.fromOffset(52,28),AnchorPoint=Vector2.new(1,0.5),Position=pos,BackgroundColor3=C.Off,BorderSizePixel=0},parent)
	corner(sw,999)
	local fillF=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},sw)
	corner(fillF,999) tgrad(fillF,0)
	local knob=new("Frame",{Size=UDim2.fromOffset(22,22),AnchorPoint=Vector2.new(0,0.5),Position=UDim2.new(0,3,0.5,0),BackgroundColor3=C.White,BorderSizePixel=0},sw)
	corner(knob,999)
	local obj={}
	function obj.set(on,instant)
		local tp=on and 0 or 1
		local kp=on and UDim2.new(1,-25,0.5,0) or UDim2.new(0,3,0.5,0)
		if instant then
			fillF.BackgroundTransparency=tp
			knob.Position=kp
		else
			tween(fillF,0.2,{BackgroundTransparency=tp})
			tween(knob,0.25,{Position=kp},Enum.EasingStyle.Back)
		end
	end
	obj.set(init,true)
	return obj
end

local function makeSlider(o)
	local track=new("Frame",{Position=UDim2.fromOffset(o.x,o.y),Size=UDim2.fromOffset(o.width,6),AnchorPoint=Vector2.new(0,0.5),BackgroundColor3=C.White,BackgroundTransparency=0.88,BorderSizePixel=0},o.parent)
	corner(track,999)
	local fill
	if o.rainbow then
		track.BackgroundTransparency=0
		local keys={}
		for n=0,6 do
			table.insert(keys,ColorSequenceKeypoint.new(n/6,Color3.fromHSV(n/6,0.85,1)))
		end
		new("UIGradient",{Color=ColorSequence.new(keys)},track)
	else
		fill=new("Frame",{Size=UDim2.fromScale(0,1),BackgroundColor3=C.White,BorderSizePixel=0},track)
		corner(fill,999) tgrad(fill,0)
	end
	local knob=new("Frame",{Size=UDim2.fromOffset(18,18),AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0,0.5),BackgroundColor3=C.White,BorderSizePixel=0},track)
	corner(knob,999)
	local ks=stroke(knob,C.White,2,0)
	onTheme(function() ks.Color=T.A1 end)
	local hit=new("TextButton",{Position=UDim2.fromOffset(o.x-10,o.y-17),Size=UDim2.fromOffset(o.width+20,34),BackgroundTransparency=1,Text="",AutoButtonColor=false},o.parent)

	local value=nil
	local function setValue(v,silent)
		v=math.clamp(math.floor(v+0.5),o.min,o.max)
		local a=(v-o.min)/(o.max-o.min)
		if fill then fill.Size=UDim2.fromScale(a,1) end
		knob.Position=UDim2.fromScale(a,0.5)
		local changed=(v~=value)
		value=v
		if changed and not silent and o.onChange then o.onChange(v,a) end
	end
	local sliding=false
	local function slideTo(x)
		local a=math.clamp((x-track.AbsolutePosition.X)/math.max(track.AbsoluteSize.X,1),0,1)
		setValue(o.min+a*(o.max-o.min))
	end
	setValue(o.value,true)
	hit.InputBegan:Connect(function(i)
		if isPress(i) then
			sliding=true
			if o.scroller then o.scroller.ScrollingEnabled=false end
			slideTo(i.Position.X)
			tween(knob,0.12,{Size=UDim2.fromOffset(22,22)})
		end
	end)
	connect(UIS.InputChanged,function(i)
		if sliding and isMove(i) then slideTo(i.Position.X) end
	end)
	connect(UIS.InputEnded,function(i)
		if sliding and isPress(i) then
			sliding=false
			if o.scroller then o.scroller.ScrollingEnabled=true end
			tween(knob,0.12,{Size=UDim2.fromOffset(18,18)})
		end
	end)
	return {set=setValue}
end

local function card(parent,h,y,order)
	local f=new("Frame",{Size=UDim2.fromOffset(W-24,h),BackgroundColor3=C.White,BackgroundTransparency=0.95,BorderSizePixel=0,LayoutOrder=order or 0},parent)
	if y then f.Position=UDim2.fromOffset(12,y) end
	corner(f,12) stroke(f,C.White,1,0.92)
	return f
end

-- ripple (aware of the window's UI scale)
local function ripple(btn,i)
	local sc=(uiScale and uiScale.Scale) or 1
	local lw=btn.AbsoluteSize.X/sc
	local lh=btn.AbsoluteSize.Y/sc
	local rx=math.clamp((i.Position.X-btn.AbsolutePosition.X)/sc,0,lw)
	local r=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(rx,lh/2),Size=UDim2.fromOffset(0,0),BackgroundColor3=C.White,BackgroundTransparency=0.78,BorderSizePixel=0,ZIndex=3},btn)
	corner(r,999)
	local d=lw*1.6+20
	tween(r,0.55,{Size=UDim2.fromOffset(d,d),BackgroundTransparency=1})
	Debris:AddItem(r,0.6)
end

-- palette gradient: fixed colors when pal is given, otherwise follows the theme
local function pg(p,rot,pal)
	if pal then
		return new("UIGradient",{Color=ColorSequence.new(pal.a1,pal.a2),Rotation=rot or 0},p)
	end
	return tgrad(p,rot)
end

-- Stylized "X" mark (parent must be square).
-- mode "ink"  = dark X for gradient badges, "neon" = gradient X with white slashes
local function makeXMark(parent,mode,pal)
	local holder=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0},parent)
	local parts={}
	local function bar(len,th,cx,cy,rot,themedBar)
		local f=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(cx,cy),Size=UDim2.fromScale(len,th),Rotation=rot,BackgroundColor3=(mode=="ink") and C.Ink or C.White,BorderSizePixel=0},holder)
		new("UICorner",{CornerRadius=UDim.new(0.5,0)},f)
		if mode=="neon" and themedBar then pg(f,0,pal) end
		table.insert(parts,{f=f,size=f.Size})
		return f
	end
	bar(1.0,0.17,0.5,0.5,45,true)
	bar(0.36,0.17,0.712,0.288,-45,false)
	bar(0.36,0.17,0.288,0.712,-45,false)
	return holder,parts
end

-- Letter-by-letter text row (for animated title reveals)
local function makeLetters(parent,text,size,font,y,gap,colorFn,width,strokeCol,fixed)
	local holder=new("Frame",{AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,y),Size=UDim2.fromOffset(width,size+10),BackgroundTransparency=1,BorderSizePixel=0},parent)
	new("UIListLayout",{FillDirection=Enum.FillDirection.Horizontal,HorizontalAlignment=Enum.HorizontalAlignment.Center,VerticalAlignment=Enum.VerticalAlignment.Center,Padding=UDim.new(0,gap),SortOrder=Enum.SortOrder.LayoutOrder},holder)
	local list={}
	local n=#text
	for i=1,n do
		local ch=text:sub(i,i)
		local ok,ts=pcall(function() return TextService:GetTextSize(ch,size,font,Vector2.new(1000,1000)) end)
		local w=(ok and ts.X or size*0.7)+2
		local cell=new("Frame",{LayoutOrder=i,Size=UDim2.fromOffset(w,size+10),BackgroundTransparency=1,BorderSizePixel=0},holder)
		local l=label({Size=UDim2.fromScale(1,1),Position=UDim2.fromOffset(0,16),Text=ch,TextSize=size,Font=font,TextTransparency=1,TextTruncate=Enum.TextTruncate.None},cell)
		if strokeCol then tstroke(l,strokeCol,math.max(1.5,size/14)) end
		if fixed then
			l.TextColor3=colorFn(i,n)
		else
			onTheme(function() l.TextColor3=colorFn(i,n) end)
		end
		table.insert(list,l)
	end
	return list
end

local function shimmerLetters(list,colorFn,flash)
	local n=#list
	for i,l in ipairs(list) do
		task.delay((i-1)*0.05,function()
			if not alive or not l.Parent then return end
			tween(l,0.14,{TextColor3=flash or C.White})
			task.delay(0.16,function()
				if alive and l.Parent then tween(l,0.4,{TextColor3=colorFn(i,n)}) end
			end)
		end)
	end
end

local function shockwave(parent,pos,s0,s1,thick,dur,delay,pal,t0)
	task.delay(delay or 0,function()
		if not alive or not parent.Parent then return end
		local r=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=pos,Size=UDim2.fromOffset(s0,s0),BackgroundTransparency=1,BorderSizePixel=0},parent)
		corner(r,999)
		local s=stroke(r,pal and pal.a1 or T.A1,thick,t0 or 0.05)
		tween(r,dur,{Size=UDim2.fromOffset(s1,s1)},Enum.EasingStyle.Quint)
		tween(s,dur,{Transparency=1})
		Debris:AddItem(r,dur+0.1)
	end)
end

local function burst(parent,pos,count,pal,dist)
	local rnd=Random.new()
	for n=1,count do
		local a=math.rad((n-1)*360/count+rnd:NextNumber(-8,8))
		local sz=rnd:NextInteger(3,7)
		local p=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=pos,Size=UDim2.fromOffset(sz,sz),BackgroundColor3=(n%2==0) and pal.a1 or pal.a2,BorderSizePixel=0,ZIndex=40},parent)
		corner(p,999)
		local d=dist*rnd:NextNumber(0.55,1.1)
		tween(p,0.9,{Position=pos+UDim2.fromOffset(math.sin(a)*d,-math.cos(a)*d),BackgroundTransparency=1},Enum.EasingStyle.Quint)
		Debris:AddItem(p,1)
	end
end

-- Animated emblem: glow + spinning arcs + orbiting dots + X mark.
-- pal = fixed palette (loader). nil = follows the theme.
local function makeEmblem(parent,D,pos,pal)
	local E={tok=0}
	local thick=math.max(1.5,D/70)
	local root=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=pos,Size=UDim2.fromOffset(D+8,D+8),BackgroundTransparency=1,BorderSizePixel=0},parent)
	E.root=root

	local function glow(d)
		local g=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(d,d),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},root)
		corner(g,999) pg(g,45,pal)
		return g
	end
	E.glow1=glow(D*0.74)
	E.glow2=glow(D*0.52)

	if pal then
		E.plate=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(D*0.58,D*0.58),BackgroundColor3=pal.deep,BackgroundTransparency=1,BorderSizePixel=0},root)
		corner(E.plate,999)
		E.plateStroke=stroke(E.plate,C.White,2,1)
	end

	local function ring(d,th,trans,arc)
		local r=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(0,0),BackgroundTransparency=1,BorderSizePixel=0},root)
		corner(r,999)
		local s=stroke(r,C.White,th,trans)
		local g
		if arc then
			g=new("UIGradient",{Transparency=arc},s)
			if pal then
				g.Color=ColorSequence.new(pal.a1,pal.a2)
			else
				onTheme(function() g.Color=ColorSequence.new(T.A1,T.A2) end)
			end
		end
		return {f=r,s=s,g=g,d=d}
	end
	E.r1=ring(D,thick,0,NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(0.4,1),NumberSequenceKeypoint.new(1,1)}))
	E.r2=ring(D*0.8,thick*0.75,0,NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(0.6,1),NumberSequenceKeypoint.new(1,1)}))
	E.r3=ring(D*0.6,math.max(1,thick*0.5),0.82,nil)

	local function orbit(d,count,dsz)
		local o=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(d,d),BackgroundTransparency=1,BorderSizePixel=0},root)
		local dots={}
		for k=0,count-1 do
			local a=math.rad(k*360/count)
			local dt=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5+0.5*math.sin(a),0.5-0.5*math.cos(a)),Size=UDim2.fromOffset(dsz,dsz),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},o)
			corner(dt,999) pg(dt,45,pal)
			table.insert(dots,dt)
		end
		return o,dots
	end
	local o1,d1=orbit(D,3,math.max(4,D/28))
	local o2,d2=orbit(D*0.8,2,math.max(3,D/40))
	E.orb1,E.orb2=o1,o2
	E.dots={}
	for _,x in ipairs(d1) do table.insert(E.dots,x) end
	for _,x in ipairs(d2) do table.insert(E.dots,x) end

	local xd=D*0.44
	local xh=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(xd,xd),BackgroundTransparency=1,BorderSizePixel=0},root)
	local _,xparts=makeXMark(xh,"neon",pal)
	E.xh,E.xparts=xh,xparts

	function E.update(t)
		E.r1.g.Rotation=(t*230)%360
		E.r2.g.Rotation=(-t*170)%360
		E.orb1.Rotation=(-t*70)%360
		E.orb2.Rotation=(t*110)%360
		local p=math.sin(t*2.4)
		local g1=D*0.74*(1+0.04*p)
		local g2=D*0.52*(1-0.05*p)
		E.glow1.Size=UDim2.fromOffset(g1,g1)
		E.glow2.Size=UDim2.fromOffset(g2,g2)
		local s=xd*(1+0.025*p)
		E.xh.Size=UDim2.fromOffset(s,s)
	end

	function E.reset()
		E.tok=E.tok+1
		for _,r in ipairs({E.r1,E.r2,E.r3}) do r.f.Size=UDim2.fromOffset(0,0) end
		for _,p in ipairs(E.xparts) do p.f.Size=UDim2.fromScale(0,p.size.Y.Scale) end
		E.xh.Rotation=-90
		E.glow1.BackgroundTransparency=1
		E.glow2.BackgroundTransparency=1
		if E.plate then
			E.plate.BackgroundTransparency=1
			E.plateStroke.Transparency=1
		end
		for _,d in ipairs(E.dots) do d.BackgroundTransparency=1 end
	end

	function E.intro()
		local tok=E.tok
		local function live() return alive and tok==E.tok and root.Parent~=nil end
		for i,r in ipairs({E.r1,E.r2,E.r3}) do
			task.delay((i-1)*0.1,function()
				if live() then tween(r.f,0.9,{Size=UDim2.fromOffset(r.d,r.d)},Enum.EasingStyle.Back) end
			end)
		end
		task.delay(0.3,function()
			if not live() then return end
			for i,p in ipairs(E.xparts) do
				task.delay((i-1)*0.07,function()
					if live() then tween(p.f,0.5,{Size=p.size},Enum.EasingStyle.Back) end
				end)
			end
			tween(E.xh,0.8,{Rotation=0},Enum.EasingStyle.Back)
			tween(E.glow1,0.7,{BackgroundTransparency=pal and 0.86 or 0.9})
			tween(E.glow2,0.7,{BackgroundTransparency=pal and 0.74 or 0.8})
			if E.plate then
				tween(E.plate,0.7,{BackgroundTransparency=0.45})
				tween(E.plateStroke,0.7,{Transparency=0.55})
			end
			for _,d in ipairs(E.dots) do tween(d,0.5,{BackgroundTransparency=0}) end
		end)
	end

	E.reset()
	return E
end

-------------------------------------------------- WINDOW
local function screenSize()
	local s=gui.AbsoluteSize
	if s.X<50 or s.Y<50 then
		local cam=workspace.CurrentCamera
		s=cam and cam.ViewportSize or Vector2.new(1280,720)
	end
	return s
end
local sz0=screenSize()

local startScale=pref("scale",nil)
if type(startScale)~="number" then
	startScale=math.min(1,(sz0.Y-24)/H_OPEN,(sz0.X-16)/W)
end
startScale=math.clamp(startScale,MIN_SCALE,MAX_SCALE)

-- anchor = invisible point that holds the window position (moved by dragging)
local anchor=new("Frame",{
	Name="WindowAnchor",Size=UDim2.fromOffset(0,0),
	Position=UDim2.fromOffset(math.max(0,math.floor((sz0.X-W*startScale)/2)),math.floor(sz0.Y*0.12)),
	BackgroundTransparency=1,BorderSizePixel=0,Visible=false,ZIndex=5},gui)
-- main = frame + border + background (UIScale lives here)
local main=new("Frame",{
	Name="Window",Size=UDim2.fromOffset(W,0),Position=UDim2.fromOffset(0,0),
	BackgroundColor3=C.White,BackgroundTransparency=0.04,BorderSizePixel=0,Active=true},anchor)
uiScale=new("UIScale",{Scale=startScale},main)
corner(main,18)
grad(main,Color3.fromRGB(26,28,48),Color3.fromRGB(10,11,19),90)
local mainStroke=stroke(main,C.White,1.5,0.35)
local strokeGrad=new("UIGradient",{},mainStroke)
onTheme(function()
	strokeGrad.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,T.A1),ColorSequenceKeypoint.new(0.5,T.A2),ColorSequenceKeypoint.new(1,T.A1)})
end)
-- win = rounded clipping layer: everything inside is cut to the rounded corners (fixes the bottom edge)
local win=new("CanvasGroup",{Name="Clip",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,Active=true},main)
corner(win,18)

-- soft theme aura at the top
local aura=new("Frame",{Size=UDim2.new(1,0,0,90),BackgroundColor3=C.White,BorderSizePixel=0,ZIndex=1},win)
corner(aura,18)
local auraG=tgrad(aura,90)
auraG.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0.8),NumberSequenceKeypoint.new(1,1)})

-- floating sparkles in the window background
local bgFx=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=1},win)
for n=1,7 do
	task.spawn(function()
		local rnd=Random.new(n*31+7)
		local sz=rnd:NextInteger(2,5)
		local d=new("Frame",{Size=UDim2.fromOffset(sz,sz),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},bgFx)
		corner(d,999) tgrad(d,0)
		task.wait(rnd:NextNumber(0,3))
		while alive and d.Parent do
			local x=rnd:NextNumber(0.05,0.95)
			local dur=rnd:NextNumber(5,9)
			d.Position=UDim2.fromScale(x,1.02)
			d.BackgroundTransparency=1
			tween(d,dur,{Position=UDim2.fromScale(x+rnd:NextNumber(-0.06,0.06),-0.02)},Enum.EasingStyle.Linear)
			tween(d,dur*0.25,{BackgroundTransparency=rnd:NextNumber(0.55,0.8)})
			task.wait(dur*0.75)
			tween(d,dur*0.25,{BackgroundTransparency=1})
			task.wait(dur*0.25)
		end
	end)
end

-- title bar
local titleBar=new("Frame",{Size=UDim2.new(1,0,0,H_MIN),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=2},win)
local dragArea=new("Frame",{Size=UDim2.new(1,-84,1,0),BackgroundTransparency=1,BorderSizePixel=0,Active=true},titleBar)
local logo=new("TextButton",{Size=UDim2.fromOffset(28,28),Position=UDim2.new(0,12,0.5,0),AnchorPoint=Vector2.new(0,0.5),BackgroundColor3=C.White,BorderSizePixel=0,Text="",AutoButtonColor=false},titleBar)
corner(logo,999) tgrad(logo,45)
makeXMark(logo,"ink")
logo.Activated:Connect(function()
	if S.eggGo then S.eggGo() end
end)
local title=label({Position=UDim2.fromOffset(48,5),Size=UDim2.fromOffset(210,18),Text="Xyclop Ultimate",TextSize=15,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Left},titleBar)
tgrad(title,0)
bindText(label({Position=UDim2.fromOffset(48,23),Size=UDim2.fromOffset(170,14),Text="",TextSize=10,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},titleBar),"sub")

local function iconBtn(x)
	local b=new("TextButton",{Size=UDim2.fromOffset(26,26),AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,x,0.5,0),BackgroundColor3=C.White,BackgroundTransparency=0.92,Text="",AutoButtonColor=false,BorderSizePixel=0},titleBar)
	corner(b,8)
	return b
end
local function bar(p,w,h,rot)
	local f=new("Frame",{Size=UDim2.fromOffset(w,h),AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Rotation=rot or 0,BackgroundColor3=C.Text,BorderSizePixel=0},p)
	corner(f,2)
	return f
end
local function hover(b,col,trn)
	b.MouseEnter:Connect(function()
		tween(b,0.15,{BackgroundColor3=col,BackgroundTransparency=trn})
		if UIS.MouseEnabled then sfx("tick",0.1,1.8) end
	end)
	b.MouseLeave:Connect(function() tween(b,0.15,{BackgroundColor3=C.White,BackgroundTransparency=0.92}) end)
end
local minBtn=iconBtn(-44)
bar(minBtn,10,2)
local plusBar=bar(minBtn,10,2,90) plusBar.BackgroundTransparency=1
hover(minBtn,C.White,0.8)
local closeBtn=iconBtn(-12)
bar(closeBtn,12,2,45) bar(closeBtn,12,2,-45)
hover(closeBtn,C.Danger,0.15)

local divider=new("Frame",{Position=UDim2.fromOffset(0,H_MIN),Size=UDim2.new(1,0,0,1),BackgroundColor3=C.White,BackgroundTransparency=0.9,BorderSizePixel=0,ZIndex=2},win)

-- toast  (block-scoped: only `toast` is needed outside)
local toast
do -- [S:toast]
local TOAST_Y=H_OPEN-TAB_H-8
local toastF=new("Frame",{AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,0,TOAST_Y+30),Size=UDim2.fromOffset(250,30),BackgroundColor3=C.Ink,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=20},win)
corner(toastF,15)
local toastStroke=stroke(toastF,C.White,1.2,1)
onTheme(function() toastStroke.Color=T.A1 end)
local toastLbl=label({Size=UDim2.fromScale(1,1),Text="",TextSize=12,TextTransparency=1},toastF)
local toastTok=0
function toast(text)
	toastTok=toastTok+1
	local tok=toastTok
	toastLbl.Text=text
	toastF.Position=UDim2.new(0.5,0,0,TOAST_Y+14)
	tween(toastF,0.35,{Position=UDim2.new(0.5,0,0,TOAST_Y),BackgroundTransparency=0.05},Enum.EasingStyle.Back)
	tween(toastLbl,0.2,{TextTransparency=0})
	tween(toastStroke,0.2,{Transparency=0.4})
	task.delay(1.9,function()
		if tok~=toastTok or not alive then return end
		tween(toastF,0.3,{Position=UDim2.new(0.5,0,0,TOAST_Y+14),BackgroundTransparency=1})
		tween(toastLbl,0.25,{TextTransparency=1})
		tween(toastStroke,0.25,{Transparency=1})
	end)
end
end -- [E:toast]

-------------------------------------------------- FLOATING BUTTON + QUICK DIALS (Fly / Combat / Visual) + SHOW/HIDE
-- (block-scoped: only fb, fbScale, fbGrad, fbDot and setFloat are needed outside)
local fb,fbScale,fbGrad,fbDot,setFloat
do -- [S:float]
fb=new("Frame",{
	Name="FloatButton",AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(52,52),
	Position=UDim2.fromOffset(math.max(40,sz0.X-46),math.floor(sz0.Y*0.4)),
	BackgroundColor3=C.White,BorderSizePixel=0,Visible=false,ZIndex=60},gui)
fbScale=new("UIScale",{Scale=0},fb)
corner(fb,26)
grad(fb,Color3.fromRGB(32,35,60),Color3.fromRGB(12,13,22),90)
local fbStroke=stroke(fb,C.White,2.2,0.05)
fbGrad=new("UIGradient",{},fbStroke)
onTheme(function()
	fbGrad.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,T.A1),ColorSequenceKeypoint.new(0.5,T.A2),ColorSequenceKeypoint.new(1,T.A1)})
end)
local fbX=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(26,26),BackgroundTransparency=1,BorderSizePixel=0},fb)
makeXMark(fbX,"neon")
fbDot=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(1,-6,0,6),Size=UDim2.fromOffset(12,12),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=3},fb)
corner(fbDot,999) tgrad(fbDot,45)
local fbBtn=new("TextButton",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Text="",AutoButtonColor=false,ZIndex=4},fb)

------------------------------------------------ QUICK DIALS: shared state
-- Hold the button to cycle:   closed -> FLY -> COMBAT -> VISUAL -> PLAYER -> closed
-- Each dial is a table Q.D[m] = {root,scale,gapDir,gapHalf,frame,open,close,tap,ring,getF}
--   FLY    (m=1): segmented bar ring            -> speed        (theme colors)
--   COMBAT (m=2): scope bezel + lock brackets    -> FOV radius   (crimson / amber)
--   VISUAL (m=3): rainbow bead ring              -> ESP color    (hue wheel)
--   PLAYER (m=4): three liquid tubes             -> speed / jump / gravity
-- Angles are degrees measured from the top, clockwise.
local Q={mode=0,open=false,tok=0,hTok=0,hs=0,charging=false,shown=false,cl={},cn=-1,
	rg=false,grab=false,lastF=0,D={}}
local HOLD,NC=0.38,28
local function backE(x) -- easeOutBack
	x=x-1
	return 1+2.70158*x*x*x+1.70158*x*x
end
local function restScale() return Q.open and 1.14 or 1 end

-- keeps the button (and the whole dial around it) on screen
function Q.clampFb(x,y)
	local s=screenSize()
	if Q.open then
		return math.clamp(x,math.min(122,s.X/2),math.max(s.X-122,s.X/2)),
			math.clamp(y,math.min(104,s.Y/2),math.max(s.Y-150,s.Y/2))
	end
	return math.clamp(x,26,math.max(26,s.X-26)),math.clamp(y,26,math.max(26,s.Y-26))
end

-- palette of a mode (used for shockwaves, particles, charge ring)
function Q.pal(m)
	if m==2 then
		local a,b=S.pal.cb1,S.pal.cb2
		if S.cbCols then a,b=S.cbCols() end
		return {a1=a,a2=b}
	end
	if m==4 then return {a1=Color3.fromRGB(90,200,255),a2=Color3.fromRGB(120,255,150)} end
	if m==3 then
		local h=S.vz.hue
		return {a1=Color3.fromHSV(h/360,0.8,1),a2=Color3.fromHSV(((h+60)%360)/360,0.8,1)}
	end
	return {a1=T.A1,a2=T.A2}
end

------------------------------------------------ shared: charge ring, hint, ring input, mode switching
do -- [dial-shared]
-- chg = charge ring + shockwaves + particles + hint (always centered on the button)
local chg=new("Frame",{Name="QuickCharge",AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(120,120),Position=fb.Position,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=59},gui)
Q.chg=chg

local chgDots,chgG={},{}
for k=1,NC do
	local rot=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(2,2),Rotation=(k-1)/NC*360,BackgroundTransparency=1,BorderSizePixel=0},chg)
	local d=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-40),Size=UDim2.fromOffset(4,4),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},rot)
	corner(d,999)
	chgG[k]=new("UIGradient",{Color=ColorSequence.new(T.A1,T.A2),Rotation=45},d)
	chgDots[k]=d
end
local chgGlow=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(60,60),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=0},chg)
corner(chgGlow,999)
local chgGlowG=new("UIGradient",{Color=ColorSequence.new(T.A1,T.A2),Rotation=45},chgGlow)

-- the charge ring is tinted with the palette of the dial that is about to open
function Q.setChgPal(m)
	if m==0 then
		for k=1,NC do chgG[k].Color=ColorSequence.new(C.Text,C.Muted) end
		chgGlowG.Color=ColorSequence.new(C.Text,C.Muted)
	elseif m==3 then
		for k=1,NC do
			local c=Color3.fromHSV((k-1)/NC,0.85,1)
			chgG[k].Color=ColorSequence.new(c,c)
		end
		local h=S.vz.hue/360
		chgGlowG.Color=ColorSequence.new(Color3.fromHSV(h,0.8,1),Color3.fromHSV((h+0.15)%1,0.8,1))
	elseif m==4 then
		local cc={Color3.fromRGB(90,200,255),Color3.fromRGB(120,255,150),Color3.fromRGB(190,130,255)}
		for k=1,NC do
			local c=cc[k%3+1]
			chgG[k].Color=ColorSequence.new(c,c)
		end
		chgGlowG.Color=ColorSequence.new(cc[1],cc[3])
	else
		local p=Q.pal(m)
		for k=1,NC do chgG[k].Color=ColorSequence.new(p.a1,p.a2) end
		chgGlowG.Color=ColorSequence.new(p.a1,p.a2)
	end
end

-- hint pill under the dial
local hint=new("Frame",{AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0.5,106),Size=UDim2.fromOffset(240,34),BackgroundColor3=C.Ink,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=7},chg)
corner(hint,12)
local hintS=stroke(hint,C.White,1.2,1)
onTheme(function() hintS.Color=T.A1 end)
local hintL=label({Position=UDim2.fromOffset(8,0),Size=UDim2.new(1,-16,1,0),Text="",TextSize=10,Font=Enum.Font.GothamBold,TextTransparency=1,TextWrapped=true,TextTruncate=Enum.TextTruncate.None,ZIndex=8},hint)
function Q.showHint(key)
	hintL.Text=tr(key)
	tween(hint,0.3,{BackgroundTransparency=0.12})
	tween(hintS,0.3,{Transparency=0.35})
	tween(hintL,0.3,{TextTransparency=0})
end
function Q.hideHint()
	tween(hint,0.25,{BackgroundTransparency=1})
	tween(hintS,0.25,{Transparency=1})
	tween(hintL,0.25,{TextTransparency=1})
end

-- charge ring (fills while you hold the button) -------------------------
function Q.chargeStart()
	Q.charging=true
	Q.shown=false
	Q.hs=os.clock()
	Q.cn=-1
	for k=1,NC do Q.cl[k]=false end
	Q.setChgPal((Q.mode+1)%5)
end
function Q.chargeUpdate()
	local el=os.clock()-Q.hs
	if el<0.12 then return end -- quick taps never show the ring
	if not Q.shown then
		Q.shown=true
		for _,d in ipairs(chgDots) do
			d.Position=UDim2.new(0.5,0,0.5,-40)
			tween(d,0.2,{Size=UDim2.fromOffset(4,4),BackgroundTransparency=0.72})
		end
	end
	local p=math.clamp((el-0.12)/(HOLD-0.12),0,1)
	local n=math.floor(p*NC)
	for k=1,NC do
		local on=(k<=n)
		if on~=Q.cl[k] then
			Q.cl[k]=on
			if on then
				tween(chgDots[k],0.18,{Size=UDim2.fromOffset(7,7),BackgroundTransparency=0},Enum.EasingStyle.Back)
			end
		end
	end
	if n~=Q.cn then
		Q.cn=n
		if n>0 and n%4==0 then sfx("tick",0.18,0.8+p*1.3) end
	end
	chgGlow.BackgroundTransparency=1-0.45*p
	local gs=60+34*p
	chgGlow.Size=UDim2.fromOffset(gs,gs)
end
function Q.chargeCancel()
	if not Q.charging then return end
	Q.charging=false
	if not Q.shown then return end
	Q.shown=false
	for k,d in ipairs(chgDots) do
		Q.cl[k]=false
		tween(d,0.2,{Size=UDim2.fromOffset(4,4),BackgroundTransparency=1})
	end
	tween(chgGlow,0.25,{BackgroundTransparency=1})
end
function Q.chargeSnap() -- the ring is complete: the dots fly outward and become the next dial
	Q.charging=false
	Q.shown=false
	for k,d in ipairs(chgDots) do
		Q.cl[k]=false
		tween(d,0.45,{Position=UDim2.new(0.5,0,0.5,-76),BackgroundTransparency=1,Size=UDim2.fromOffset(2,2)},Enum.EasingStyle.Quint)
	end
	tween(chgGlow,0.4,{BackgroundTransparency=1})
	sfx("ping",0.3,1.7)
end

-- ring input -----------------------------------------------------------------
local lastQT=0
function Q.tickSfx(f)
	local now=os.clock()
	if now-lastQT>0.05 then
		lastQT=now
		sfx("tick",0.2,0.8+f*1.2)
	end
end
-- v = vector from the dial center (screen pixels). Converts the angle to 0..1 for the active dial.
function Q.ringTo(v)
	local d=Q.D[Q.mode]
	if not d or v.Magnitude<6 then return end
	if d.touched then d.touched() end
	-- dials with several concentric tracks: a pressed zone fixes the track, hold + slide picks it by distance
	local tube=Q.rgTube
	if not tube and d.tubeAt then tube=d.tubeAt(v.Magnitude) end
	if tube~=Q.lastTube then
		Q.lastTube=tube
		Q.lastF=d.getF(tube)
	end
	local a=math.deg(math.atan2(v.X,-v.Y))
	local r=(a-d.gapDir+540)%360-180
	local f
	if d.gapHalf>0 and math.abs(r)<d.gapHalf then
		-- pointer is inside the gap: stick to the nearest end (no jumping across the gap)
		f=(Q.lastF>=0.5) and 1 or 0
	else
		local u=(r<0) and (r+360) or r
		f=math.clamp((u-d.gapHalf)/(360-2*d.gapHalf),0,1)
	end
	Q.lastF=f
	Q.grab=true
	d.ring(f,tube)
end
function Q.rgEnd()
	Q.rg=false
	Q.rgMode=nil
	Q.rgIn=nil
	Q.rgTube=nil
	Q.lastTube=nil
	Q.grab=false
end
-- called when a ring touch zone is pressed. ang/rad = where that zone sits on the dial.
function Q.ringBegin(i,ang,rad,sc,m,tube)
	if Q.mode~=m or Q.rg then return end
	local d=Q.D[m]
	Q.rg=true
	Q.rgMode="ring"
	Q.rgTube=tube
	Q.lastTube=tube
	Q.rgIn=i
	Q.rgP0=i.Position
	-- anchor = where the pressed zone is on screen. After that only finger movement (deltas)
	-- is used, so it behaves the same on every device regardless of the top bar inset.
	local s=sc.Scale
	local rr=math.rad(ang)
	local cx,cy=fb.Position.X.Offset,fb.Position.Y.Offset
	Q.rgG0=Vector2.new(cx+math.sin(rr)*rad*s,cy-math.cos(rr)*rad*s)
	Q.lastF=d.getF(tube)
	sfx("click",0.25,1.4)
	Q.ringTo(Q.rgG0-Vector2.new(cx,cy))
	i.Changed:Connect(function()
		if i.UserInputState==Enum.UserInputState.End and Q.rgIn==i then Q.rgEnd() end
	end)
end

-- mode switching -----------------------------------------------------------------
function Q.fitDial()
	local x,y=Q.clampFb(fb.Position.X.Offset,fb.Position.Y.Offset)
	if math.abs(x-fb.Position.X.Offset)>1 or math.abs(y-fb.Position.Y.Offset)>1 then
		tween(fb,0.45,{Position=UDim2.fromOffset(x,y)},Enum.EasingStyle.Back)
	end
end
function Q.fx(m) -- opening burst in the palette of mode m
	local p=Q.pal(m)
	local mid=UDim2.fromScale(0.5,0.5)
	shockwave(chg,mid,46,260,3,0.8,0,p)
	shockwave(chg,mid,40,200,1.5,0.65,0.1,p)
	shockwave(chg,mid,36,150,1,0.55,0.2,p)
	burst(chg,mid,22,p,96)
end
function Q.setMode(m)
	if m==Q.mode then return end
	local old=Q.mode
	Q.mode=m
	Q.open=(m~=0)
	Q.tok=Q.tok+1
	Q.rgEnd()
	Q.hideHint()
	if old~=0 then Q.D[old].close() end
	if m~=0 then
		Q.fitDial()
		Q.D[m].open(Q.tok)
	else
		shockwave(chg,UDim2.fromScale(0.5,0.5),210,40,2,0.4,0)
		sfx("whoosh",0.35,0.85)
		sfx("switch",0.3,0.8)
	end
	tween(fbScale,0.35,{Scale=restScale()},Enum.EasingStyle.Back)
end
function Q.closeDial() Q.setMode(0) end
end -- [E:dial-shared]

------------------------------------------------ DIAL 1: FLY  (segmented bar ring -> speed)
do -- [dial1: fly]
local F={ap=0,apT=0,dv=0,tv=0,gk=0,sweeping=false,txt="",eng=0,flash=0}
local N,R,ARC0,ARC1=54,66,-140,140
local function s2f(v) return math.clamp((v-MIN_SPEED)/(MAX_SPEED-MIN_SPEED),0,1) end
local function f2s(f) return math.floor(MIN_SPEED+math.clamp(f,0,1)*(MAX_SPEED-MIN_SPEED)+0.5) end

local dial=new("Frame",{Name="FlyDial",AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(200,200),Position=fb.Position,BackgroundTransparency=1,BorderSizePixel=0,Visible=false,ZIndex=58},gui)
local dScale=new("UIScale",{Scale=0.3},dial)

local function disc(d,z)
	local f=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(d,d),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=z},dial)
	corner(f,999)
	return f
end

-- glowing halos + dark glass plate + thin inner ring
local halo1=disc(206,0) tgrad(halo1,45)
local halo2=disc(190,0) tgrad(halo2,225)
local plate=disc(176,1)
plate.Active=true
grad(plate,Color3.fromRGB(36,39,68),Color3.fromRGB(10,11,19),90)
local plateStroke=stroke(plate,C.White,2,1)
local plateSG=new("UIGradient",{},plateStroke)
onTheme(function()
	plateSG.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,T.A1),ColorSequenceKeypoint.new(0.5,T.A2),ColorSequenceKeypoint.new(1,T.A1)})
end)
local inner=disc(114,1)
local innerS=stroke(inner,C.White,1,1)

-- two counter-rotating arcs around the icon
local function spinRing(d,th,arc)
	local f=disc(d,2)
	local s=stroke(f,C.White,th,1)
	local g=new("UIGradient",{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(arc,1),NumberSequenceKeypoint.new(1,1)})},s)
	onTheme(function() g.Color=ColorSequence.new(T.A1,T.A2) end)
	return s,g
end
local spA,spAg=spinRing(100,1.6,0.42)
local spB,spBg=spinRing(86,1.1,0.6)

-- the segmented ring: every segment is a thin bar that grows outward when lit.
-- rot (rotating pivot at the dial center) -> bar (visual) + zone (touch target)
local segs={}
for k=1,N do
	local a=ARC0+(k-0.5)/N*(ARC1-ARC0)
	local rot=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(10,10),Rotation=a,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=3},dial)
	local bar=new("Frame",{AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,0.5,-(R-10)),Size=UDim2.fromOffset(3,0),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=3},rot)
	corner(bar,2)
	local zone=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-R),Size=UDim2.fromOffset(10,46),BackgroundTransparency=1,BorderSizePixel=0,Active=true,ZIndex=4},rot)
	zone.InputBegan:Connect(function(i)
		if isPress(i) then Q.ringBegin(i,a,R,dScale,1) end
	end)
	segs[k]=bar
end

-- glowing handle that rides on the ring
local knobRot=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(10,10),Rotation=ARC0,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=5},dial)
local knobGlow=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-R),Size=UDim2.fromOffset(0,0),BackgroundColor3=C.White,BackgroundTransparency=0.7,BorderSizePixel=0,ZIndex=5},knobRot)
corner(knobGlow,999) tgrad(knobGlow,45)
local knob=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-R),Size=UDim2.fromOffset(0,0),BackgroundColor3=C.White,BorderSizePixel=0,ZIndex=6},knobRot)
corner(knob,999)
local knobS=stroke(knob,C.White,2.5,0)
onTheme(function() knobS.Color=T.A1 end)

-- readout (bottom gap) + status (top, inside the ring)
local rdNum=label({AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,50),Size=UDim2.fromOffset(72,24),Text="",TextSize=21,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextTransparency=1,ZIndex=6},dial)
tgrad(rdNum,0)
local rdUnit=label({AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,68),Size=UDim2.fromOffset(72,12),Text="st/s",TextSize=9,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextTransparency=1,ZIndex=6},dial)
local stLbl=label({AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-42),Size=UDim2.fromOffset(84,12),Text="",TextSize=10,Font=Enum.Font.GothamBold,TextTransparency=1,ZIndex=6},dial)
local function paint()
	stLbl.Text=flying and tr("on") or tr("off")
	stLbl.TextColor3=flying and T.A1 or C.Muted
end
onLang(paint)
onTheme(paint)

local function frame(t,dt)
	if F.ap<F.apT then
		F.ap=math.min(F.apT,F.ap+dt/0.8)
	elseif F.ap>F.apT then
		F.ap=math.max(F.apT,F.ap-dt/0.4)
	end
	local ap=F.ap
	if F.apT==0 and ap<=0 then
		dial.Visible=false
		return
	end
	local flyOn=flying
	if not F.sweeping and Q.mode==1 then F.tv=s2f(speed) end
	F.dv=F.dv+(F.tv-F.dv)*math.min(1,dt*(Q.rg and 18 or 7))
	F.gk=F.gk+((Q.grab and 1 or 0)-F.gk)*math.min(1,dt*14)
	F.flash=math.max(0,F.flash-dt*2.2)
	local dv=math.clamp(F.dv,0,1)
	local pulse=math.sin(t*2.2)

	-- body
	dScale.Scale=0.3+0.7*backE(math.clamp(ap/0.65,0,1))
	plate.BackgroundTransparency=1-ap*0.86
	plateStroke.Transparency=1-ap*0.8
	plateSG.Rotation=(t*(flyOn and 120 or 40))%360
	innerS.Transparency=1-ap*0.14
	local hb=0.1+(flyOn and 0.09 or 0)+0.22*F.flash+0.02*pulse
	halo1.BackgroundTransparency=math.clamp(1-ap*hb,0,1)
	halo2.BackgroundTransparency=math.clamp(1-ap*(hb+0.06),0,1)
	local h1=206+8*pulse
	halo1.Size=UDim2.fromOffset(h1,h1)
	local sa=1-math.clamp((ap-0.25)/0.5,0,1)
	spA.Transparency=sa
	spB.Transparency=sa
	spAg.Rotation=(t*150)%360
	spBg.Rotation=(-t*110)%360

	-- segments (stagger in clockwise, grow when lit, head boost, thrust wave while flying)
	local c1,c2=T.A1,T.A2
	for k=1,N do
		local p=(k-0.5)/N
		local f=math.clamp(dv*N-(k-1),0,1)
		local pop=math.clamp((ap-(k-1)/N*0.6)/0.4,0,1)
		local e=backE(pop)
		local boost=math.max(0,1-math.abs(p-dv)*10)
		local h=7+9*f+9*boost
		if flyOn and f>0.99 then h=h+3*(0.5+0.5*math.sin(t*7-k*0.45)) end
		h=math.max(h*e,0)
		local bar=segs[k]
		bar.Size=UDim2.fromOffset(3,h)
		bar.BackgroundColor3=C.White:Lerp(c1:Lerp(c2,p),f)
		bar.BackgroundTransparency=1-pop*(0.2+0.8*f)
	end

	-- handle
	knobRot.Rotation=ARC0+dv*(ARC1-ARC0)
	local ke=backE(math.clamp((ap-0.55)/0.4,0,1))
	local ks=math.max((15+8*F.gk)*ke,0)
	local gs=math.max((34+14*F.gk+(flyOn and 5*math.sin(t*7) or 0))*ke,0)
	knob.Size=UDim2.fromOffset(ks,ks)
	knobGlow.Size=UDim2.fromOffset(gs,gs)

	-- readout
	local txt=tostring(f2s(dv))
	if txt~=F.txt then
		F.txt=txt
		rdNum.Text=txt
	end
	local lt=1-math.clamp((ap-0.5)/0.3,0,1)
	rdNum.TextTransparency=lt
	rdUnit.TextTransparency=math.min(1,lt+0.3)
	stLbl.TextTransparency=lt

	-- engine pulse rings while flying
	if flyOn and Q.mode==1 and t>F.eng then
		F.eng=t+0.85
		shockwave(Q.chg,UDim2.fromScale(0.5,0.5),54,150,1.5,0.9,0,nil,0.5)
	end
end

local function open(tok)
	dial.Visible=true
	F.apT=1
	F.dv=0
	F.tv=0
	F.txt=""
	F.sweeping=true
	F.flash=1
	F.eng=os.clock()+1
	Q.fx(1)
	sfx("whoosh",0.45,1.6)
	sfx("ping",0.35,1.1)
	-- "rev up": the ring sweeps to full, then settles on the real speed
	task.delay(0.28,function()
		if Q.mode==1 and Q.tok==tok and F.sweeping then
			F.tv=1
			sfx("whoosh",0.25,2.0)
		end
	end)
	task.delay(1.0,function()
		if Q.mode==1 and Q.tok==tok and F.sweeping then
			F.sweeping=false
			sfx("ping",0.3,1.5)
		end
	end)
	task.delay(0.6,function()
		if Q.mode==1 and Q.tok==tok then Q.showHint("qf_hint") end
	end)
	task.delay(4.6,function()
		if Q.tok==tok then Q.hideHint() end
	end)
end

Q.D[1]={root=dial,scale=dScale,gapDir=180,gapHalf=40,frame=frame,open=open,
	close=function()
		F.apT=0
		F.sweeping=false
	end,
	tap=function()
		if S.toggleFly then S.toggleFly() end
	end,
	ring=function(f)
		local ns=f2s(f)
		if ns~=speed then
			if S.setSpeed then S.setSpeed(ns) end
			Q.tickSfx(f)
		end
	end,
	getF=function() return s2f(speed) end,
	touched=function() F.sweeping=false end}

-- fly on/off feedback (called from refreshToggle)
function S.onFlyState(on)
	paint()
	F.flash=1
	if Q.mode==1 then
		local mid=UDim2.fromScale(0.5,0.5)
		shockwave(Q.chg,mid,50,on and 270 or 160,3,0.7,0)
		burst(Q.chg,mid,on and 22 or 10,{a1=T.A1,a2=T.A2},on and 100 or 70)
		F.eng=os.clock()+0.8
	end
end
end -- [E:dial1]

------------------------------------------------ DIAL 2: COMBAT  (scope bezel + lock brackets -> FOV)
do -- [dial2: combat]
local NT,RC=60,62
local GD,GH=0,34                   -- the gap of this ring sits at the top
local FMIN,FMAX=30,600
local P1,P2=S.pal.cb1,S.pal.cb2
local RED=Color3.fromRGB(255,40,60)
local K={ap=0,apT=0,lk=0,flash=0,scan=-1,dv=0,gk=0,was=false,st=-1,txt=""}

local root=new("Frame",{Name="CombatDial",AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(200,200),Position=fb.Position,BackgroundTransparency=1,BorderSizePixel=0,Visible=false,ZIndex=58},gui)
local sc=new("UIScale",{Scale=0.3},root)
local function disc(d,z)
	local f=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(d,d),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=z},root)
	corner(f,999)
	return f
end

-- glow + dark plate + hairline (their colors follow the FOV colors chosen in the Combat tab)
local halo=disc(208,0)
local haloG=grad(halo,P1,P2,45)
local plate=disc(172,1)
plate.Active=true
grad(plate,Color3.fromRGB(42,14,22),Color3.fromRGB(12,6,10),90)
local plateS=stroke(plate,C.White,2,1)
local plateSG=new("UIGradient",{},plateS)
local hair=disc(108,1)
local hairS=stroke(hair,P1,1,1)

-- four rotating corner brackets: they close in when a target is locked
local brk=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=3},root)
local bh,bv={},{}
for k=0,3 do
	local pv=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),Rotation=k*90,BackgroundTransparency=1,BorderSizePixel=0},brk)
	bh[k+1]=new("Frame",{Position=UDim2.new(0.5,-34,0.5,-34),Size=UDim2.fromOffset(12,2),BackgroundColor3=P2,BackgroundTransparency=1,BorderSizePixel=0},pv)
	bv[k+1]=new("Frame",{Position=UDim2.new(0.5,-34,0.5,-34),Size=UDim2.fromOffset(2,12),BackgroundColor3=P2,BackgroundTransparency=1,BorderSizePixel=0},pv)
end

-- scope bezel: ticks around the ring (major tick every 6th), the ring has a gap at the top
local ticks={}
for k=1,NT do
	local a=GD+GH+(k-1)/(NT-1)*(360-2*GH)
	local rot=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(10,10),Rotation=a,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=3},root)
	local bar=new("Frame",{AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,0.5,-RC),Size=UDim2.fromOffset(2,0),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=3},rot)
	corner(bar,1)
	local zone=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-(RC+5)),Size=UDim2.fromOffset(10,46),BackgroundTransparency=1,BorderSizePixel=0,Active=true,ZIndex=4},rot)
	zone.InputBegan:Connect(function(i)
		if isPress(i) then Q.ringBegin(i,a,RC+5,sc,2) end
	end)
	ticks[k]=bar
end

-- diamond marker riding outside the bezel
local kRot=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(10,10),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=5},root)
local kGlow=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-(RC+15)),Size=UDim2.fromOffset(0,0),Rotation=45,BackgroundColor3=P1,BackgroundTransparency=0.7,BorderSizePixel=0,ZIndex=5},kRot)
corner(kGlow,4)
local kDia=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-(RC+15)),Size=UDim2.fromOffset(0,0),Rotation=45,BackgroundColor3=C.White,BorderSizePixel=0,ZIndex=6},kRot)
corner(kDia,2)
local kS=stroke(kDia,P1,2,0)

-- readout: FOV number (bottom), status (inside the top gap)
local num=label({AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,43),Size=UDim2.fromOffset(72,20),Text="",TextSize=18,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextTransparency=1,ZIndex=6},root)
local numG=grad(num,P1,P2,0)
local unit=label({AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,58),Size=UDim2.fromOffset(40,10),Text="FOV",TextSize=9,Font=Enum.Font.GothamBold,TextColor3=C.Muted,TextTransparency=1,ZIndex=6},root)
local stL=label({AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-60),Size=UDim2.fromOffset(64,12),Text="",TextSize=10,Font=Enum.Font.GothamBold,TextTransparency=1,ZIndex=6},root)
-- tap the arrows under the status text = switch to the next target without unlocking
local nextB=new("TextButton",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-52),Size=UDim2.fromOffset(84,30),BackgroundTransparency=1,Text="",AutoButtonColor=false,Active=true,ZIndex=7},root)
local chev=label({AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-46),Size=UDim2.fromOffset(40,10),Text="▶▶",TextSize=8,Font=Enum.Font.GothamBlack,TextColor3=C.Muted,TextTransparency=1,TextTruncate=Enum.TextTruncate.None,ZIndex=6},root)
nextB.Activated:Connect(function()
	if Q.mode==2 and S.cbNext then
		sfx("click",0.35,1.5)
		S.cbNext()
	end
end)
onLang(function() K.st=-1 end)

local function frame(t,dt)
	if K.ap<K.apT then
		K.ap=math.min(K.apT,K.ap+dt/0.8)
	elseif K.ap>K.apT then
		K.ap=math.max(K.apT,K.ap-dt/0.4)
	end
	local ap=K.ap
	if K.apT==0 and ap<=0 then
		root.Visible=false
		return
	end
	local cb=S.cb
	local c1,c2,rd=P1,P2,RED
	if S.cbCols then c1,c2,rd=S.cbCols() end
	local lockedNow=(cb.lock and cb.tgt~=nil)
	if lockedNow~=K.was then
		K.was=lockedNow
		K.flash=1
		if Q.mode==2 then
			local mid=UDim2.fromScale(0.5,0.5)
			if lockedNow then
				shockwave(Q.chg,mid,230,40,3,0.45,0,{a1=rd},0.05)
				burst(Q.chg,mid,16,{a1=rd,a2=c2},84)
				sfx("ping",0.45,1.5)
			else
				shockwave(Q.chg,mid,50,230,2,0.6,0,{a1=c1},0.2)
			end
		end
	end
	K.lk=K.lk+((lockedNow and 1 or 0)-K.lk)*math.min(1,dt*9)
	K.flash=math.max(0,K.flash-dt*2.4)
	local f=math.clamp((cb.fov-FMIN)/(FMAX-FMIN),0,1)
	K.dv=K.dv+(f-K.dv)*math.min(1,dt*(Q.rg and 18 or 8))
	K.gk=K.gk+((Q.grab and 1 or 0)-K.gk)*math.min(1,dt*14)
	local lk,dv=K.lk,K.dv
	if K.scan>=0 then
		K.scan=K.scan+dt/0.9
		if K.scan>1.2 then K.scan=-1 end
	end
	local pulse=math.sin(t*2.6)

	-- body
	sc.Scale=0.3+0.7*backE(math.clamp(ap/0.65,0,1))
	plate.BackgroundTransparency=1-ap*0.88
	plateS.Transparency=1-ap*0.85
	plateSG.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,c1),ColorSequenceKeypoint.new(0.5,c2),ColorSequenceKeypoint.new(1,c1)})
	plateSG.Rotation=(t*(40+110*lk))%360
	hairS.Color=c1
	hairS.Transparency=1-ap*(0.3+0.25*lk)
	haloG.Color=ColorSequence.new(c1,c2)
	numG.Color=ColorSequence.new(c1,c2)
	halo.BackgroundTransparency=math.clamp(1-ap*(0.1+0.14*lk+0.2*K.flash+0.02*pulse),0,1)
	local hs=208+8*pulse
	halo.Size=UDim2.fromOffset(hs,hs)

	-- brackets
	local e=backE(math.clamp(ap/0.7,0,1))
	local bs=34+42*(1-e)-7*lk+1.5*pulse
	local bl=12+5*lk
	brk.Rotation=(t*(25+160*lk)+(1-e)*160)%360
	local bcol=c2:Lerp(C.White,math.clamp(0.25*lk+K.flash,0,1))
	local bt=1-math.clamp(ap*1.2,0,1)*(0.55+0.45*lk)
	for k=1,4 do
		local h,v=bh[k],bv[k]
		h.Position=UDim2.new(0.5,-bs,0.5,-bs)
		v.Position=UDim2.new(0.5,-bs,0.5,-bs)
		h.Size=UDim2.fromOffset(bl,2)
		v.Size=UDim2.fromOffset(2,bl)
		h.BackgroundColor3=bcol
		v.BackgroundColor3=bcol
		h.BackgroundTransparency=bt
		v.BackgroundTransparency=bt
	end

	-- bezel ticks (appear counter-clockwise, a comet sweeps once around when the dial opens)
	local head=K.scan*NT
	for k=1,NT do
		local p=(k-1)/(NT-1)
		local fl=math.clamp(dv*NT-(k-1),0,1)
		local pop=math.clamp((ap-(NT-k)/NT*0.6)/0.4,0,1)
		local ee=backE(pop)
		local major=(k%6==1)
		local boost=0
		if K.scan>=0 then boost=math.max(0,1-math.abs(k-head)/6) end
		boost=math.max(boost,K.flash*0.5*fl)
		local h=(major and 10 or 6)+7*fl*(major and 1 or 0.7)+8*boost
		local mark=math.max(0,1-math.abs(p-dv)*14)
		h=math.max((h+7*mark)*ee,0)
		local col=c1:Lerp(c2,p):Lerp(rd,lk*fl):Lerp(C.White,math.clamp(boost*0.8,0,1))
		local bar=ticks[k]
		bar.Size=UDim2.fromOffset(major and 3 or 2,h)
		bar.BackgroundColor3=C.White:Lerp(col,math.max(fl,boost))
		bar.BackgroundTransparency=1-pop*(0.25+0.75*math.max(fl,boost))
	end

	-- diamond marker
	kRot.Rotation=GD+GH+dv*(360-2*GH)
	local ke=backE(math.clamp((ap-0.55)/0.4,0,1))
	local ks=math.max((11+5*K.gk)*ke,0)
	local gs=math.max((24+10*K.gk+3*pulse)*ke,0)
	kDia.Size=UDim2.fromOffset(ks,ks)
	kGlow.Size=UDim2.fromOffset(gs,gs)
	local kc=c1:Lerp(rd,lk)
	kGlow.BackgroundColor3=kc
	kS.Color=kc

	-- readout
	local txt=tostring(math.floor(FMIN+dv*(FMAX-FMIN)+0.5))
	if txt~=K.txt then
		K.txt=txt
		num.Text=txt
	end
	local st=0
	if cb.lock then st=cb.tgt and 1 or 2 end
	if st~=K.st then
		K.st=st
		stL.Text=(st==1) and tr("cb_locked") or ((st==2) and tr("cb_search") or tr("cb_ready"))
	end
	stL.TextColor3=(st==1) and rd or ((st==2) and c2 or C.Muted)
	local lt=1-math.clamp((ap-0.5)/0.3,0,1)
	num.TextTransparency=lt
	unit.TextTransparency=math.min(1,lt+0.3)
	stL.TextTransparency=lt
	chev.TextTransparency=math.min(1,lt+(cb.lock and 0 or 0.55))
	chev.TextColor3=cb.lock and rd or C.Muted
	chev.Position=UDim2.new(0.5,math.sin(t*6)*(cb.lock and 3 or 0),0.5,-46)
end

local function open(tok)
	root.Visible=true
	K.apT=1
	K.scan=0
	K.flash=1
	K.dv=0
	K.txt=""
	K.st=-1
	S.cb.dialOpen=true
	Q.fx(2)
	sfx("whoosh",0.45,1.2)
	sfx("ping",0.35,0.9)
	task.delay(0.6,function()
		if Q.mode==2 and Q.tok==tok then Q.showHint("qf_hint2") end
	end)
	task.delay(4.6,function()
		if Q.tok==tok then Q.hideHint() end
	end)
end

Q.D[2]={root=root,scale=sc,gapDir=GD,gapHalf=GH,frame=frame,open=open,
	close=function()
		K.apT=0
		S.cb.dialOpen=false
	end,
	tap=function()
		if S.cbToggle then S.cbToggle() end
	end,
	ring=function(f)
		local v=math.floor(FMIN+f*(FMAX-FMIN)+0.5)
		if v~=S.cb.fov then
			if S.setFov then S.setFov(v) end
			Q.tickSfx(f)
		end
	end,
	getF=function() return math.clamp((S.cb.fov-FMIN)/(FMAX-FMIN),0,1) end}
end -- [E:dial2]


------------------------------------------------ DIAL 3: VISUAL  (rainbow bead ring -> ESP color)
do -- [dial3: visual]
local NB,RV=60,66
local V={ap=0,apT=0,on=0,gk=0,flash=0,txt="",st=-1}

local root=new("Frame",{Name="VisualDial",AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(200,200),Position=fb.Position,BackgroundTransparency=1,BorderSizePixel=0,Visible=false,ZIndex=58},gui)
local sc=new("UIScale",{Scale=0.3},root)
local function disc(d,z)
	local f=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(d,d),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=z},root)
	corner(f,999)
	return f
end

-- glow in the chosen color + dark plate + glowing core
local glow=disc(206,0)
local plate=disc(172,1)
plate.Active=true
grad(plate,Color3.fromRGB(18,20,40),Color3.fromRGB(8,9,18),90)
local plateS=stroke(plate,C.White,2,1)
local plateSG=new("UIGradient",{},plateS)
local core=disc(100,1)
local coreS=stroke(core,C.White,1.2,1)

-- bead ring: one bead per hue, they bloom outward in a scattered sparkle order
local beads={}
for k=1,NB do
	local a=(k-1)*360/NB
	local rot=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(10,10),Rotation=a,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=3},root)
	local bead=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-RV),Size=UDim2.fromOffset(0,0),BackgroundColor3=Color3.fromHSV(a/360,0.85,1),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=3},rot)
	corner(bead,999)
	local zone=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-RV),Size=UDim2.fromOffset(14,46),BackgroundTransparency=1,BorderSizePixel=0,Active=true,ZIndex=4},rot)
	zone.InputBegan:Connect(function(i)
		if isPress(i) then Q.ringBegin(i,a,RV,sc,3) end
	end)
	beads[k]=bead
end

-- selection ring that sits on the chosen hue
local selRot=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(10,10),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=5},root)
local selHalo=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-RV),Size=UDim2.fromOffset(0,0),BackgroundColor3=C.White,BackgroundTransparency=0.7,BorderSizePixel=0,ZIndex=5},selRot)
corner(selHalo,999)
local selRing=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-RV),Size=UDim2.fromOffset(0,0),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=6},selRot)
corner(selRing,999)
local selS=stroke(selRing,C.White,2.5,0)

-- three satellites orbiting inside the ring
local sats={}
for k=1,3 do
	local rot=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=3},root)
	local d=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-(46+k*2)),Size=UDim2.fromOffset(0,0),BackgroundColor3=C.White,BorderSizePixel=0,ZIndex=3},rot)
	corner(d,999)
	sats[k]={rot=rot,d=d}
end

-- readout: ESP state (top) + hue (bottom)
local stL=label({AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-44),Size=UDim2.fromOffset(72,12),Text="",TextSize=10,Font=Enum.Font.GothamBold,TextTransparency=1,ZIndex=6},root)
local num=label({AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,46),Size=UDim2.fromOffset(72,20),Text="",TextSize=17,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextTransparency=1,ZIndex=6},root)

local function frame(t,dt)
	if V.ap<V.apT then
		V.ap=math.min(V.apT,V.ap+dt/0.8)
	elseif V.ap>V.apT then
		V.ap=math.max(V.apT,V.ap-dt/0.4)
	end
	local ap=V.ap
	if V.apT==0 and ap<=0 then
		root.Visible=false
		return
	end
	local vz=S.vz
	V.on=V.on+((vz.on and 1 or 0)-V.on)*math.min(1,dt*6)
	V.flash=math.max(0,V.flash-dt*2.2)
	V.gk=V.gk+((Q.grab and 1 or 0)-V.gk)*math.min(1,dt*14)
	local on=V.on
	local hue=vz.hue
	local c1=Color3.fromHSV(hue/360,0.85,1)
	local c2=Color3.fromHSV(((hue+60)%360)/360,0.8,1)
	local pulse=math.sin(t*2.4)

	-- body
	sc.Scale=0.3+0.7*backE(math.clamp(ap/0.65,0,1))
	plate.BackgroundTransparency=1-ap*0.88
	plateS.Transparency=1-ap*0.8
	plateSG.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,c1),ColorSequenceKeypoint.new(0.5,c2),ColorSequenceKeypoint.new(1,c1)})
	plateSG.Rotation=(t*(40+80*on))%360
	glow.BackgroundColor3=c1
	glow.BackgroundTransparency=math.clamp(1-ap*(0.08+0.1*on+0.2*V.flash+0.015*pulse),0,1)
	local gz=206+6*pulse
	glow.Size=UDim2.fromOffset(gz,gz)
	core.BackgroundColor3=c1
	core.BackgroundTransparency=math.clamp(1-ap*(0.14+0.18*on+0.03*pulse),0,1)
	local cz=100+(on*8)*pulse
	core.Size=UDim2.fromOffset(cz,cz)
	coreS.Color=c2
	coreS.Transparency=1-ap*(0.3+0.4*on)

	-- beads
	for k=1,NB do
		local a=(k-1)*360/NB
		local d=math.abs(((a-hue+540)%360)-180)
		local near=math.max(0,1-d/22)
		local ord=((k*17)%NB)/NB
		local pop=math.clamp((ap-ord*0.6)/0.4,0,1)
		local e=backE(pop)
		local wave=0.5+0.5*math.sin(t*3.2-k*0.35)
		local size=math.max((6+9*near+3*wave*on)*e,0)
		local rr=RV*(0.35+0.65*e)
		local bead=beads[k]
		bead.Position=UDim2.new(0.5,0,0.5,-rr)
		bead.Size=UDim2.fromOffset(size,size)
		bead.BackgroundTransparency=1-pop*(0.35+0.65*math.max(near,on*(0.7+0.3*wave)))
	end

	-- selection ring
	selRot.Rotation=hue
	local ke=backE(math.clamp((ap-0.55)/0.4,0,1))
	local rz=math.max((20+5*V.gk)*ke,0)
	selRing.Size=UDim2.fromOffset(rz,rz)
	local hz=math.max((38+8*pulse)*ke,0)
	selHalo.Size=UDim2.fromOffset(hz,hz)
	selHalo.BackgroundColor3=c1

	-- satellites
	for k=1,3 do
		local s=sats[k]
		s.rot.Rotation=(t*(35+110*on)*(k%2==0 and -1 or 1)+k*120)%360
		local ds=math.max((3+2*on)*ke,0)
		s.d.Size=UDim2.fromOffset(ds,ds)
		s.d.BackgroundColor3=c1:Lerp(c2,k/3)
		s.d.BackgroundTransparency=0.15
	end

	-- readout
	local txt=tostring(math.floor(hue+0.5)).."°"
	if txt~=V.txt then
		V.txt=txt
		num.Text=txt
	end
	num.TextColor3=c1
	local st=vz.on and 1 or 0
	if st~=V.st then
		V.st=st
		stL.Text=vz.on and "ESP ON" or "ESP OFF"
	end
	stL.TextColor3=vz.on and c1 or C.Muted
	local lt=1-math.clamp((ap-0.5)/0.3,0,1)
	num.TextTransparency=lt
	stL.TextTransparency=lt

	-- color pulses rolling out of the core while ESP is on
	if vz.on and Q.mode==3 and t>(V.eng or 0) then
		V.eng=t+1.1
		shockwave(Q.chg,UDim2.fromScale(0.5,0.5),50,150,1.5,0.9,0,{a1=c1},0.5)
	end
end

local function open(tok)
	root.Visible=true
	V.apT=1
	V.flash=1
	V.txt=""
	V.st=-1
	V.eng=os.clock()+1
	Q.fx(3)
	sfx("whoosh",0.4,1.9)
	sfx("ping",0.35,1.4)
	task.delay(0.6,function()
		if Q.mode==3 and Q.tok==tok then Q.showHint("qf_hint3") end
	end)
	task.delay(4.6,function()
		if Q.tok==tok then Q.hideHint() end
	end)
end

Q.D[3]={root=root,scale=sc,gapDir=0,gapHalf=0,frame=frame,open=open,
	close=function() V.apT=0 end,
	tap=function()
		if S.setEsp then S.setEsp(not S.vz.on) end
	end,
	ring=function(f)
		if S.setHue then S.setHue(f*360) end
		Q.tickSfx(f)
	end,
	getF=function() return (S.vz.hue%360)/360 end}

-- ESP on/off feedback (called from S.setEsp)
function S.onEspState(on)
	V.flash=1
	if Q.mode==3 then
		local p=Q.pal(3)
		local mid=UDim2.fromScale(0.5,0.5)
		shockwave(Q.chg,mid,50,on and 280 or 160,3,0.7,0,p)
		burst(Q.chg,mid,on and 24 or 10,p,on and 104 or 70)
	end
end
end -- [E:dial3]

------------------------------------------------ DIAL 4: PLAYER  (three liquid tubes -> speed / jump / gravity)
do -- [dial4: player]
local KEYS={"speed","jump","grav"}
local ABB={"SPD","JMP","GRV"}
local RT={76,64,52}                -- radius of the three tubes (outer = speed, inner = gravity)
local N=44
local A0,SPAN=140,260              -- the tubes start at 140 degrees, the gap sits on the right
local COL={Color3.fromRGB(90,200,255),Color3.fromRGB(120,255,150),Color3.fromRGB(190,130,255)}
local pl=S.pl
local G={ap=0,apT=0,on=0,flash=0,gk={0,0,0},dv={0,0,0},txt={"","",""},st=-1}

local root=new("Frame",{Name="PlayerDial",AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(200,200),Position=fb.Position,BackgroundTransparency=1,BorderSizePixel=0,Visible=false,ZIndex=58},gui)
local sc=new("UIScale",{Scale=0.3},root)
local function disc(d,z)
	local f=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(d,d),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=z},root)
	corner(f,999)
	return f
end

-- teal glow + dark glass plate + faint core ring
local halo=disc(206,0)
grad(halo,Color3.fromRGB(60,220,200),Color3.fromRGB(150,110,255),45)
local plate=disc(172,1)
plate.Active=true
grad(plate,Color3.fromRGB(12,30,36),Color3.fromRGB(6,12,18),90)
local plateS=stroke(plate,C.White,2,1)
new("UIGradient",{Color=ColorSequence.new({ColorSequenceKeypoint.new(0,COL[1]),ColorSequenceKeypoint.new(0.5,COL[2]),ColorSequenceKeypoint.new(1,COL[3])})},plateS)
local core=disc(86,1)
local coreS=stroke(core,C.White,1,1)

-- three tubes made of overlapping beads. rot = pivot at the dial center, dot = visual, zone = touch target
local dots={}
for ti=1,3 do
	dots[ti]={}
	for k=1,N do
		local a=A0+(k-0.5)/N*SPAN
		local rot=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(10,10),Rotation=a,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=3},root)
		local d=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-RT[ti]),Size=UDim2.fromOffset(0,0),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=3},rot)
		corner(d,999)
		local zone=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-RT[ti]),Size=UDim2.fromOffset(9,12),BackgroundTransparency=1,BorderSizePixel=0,Active=true,ZIndex=4},rot)
		zone.InputBegan:Connect(function(i)
			if isPress(i) then Q.ringBegin(i,a,RT[ti],sc,4,ti) end
		end)
		dots[ti][k]=d
	end
end

-- a glowing orb rides on the head of every tube
local orbRot,orbHalo,orb={},{},{}
for ti=1,3 do
	orbRot[ti]=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(10,10),Rotation=A0,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=5},root)
	orbHalo[ti]=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-RT[ti]),Size=UDim2.fromOffset(0,0),BackgroundColor3=COL[ti],BackgroundTransparency=0.7,BorderSizePixel=0,ZIndex=5},orbRot[ti])
	corner(orbHalo[ti],999)
	orb[ti]=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-RT[ti]),Size=UDim2.fromOffset(0,0),BackgroundColor3=C.White,BorderSizePixel=0,ZIndex=6},orbRot[ti])
	corner(orb[ti],999)
	stroke(orb[ti],COL[ti],2,0)
end

-- readouts in the gap on the right + status on top
local lbl={}
for ti=1,3 do
	lbl[ti]=label({AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,60,0.5,(ti-2)*16),Size=UDim2.fromOffset(58,13),Text="",TextSize=10,Font=Enum.Font.GothamBold,TextColor3=COL[ti],TextTransparency=1,ZIndex=6},root)
end
local stL=label({AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-40),Size=UDim2.fromOffset(64,11),Text="",TextSize=9,Font=Enum.Font.GothamBold,TextTransparency=1,ZIndex=6},root)

local function frame(t,dt)
	if G.ap<G.apT then
		G.ap=math.min(G.apT,G.ap+dt/0.8)
	elseif G.ap>G.apT then
		G.ap=math.max(G.apT,G.ap-dt/0.4)
	end
	local ap=G.ap
	if G.apT==0 and ap<=0 then
		root.Visible=false
		return
	end
	G.on=G.on+((pl.on and 1 or 0)-G.on)*math.min(1,dt*6)
	G.flash=math.max(0,G.flash-dt*2.2)
	local on=G.on
	for ti=1,3 do
		local key=KEYS[ti]
		local f=math.clamp((pl[key]-pl.lo[key])/(pl.hi[key]-pl.lo[key]),0,1)
		local act=Q.rg and Q.lastTube==ti
		G.dv[ti]=G.dv[ti]+(f-G.dv[ti])*math.min(1,dt*(act and 18 or 8))
		G.gk[ti]=G.gk[ti]+((act and 1 or 0)-G.gk[ti])*math.min(1,dt*14)
	end
	local pulse=math.sin(t*2.2)

	-- body
	sc.Scale=0.3+0.7*backE(math.clamp(ap/0.65,0,1))
	plate.BackgroundTransparency=1-ap*0.88
	plateS.Transparency=1-ap*(0.5+0.3*on)
	halo.BackgroundTransparency=math.clamp(1-ap*(0.08+0.08*on+0.22*G.flash+0.015*pulse),0,1)
	coreS.Transparency=1-ap*(0.2+0.3*on)
	local cz=86+6*on*pulse
	core.Size=UDim2.fromOffset(cz,cz)

	-- tubes: beads fill up like liquid, a shimmer runs along the lit part, the head bulges
	for ti=1,3 do
		local col=COL[ti]
		local dvt=G.dv[ti]
		local tube=dots[ti]
		for k=1,N do
			local f=math.clamp(dvt*N-(k-1),0,1)
			local pop=math.clamp((ap-(ti-1)*0.12-(k-1)/N*0.5)/0.35,0,1)
			local e=backE(pop)
			local p=(k-0.5)/N
			local near=math.max(0,1-math.abs(p-dvt)*12)
			local wave=0.5+0.5*math.sin(t*4-k*0.5+ti*1.3)
			local sz=math.max((6+1.6*wave*f*on+3.5*near)*e,0)
			local d=tube[k]
			d.Size=UDim2.fromOffset(sz,sz)
			d.BackgroundColor3=Color3.fromRGB(70,80,105):Lerp(col:Lerp(C.White,0.3*wave*on+0.45*near),f)
			d.BackgroundTransparency=1-pop*(0.3+0.7*f*(0.35+0.65*on))
		end
		-- head orb
		orbRot[ti].Rotation=A0+dvt*SPAN
		local ke=backE(math.clamp((ap-0.55-(ti-1)*0.05)/0.4,0,1))
		local oz=math.max((13+5*G.gk[ti])*ke,0)
		local hz=math.max((28+10*G.gk[ti]+4*math.sin(t*6+ti))*ke,0)
		orb[ti].Size=UDim2.fromOffset(oz,oz)
		orbHalo[ti].Size=UDim2.fromOffset(hz,hz)
		orbHalo[ti].BackgroundTransparency=1-(0.25+0.2*G.gk[ti])*ke*(0.4+0.6*on)
	end

	-- readouts
	local lt=1-math.clamp((ap-0.5)/0.3,0,1)
	for ti=1,3 do
		local v=math.floor(pl[KEYS[ti]]+0.5)
		if v~=G.txt[ti] then
			G.txt[ti]=v
			lbl[ti].Text=ABB[ti].." "..v
		end
		lbl[ti].TextTransparency=lt
	end
	local st=pl.on and 1 or 0
	if st~=G.st then
		G.st=st
		stL.Text=pl.on and "MODS ON" or "MODS OFF"
		stL.TextColor3=pl.on and COL[2] or C.Muted
	end
	stL.TextTransparency=lt
end

local function open(tok)
	root.Visible=true
	G.apT=1
	G.flash=1
	G.dv={0,0,0}
	G.txt={"","",""}
	G.st=-1
	Q.fx(4)
	sfx("whoosh",0.4,1.3)
	sfx("ping",0.35,1.0)
	task.delay(0.6,function()
		if Q.mode==4 and Q.tok==tok then Q.showHint("qf_hint4") end
	end)
	task.delay(4.6,function()
		if Q.tok==tok then Q.hideHint() end
	end)
end

Q.D[4]={root=root,scale=sc,gapDir=90,gapHalf=50,frame=frame,open=open,
	close=function() G.apT=0 end,
	tap=function()
		if S.setPlOn then S.setPlOn(not pl.on) end
	end,
	ring=function(f,tube)
		tube=tube or 1
		local key=KEYS[tube]
		if S.setPl then S.setPl(key,pl.lo[key]+f*(pl.hi[key]-pl.lo[key])) end
		Q.tickSfx(f)
	end,
	getF=function(tube)
		local key=KEYS[tube or 1]
		return math.clamp((pl[key]-pl.lo[key])/(pl.hi[key]-pl.lo[key]),0,1)
	end,
	-- hold + slide: the distance from the middle chooses the tube
	tubeAt=function(rad)
		if rad>=70 then return 1 end
		if rad>=58 then return 2 end
		return 3
	end}

-- player mods on/off feedback (called from S.setPlOn)
function S.onPlState(on)
	G.flash=1
	if Q.mode==4 then
		local p=Q.pal(4)
		local mid=UDim2.fromScale(0.5,0.5)
		shockwave(Q.chg,mid,50,on and 270 or 160,3,0.7,0,p)
		burst(Q.chg,mid,on and 22 or 10,p,on and 100 or 70)
	end
end
end -- [E:dial4]


------------------------------------------------ show / hide + float switch + input
local visTok=0
local function setUiVisible(v)
	if v==uiVisible or not revealed or closing or not alive then return end
	uiVisible=v
	visTok=visTok+1
	local tok=visTok
	local h=minimized and H_MIN or H_OPEN
	if v then
		anchor.Visible=true
		tween(main,0.45,{Size=UDim2.fromOffset(W,h),BackgroundTransparency=0.04},Enum.EasingStyle.Back)
		tween(mainStroke,0.35,{Transparency=flying and 0 or 0.35})
		tween(fbStroke,0.3,{Transparency=0.05})
		sfx("switch",0.4,1.3)
	else
		tween(main,0.3,{Size=UDim2.fromOffset(W,0),BackgroundTransparency=1},Enum.EasingStyle.Quint,Enum.EasingDirection.In)
		tween(mainStroke,0.25,{Transparency=1})
		tween(fbStroke,0.3,{Transparency=0.55})
		sfx("switch",0.4,0.8)
		task.delay(0.32,function()
			if tok==visTok and not uiVisible then anchor.Visible=false end
		end)
	end
end

S.setVisible=setUiVisible

function setFloat(on)
	floatOn=on
	if not on then Q.closeDial() end
	if not revealed then return end
	if on then
		fb.Visible=true
		tween(fbScale,0.45,{Scale=1},Enum.EasingStyle.Back)
	else
		tween(fbScale,0.25,{Scale=0},Enum.EasingStyle.Quint,Enum.EasingDirection.In)
		task.delay(0.28,function()
			if not floatOn then fb.Visible=false end
		end)
	end
end

-- press handling:
--   quick tap  = hide / show the window  (or the dial's action while a dial is open:
--                fly on/off, lock on/off, ESP on/off)
--   hold       = next dial: Fly -> Combat -> Visual -> Player -> closed  (the charge ring fills first)
--   drag       = move the button
local fbDrag,fbMoved,fbLong,fbStart,fbPos0=false,false,false,nil,nil
local function longPress(i)
	Q.chargeSnap()
	Q.setMode((Q.mode+1)%5)
	if Q.mode~=0 then
		-- keep the finger down and slide in a circle to change the value
		Q.rg=true
		Q.rgMode="slide"
		Q.rgIn=i
		Q.rgP0=i.Position
		Q.lastF=Q.D[Q.mode].getF()
	end
end

fbBtn.InputBegan:Connect(function(i)
	if isPress(i) and not fbDrag then
		fbDrag=true fbMoved=false fbLong=false fbStart=i.Position fbPos0=fb.Position
		Q.hTok=Q.hTok+1
		local tok=Q.hTok
		Q.chargeStart()
		tween(fbScale,0.12,{Scale=restScale()*0.88})
		task.delay(HOLD,function()
			if tok==Q.hTok and fbDrag and not fbMoved and not fbLong and alive then
				fbLong=true
				longPress(i)
			end
		end)
		i.Changed:Connect(function()
			if i.UserInputState==Enum.UserInputState.End then
				fbDrag=false
				Q.hTok=Q.hTok+1
				Q.chargeCancel()
				if Q.rgMode=="slide" then Q.rgEnd() end
				tween(fbScale,0.25,{Scale=restScale()},Enum.EasingStyle.Back)
				if not fbMoved and not fbLong then
					sfx("click",0.35,1.2)
					if Q.open then
						local d=Q.D[Q.mode]
						if d and d.tap then d.tap() end
					else
						setUiVisible(not uiVisible)
					end
				end
			end
		end)
	end
end)

connect(UIS.InputChanged,function(i)
	-- dragging the button
	if fbDrag and not fbLong and isMove(i) then
		local d=i.Position-fbStart
		if not fbMoved and d.Magnitude>6 then
			fbMoved=true
			Q.chargeCancel()
		end
		if fbMoved then
			local nx,ny=Q.clampFb(fbPos0.X.Offset+d.X,fbPos0.Y.Offset+d.Y)
			fb.Position=UDim2.fromOffset(nx,ny)
		end
	end
	-- dragging around the ring
	if Q.rg and isMove(i) then
		local d=Vector2.new(i.Position.X-Q.rgP0.X,i.Position.Y-Q.rgP0.Y)
		if Q.rgMode=="ring" then
			local c=Vector2.new(fb.Position.X.Offset,fb.Position.Y.Offset)
			Q.ringTo(Q.rgG0+d-c)
		elseif d.Magnitude>24 then
			Q.ringTo(d)
		end
	end
end)

-- per-frame: everything that follows the button + the dial animations
connect(RunService.RenderStepped,function(dt)
	local t=os.clock()
	Q.chg.Position=fb.Position
	if Q.charging then Q.chargeUpdate() end
	for m=1,4 do
		local d=Q.D[m]
		d.root.Position=fb.Position
		if d.root.Visible then d.frame(t,dt) end
	end
end)

fbBtn.MouseEnter:Connect(function()
	if UIS.MouseEnabled and not fbDrag and fbScale.Scale>0.5 then
		tween(fbScale,0.15,{Scale=restScale()*1.1})
		sfx("tick",0.1,1.8)
	end
end)
fbBtn.MouseLeave:Connect(function()
	if not fbDrag and fbScale.Scale>0.5 then tween(fbScale,0.15,{Scale=restScale()}) end
end)

-- keyboard shortcut
connect(UIS.InputBegan,function(i,gp)
	if gp then return end
	if i.KeyCode==Enum.KeyCode.RightShift then
		setUiVisible(not uiVisible)
	end
end)
end -- [E:float]


-------------------------------------------------- FILES  (executor workspace folders + GitHub downloads)
-- workspace/XyclopXR/Music              <- put your .mp3 / .ogg songs here (the music player scans it)
-- workspace/XyclopXR/DvplPF/Profile.png <- maker picture shown on the Credits page
-- Both folders are created automatically and filled from GitHub the first time the script runs.
do -- [S:files]
local DIR="XyclopXR"
local RAW="https://raw.githubusercontent.com/bosslovecheese085-bit/XyclopXR/main/"
S.fs={
	dir=DIR,music=DIR.."/Music",pfDir=DIR.."/DvplPF",pf=DIR.."/DvplPF/Profile.png",
	pfUrl=RAW.."DvplPF/Profile.png",keepUrl=RAW.."music/.gitkeep",ready=false}

-- body of an URL (may be an empty string) or nil when the request failed
function S.http(url)
	local ok,res=pcall(function()
		local req=(syn and syn.request) or http_request or request or (fluxus and fluxus.request)
		if req then
			local r=req({Url=url,Method="GET"})
			if r and (r.StatusCode==nil or r.StatusCode==200) then return r.Body end
			return nil
		end
		return game:HttpGet(url)
	end)
	if ok and type(res)=="string" then return res end
	return nil
end
-- local file -> content id that a Sound / ImageLabel can use (nil when the executor cannot do it)
function S.asset(path)
	local fn=getcustomasset or getsynasset
	if not fn then return nil end
	local ok,res=pcall(fn,path)
	if ok and type(res)=="string" and #res>0 then return res end
	return nil
end
function S.hasFile(path)
	local ok,res=pcall(function() return isfile and isfile(path) end)
	return ok and res==true
end
local function ensureDir(p)
	pcall(function()
		if isfolder and makefolder and not isfolder(p) then makefolder(p) end
	end)
end

task.spawn(function()
	ensureDir(DIR)
	ensureDir(S.fs.music)
	ensureDir(S.fs.pfDir)
	if writefile and isfile then
		-- the music folder placeholder comes from the GitHub repo (music/.gitkeep)
		if not S.hasFile(S.fs.music.."/.gitkeep") then
			local b=S.http(S.fs.keepUrl)
			if b then pcall(writefile,S.fs.music.."/.gitkeep",b) end
		end
		-- the profile picture: downloaded, and replaced when the repo has a newer one
		local b=S.http(S.fs.pfUrl)
		if b and #b>100 then
			local same=false
			if S.hasFile(S.fs.pf) then
				local ok,old=pcall(readfile,S.fs.pf)
				same=(ok and old==b)
			end
			if not same then pcall(writefile,S.fs.pf,b) end
		end
	end
	S.fs.ready=true
	if S.onFilesReady then S.onFilesReady() end
end)
end -- [E:S:files]

-------------------------------------------------- PAGES
local pagesHolder=new("Frame",{Position=UDim2.fromOffset(0,H_MIN+1),Size=UDim2.fromOffset(W,H_OPEN-H_MIN-1-TAB_H),BackgroundTransparency=1,BorderSizePixel=0,ClipsDescendants=true,ZIndex=2},win)
local flyPage=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0},pagesHolder)
local setPage=new("ScrollingFrame",{
	Position=UDim2.fromScale(1,0),Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,
	ScrollBarThickness=3,ScrollBarImageColor3=C.White,ScrollBarImageTransparency=0.6,
	CanvasSize=UDim2.new(0,0,0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y},pagesHolder)
new("UIListLayout",{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder,HorizontalAlignment=Enum.HorizontalAlignment.Center},setPage)
new("UIPadding",{PaddingTop=UDim.new(0,10),PaddingBottom=UDim.new(0,12)},setPage)

local pages={}
pages[2]=flyPage
pages[11]=setPage

-------------------------------------------------- HOME PAGE  (dashboard)
-- hero card with your avatar, quick toggles for the main features, live FPS / ping graphs,
-- player vitals and server info. Everything is animated; the cards fly in whenever the tab opens.
-- (block-scoped: nothing in here is needed outside; it registers itself as page 1)
do -- [S:home]
local homePage=new("ScrollingFrame",{
	Position=UDim2.fromScale(0,0),Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,
	ScrollBarThickness=3,ScrollBarImageColor3=C.White,ScrollBarImageTransparency=0.6,
	CanvasSize=UDim2.new(0,0,0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y},pagesHolder)
pages[1]=homePage
new("UIListLayout",{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder,HorizontalAlignment=Enum.HorizontalAlignment.Center},homePage)
new("UIPadding",{PaddingTop=UDim.new(0,10),PaddingBottom=UDim.new(0,12)},homePage)

local GREEN,YELLOW,RED=Color3.fromRGB(110,255,170),Color3.fromRGB(255,214,70),Color3.fromRGB(255,96,110)
local StatsSvc=game:GetService("Stats")
local CW=W-24
local H={t0=os.clock(),tok=0,was=false,secs={},upd={}}

local function eb(x) -- easeOutBack
	x=math.clamp(x,0,1)-1
	return 1+2.70158*x*x*x+1.70158*x*x
end
local function sm(cur,target,dt,k) return cur+(target-cur)*math.min(1,dt*(k or 8)) end
local function pad2(n) return string.format("%02d",n) end
local function clock(s)
	s=math.floor(s)
	return string.format("%d:%s:%s",math.floor(s/3600),pad2(math.floor(s/60)%60),pad2(s%60))
end
local function lerpCol(v,lo,mid,hi,goodHigh)  -- green / yellow / red by value
	if goodHigh then
		return (v>=hi) and GREEN or ((v>=mid) and YELLOW or RED)
	end
	return (v<=lo) and GREEN or ((v<=mid) and YELLOW or RED)
end

-- a card that fades / zooms in, has a glass border and a light sheen that sweeps over it now and then
local function sect(h,order)
	local f=new("CanvasGroup",{Size=UDim2.fromOffset(CW,h),BackgroundColor3=C.White,BackgroundTransparency=0.95,BorderSizePixel=0,LayoutOrder=order,GroupTransparency=1},homePage)
	corner(f,14)
	local st=stroke(f,C.White,1,0.88)
	local sc=new("UIScale",{Scale=0.94},f)
	local sw=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(-0.3,0,0.5,0),Size=UDim2.new(0.2,0,2,0),Rotation=18,BackgroundColor3=C.White,BackgroundTransparency=0.9,BorderSizePixel=0,ZIndex=30},f)
	new("UIGradient",{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(0.5,0),NumberSequenceKeypoint.new(1,1)})},sw)
	H.secs[#H.secs+1]={f=f,sc=sc,sw=sw,st=st,ph=#H.secs*1.7}
	return f
end
local function cap(parent,key)
	return bindText(label({Position=UDim2.fromOffset(14,9),Size=UDim2.fromOffset(180,14),Text="",TextSize=10,Font=Enum.Font.GothamBlack,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},parent),key)
end
local function blob(parent,x,y,d,rot,dx,dy,dur)
	local h=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(d,d),BackgroundTransparency=1,BorderSizePixel=0},parent)
	for k=1,3 do
		local s=d*(1-(k-1)*0.28)
		local c=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(s,s),BackgroundColor3=C.White,BackgroundTransparency=0.93-(k-1)*0.02,BorderSizePixel=0},h)
		corner(c,999) tgrad(c,rot)
	end
	TS:Create(h,TweenInfo.new(dur,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Position=UDim2.fromOffset(x+dx,y+dy)}):Play()
end

------------------------------------------------ 1) hero: avatar with rings, name with a moving shine, status chips
do
local c=sect(138,1)
blob(c,30,28,150,45,26,-12,6)
blob(c,290,120,150,225,-30,-14,7)
-- drifting sparkles
for n=1,7 do
	task.spawn(function()
		local rnd=Random.new(n*29+3)
		local sz=rnd:NextInteger(2,4)
		local d=new("Frame",{Size=UDim2.fromOffset(sz,sz),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},c)
		corner(d,999) tgrad(d,0)
		task.wait(rnd:NextNumber(0,3))
		while alive and d.Parent do
			local x=rnd:NextNumber(0.05,0.95)
			local dur=rnd:NextNumber(5,9)
			d.Position=UDim2.fromScale(x,1.02)
			d.BackgroundTransparency=1
			tween(d,dur,{Position=UDim2.fromScale(x+rnd:NextNumber(-0.05,0.05),-0.02)},Enum.EasingStyle.Linear)
			tween(d,dur*0.25,{BackgroundTransparency=rnd:NextNumber(0.5,0.8)})
			task.wait(dur*0.75)
			tween(d,dur*0.25,{BackgroundTransparency=1})
			task.wait(dur*0.25)
		end
	end)
end

-- avatar group ----------------------------------------------------------------------
local AX,AY=62,62
local av=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(AX,AY),Size=UDim2.fromOffset(4,4),BackgroundTransparency=1,BorderSizePixel=0},c)
local avS=new("UIScale",{Scale=0},av)
local function disc(d,z)
	local f=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(d,d),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=z},av)
	corner(f,999)
	return f
end
local P={}
P.glow=disc(104,1) tgrad(P.glow,45)
-- light rays
P.rays=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),BackgroundTransparency=1,BorderSizePixel=0},av)
for k=0,5 do
	local pv=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),Rotation=k*60,BackgroundTransparency=1,BorderSizePixel=0},P.rays)
	local r=new("Frame",{AnchorPoint=Vector2.new(0.5,1),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(8+(k%2)*6,110),BackgroundColor3=C.White,BackgroundTransparency=0.9,BorderSizePixel=0},pv)
	tgrad(r,90).Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(0.4,0.6),NumberSequenceKeypoint.new(1,0.1)})
end
-- ticks with a running comet
P.NT=32
P.tk=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=2},av)
P.ticks={}
for k=1,P.NT do
	local pv=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),Rotation=(k-1)*360/P.NT,BackgroundTransparency=1,BorderSizePixel=0},P.tk)
	P.ticks[k]=new("Frame",{AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,0.5,-43),Size=UDim2.fromOffset(2,4),BackgroundColor3=C.White,BackgroundTransparency=0.4,BorderSizePixel=0},pv)
end
-- two arc rings
local function arcRing(d,th,arc)
	local f=disc(d,2)
	local s=stroke(f,C.White,th,0)
	local g=new("UIGradient",{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(arc,1),NumberSequenceKeypoint.new(1,1)})},s)
	onTheme(function() g.Color=ColorSequence.new(T.A1,T.A2) end)
	return g
end
P.arcA=arcRing(84,2,0.42)
P.arcB=arcRing(74,1.4,0.6)
-- border ring + the headshot
local ring=disc(66,3)
ring.BackgroundColor3=C.Ink
ring.BackgroundTransparency=0
local ringS=stroke(ring,C.White,3,0)
P.ringG=new("UIGradient",{},ringS)
onTheme(function()
	P.ringG.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,T.A1),ColorSequenceKeypoint.new(0.5,T.A2),ColorSequenceKeypoint.new(1,T.A1)})
end)
local avatar=new("ImageLabel",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(58,58),BackgroundColor3=C.Off,BorderSizePixel=0,Image="",ImageTransparency=1,ScaleType=Enum.ScaleType.Crop,ZIndex=4},av)
corner(avatar,999)
task.spawn(function()
	local ok,img=pcall(function()
		return Players:GetUserThumbnailAsync(player.UserId,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size150x150)
	end)
	if ok and type(img)=="string" and avatar.Parent then
		avatar.Image=img
		tween(avatar,0.5,{ImageTransparency=0})
	end
end)
-- online dot with a halo
local dotH=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,22,0.5,22),Size=UDim2.fromOffset(14,14),BackgroundColor3=GREEN,BackgroundTransparency=0.6,BorderSizePixel=0,ZIndex=5},av)
corner(dotH,999)
local dot=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,22,0.5,22),Size=UDim2.fromOffset(10,10),BackgroundColor3=GREEN,BorderSizePixel=0,ZIndex=6},av)
corner(dot,999)
stroke(dot,C.Ink,2,0)

-- text -------------------------------------------------------------------------------
bindText(label({Position=UDim2.fromOffset(124,16),Size=UDim2.fromOffset(180,12),Text="",TextSize=10,Font=Enum.Font.GothamBold,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},c),"welcome")
local name=label({Position=UDim2.fromOffset(124,30),Size=UDim2.fromOffset(184,26),Text=player.DisplayName,TextSize=21,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Left},c)
local nameG=new("UIGradient",{},name)
onTheme(function()
	nameG.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,T.A1),ColorSequenceKeypoint.new(0.5,T.A1:Lerp(C.White,0.8)),ColorSequenceKeypoint.new(1,T.A2)})
end)
label({Position=UDim2.fromOffset(124,58),Size=UDim2.fromOffset(184,14),Text="@"..player.Name,TextSize=11,Font=Enum.Font.Gotham,TextColor3=C.Text,TextXAlignment=Enum.TextXAlignment.Left},c)
-- ONLINE pill
local pill=new("Frame",{Position=UDim2.fromOffset(124,78),Size=UDim2.fromOffset(74,18),BackgroundColor3=GREEN,BackgroundTransparency=0.85,BorderSizePixel=0},c)
corner(pill,9)
stroke(pill,GREEN,1,0.5)
local pd=new("Frame",{AnchorPoint=Vector2.new(0,0.5),Position=UDim2.new(0,8,0.5,0),Size=UDim2.fromOffset(6,6),BackgroundColor3=GREEN,BorderSizePixel=0},pill)
corner(pd,999)
bindText(label({Position=UDim2.fromOffset(20,0),Size=UDim2.new(1,-24,1,0),Text="",TextSize=9,Font=Enum.Font.GothamBlack,TextColor3=GREEN,TextXAlignment=Enum.TextXAlignment.Left},pill),"hm_online")
-- session timer (top right)
H.sess=label({AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-12,0,10),Size=UDim2.fromOffset(110,12),Text="",TextSize=9,Font=Enum.Font.Code,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Right},c)

-- chips: user id / account age / executor ---------------------------------------------
local exec="Roblox"
pcall(function()
	if identifyexecutor then exec=tostring((identifyexecutor())) end
end)
local chips={}
local function chip(x,w,textFn)
	local p=new("Frame",{Position=UDim2.fromOffset(x,110),Size=UDim2.fromOffset(w,20),BackgroundColor3=C.White,BackgroundTransparency=0.93,BorderSizePixel=0},c)
	corner(p,10)
	local s=stroke(p,C.White,1,0.85)
	local l=label({Size=UDim2.fromScale(1,1),Text="",TextSize=9,Font=Enum.Font.GothamBold,TextColor3=C.Text},p)
	local sc=new("UIScale",{Scale=0},p)
	l.Text=textFn()
	chips[#chips+1]={f=p,s=s,l=l,sc=sc,fn=textFn}
end
chip(12,118,function() return "ID  "..player.UserId end)
chip(136,74,function() return player.AccountAge.." "..tr("days") end)
chip(216,88,function() return exec end)
onLang(function() for _,ch in ipairs(chips) do ch.l.Text=ch.fn() end end)

local pulseT=0
function H.upd.hero(t,dt)
	P.rays.Rotation=(t*7)%360
	P.tk.Rotation=(t*10)%360
	local head=((t*0.5)%1)*P.NT
	for k=1,P.NT do
		local dd=math.abs(k-head)
		dd=math.min(dd,P.NT-dd)
		local boost=math.max(0,1-dd/6)
		local tk=P.ticks[k]
		tk.Size=UDim2.fromOffset(2,4+5*boost)
		tk.BackgroundColor3=T.A1:Lerp(T.A2,(k-1)/P.NT):Lerp(C.White,boost*0.8)
		tk.BackgroundTransparency=0.55-0.55*boost
	end
	P.arcA.Rotation=(t*190)%360
	P.arcB.Rotation=(-t*130)%360
	P.ringG.Rotation=(t*100)%360
	local p=math.sin(t*2)
	local gs=104+8*p
	P.glow.Size=UDim2.fromOffset(gs,gs)
	P.glow.BackgroundTransparency=1-(0.2+0.05*p)
	-- online dot breathes
	local hs=14+5*(0.5+0.5*math.sin(t*3))
	dotH.Size=UDim2.fromOffset(hs,hs)
	dotH.BackgroundTransparency=0.55+0.4*(0.5+0.5*math.sin(t*3))
	pd.BackgroundTransparency=0.35*(0.5+0.5*math.sin(t*3))
	-- shine running through the name
	nameG.Offset=Vector2.new(math.sin(t*0.9)*0.7,0)
	H.sess.Text=tr("hm_session").."  "..clock(os.clock()-H.t0)
	-- a ring leaves the avatar every few seconds
	pulseT=pulseT+dt
	if pulseT>3.4 then
		pulseT=0
		shockwave(av,UDim2.fromScale(0.5,0.5),64,150,2,1.3,0,nil,0.45)
	end
end
function H.hero_play()
	avS.Scale=0
	tween(avS,0.8,{Scale=1},Enum.EasingStyle.Back)
	shockwave(av,UDim2.fromScale(0.5,0.5),40,170,2.5,1.0,0.1,nil,0.2)
	burst(av,UDim2.fromScale(0.5,0.5),16,{a1=T.A1,a2=T.A2},70)
	for i,ch in ipairs(chips) do
		ch.sc.Scale=0
		task.delay(0.35+(i-1)*0.1,function()
			if alive then tween(ch.sc,0.45,{Scale=1},Enum.EasingStyle.Back) end
		end)
	end
end
end

------------------------------------------------ 2) quick toggles (also shows what is running)
do
local c=sect(194,2)
cap(c,"hm_quick")
local grid=new("Frame",{Position=UDim2.fromOffset(8,28),Size=UDim2.fromOffset(300,156),BackgroundTransparency=1,BorderSizePixel=0},c)
new("UIGridLayout",{CellSize=UDim2.fromOffset(94,46),CellPadding=UDim2.fromOffset(9,6),SortOrder=Enum.SortOrder.LayoutOrder},grid)

local function musicOn()
	if S.mpInfo then
		local _,p=S.mpInfo()
		return p==true
	end
	return false
end
local TILES={
	{k="hm_fly",  on=function() return flying end,   fn=function() if S.toggleFly then S.toggleFly() end end},
	{k="hm_lock", on=function() return S.cb.lock end, fn=function() if S.cbToggle then S.cbToggle() end end},
	{k="hm_esp",  on=function() return S.vz.on end,   fn=function() if S.setEsp then S.setEsp(not S.vz.on) end end},
	{k="hm_light",on=function() return S.at.fb end,   fn=function() if S.setFb then S.setFb(not S.at.fb) end end},
	{k="hm_fog",  on=function() return S.at.nf end,   fn=function() if S.setNf then S.setNf(not S.at.nf) end end},
	{k="hm_nc",   on=function() return S.pl.nc end,   fn=function() if S.setNoclip then S.setNoclip(not S.pl.nc) end end},
	{k="hm_af",   on=function() return S.ms.af end,   fn=function() if S.setAf then S.setAf(not S.ms.af) end end},
	{k="hm_sl",   on=function() return S.ms.slOn end, fn=function()
		if S.setSlFeature and S.setSl then
			if not S.ms.sl then S.setSlFeature(true) end
			S.setSl(not S.ms.slOn)
		end
	end},
	{k="hm_mp",   on=musicOn,                          fn=function() if S.mpToggle then S.mpToggle() end end,music=true},
}
H.tiles={}
for idx,def in ipairs(TILES) do
	local b=new("TextButton",{LayoutOrder=idx,BackgroundColor3=C.White,BackgroundTransparency=0.93,Text="",AutoButtonColor=false,BorderSizePixel=0,ClipsDescendants=true},grid)
	corner(b,12)
	local bs=stroke(b,C.White,1,0.88)
	local fill=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},b)
	corner(fill,12)
	tgrad(fill,0)
	local dot=new("Frame",{Position=UDim2.fromOffset(10,11),Size=UDim2.fromOffset(7,7),BackgroundColor3=C.Muted,BorderSizePixel=0,ZIndex=2},b)
	corner(dot,999)
	local ttl=bindText(label({Position=UDim2.fromOffset(23,5),Size=UDim2.new(1,-28,0,16),Text="",TextSize=11,Font=Enum.Font.GothamBlack,TextColor3=C.Text,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=2},b),def.k)
	local st=label({Position=UDim2.fromOffset(10,26),Size=UDim2.new(1,-16,0,14),Text="OFF",TextSize=10,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=2},b)
	b.InputBegan:Connect(function(i) if isPress(i) then ripple(b,i) end end)
	b.Activated:Connect(function()
		sfx("click",0.4,1.2)
		def.fn()
	end)
	H.tiles[idx]={fill=fill,bs=bs,dot=dot,ttl=ttl,st=st,def=def,a=0}
end

function H.upd.tiles(t,dt)
	for i,tl in ipairs(H.tiles) do
		local on=tl.def.on()
		tl.a=sm(tl.a,on and 1 or 0,dt,9)
		local a=tl.a
		tl.fill.BackgroundTransparency=1-0.88*a
		tl.bs.Transparency=0.88-0.45*a
		tl.ttl.TextColor3=C.Text:Lerp(C.Ink,a)
		tl.st.TextColor3=C.Muted:Lerp(C.Ink,a)
		tl.dot.BackgroundColor3=C.Muted:Lerp(C.Ink,a)
		local ds=7+3*a*(0.5+0.5*math.sin(t*5+i))
		tl.dot.Size=UDim2.fromOffset(ds,ds)
		if tl.def.music then
			local nm,playing=nil,false
			if S.mpInfo then nm,playing=S.mpInfo() end
			if playing then
				tl.st.Text=nm and (#nm>11 and nm:sub(1,10).."…" or nm) or "ON"
			elseif nm then
				tl.st.Text=tr("hm_paused")
			else
				tl.st.Text=tr("hm_nofile")
			end
		else
			tl.st.Text=on and "ON" or "OFF"
		end
	end
end
end

------------------------------------------------ 3) live performance: FPS and ping sparklines
do
local c=sect(138,3)
cap(c,"hm_perf")
H.mem=label({AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-14,0,9),Size=UDim2.fromOffset(150,14),Text="",TextSize=10,Font=Enum.Font.Code,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Right},c)
local NB=28
H.graph={}
local function column(x0,cname,fmt,maxV,goodHigh,lo,mid,hi)
	local G={max=maxV,fmt=fmt,goodHigh=goodHigh,lo=lo,mid=mid,hi=hi,hist={},cur=0,bars={}}
	label({Position=UDim2.fromOffset(x0,30),Size=UDim2.fromOffset(60,12),Text=cname,TextSize=9,Font=Enum.Font.GothamBlack,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},c)
	G.val=label({Position=UDim2.fromOffset(x0,42),Size=UDim2.fromOffset(140,24),Text="–",TextSize=21,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Left},c)
	for i=1,NB do
		G.hist[i]=0
		G.bars[i]=new("Frame",{AnchorPoint=Vector2.new(0,1),Position=UDim2.fromOffset(x0+(i-1)*5,128),Size=UDim2.fromOffset(4,2),BackgroundColor3=GREEN,BorderSizePixel=0},c)
		corner(G.bars[i],2)
	end
	-- faint reference line
	new("Frame",{Position=UDim2.fromOffset(x0,128-20),Size=UDim2.fromOffset(NB*5-1,1),BackgroundColor3=C.White,BackgroundTransparency=0.93,BorderSizePixel=0},c)
	return G
end
H.graph.fps=column(14,"FPS",function(v) return tostring(math.floor(v+0.5)) end,90,true,0,30,50)
H.graph.ping=column(164,"PING",function(v) return math.floor(v+0.5).." ms" end,300,false,90,180,0)
-- moving scan line over the graphs
H.scan=new("Frame",{Position=UDim2.fromOffset(14,70),Size=UDim2.fromOffset(2,60),BackgroundColor3=C.White,BackgroundTransparency=0.7,BorderSizePixel=0},c)
new("UIGradient",{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(0.5,0),NumberSequenceKeypoint.new(1,1)}),Rotation=90},H.scan)

function H.pushSample(name,v)
	local G=H.graph[name]
	table.remove(G.hist,1)
	G.hist[NB]=v
	G.cur=v
end
function H.upd.perf(t,dt)
	for _,G in pairs(H.graph) do
		for i=1,NB do
			local v=G.hist[i]
			local target=math.clamp(v/G.max,0,1)*50+2
			local b=G.bars[i]
			local cur=b.Size.Y.Offset
			local nh=cur+(target-cur)*math.min(1,dt*10)
			b.Size=UDim2.fromOffset(4,math.floor(nh+0.5))
			local col=lerpCol(v,G.lo,G.mid,G.hi,G.goodHigh)
			b.BackgroundColor3=col
			b.BackgroundTransparency=(i==NB) and 0 or (0.35+0.4*(1-i/NB))
		end
		G.val.Text=G.fmt(G.cur)
		G.val.TextColor3=lerpCol(G.cur,G.lo,G.mid,G.hi,G.goodHigh)
	end
	H.scan.Position=UDim2.fromOffset(14+((t*40)%290),70)
end
end

------------------------------------------------ 4) player vitals: animated health bar + live stat tiles
do
local c=sect(158,4)
cap(c,"hm_player")
local track=new("Frame",{Position=UDim2.fromOffset(14,28),Size=UDim2.fromOffset(CW-28,20),BackgroundColor3=C.White,BackgroundTransparency=0.9,BorderSizePixel=0,ClipsDescendants=true},c)
corner(track,10)
local hpFill=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=GREEN,BorderSizePixel=0},track)
corner(hpFill,10)
local shine=new("Frame",{Position=UDim2.new(-0.3,0,0,0),Size=UDim2.new(0.3,0,1,0),BackgroundColor3=C.White,BackgroundTransparency=0.6,BorderSizePixel=0},hpFill)
new("UIGradient",{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(0.5,0),NumberSequenceKeypoint.new(1,1)})},shine)
local hit=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=3},track)
corner(hit,10)
H.hpL=label({Size=UDim2.fromScale(1,1),Text="–",TextSize=11,Font=Enum.Font.GothamBlack,TextColor3=C.Ink,ZIndex=4},track)
H.hp={v=1,last=1,flash=0}

local tiles={
	{k="hm_walk",  fmt=function(v) return tostring(math.floor(v*10+0.5)/10) end},
	{k="hm_jump",  fmt=function(v) return tostring(math.floor(v*10+0.5)/10) end},
	{k="hm_height",fmt=function(v) return math.floor(v+0.5).." st" end},
	{k="hm_vel",   fmt=function(v) return math.floor(v+0.5).." st/s" end},
	{k="hm_flyspd",fmt=function(v) return math.floor(v+0.5).." st/s" end},
	{k="hm_grav",  fmt=function(v) return tostring(math.floor(v+0.5)) end},
}
local grid=new("Frame",{Position=UDim2.fromOffset(8,58),Size=UDim2.fromOffset(300,92),BackgroundTransparency=1,BorderSizePixel=0},c)
new("UIGridLayout",{CellSize=UDim2.fromOffset(94,43),CellPadding=UDim2.fromOffset(9,6),SortOrder=Enum.SortOrder.LayoutOrder},grid)
H.stat={}
for idx,def in ipairs(tiles) do
	local f=new("Frame",{LayoutOrder=idx,BackgroundColor3=C.White,BackgroundTransparency=0.94,BorderSizePixel=0,ClipsDescendants=true},grid)
	corner(f,10)
	stroke(f,C.White,1,0.9)
	local ac=new("Frame",{Position=UDim2.fromOffset(0,8),Size=UDim2.fromOffset(3,27),BackgroundColor3=C.White,BorderSizePixel=0},f)
	corner(ac,2) tgrad(ac,90)
	local v=label({Position=UDim2.fromOffset(12,4),Size=UDim2.new(1,-16,0,20),Text="–",TextSize=14,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Left},f)
	bindText(label({Position=UDim2.fromOffset(12,26),Size=UDim2.new(1,-16,0,12),Text="",TextSize=9,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},f),def.k)
	H.stat[idx]={v=v,fmt=def.fmt,cur=0,target=0}
end

function H.upd.player(t,dt)
	local ch=player.Character
	local hum=ch and ch:FindFirstChildOfClass("Humanoid")
	local hrp=ch and ch:FindFirstChild("HumanoidRootPart")
	local ratio=1
	if hum then
		local hp,mhp=hum.Health,math.max(hum.MaxHealth,1)
		ratio=math.clamp(hp/mhp,0,1)
		H.hpL.Text=math.floor(hp+0.5).." / "..math.floor(mhp+0.5)
		H.stat[1].target=hum.WalkSpeed
		H.stat[2].target=hum.UseJumpPower and hum.JumpPower or hum.JumpHeight
	else
		H.hpL.Text="–"
	end
	local hpS=H.hp
	if ratio<hpS.last-0.001 then hpS.flash=1 end     -- took damage
	hpS.last=ratio
	hpS.flash=math.max(0,hpS.flash-dt*3)
	hpS.v=sm(hpS.v,ratio,dt,7)
	hpFill.Size=UDim2.fromScale(math.max(hpS.v,0.02),1)
	local col=lerpCol(hpS.v,0,0.3,0.6,true)
	-- low health: the bar pulses
	local pulse=(hpS.v<0.3) and (0.5+0.5*math.sin(t*9)) or 0
	hpFill.BackgroundColor3=col:Lerp(C.White,0.25*pulse)
	hit.BackgroundTransparency=1-0.7*hpS.flash
	shine.Position=UDim2.new(((t*0.6)%1.6)-0.3,0,0,0)
	if hrp then
		H.stat[3].target=hrp.Position.Y
		H.stat[4].target=hrp.AssemblyLinearVelocity.Magnitude
	end
	H.stat[5].target=speed
	H.stat[6].target=workspace.Gravity
	for _,s in ipairs(H.stat) do
		s.cur=sm(s.cur,s.target,dt,10)
		s.v.Text=s.fmt(s.cur)
	end
end
end

------------------------------------------------ 5) server: players ring, uptime, ids
do
local c=sect(138,5)
cap(c,"hm_server")
-- players gauge
local RX,RY=54,82
local ringH=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(RX,RY),Size=UDim2.fromOffset(4,4),BackgroundTransparency=1,BorderSizePixel=0},c)
local NR=28
H.rb={}
local spinH=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),BackgroundTransparency=1,BorderSizePixel=0},ringH)
for k=1,NR do
	local pv=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),Rotation=(k-1)*360/NR,BackgroundTransparency=1,BorderSizePixel=0},spinH)
	local b=new("Frame",{AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,0.5,-27),Size=UDim2.fromOffset(3,7),BackgroundColor3=C.White,BackgroundTransparency=0.88,BorderSizePixel=0},pv)
	corner(b,1)
	H.rb[k]=b
end
H.cnt=label({AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-4),Size=UDim2.fromOffset(60,18),Text="",TextSize=15,Font=Enum.Font.GothamBlack,TextColor3=C.White},ringH)
label({AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,10),Size=UDim2.fromOffset(60,10),Text="PLAYERS",TextSize=7,Font=Enum.Font.GothamBold,TextColor3=C.Muted},ringH)
H.rg=0

-- info lines
local gameLbl=label({Position=UDim2.fromOffset(112,28),Size=UDim2.fromOffset(196,16),Text="",TextSize=12,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Left},c)
tgrad(gameLbl,0)
task.spawn(function()
	local ok,info=pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId) end)
	if ok and type(info)=="table" and type(info.Name)=="string" and gameLbl.Parent then gameLbl.Text=info.Name end
end)
local function copy(txt)
	local fn=setclipboard or toclipboard
	if fn then
		pcall(fn,txt)
		toast(tr("hm_copied"))
	else
		toast(tr("hm_nocb"))
	end
	sfx("click",0.35,1.4)
end
local function row(y,capKey,valueFn,copyTxt)
	bindText(label({Position=UDim2.fromOffset(112,y),Size=UDim2.fromOffset(50,14),Text="",TextSize=9,Font=Enum.Font.GothamBlack,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},c),capKey)
	local v=label({Position=UDim2.fromOffset(160,y),Size=UDim2.fromOffset(copyTxt and 90 or 140,14),Text=valueFn(),TextSize=10,Font=Enum.Font.Code,TextColor3=C.Text,TextXAlignment=Enum.TextXAlignment.Left},c)
	if copyTxt then
		local b=new("TextButton",{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-12,0,y-2),Size=UDim2.fromOffset(46,18),BackgroundColor3=C.White,BackgroundTransparency=0.9,Text="",AutoButtonColor=false,BorderSizePixel=0,ClipsDescendants=true},c)
		corner(b,9)
		stroke(b,C.White,1,0.85)
		bindText(label({Size=UDim2.fromScale(1,1),Text="",TextSize=8,Font=Enum.Font.GothamBlack,TextColor3=C.Text},b),"hm_copy")
		b.InputBegan:Connect(function(i) if isPress(i) then ripple(b,i) end end)
		b.Activated:Connect(function() copy(copyTxt()) end)
	end
	return v
end
row(52,"hm_place",function() return tostring(game.PlaceId) end,function() return tostring(game.PlaceId) end)
local jobShort=(#game.JobId>0) and (game.JobId:sub(1,8).."…") or "–"
row(74,"hm_job",function() return jobShort end,function() return game.JobId end)
H.up=row(96,"hm_uptime",function() return "0:00:00" end,nil)
H.regionNote=label({Position=UDim2.fromOffset(112,116),Size=UDim2.fromOffset(196,14),Text="",TextSize=9,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},c)

function H.upd.server(t,dt)
	local n,mx=#Players:GetPlayers(),math.max(Players.MaxPlayers,1)
	H.rg=sm(H.rg,n/mx,dt,5)
	spinH.Rotation=(t*12)%360
	for k=1,NR do
		local on=((k-1)/NR)<H.rg
		local b=H.rb[k]
		local wave=0.5+0.5*math.sin(t*3-k*0.4)
		b.BackgroundColor3=on and T.A1:Lerp(T.A2,(k-1)/NR):Lerp(C.White,0.35*wave) or C.White
		b.BackgroundTransparency=on and (0.05+0.2*(1-wave)) or 0.88
		b.Size=UDim2.fromOffset(3,on and (7+3*wave) or 6)
	end
	H.cnt.Text=n.."/"..mx
	H.up.Text=clock(workspace.DistributedGameTime)
end
end

------------------------------------------------ footer
label({Size=UDim2.fromOffset(CW,16),Text="Xyclop Ultimate  ·  v3.3",TextSize=10,Font=Enum.Font.Gotham,TextColor3=C.Muted,LayoutOrder=99},homePage)

------------------------------------------------ sampling + per-frame driver + intro
local frames,fpsT=0,os.clock()
local function sample()
	local now=os.clock()
	local fps=frames/math.max(now-fpsT,0.001)
	frames=0
	fpsT=now
	H.pushSample("fps",fps)
	local okp,ping=pcall(function() return StatsSvc.Network.ServerStatsItem["Data Ping"]:GetValue() end)
	if not okp or type(ping)~="number" then ping=player:GetNetworkPing()*2000 end
	H.pushSample("ping",ping)
	local okm,mem=pcall(function() return StatsSvc:GetTotalMemoryUsageMb() end)
	H.mem.Text=(okm and type(mem)=="number") and ("MEM  "..math.floor(mem+0.5).." MB") or ""
end

local function play()
	H.tok=H.tok+1
	local my=H.tok
	for i,s in ipairs(H.secs) do
		s.f.GroupTransparency=1
		s.sc.Scale=0.92
		task.delay((i-1)*0.09,function()
			if my~=H.tok or not alive then return end
			tween(s.f,0.5,{GroupTransparency=0},Enum.EasingStyle.Quint)
			tween(s.sc,0.55,{Scale=1},Enum.EasingStyle.Back)
		end)
	end
	H.hero_play()
end

local acc=0
connect(RunService.RenderStepped,function(dt)
	frames=frames+1
	local vis=revealed and activeTab==1 and uiVisible and not minimized
	if not vis then
		H.was=false
		return
	end
	if not H.was then
		H.was=true
		play()
	end
	local t=os.clock()
	acc=acc+dt
	if acc>=0.5 then
		acc=0
		pcall(sample)
	end
	for _,fn in pairs(H.upd) do fn(t,dt) end
	-- light sheen passing over every card
	for _,s in ipairs(H.secs) do
		local ph=((t*0.18+s.ph)%4)
		s.sw.Position=UDim2.new(-0.3+ph*0.55,0,0.5,0)
	end
end)
end -- [E:home]


-------------------------------------------------- FLY PAGE
local flyCard=card(flyPage,56,10)
local dot=new("Frame",{Size=UDim2.fromOffset(8,8),Position=UDim2.new(0,20,0.5,0),AnchorPoint=Vector2.new(0.5,0.5),BackgroundColor3=C.Off,BorderSizePixel=0},flyCard)
corner(dot,999)
bindText(label({Position=UDim2.fromOffset(34,10),Size=UDim2.fromOffset(170,18),Text="",TextSize=14,TextXAlignment=Enum.TextXAlignment.Left},flyCard),"fly_mode")
local statusLbl=label({Position=UDim2.fromOffset(34,28),Size=UDim2.fromOffset(170,16),Text="",TextSize=11,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},flyCard)
onLang(function() statusLbl.Text=flying and tr("on") or tr("off") end)
onTheme(function()
	dot.BackgroundColor3=flying and T.A1 or C.Off
	statusLbl.TextColor3=flying and T.A1 or C.Muted
end)
local flySwitch=makeSwitch(flyCard,UDim2.new(1,-14,0.5,0),false)
local toggleBtn=new("TextButton",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Text="",AutoButtonColor=false,ClipsDescendants=true,ZIndex=2},flyCard)

local speedCard=card(flyPage,68,74)
bindText(label({Position=UDim2.fromOffset(16,10),Size=UDim2.fromOffset(150,16),Text="",TextSize=12,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},speedCard),"speed")
local speedValue=label({AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-16,0,7),Size=UDim2.fromOffset(80,22),Text=tostring(speed),TextSize=18,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Right},speedCard)
tgrad(speedValue,0)
local lastTick=0
local function tickSfx(a)
	local now=os.clock()
	if now-lastTick<0.06 then return end
	lastTick=now
	sfx("tick",0.22,0.8+a*1.2)
end
S.speedSlider=makeSlider({parent=speedCard,x=16,y=46,width=W-24-32,min=MIN_SPEED,max=MAX_SPEED,value=speed,onChange=function(v,a)
	speed=v
	speedValue.Text=tostring(v)
	savePref("speed",v)
	tickSfx(a)
end})
-- used by the Quick Fly dial: changes the speed from outside and keeps this slider in sync
function S.setSpeed(v)
	v=math.clamp(math.floor(v+0.5),MIN_SPEED,MAX_SPEED)
	if v==speed then return end
	speed=v
	speedValue.Text=tostring(v)
	S.speedSlider.set(v,true)
	savePref("speed",v)
end

local infoCard=card(flyPage,58,150)
bindText(label({Position=UDim2.fromOffset(16,9),Size=UDim2.fromOffset(170,14),Text="",TextSize=11,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},infoCard),"now")
local velLbl=label({Position=UDim2.fromOffset(16,24),Size=UDim2.fromOffset(180,26),Text="0 st/s",TextSize=20,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Left},infoCard)
tgrad(velLbl,0)
local function vertBtn(x,txt,dirv)
	local b=new("TextButton",{Position=UDim2.fromOffset(x,11),Size=UDim2.fromOffset(40,36),BackgroundColor3=C.White,BackgroundTransparency=0.9,Text=txt,TextSize=14,Font=Enum.Font.GothamBold,TextColor3=C.Text,AutoButtonColor=false,BorderSizePixel=0,ClipsDescendants=true},infoCard)
	corner(b,10)
	stroke(b,C.White,1,0.9)
	b.InputBegan:Connect(function(i)
		if isPress(i) then
			touchVert=dirv
			ripple(b,i)
			sfx("tick",0.3,dirv>0 and 1.4 or 0.9)
			tween(b,0.1,{BackgroundTransparency=0.7})
			i.Changed:Connect(function()
				if i.UserInputState==Enum.UserInputState.End then
					if touchVert==dirv then touchVert=0 end
					tween(b,0.15,{BackgroundTransparency=0.9})
				end
			end)
		end
	end)
	return b
end
vertBtn(212,"▲",1)
vertBtn(260,"▼",-1)

-------------------------------------------------- SETTINGS PAGE
-- (block-scoped: nothing in here is needed outside)
do -- [S:settings]
-- Language
local chips={}
local function paintChips(instant)
	for _,c in ipairs(chips) do
		local sel=(c.code==lang)
		local tp=sel and 0 or 1
		local tc=sel and C.Ink or C.Text
		if instant then
			c.fill.BackgroundTransparency=tp
			c.lbl.TextColor3=tc
		else
			tween(c.fill,0.25,{BackgroundTransparency=tp})
			tween(c.lbl,0.25,{TextColor3=tc})
		end
	end
end
local function setLang(code)
	if code==lang then return end
	lang=code
	savePref("lang",code)
	applyLang(true)
	paintChips(false)
	sfx("ping",0.35,1.3)
	for _,lg in ipairs(LANGS) do
		if lg.code==code then toast(lg.name) end
	end
end

local langCard=card(setPage,214,nil,1)
bindText(label({Position=UDim2.fromOffset(14,8),Size=UDim2.new(1,-28,0,18),Text="",TextSize=14,TextXAlignment=Enum.TextXAlignment.Left},langCard),"lang")
local langGrid=new("Frame",{Position=UDim2.fromOffset(8,32),Size=UDim2.fromOffset(300,174),BackgroundTransparency=1,BorderSizePixel=0},langCard)
new("UIGridLayout",{CellSize=UDim2.fromOffset(146,30),CellPadding=UDim2.fromOffset(8,6),SortOrder=Enum.SortOrder.LayoutOrder},langGrid)
for idx,lg in ipairs(LANGS) do
	local b=new("TextButton",{Name=lg.code,LayoutOrder=idx,BackgroundColor3=C.White,BackgroundTransparency=0.93,Text="",AutoButtonColor=false,BorderSizePixel=0,ClipsDescendants=true},langGrid)
	corner(b,10)
	local f=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},b)
	corner(f,10) tgrad(f,0)
	local l=label({Size=UDim2.fromScale(1,1),Text=lg.name,TextSize=13,TextColor3=C.Text,ZIndex=2},b)
	table.insert(chips,{code=lg.code,fill=f,lbl=l})
	b.MouseEnter:Connect(function() if UIS.MouseEnabled then sfx("tick",0.1,1.8) end end)
	b.InputBegan:Connect(function(i)
		if isPress(i) then ripple(b,i) end
	end)
	b.Activated:Connect(function()
		sfx("click",0.4,1.1)
		setLang(lg.code)
	end)
end
paintChips(true)

-- Theme colors
local swatches={}
local function paintSwatches(instant)
	for n,s in ipairs(swatches) do
		local sel=(themeIdx==n)
		local ringT=sel and 0 or 1
		local sz=sel and 34 or 30
		if instant then
			s.ring.Transparency=ringT
			s.dotF.Size=UDim2.fromOffset(sz,sz)
		else
			tween(s.ring,0.25,{Transparency=ringT})
			tween(s.dotF,0.3,{Size=UDim2.fromOffset(sz,sz)},Enum.EasingStyle.Back)
		end
	end
end
local hueSlider

local themeCard=card(setPage,240,nil,2)
bindText(label({Position=UDim2.fromOffset(14,8),Size=UDim2.new(1,-28,0,18),Text="",TextSize=14,TextXAlignment=Enum.TextXAlignment.Left},themeCard),"theme")
local swGrid=new("Frame",{Position=UDim2.fromOffset(8,32),Size=UDim2.fromOffset(300,98),BackgroundTransparency=1,BorderSizePixel=0},themeCard)
new("UIGridLayout",{CellSize=UDim2.fromOffset(44,44),CellPadding=UDim2.fromOffset(41,10),SortOrder=Enum.SortOrder.LayoutOrder,HorizontalAlignment=Enum.HorizontalAlignment.Center},swGrid)
for n,th in ipairs(THEMES) do
	local holder=new("TextButton",{LayoutOrder=n,BackgroundTransparency=1,Text="",AutoButtonColor=false,BorderSizePixel=0},swGrid)
	local ringF=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0},holder)
	corner(ringF,999)
	local ring=stroke(ringF,C.White,2,1)
	local dotF=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(30,30),BackgroundColor3=C.White,BorderSizePixel=0},holder)
	corner(dotF,999)
	grad(dotF,th[2],th[3],45)
	table.insert(swatches,{ring=ring,dotF=dotF})
	holder.Activated:Connect(function()
		sfx("click",0.4,1.2)
		if S.rainbow then S.setRainbow(false,true,true) end
		themeIdx=n
		savePref("theme",n)
		paintSwatches(false)
		setTheme(th[2],th[3])
		local h=th[2]:ToHSV()
		if hueSlider then hueSlider.set(h*360,true) end
		toast(th[1])
	end)
end
paintSwatches(true)

bindText(label({Position=UDim2.fromOffset(16,140),Size=UDim2.fromOffset(200,16),Text="",TextSize=12,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},themeCard),"hue")
local startHue=pref("hue",190)
if themeIdx>=1 and THEMES[themeIdx] then startHue=THEMES[themeIdx][2]:ToHSV()*360 end
hueSlider=makeSlider({parent=themeCard,x=16,y=174,width=W-24-32,min=0,max=360,value=startHue,rainbow=true,scroller=setPage,onChange=function(v)
	if S.rainbow then S.setRainbow(false,true,true) end
	themeIdx=0
	savePref("theme",0)
	savePref("hue",v)
	paintSwatches(false)
	local a1,a2=hueColors(v)
	setTheme(a1,a2,true)
	tickSfx(v/360)
end})

-- Rainbow theme: the theme colors cycle through the whole spectrum
local rbSwitch
do
	bindText(label({AnchorPoint=Vector2.new(0,0.5),Position=UDim2.fromOffset(16,216),Size=UDim2.fromOffset(190,18),Text="",TextSize=13,TextXAlignment=Enum.TextXAlignment.Left},themeCard),"rainbow")
	rbSwitch=makeSwitch(themeCard,UDim2.new(1,-14,0,216),S.rainbow)
	local rbBtn=new("TextButton",{Position=UDim2.fromOffset(0,198),Size=UDim2.new(1,0,0,36),BackgroundTransparency=1,Text="",AutoButtonColor=false,ClipsDescendants=true},themeCard)
	rbBtn.InputBegan:Connect(function(i) if isPress(i) then ripple(rbBtn,i) end end)
	rbBtn.Activated:Connect(function() S.setRainbow(not S.rainbow) end)
end
function S.setRainbow(on,quiet,skipRestore)
	if S.rainbow==on then return end
	S.rainbow=on
	savePref("rainbow",on)
	rbSwitch.set(on)
	if not on and not skipRestore then
		if themeIdx>=1 and THEMES[themeIdx] then
			setTheme(THEMES[themeIdx][2],THEMES[themeIdx][3])
		else
			local c1,c2=hueColors(pref("hue",190))
			setTheme(c1,c2)
		end
	end
	if not quiet then sfx("switch",0.6,on and 1.25 or 0.8) end
end
local rbAcc=0
connect(RunService.RenderStepped,function(dt)
	if not S.rainbow then return end
	local h=(os.clock()*42)%360
	T.A1=Color3.fromHSV(h/360,0.85,1)
	T.A2=Color3.fromHSV(((h+60)%360)/360,0.8,1)
	rbAcc=rbAcc+dt
	if rbAcc>0.05 then
		rbAcc=0
		applyTheme()
	end
end)

-- Sound & effects
local fxCard=card(setPage,172,nil,3)
bindText(label({Position=UDim2.fromOffset(14,8),Size=UDim2.new(1,-28,0,18),Text="",TextSize=14,TextXAlignment=Enum.TextXAlignment.Left},fxCard),"grp_fx")

bindText(label({AnchorPoint=Vector2.new(0,0.5),Position=UDim2.fromOffset(16,50),Size=UDim2.fromOffset(190,18),Text="",TextSize=13,TextXAlignment=Enum.TextXAlignment.Left},fxCard),"sfx")
local sfxSwitch=makeSwitch(fxCard,UDim2.new(1,-14,0,50),S.sfx)
local sfxBtn=new("TextButton",{Position=UDim2.fromOffset(0,32),Size=UDim2.new(1,0,0,36),BackgroundTransparency=1,Text="",AutoButtonColor=false,ClipsDescendants=true},fxCard)
sfxBtn.InputBegan:Connect(function(i) if isPress(i) then ripple(sfxBtn,i) end end)
sfxBtn.Activated:Connect(function()
	if S.sfx then sfx("switch",0.6,0.8) end
	S.sfx=not S.sfx
	sfxSwitch.set(S.sfx)
	savePref("sfx",S.sfx)
	if S.sfx then sfx("switch",0.6,1.25) end
end)

bindText(label({AnchorPoint=Vector2.new(0,0.5),Position=UDim2.fromOffset(16,82),Size=UDim2.fromOffset(150,16),Text="",TextSize=12,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},fxCard),"volume")
local volLbl=label({AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-16,0,82),Size=UDim2.fromOffset(60,18),Text=S.volume.."%",TextSize=13,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Right},fxCard)
tgrad(volLbl,0)
local volSlider=makeSlider({parent=fxCard,x=16,y=106,width=W-24-32,min=0,max=100,value=S.volume,scroller=setPage,onChange=function(v,a)
	S.volume=v
	volLbl.Text=v.."%"
	savePref("vol",v)
	tickSfx(a)
end})

bindText(label({AnchorPoint=Vector2.new(0,0.5),Position=UDim2.fromOffset(16,142),Size=UDim2.fromOffset(190,18),Text="",TextSize=13,TextXAlignment=Enum.TextXAlignment.Left},fxCard),"vfx")
local vfxSwitch=makeSwitch(fxCard,UDim2.new(1,-14,0,142),S.vfx)
local vfxBtn=new("TextButton",{Position=UDim2.fromOffset(0,124),Size=UDim2.new(1,0,0,36),BackgroundTransparency=1,Text="",AutoButtonColor=false,ClipsDescendants=true},fxCard)
vfxBtn.InputBegan:Connect(function(i) if isPress(i) then ripple(vfxBtn,i) end end)
vfxBtn.Activated:Connect(function()
	S.vfx=not S.vfx
	vfxSwitch.set(S.vfx)
	savePref("vfx",S.vfx)
	sfx("switch",0.6,S.vfx and 1.25 or 0.8)
end)

-- Loading screen style (5 styles) + preview
local ldCard=card(setPage,148,nil,4)
bindText(label({Position=UDim2.fromOffset(14,8),Size=UDim2.new(1,-28,0,18),Text="",TextSize=14,TextXAlignment=Enum.TextXAlignment.Left},ldCard),"grp_load")
local ldGrid=new("Frame",{Position=UDim2.fromOffset(8,32),Size=UDim2.fromOffset(300,106),BackgroundTransparency=1,BorderSizePixel=0},ldCard)
new("UIGridLayout",{CellSize=UDim2.fromOffset(146,30),CellPadding=UDim2.fromOffset(8,6),SortOrder=Enum.SortOrder.LayoutOrder},ldGrid)
local ldChips={}
local function paintLd(instant)
	for _,c in ipairs(ldChips) do
		local sel=(c.idx==loaderStyle)
		local tp=sel and 0 or 1
		local tc=sel and C.Ink or C.Text
		if instant then
			c.fill.BackgroundTransparency=tp
			c.lbl.TextColor3=tc
		else
			tween(c.fill,0.25,{BackgroundTransparency=tp})
			tween(c.lbl,0.25,{TextColor3=tc})
		end
	end
end
for idx,st in ipairs(LSTYLES) do
	local b=new("TextButton",{Name="ld"..idx,LayoutOrder=idx,BackgroundColor3=C.White,BackgroundTransparency=0.93,Text="",AutoButtonColor=false,BorderSizePixel=0,ClipsDescendants=true},ldGrid)
	corner(b,10)
	local f=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},b)
	corner(f,10) tgrad(f,0)
	local dotc=new("Frame",{AnchorPoint=Vector2.new(0,0.5),Position=UDim2.new(0,10,0.5,0),Size=UDim2.fromOffset(12,12),BackgroundColor3=C.White,BorderSizePixel=0,ZIndex=2},b)
	corner(dotc,999) grad(dotc,st.P.a1,st.P.a2,45)
	local l=label({Position=UDim2.fromOffset(28,0),Size=UDim2.new(1,-32,1,0),Text=st.name,TextSize=12,TextColor3=C.Text,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=2},b)
	table.insert(ldChips,{idx=idx,fill=f,lbl=l})
	b.MouseEnter:Connect(function() if UIS.MouseEnabled then sfx("tick",0.1,1.8) end end)
	b.InputBegan:Connect(function(i)
		if isPress(i) then ripple(b,i) end
	end)
	b.Activated:Connect(function()
		sfx("click",0.4,1.1)
		if loaderStyle~=idx then
			loaderStyle=idx
			savePref("loader",idx)
			paintLd(false)
			toast(st.name)
		end
	end)
end
paintLd(true)

local pvBtn=new("TextButton",{Name="ldPreview",LayoutOrder=#LSTYLES+1,BackgroundColor3=C.White,BackgroundTransparency=0.93,Text="",AutoButtonColor=false,BorderSizePixel=0,ClipsDescendants=true},ldGrid)
corner(pvBtn,10)
local pvFill=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=C.White,BackgroundTransparency=0.15,BorderSizePixel=0},pvBtn)
corner(pvFill,10) tgrad(pvFill,0)
local pvLbl=label({Size=UDim2.fromScale(1,1),Text="",TextSize=13,TextColor3=C.Ink,ZIndex=2},pvBtn)
onLang(function() pvLbl.Text="▶  "..tr("preview") end)
pvBtn.InputBegan:Connect(function(i)
	if isPress(i) then ripple(pvBtn,i) end
end)
pvBtn.Activated:Connect(function()
	if loadGui or not runLoader then return end
	sfx("click",0.4,1.3)
	task.spawn(function()
		local ok,err=pcall(runLoader,loaderStyle,true)
		if not ok then
			warn("[NeonFly] preview error: "..tostring(err))
			if loadConn then loadConn:Disconnect() loadConn=nil end
			if loadGui then loadGui:Destroy() loadGui=nil end
			if blurFx then blurFx:Destroy() blurFx=nil end
		end
	end)
end)

-- Interface (floating button on/off)
local uiCard=card(setPage,78,nil,5)
bindText(label({Position=UDim2.fromOffset(14,8),Size=UDim2.new(1,-28,0,18),Text="",TextSize=14,TextXAlignment=Enum.TextXAlignment.Left},uiCard),"grp_ui")
bindText(label({AnchorPoint=Vector2.new(0,0.5),Position=UDim2.fromOffset(16,50),Size=UDim2.fromOffset(190,18),Text="",TextSize=13,TextXAlignment=Enum.TextXAlignment.Left},uiCard),"float")
local floatSwitch=makeSwitch(uiCard,UDim2.new(1,-14,0,50),floatOn)
local floatBtn=new("TextButton",{Position=UDim2.fromOffset(0,32),Size=UDim2.new(1,0,0,36),BackgroundTransparency=1,Text="",AutoButtonColor=false,ClipsDescendants=true},uiCard)
floatBtn.InputBegan:Connect(function(i) if isPress(i) then ripple(floatBtn,i) end end)
floatBtn.Activated:Connect(function()
	sfx("switch",0.6,floatOn and 0.8 or 1.25)
	setFloat(not floatOn)
	floatSwitch.set(floatOn)
	savePref("float",floatOn)
end)

label({Size=UDim2.fromOffset(W-24,18),Text="Xyclop Ultimate  ·  v3.3",TextSize=10,Font=Enum.Font.Gotham,TextColor3=C.Muted,LayoutOrder=9},setPage)
S.addSync(function()
	sfxSwitch.set(S.sfx,true)
	vfxSwitch.set(S.vfx,true)
	floatSwitch.set(floatOn,true)
	volSlider.set(S.volume,true)
	volLbl.Text=S.volume.."%"
	paintChips(true)
	paintSwatches(true)
	paintLd(true)
	local hh=tonumber(pref("hue",190)) or 190
	if themeIdx>=1 and THEMES[themeIdx] then hh=THEMES[themeIdx][2]:ToHSV()*360 end
	hueSlider.set(hh,true)
	rbSwitch.set(S.rainbow,true)
end)
end -- [E:settings]

-------------------------------------------------- CREDITS PAGE  (maker profile picture + cinematic intro)
-- The picture is read from  workspace/XyclopXR/DvplPF/Profile.png  (downloaded from GitHub by the files block).
-- Without it (or without getcustomasset) the animated X emblem is shown instead.
-- (block-scoped: only creditsPage, crEmb, crStrokeGrad and crPlay are needed outside)
local creditsPage,crEmb,crStrokeGrad,crPlay
do -- [S:credits]
creditsPage=new("Frame",{Position=UDim2.fromScale(9,0),Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0},pagesHolder)
pages[13]=creditsPage
local function tint(c,k) return Color3.new(1,1,1):Lerp(c,k) end                 -- pastel version of a theme color
local function deepen(c) return c:Lerp(Color3.fromRGB(24,28,84),0.4) end          -- readable version on a bright background
local CW,CH=W-24,H_OPEN-H_MIN-1-TAB_H-20
local AX,AY=CW/2,76                         -- center of the picture
local crCard=new("CanvasGroup",{Position=UDim2.fromOffset(12,10),Size=UDim2.fromOffset(CW,CH),BackgroundColor3=C.White,BackgroundTransparency=0,BorderSizePixel=0},creditsPage)
corner(crCard,16)
local bgG=new("UIGradient",{Rotation=90},crCard)
onTheme(function() bgG.Color=ColorSequence.new(tint(T.A1,0.2),tint(T.A2,0.34)) end)
local gloss=new("Frame",{Size=UDim2.new(1,0,0,120),BackgroundColor3=C.White,BorderSizePixel=0},crCard)
new("UIGradient",{Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0.2),NumberSequenceKeypoint.new(1,1)})},gloss)
local crStroke=stroke(crCard,C.White,1.5,0.1)
crStrokeGrad=new("UIGradient",{},crStroke)
onTheme(function()
	crStrokeGrad.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,deepen(T.A1)),ColorSequenceKeypoint.new(0.5,deepen(T.A2)),ColorSequenceKeypoint.new(1,deepen(T.A1))})
end)

local function eb(x) -- easeOutBack
	x=math.clamp(x,0,1)-1
	return 1+2.70158*x*x*x+1.70158*x*x
end

-- progress values of the intro (all drawn in update); anim() moves one of them smoothly
local K={ray=0,glow=0,tick=0,ring=0,pic=0,orb=0,flash=0}
local kTok=0
local function anim(key,to,dur,delay,back)
	local my=kTok
	task.spawn(function()
		if delay and delay>0 then task.wait(delay) end
		if my~=kTok or not alive then return end
		local from=K[key]
		local t0=os.clock()
		while alive and my==kTok do
			local a=math.clamp((os.clock()-t0)/dur,0,1)
			local e=back and eb(a) or (1-(1-a)*(1-a))
			K[key]=from+(to-from)*e
			if a>=1 then break end
			RunService.RenderStepped:Wait()
		end
	end)
end

------------------------------------------------ background: aurora, stars, rays
do
local function blob(x,y,d,rot,dx,dy,dur)
	local h=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(d,d),BackgroundTransparency=1,BorderSizePixel=0},crCard)
	for k=1,3 do
		local s=d*(1-(k-1)*0.28)
		local c=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(s,s),BackgroundColor3=C.White,BackgroundTransparency=0.7-(k-1)*0.06,BorderSizePixel=0},h)
		corner(c,999) tgrad(c,rot)
	end
	TS:Create(h,TweenInfo.new(dur,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Position=UDim2.fromOffset(x+dx,y+dy)}):Play()
end
blob(30,190,200,45,40,-24,6)
blob(300,24,170,225,-34,26,7)
blob(200,230,150,135,-40,-16,8)
-- twinkling stars
for n=1,26 do
	task.spawn(function()
		local rnd=Random.new(n*53+9)
		local sz=rnd:NextInteger(1,3)
		local d=new("Frame",{Position=UDim2.fromOffset(rnd:NextInteger(6,CW-6),rnd:NextInteger(4,CH-6)),Size=UDim2.fromOffset(sz,sz),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},crCard)
		corner(d,999)
		onTheme(function() d.BackgroundColor3=deepen(T.A1) end)
		task.wait(rnd:NextNumber(0,3))
		while alive and d.Parent do
			tween(d,rnd:NextNumber(0.7,1.4),{BackgroundTransparency=rnd:NextNumber(0.35,0.7)})
			task.wait(rnd:NextNumber(1.2,2.4))
			tween(d,rnd:NextNumber(0.7,1.4),{BackgroundTransparency=0.97})
			task.wait(rnd:NextNumber(1.2,2.4))
		end
	end)
end
-- rising sparkles
for n=1,9 do
	task.spawn(function()
		local rnd=Random.new(n*47+5)
		local sz=rnd:NextInteger(2,4)
		local d=new("Frame",{Size=UDim2.fromOffset(sz,sz),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},crCard)
		corner(d,999) tgrad(d,0)
		task.wait(rnd:NextNumber(0,3))
		while alive and d.Parent do
			local x=rnd:NextNumber(0.05,0.95)
			local dur=rnd:NextNumber(4,8)
			d.Position=UDim2.fromScale(x,1.03)
			d.BackgroundTransparency=1
			tween(d,dur,{Position=UDim2.fromScale(x+rnd:NextNumber(-0.06,0.06),-0.03)},Enum.EasingStyle.Linear)
			tween(d,dur*0.25,{BackgroundTransparency=rnd:NextNumber(0.2,0.5)})
			task.wait(dur*0.75)
			tween(d,dur*0.25,{BackgroundTransparency=1})
			task.wait(dur*0.25)
		end
	end)
end
end

------------------------------------------------ the picture group
local av=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(AX,AY),Size=UDim2.fromOffset(4,4),BackgroundTransparency=1,BorderSizePixel=0},crCard)
local P={}      -- visual parts that update() animates

do
-- light rays behind the picture
P.rays=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),BackgroundTransparency=1,BorderSizePixel=0},av)
P.rayF={}
for k=0,9 do
	local pv=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),Rotation=k*36,BackgroundTransparency=1,BorderSizePixel=0},P.rays)
	local r=new("Frame",{AnchorPoint=Vector2.new(0.5,1),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(10+(k%3)*8,250),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},pv)
	tgrad(r,90).Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(0.35,0.5),NumberSequenceKeypoint.new(1,0)})
	P.rayF[#P.rayF+1]=r
end
-- glow discs
local function disc(d,z)
	local f=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(d,d),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=z},av)
	corner(f,999)
	return f
end
P.gA=disc(150,1) tgrad(P.gA,45)
P.gB=disc(104,1) tgrad(P.gB,225)
-- ticks with a running comet
P.NT=44
P.tk=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=2},av)
P.ticks={}
for k=1,P.NT do
	local pv=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),Rotation=(k-1)*360/P.NT,BackgroundTransparency=1,BorderSizePixel=0},P.tk)
	P.ticks[k]=new("Frame",{AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,0.5,-61),Size=UDim2.fromOffset(2,0),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},pv)
end
-- two counter-rotating arc rings
local function arcRing(d,th,arc)
	local f=disc(d,2)
	local s=stroke(f,C.White,th,1)
	local g=new("UIGradient",{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(arc,1),NumberSequenceKeypoint.new(1,1)})},s)
	onTheme(function() g.Color=ColorSequence.new(deepen(T.A1),deepen(T.A2)) end)
	return {f=f,s=s,g=g,d=d}
end
P.arcA=arcRing(108,2,0.42)
P.arcB=arcRing(94,1.4,0.6)
-- orbiting beads
P.orb=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=3},av)
P.beads={}
for k=0,4 do
	local pv=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),Rotation=k*72,BackgroundTransparency=1,BorderSizePixel=0},P.orb)
	local d=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-74),Size=UDim2.fromOffset(5,5),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},pv)
	corner(d,999) tgrad(d,45)
	P.beads[k+1]=d
end
-- border ring + the circular picture (+ emblem fallback)
P.ring=disc(84,4)
P.ring.BackgroundColor3=Color3.fromRGB(255,255,255)
P.ringS=stroke(P.ring,C.White,3,0)
P.ringG=new("UIGradient",{},P.ringS)
onTheme(function()
	P.ringG.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,deepen(T.A1)),ColorSequenceKeypoint.new(0.5,deepen(T.A2)),ColorSequenceKeypoint.new(1,deepen(T.A1))})
end)
P.pic=new("ImageLabel",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(0,0),BackgroundColor3=Color3.fromRGB(240,244,255),BorderSizePixel=0,Image="",ImageTransparency=1,ScaleType=Enum.ScaleType.Crop,Visible=false,ZIndex=5},av)
corner(P.pic,999)
P.embBg=disc(0,4)
tgrad(P.embBg,45)
P.emb=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(0,0),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=5},av)
makeXMark(P.emb,"neon")
P.flash=disc(60,8)
end

-- tap on the picture = play the intro again
local hit=new("TextButton",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(AX,AY),Size=UDim2.fromOffset(100,100),BackgroundTransparency=1,Text="",AutoButtonColor=false,ZIndex=20},crCard)

------------------------------------------------ text: name, pills, line, thanks
local nameColor=function(i,n) return deepen(T.A1):Lerp(deepen(T.A2),(i-1)/math.max(n-1,1)) end
local NAME="Code_Name_Xyclop"
local crLetters=makeLetters(crCard,NAME,20,Enum.Font.GothamBlack,158,1,nameColor,CW)
local crPills={}
do
local defs={{"DEVELOPER",84},{"XyclopXR",72},{"v3.3",44}}
local gap=8
local total=-gap
for _,d in ipairs(defs) do total=total+d[2]+gap end
local x=(CW-total)/2
for _,d in ipairs(defs) do
	local p=new("Frame",{Position=UDim2.fromOffset(x,188),Size=UDim2.fromOffset(d[2],20),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},crCard)
	corner(p,10)
	local s=stroke(p,C.White,1.2,1)
	local g=new("UIGradient",{},s)
	onTheme(function() g.Color=ColorSequence.new(deepen(T.A1),deepen(T.A2)) end)
	local l=label({Size=UDim2.fromScale(1,1),Text=d[1],TextSize=9,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextTransparency=1},p)
	local lg=new("UIGradient",{},l)
	onTheme(function() lg.Color=ColorSequence.new(deepen(T.A1),deepen(T.A2)) end)
	local sc=new("UIScale",{Scale=0},p)
	crPills[#crPills+1]={f=p,s=s,l=l,sc=sc}
	x=x+d[2]+gap
end
end
local crLine=new("Frame",{AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,214),Size=UDim2.fromOffset(0,2),BackgroundColor3=C.White,BorderSizePixel=0},crCard)
corner(crLine,2)
tgrad(crLine,0).Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(0.5,0),NumberSequenceKeypoint.new(1,1)})
local crThanks=bindText(label({AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,218),Size=UDim2.fromOffset(CW-20,14),Text="",TextSize=10,Font=Enum.Font.Gotham,TextColor3=Color3.fromRGB(70,78,124),TextTransparency=1},crCard),"cr_thanks")

------------------------------------------------ picture loading
local hasPic=false
local function tryLoad()
	if hasPic or not (S.fs and S.hasFile(S.fs.pf)) then return end
	local id=S.asset(S.fs.pf)
	if id then
		P.pic.Image=id
		P.pic.Visible=true
		hasPic=true
	end
end
tryLoad()

------------------------------------------------ per-frame animation (called from the main loop while this tab is open)
local lastPoll=0
crEmb={root=av}
function crEmb.update(t)
	local g,r,tk,pc,ob,ry,fl=K.glow,K.ring,K.tick,K.pic,K.orb,K.ray,K.flash
	if not hasPic and t-lastPoll>1 then
		lastPoll=t
		tryLoad()
	end
	local pulse=math.sin(t*2)
	-- rays
	P.rays.Rotation=(t*6)%360
	for i,f in ipairs(P.rayF) do
		f.BackgroundTransparency=1-math.clamp(0.34*ry*(0.7+0.3*math.sin(t*1.4+i)),0,1)
	end
	-- glow
	local s1=(150+8*pulse)*g
	local s2=(104-6*pulse)*g
	P.gA.Size=UDim2.fromOffset(s1,s1)
	P.gB.Size=UDim2.fromOffset(s2,s2)
	P.gA.BackgroundTransparency=1-math.clamp((0.32+0.05*pulse)*g,0,1)
	P.gB.BackgroundTransparency=1-math.clamp(0.36*g,0,1)
	-- ticks + comet
	P.tk.Rotation=(t*9)%360
	local head=((t*0.5)%1)*P.NT
	for k=1,P.NT do
		local pop=math.clamp((tk-(k-1)/P.NT*0.7)/0.3,0,1)
		local dd=math.abs(k-head)
		dd=math.min(dd,P.NT-dd)
		local boost=math.max(0,1-dd/7)
		local major=(k%4==1)
		local bar=P.ticks[k]
		bar.Size=UDim2.fromOffset(2,math.max(0,((major and 7 or 4)+6*boost)*eb(pop)))
		bar.BackgroundColor3=nameColor(k,P.NT):Lerp(Color3.fromRGB(24,28,84),boost*0.6)
		bar.BackgroundTransparency=1-pop*(0.5+0.5*boost)
	end
	-- arc rings + border ring
	local a1=108*r
	local a2=94*r
	P.arcA.f.Size=UDim2.fromOffset(a1,a1)
	P.arcB.f.Size=UDim2.fromOffset(a2,a2)
	P.arcA.s.Transparency=1-math.clamp(r,0,1)
	P.arcB.s.Transparency=1-math.clamp(r*0.8,0,1)
	P.arcA.g.Rotation=(t*190)%360
	P.arcB.g.Rotation=(-t*130)%360
	local rs=84*r
	P.ring.Size=UDim2.fromOffset(rs,rs)
	P.ring.BackgroundTransparency=1-math.clamp(r,0,1)
	P.ringS.Transparency=1-math.clamp(r*1.1,0,1)
	P.ringG.Rotation=(t*110)%360
	-- the picture (or the emblem): spins and zooms in, fades in
	local ps=74*math.max(pc,0)
	P.pic.Size=UDim2.fromOffset(ps,ps)
	P.pic.Rotation=(1-math.clamp(pc,0,1))*-220
	P.pic.ImageTransparency=1-math.clamp(pc*1.6,0,1)
	P.pic.BackgroundTransparency=1-math.clamp(pc*1.6,0,1)
	local es=46*math.max(pc,0)
	P.emb.Size=UDim2.fromOffset(es,es)
	P.emb.Rotation=(1-math.clamp(pc,0,1))*-220
	P.emb.Visible=not hasPic
	P.embBg.Size=UDim2.fromOffset(ps,ps)
	P.embBg.BackgroundTransparency=hasPic and 1 or (1-math.clamp(pc*1.6,0,1))
	-- orbit
	P.orb.Rotation=(t*45)%360
	for k,d in ipairs(P.beads) do
		local sz=(4+2*math.sin(t*3+k*1.3))*math.clamp(ob,0,1)
		d.Size=UDim2.fromOffset(sz,sz)
		d.BackgroundTransparency=1-math.clamp(ob,0,1)
	end
	-- flash
	local fs=60+240*fl
	P.flash.Size=UDim2.fromOffset(fs,fs)
	P.flash.BackgroundColor3=T.A1:Lerp(C.White,0.35)
	P.flash.BackgroundTransparency=1-math.clamp(0.7*fl,0,1)
	-- gentle float
	av.Position=UDim2.fromOffset(AX,AY+math.sin(t*1.6)*2)
end

------------------------------------------------ the intro
local ready=false
local function reset()
	kTok=kTok+1
	ready=false
	for k in pairs(K) do K[k]=0 end
	for _,l in ipairs(crLetters) do
		l.TextTransparency=1
		l.Position=UDim2.fromOffset(0,16)
	end
	for _,p in ipairs(crPills) do
		p.sc.Scale=0
		p.l.TextTransparency=1
		p.s.Transparency=1
		p.f.BackgroundTransparency=1
	end
	crLine.Size=UDim2.fromOffset(0,2)
	crThanks.TextTransparency=1
	crThanks.Position=UDim2.new(0.5,0,0,226)
end
local CH_SET="01ABCDEFGHJKLMNPQRSTUVWXYZ$#%*+=?"
function crPlay()
	reset()
	tryLoad()
	local my=kTok
	local function live() return alive and my==kTok end
	local mid=UDim2.fromScale(0.5,0.5)
	sfx("whoosh",0.25,1.8)
	anim("ray",1,1.4,0)
	anim("glow",1,1.1,0.1)
	anim("tick",1,1.0,0.25)
	-- rings open
	task.delay(0.35,function()
		if not live() then return end
		sfx("tick",0.2,0.8)
		shockwave(av,mid,40,260,2.5,0.9,0)
	end)
	anim("ring",1,0.8,0.45,true)
	-- the picture appears with a flash and a burst of particles
	task.delay(0.8,function()
		if not live() then return end
		anim("pic",1,1.0,0,true)
		anim("flash",1,0.1,0)
		anim("flash",0,0.7,0.1)
		burst(av,mid,28,{a1=T.A1,a2=T.A2},130)
		shockwave(av,mid,60,320,3.5,1.1,0)
		shockwave(av,mid,40,230,2,1.3,0.12,nil,0.3)
		sfx("ping",0.45,1.1)
		task.delay(0.12,function() if live() then sfx("ping",0.4,1.5) end end)
	end)
	anim("orb",1,0.9,1.35)
	-- name: every letter scrambles, then lands
	for i,l in ipairs(crLetters) do
		task.delay(1.35+(i-1)*0.055,function()
			if not live() then return end
			local final=NAME:sub(i,i)
			l.Position=UDim2.fromOffset(0,0)
			for _=1,5 do
				local r=math.random(1,#CH_SET)
				l.Text=CH_SET:sub(r,r)
				l.TextTransparency=0.25
				task.wait(0.04)
				if not live() then return end
			end
			l.Text=final
			tween(l,0.3,{TextTransparency=0})
			if i%3==1 then sfx("tick",0.14,1.0+i*0.05) end
		end)
	end
	local tEnd=1.35+#crLetters*0.055+0.35
	-- role pills pop in
	for i,p in ipairs(crPills) do
		task.delay(tEnd+(i-1)*0.12,function()
			if not live() then return end
			tween(p.sc,0.45,{Scale=1},Enum.EasingStyle.Back)
			tween(p.l,0.3,{TextTransparency=0})
			tween(p.s,0.3,{Transparency=0.15})
			tween(p.f,0.3,{BackgroundTransparency=0.15})
			sfx("tick",0.16,1.3+i*0.2)
		end)
	end
	-- line + thanks
	task.delay(tEnd+0.5,function()
		if not live() then return end
		tween(crLine,0.6,{Size=UDim2.fromOffset(200,2)},Enum.EasingStyle.Quint)
		sfx("ping",0.2,1.5)
	end)
	task.delay(tEnd+0.7,function()
		if live() then tween(crThanks,0.5,{TextTransparency=0,Position=UDim2.new(0.5,0,0,218)},Enum.EasingStyle.Quint) end
	end)
	task.delay(tEnd+1.0,function()
		if not live() then return end
		ready=true
		shimmerLetters(crLetters,nameColor,T.A2)
	end)
end
reset()
hit.Activated:Connect(function()
	shockwave(av,UDim2.fromScale(0.5,0.5),50,220,2.5,0.8)
	sfx("ping",0.3,1.4)
	crPlay()
end)

-- periodic shimmer across the name while the tab is open
task.spawn(function()
	while alive do
		task.wait(4)
		if alive and activeTab==13 and not minimized and uiVisible and ready then
			shimmerLetters(crLetters,nameColor,T.A2)
		end
	end
end)
end -- [E:credits]


-------------------------------------------------- UPDATE LOG PAGE
-- (block-scoped: nothing in here is needed outside; it registers itself as page 4)
-- Each entry has English text (fallback for every language) and Thai text.
do -- [S:log]
local logPage=new("ScrollingFrame",{
	Position=UDim2.fromScale(3,0),Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,
	ScrollBarThickness=3,ScrollBarImageColor3=C.White,ScrollBarImageTransparency=0.6,
	CanvasSize=UDim2.new(0,0,0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y},pagesHolder)
pages[12]=logPage
new("UIListLayout",{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder,HorizontalAlignment=Enum.HorizontalAlignment.Center},logPage)
new("UIPadding",{PaddingTop=UDim.new(0,10),PaddingBottom=UDim.new(0,12)},logPage)

local LOG={
	{v="v3.3",new=true,
		en={"The header now reads \"Made by Xyclop\" and the logo is round"},
		th={"ส่วนหัวเปลี่ยนเป็น \"Made by Xyclop\" และโลโก้เป็นทรงกลม"}},
	{v="v3.2",new=true,
		en={"New Tween tab: the camera goes top-down over the map, tap it to mark up to 10 points and travel through them",
			"5 travel styles: Linear, Smooth, Sky, Blink and Teleport, with adjustable speed, pause and loop",
			"Works in vehicles: the whole vehicle is moved together with you",
			"Fixed: the Credits intro now plays when the Credits tab opens"},
		th={"แท็บ Tween ใหม่: กล้องเปลี่ยนเป็นมุมสูงเหนือแมพ แตะปักได้สูงสุด 10 จุด แล้วเดินทางตามจุด",
			"เดินทางได้ 5 แบบ: เส้นตรง นุ่มนวล ลอยฟ้า กระโดด และวาร์ป ปรับความเร็ว หยุดพัก และวนซ้ำได้",
			"ใช้บนยานพาหนะได้: ทั้งคันจะเคลื่อนไปกับคุณ",
			"แก้บัค: อินโทรเครดิตจะเล่นเมื่อเปิดแท็บเครดิต"}},
	{v="v3.1",new=true,
		en={"New Script Hub tab: search ScriptBlox.com for scripts, see verified / key badges, views and likes, copy the page link",
			"Browse-only by design: no script content is ever downloaded or run from inside Xyclop Ultimate"},
		th={"แท็บ Script Hub ใหม่: ค้นหาสคริปต์จาก ScriptBlox.com ดูป้าย Verified / Key ยอดวิว ยอดไลก์ และคัดลอกลิงก์หน้าสคริปต์",
			"ออกแบบให้ดูอย่างเดียว: จะไม่ดาวน์โหลดหรือรันสคริปต์ใดๆ จากในตัว Xyclop Ultimate"}},
	{v="v3.0",new=true,
		en={"New loading screen: bright cinematic sky with sun rays, light streaks, confetti and sparkles, a glossy title, a charge-up riser and a final chord. 5 bright palettes in Settings",
			"New Config tab: save / load / delete profiles, auto-load on start, auto-save, undo, reset to defaults and share codes",
			"Every setting of every tab is saved in a config"},
		th={"หน้าโหลดใหม่ทั้งหมด: ท้องฟ้าสว่างแบบภาพยนตร์ มีลำแสง เส้นแสง ริบบิ้น ประกาย ตัวอักษรเงา แถบโหลดเรืองแสง เสียงไต่ระดับและคอร์ดตอนจบ มี 5 ธีมสีสว่างในหน้าตั้งค่า",
			"แท็บ Config ใหม่: บันทึก / โหลด / ลบโปรไฟล์ โหลดอัตโนมัติตอนเปิด บันทึกอัตโนมัติ ย้อนกลับ รีเซ็ตค่าเริ่มต้น และโค้ดแชร์",
			"ทุกการตั้งค่าของทุกแท็บถูกบันทึกในคอนฟิก"}},
	{v="v2.8",
		en={"New Home page: animated hero, quick toggles, live FPS / ping graphs, player vitals and server info",
			"Player tab: Noclip",
			"Misc tab: Anti Fling"},
		th={"หน้า Home ใหม่: โปรไฟล์เคลื่อนไหว สวิตช์ด่วน กราฟ FPS / ปิง สถานะผู้เล่น และข้อมูลเซิร์ฟเวอร์",
			"แท็บผู้เล่น: Noclip",
			"แท็บ Misc: Anti Fling"}},
	{v="v2.7",
		en={"Combat: hitbox expander for other players (Root / Head, size, transparency)",
			"Combat: SKIP list, skipped players are ignored by the lock",
			"Combat: a target that leaves the FOV is released and the lock jumps to the next one by priority (crosshair / nearest / farthest)"},
		th={"Combat: ขยายฮิตบ็อกซ์ผู้เล่นอื่น (Root / หัว ปรับขนาดและความโปร่งใส)",
			"Combat: รายชื่อข้าม ผู้เล่นที่ข้ามจะไม่ถูกล็อค",
			"Combat: เป้าที่ออกนอก FOV จะถูกปล่อยและล็อคเป้าถัดไปอัตโนมัติ ตามโหมด ใกล้เป้า / ใกล้สุด / ไกลสุด"}},
	{v="v2.6",
		en={"New music player on the left of the window: plays XyclopXR/Music, loop and shuffle, vinyl + visualizer",
			"Combat: NEXT button and dial arrows switch target without unlocking",
			"New Atmosphere tab: Fullbright and No Fog",
			"New Credits page with the maker picture, folders and picture are fetched from GitHub automatically"},
		th={"เครื่องเล่นเพลงใหม่ด้านซ้ายของหน้าต่าง: เล่นไฟล์จาก XyclopXR/Music ตั้งลูปและสุ่มได้ มีแผ่นเสียงและกราฟเสียง",
			"Combat: ปุ่ม NEXT และลูกศรบนวงแหวนเปลี่ยนเป้าได้โดยไม่ต้องปลดล็อค",
			"แท็บบรรยากาศใหม่: Fullbright และ No Fog",
			"หน้าเครดิตใหม่พร้อมรูปคนทำ สร้างโฟลเดอร์และดึงรูปจาก GitHub อัตโนมัติ"}},
	{v="v2.5",
		en={"New Player tab: walk speed, jump power and gravity with reset buttons",
			"4th quick dial: three liquid tubes for speed, jump and gravity",
			"Combat: LOCK ON arms instantly and locks the first target that enters the FOV. NPC lock, random body part, nearest / farthest priority, FOV circle colors",
			"New Misc tab: Shift Lock button, customizable crosshair, Anti AFK, Auto Execute, Rejoin, smallest server, server hop and server list",
			"Rainbow theme in Settings"},
		th={"แท็บ Player ใหม่: ปรับความเร็วเดิน แรงกระโดด แรงโน้มถ่วง พร้อมปุ่มรีเซ็ต",
			"วงแหวนอันที่ 4: สามหลอดปรับความเร็ว แรงกระโดด แรงโน้มถ่วง",
			"Combat: กดล็อคแล้วรอเป้าเข้า FOV ล็อคเองทันที ล็อค NPC สุ่มส่วนร่างกาย เลือกใกล้ / ไกลก่อน เปลี่ยนสีวง FOV",
			"แท็บ Misc ใหม่: ปุ่มชิฟท์ล็อค เป้าเล็งปรับแต่งได้ Anti AFK รันสคริปต์อัตโนมัติ Rejoin หาเซิร์ฟคนน้อย สุ่มเซิร์ฟ และรายชื่อเซิร์ฟเวอร์",
			"ธีมสีรุ้งในหน้าตั้งค่า"}},
	{v="v2.4",
		en={"New Combat tab: LOCK ON button, animated target marker, body part picker, wall check, ignore team, auto switch when the target dies, FOV slider and player list",
			"FOV circle drawn as an animated radar scope that reacts to lock / search / blocked",
			"New Visual tab: ESP with lines, hitbox, health bar and names, plus a color picker",
			"Hold the floating button to cycle Fly, Combat and Visual dials, each with its own ring design"},
		th={"แท็บ Combat ใหม่: ปุ่มล็อคเป้า ไอคอนบนตัวเป้าหมาย เลือกส่วนร่างกาย เช็คกำแพง ไม่สนใจทีมเดียวกัน เปลี่ยนเป้าเมื่อตายอัตโนมัติ ปรับ FOV และรายชื่อผู้เล่น",
			"วง FOV เป็นเรดาร์สโคปเคลื่อนไหว เปลี่ยนตามสถานะ ล็อค / สแกน / ถูกบัง",
			"แท็บ Visual ใหม่: ESP เส้น ฮิตบ็อกซ์ หลอดเลือด ชื่อ และเลือกสีได้",
			"กดค้างที่ปุ่มลอยเพื่อสลับวงแหวน Fly, Combat, Visual แต่ละอันหน้าตาไม่ซ้ำกัน"}},
	{v="v2.3",
		en={"New Quick Fly: press and hold the floating button, the charge ring fills up and the button turns into an instant fly button",
			"Circular speed dial around the icon with a cinematic open / close animation",
			"Drag around the ring, or hold and slide in a circle, to change the speed (synced with the Fly tab)",
			"Tap the icon to fly on / off, hold it again to close the dial"},
		th={"Quick Fly ใหม่: กดค้างที่ปุ่มลอย วงแหวนชาร์จเต็มแล้วปุ่มจะกลายเป็นปุ่มกดบินได้ทันที",
			"สไลเดอร์ความเร็วแบบวงกลมรอบไอคอน พร้อมอนิเมชั่นเปิด / ปิดสุดเท่",
			"ลากรอบวงแหวน หรือกดค้างแล้วลากเป็นวงกลมเพื่อปรับความเร็ว (ซิงก์กับแท็บบิน)",
			"แตะไอคอนเพื่อเปิด / ปิดการบิน กดค้างอีกครั้งเพื่อปิดวงแหวน"}},
	{v="v2.2",
		en={"New Home page: your avatar, name, live player stats and server stats",
			"New Update Log tab",
			"Cinematic tab-switch animation with the logo and tab name",
			"5 loading screen styles, pick one in Settings (with a Preview button)",
			"Your settings are now saved between sessions on executors that support files"},
		th={"หน้า Home ใหม่ แสดงรูปโปรไฟล์ ชื่อ และสเตตัสผู้เล่น + เซิร์ฟเวอร์แบบเรียลไทม์",
			"เพิ่มแท็บ Update Log",
			"อนิเมชั่นเปลี่ยนแท็บสุดเท่ มีโลโก้และชื่อแท็บ",
			"หน้าโหลด 5 สไตล์ เลือกได้ในตั้งค่า (มีปุ่มพรีวิว)",
			"บันทึกการตั้งค่าข้ามรอบได้ ถ้า executor รองรับการเขียนไฟล์"}},
	{v="v2.1.1",
		en={"Fixed the launch crash: attempt to call a nil value"},
		th={"แก้บั๊กสคริปต์เปิดไม่ขึ้น: attempt to call a nil value"}},
	{v="v2.1",
		en={"Floating hide / show button (and Right Shift)",
			"Resize the window by dragging the bottom-right corner",
			"Bright sky-blue cinematic loading screen",
			"Rounded bottom edge fix"},
		th={"ปุ่มลอยซ่อน / แสดงหน้าต่าง (และปุ่ม Right Shift)",
			"ลากมุมขวาล่างเพื่อปรับขนาดหน้าต่าง",
			"หน้าโหลดสีฟ้าสดแบบภาพยนตร์",
			"แก้ขอบล่างของหน้าต่างให้โค้งมน"}},
	{v="v2.0",
		en={"Fly mode with speed slider and up / down buttons",
			"8 theme colors plus a custom hue slider",
			"10 languages",
			"Sound and visual effects"},
		th={"โหมดบินปรับความเร็วได้ พร้อมปุ่มขึ้น / ลง",
			"ธีมสี 8 แบบ และปรับสีเองได้",
			"รองรับ 10 ภาษา",
			"เสียงและเอฟเฟกต์ภาพ"}},
}

local entries={}
for idx,e in ipairs(LOG) do
	local cardF=new("Frame",{LayoutOrder=idx,Size=UDim2.fromOffset(W-24,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundColor3=C.White,BackgroundTransparency=0.95,BorderSizePixel=0},logPage)
	corner(cardF,12) stroke(cardF,C.White,1,0.92)
	new("UIPadding",{PaddingTop=UDim.new(0,10),PaddingBottom=UDim.new(0,10),PaddingLeft=UDim.new(0,14),PaddingRight=UDim.new(0,14)},cardF)
	new("UIListLayout",{Padding=UDim.new(0,5),SortOrder=Enum.SortOrder.LayoutOrder},cardF)
	local head=new("Frame",{LayoutOrder=0,Size=UDim2.new(1,0,0,22),BackgroundTransparency=1,BorderSizePixel=0},cardF)
	local ver=label({Size=UDim2.new(1,-50,1,0),Text=e.v,TextSize=16,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Left},head)
	tgrad(ver,0)
	if e.new then
		local tag=new("Frame",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,0,0.5,0),Size=UDim2.fromOffset(46,18),BackgroundColor3=C.White,BorderSizePixel=0},head)
		corner(tag,9) tgrad(tag,0)
		bindText(label({Size=UDim2.fromScale(1,1),Text="",TextSize=10,Font=Enum.Font.GothamBlack,TextColor3=C.Ink},tag),"log_new")
	end
	local lbls={}
	for k=1,#e.en do
		lbls[k]=label({LayoutOrder=k,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,Text="",TextSize=12,Font=Enum.Font.Gotham,TextColor3=C.Text,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,TextTruncate=Enum.TextTruncate.None},cardF)
	end
	entries[idx]={e=e,lbls=lbls}
end
onLang(function()
	for _,en in ipairs(entries) do
		local src=en.e[lang] or en.e.en
		for k,l in ipairs(en.lbls) do
			l.Text="•  "..(src[k] or en.e.en[k])
		end
	end
end)
end -- [E:log]


-------------------------------------------------- MUSIC PLAYER  (slides out on the left of the window)
-- Plays every .mp3 / .ogg / .wav it finds in  <executor>/workspace/XyclopXR/Music
-- Needs an executor with listfiles + getcustomasset. Open / close it with the note button in the title bar.
do -- [S:music]
local fs=S.fs
local PW=206
local M={files={},sig="",idx=0,hist={},spd=0,rot=0,ap=0,seekT=0,scanT=0,lv=0,switching=false,playing=false,
	started=false,arm=0,
	vol=math.clamp(tonumber(pref("mpvol",60)) or 60,0,100),
	loop=pref("mploop","all"),shuffle=pref("mpshuf",false),open=pref("mpopen",sz0.X>=640)}
if not ({off=1,all=1,one=1})[M.loop] then M.loop="all" end
local U={rows={}}
local snd=new("Sound",{Name="XyclopMusic",Volume=M.vol/100*0.8,Looped=false},gui)

local function eb(x) -- easeOutBack
	x=math.clamp(x,0,1)-1
	return 1+2.70158*x*x*x+1.70158*x*x
end
local function fmt(s)
	s=math.max(0,math.floor(s or 0))
	return string.format("%d:%02d",math.floor(s/60),s%60)
end
local function scan()
	local out={}
	local ok,files=pcall(function()
		if listfiles and isfolder and isfolder(fs.music) then return listfiles(fs.music) end
	end)
	if ok and type(files)=="table" then
		for _,p in ipairs(files) do
			local path=tostring(p)
			local name=path:match("([^/\\]+)$")
			local ext=name and name:match("%.(%w+)$")
			ext=ext and ext:lower()
			if ext=="mp3" or ext=="ogg" or ext=="wav" then
				out[#out+1]={path=path,name=(name:gsub("%.%w+$","")),ext=ext}
			end
		end
	end
	table.sort(out,function(a,b) return a.name:lower()<b.name:lower() end)
	return out
end

------------------------------------------------ the panel (a child of the window, so it follows move / resize)
local shell=new("Frame",{Name="MusicPanel",AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0,-PW/2-10,0.5,0),Size=UDim2.new(0,PW,1,0),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0,Visible=false,ZIndex=2},main)
corner(shell,18)
grad(shell,Color3.fromRGB(26,28,48),Color3.fromRGB(10,11,19),90)
local shellS=stroke(shell,C.White,1.5,1)
local shellG=new("UIGradient",{},shellS)
onTheme(function()
	shellG.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,T.A1),ColorSequenceKeypoint.new(0.5,T.A2),ColorSequenceKeypoint.new(1,T.A1)})
end)
local pScale=new("UIScale",{Scale=0.92},shell)
local cg=new("CanvasGroup",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,GroupTransparency=1,Active=true},shell)
corner(cg,18)
local aura=new("Frame",{Size=UDim2.new(1,0,0,80),BackgroundColor3=C.White,BorderSizePixel=0},cg)
local auraG=tgrad(aura,90)
auraG.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0.8),NumberSequenceKeypoint.new(1,1)})
-- floating sparkles
for n=1,6 do
	task.spawn(function()
		local rnd=Random.new(n*37+3)
		local sz=rnd:NextInteger(2,4)
		local d=new("Frame",{Size=UDim2.fromOffset(sz,sz),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},cg)
		corner(d,999) tgrad(d,0)
		task.wait(rnd:NextNumber(0,3))
		while alive and d.Parent do
			local x=rnd:NextNumber(0.05,0.95)
			local dur=rnd:NextNumber(5,9)
			d.Position=UDim2.fromScale(x,1.02)
			d.BackgroundTransparency=1
			tween(d,dur,{Position=UDim2.fromScale(x+rnd:NextNumber(-0.05,0.05),-0.02)},Enum.EasingStyle.Linear)
			tween(d,dur*0.25,{BackgroundTransparency=rnd:NextNumber(0.55,0.8)})
			task.wait(dur*0.75)
			tween(d,dur*0.25,{BackgroundTransparency=1})
			task.wait(dur*0.25)
		end
	end)
end

------------------------------------------------ header + note button in the title bar
do
local ttl=label({Position=UDim2.fromOffset(34,8),Size=UDim2.fromOffset(90,18),Text="",TextSize=14,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Left},cg)
tgrad(ttl,0)
bindText(ttl,"mp_title")
U.count=label({AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-40,0,10),Size=UDim2.fromOffset(70,14),Text="",TextSize=10,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Right},cg)
-- little equalizer next to the title
U.hq={}
for i=1,3 do
	local b=new("Frame",{AnchorPoint=Vector2.new(0,1),Position=UDim2.fromOffset(14+(i-1)*5,22),Size=UDim2.fromOffset(3,4),BackgroundColor3=C.White,BorderSizePixel=0},cg)
	corner(b,1) tgrad(b,90)
	U.hq[i]=b
end
-- refresh button: ring + arrow head
local rb=new("TextButton",{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-10,0,5),Size=UDim2.fromOffset(24,24),BackgroundColor3=C.White,BackgroundTransparency=0.92,Text="",AutoButtonColor=false,BorderSizePixel=0,ClipsDescendants=true},cg)
corner(rb,12)
local rr=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(12,12),BackgroundTransparency=1,BorderSizePixel=0},rb)
corner(rr,999)
stroke(rr,C.Text,1.6,0)
label({AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,5,0.5,-5),Size=UDim2.fromOffset(8,8),Text="▶",TextSize=7,TextColor3=C.Text,TextTruncate=Enum.TextTruncate.None,ZIndex=3},rb)
U.rbIcon=rr
rb.InputBegan:Connect(function(i) if isPress(i) then ripple(rb,i) end end)
rb.Activated:Connect(function()
	sfx("click",0.35,1.3)
	M.scanT=0
	M.dirty=true
	tween(rr,0.5,{Rotation=rr.Rotation+360},Enum.EasingStyle.Quint)
end)
end

------------------------------------------------ now playing card: vinyl + title + visualizer
do
local card=new("Frame",{Position=UDim2.fromOffset(10,34),Size=UDim2.fromOffset(PW-20,96),BackgroundColor3=C.White,BackgroundTransparency=0.95,BorderSizePixel=0,ClipsDescendants=true},cg)
corner(card,14)
stroke(card,C.White,1,0.92)
-- vinyl
local vin=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(42,48),Size=UDim2.fromOffset(70,70),BackgroundTransparency=1,BorderSizePixel=0},card)
local halo=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(86,86),BackgroundColor3=C.White,BackgroundTransparency=0.88,BorderSizePixel=0},vin)
corner(halo,999) tgrad(halo,45)
U.halo=halo
local disc=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(16,16,24),BorderSizePixel=0},vin)
corner(disc,999)
stroke(disc,C.White,1,0.8)
U.spin=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0},disc)
for _,d in ipairs({60,52,44,36}) do
	local g=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(d,d),BackgroundTransparency=1,BorderSizePixel=0},U.spin)
	corner(g,999)
	stroke(g,C.White,1,0.9)
end
-- glints on the grooves (rotating arcs)
U.glint={}
for k,d in ipairs({66,48}) do
	local g=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(d,d),BackgroundTransparency=1,BorderSizePixel=0},U.spin)
	corner(g,999)
	local s=stroke(g,C.White,2,0.2)
	new("UIGradient",{Rotation=k*70,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0.1),NumberSequenceKeypoint.new(0.18,1),NumberSequenceKeypoint.new(0.5,1),NumberSequenceKeypoint.new(0.68,0.1),NumberSequenceKeypoint.new(0.86,1),NumberSequenceKeypoint.new(1,1)})},s)
	U.glint[k]=g
end
-- label in the middle (theme colored, with a mark so the rotation is visible) + spindle hole
local lab=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(26,26),BackgroundColor3=C.White,BorderSizePixel=0},U.spin)
corner(lab,999)
U.labG=tgrad(lab,0)
local mark=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-8),Size=UDim2.fromOffset(4,4),BackgroundColor3=C.Ink,BorderSizePixel=0},lab)
corner(mark,999)
local hole=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(6,6),BackgroundColor3=Color3.fromRGB(16,16,24),BorderSizePixel=0,ZIndex=2},disc)
corner(hole,999)
-- static glare over the disc
local glare=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromScale(1,1),BackgroundColor3=C.White,BackgroundTransparency=0.9,BorderSizePixel=0,ZIndex=3},disc)
corner(glare,999)
new("UIGradient",{Rotation=-40,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(0.42,1),NumberSequenceKeypoint.new(0.5,0),NumberSequenceKeypoint.new(0.58,1),NumberSequenceKeypoint.new(1,1)})},glare)
-- tonearm (swings onto the record while playing)
U.arm=new("Frame",{AnchorPoint=Vector2.new(0.5,0),Position=UDim2.fromOffset(70,12),Size=UDim2.fromOffset(4,4),Rotation=-50,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=4},card)
local armBar=new("Frame",{AnchorPoint=Vector2.new(0.5,0),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(3,40),BackgroundColor3=Color3.fromRGB(190,196,220),BorderSizePixel=0,ZIndex=4},U.arm)
corner(armBar,2)
local armHead=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,1),Size=UDim2.fromOffset(7,10),BackgroundColor3=C.White,BorderSizePixel=0,ZIndex=4},armBar)
corner(armHead,2)
tgrad(armHead,0)
local pivot=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(9,9),BackgroundColor3=Color3.fromRGB(190,196,220),BorderSizePixel=0,ZIndex=5},U.arm)
corner(pivot,999)

-- title (scrolls when too long) + info
U.tclip=new("Frame",{Position=UDim2.fromOffset(86,10),Size=UDim2.fromOffset(PW-20-94,18),BackgroundTransparency=1,BorderSizePixel=0,ClipsDescendants=true},card)
U.title=label({Position=UDim2.fromOffset(0,0),Size=UDim2.fromOffset(300,18),Text="",TextSize=13,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.None},U.tclip)
tgrad(U.title,0)
U.info=label({Position=UDim2.fromOffset(86,30),Size=UDim2.fromOffset(PW-20-94,12),Text="",TextSize=10,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},card)
-- visualizer: 14 bars driven by the real loudness of the sound
U.bars={}
for i=1,14 do
	local b=new("Frame",{AnchorPoint=Vector2.new(0,1),Position=UDim2.fromOffset(86+(i-1)*7,88),Size=UDim2.fromOffset(5,3),BackgroundColor3=C.White,BorderSizePixel=0},card)
	corner(b,2)
	tgrad(b,90)
	U.bars[i]=b
end
end

------------------------------------------------ seek bar + time
do
U.seek=makeSlider({parent=cg,x=12,y=140,width=PW-24,min=0,max=1000,value=0,onChange=function(v)
	M.seekT=os.clock()
	if M.idx>0 and snd.TimeLength>0 then snd.TimePosition=snd.TimeLength*v/1000 end
end})
U.cur=label({Position=UDim2.fromOffset(12,149),Size=UDim2.fromOffset(60,12),Text="0:00",TextSize=9,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},cg)
U.tot=label({AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-12,0,149),Size=UDim2.fromOffset(60,12),Text="0:00",TextSize=9,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Right},cg)
end

------------------------------------------------ controls: shuffle  prev  PLAY  next  loop
do
local function circle(x,size)
	local b=new("TextButton",{AnchorPoint=Vector2.new(0,0.5),Position=UDim2.fromOffset(x,188),Size=UDim2.fromOffset(size,size),BackgroundColor3=C.White,BackgroundTransparency=0.92,Text="",AutoButtonColor=false,BorderSizePixel=0,ClipsDescendants=true},cg)
	corner(b,size)
	b.InputBegan:Connect(function(i) if isPress(i) then ripple(b,i) end end)
	return b
end
local function arrow(parent,rot,size)
	return label({AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(size,size),Text="▶",TextSize=size,TextColor3=C.Text,Rotation=rot,TextTruncate=Enum.TextTruncate.None,ZIndex=3},parent)
end
local function bar(parent,x,w,h)
	local f=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,x,0.5,0),Size=UDim2.fromOffset(w,h),BackgroundColor3=C.Text,BorderSizePixel=0,ZIndex=3},parent)
	corner(f,1)
	return f
end

-- shuffle: two crossing lines with arrow heads
U.bShuf=circle(11,26)
U.shufParts={}
for _,r in ipairs({32,-32}) do
	local f=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(15,2),Rotation=r,BackgroundColor3=C.Text,BorderSizePixel=0,ZIndex=3},U.bShuf)
	corner(f,1)
	U.shufParts[#U.shufParts+1]=f
end
U.shufParts[3]=label({AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,6,0.5,-6),Size=UDim2.fromOffset(7,7),Text="▶",TextSize=6,TextColor3=C.Text,TextTruncate=Enum.TextTruncate.None,ZIndex=3},U.bShuf)
U.shufParts[4]=label({AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,6,0.5,6),Size=UDim2.fromOffset(7,7),Text="▶",TextSize=6,TextColor3=C.Text,TextTruncate=Enum.TextTruncate.None,ZIndex=3},U.bShuf)

-- prev / next: arrow + bar
U.bPrev=circle(43,32)
U.pvA=arrow(U.bPrev,180,13)
U.pvB=bar(U.bPrev,-7,2,11)
U.bNext=circle(131,32)
U.nxA=arrow(U.bNext,0,13)
U.nxB=bar(U.bNext,7,2,11)

-- play / pause (big, theme gradient)
U.bPlay=new("TextButton",{AnchorPoint=Vector2.new(0,0.5),Position=UDim2.fromOffset(81,188),Size=UDim2.fromOffset(44,44),BackgroundColor3=C.White,Text="",AutoButtonColor=false,BorderSizePixel=0,ClipsDescendants=true},cg)
corner(U.bPlay,44)
tgrad(U.bPlay,45)
U.bPlay.InputBegan:Connect(function(i) if isPress(i) then ripple(U.bPlay,i) end end)
U.plA=label({AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,2,0.5,0),Size=UDim2.fromOffset(18,18),Text="▶",TextSize=17,TextColor3=C.Ink,TextTruncate=Enum.TextTruncate.None,ZIndex=3},U.bPlay)
U.pause={}
for _,x in ipairs({-4,4}) do
	local f=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,x,0.5,0),Size=UDim2.fromOffset(4,15),BackgroundColor3=C.Ink,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=3},U.bPlay)
	corner(f,2)
	U.pause[#U.pause+1]=f
end

-- loop: rounded rectangle + arrow head (+ "1" in the single-track mode)
U.bLoop=circle(169,26)
U.loopRing=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(16,11),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=3},U.bLoop)
corner(U.loopRing,5)
U.loopS=stroke(U.loopRing,C.Text,1.6,0)
U.loopA=label({AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,5,0.5,-5.5),Size=UDim2.fromOffset(7,7),Text="▶",TextSize=6,TextColor3=C.Text,TextTruncate=Enum.TextTruncate.None,ZIndex=4},U.bLoop)
U.loopOne=label({AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(8,8),Text="1",TextSize=8,Font=Enum.Font.GothamBlack,TextColor3=C.Text,TextTransparency=1,ZIndex=4},U.bLoop)

U.bShuf.Activated:Connect(function() M.setShuffle(not M.shuffle) end)
U.bLoop.Activated:Connect(function() M.cycleLoop() end)
U.bPlay.Activated:Connect(function() M.toggle() end)
U.bPrev.Activated:Connect(function() M.prev() end)
U.bNext.Activated:Connect(function() M.next(false) end)
end

------------------------------------------------ volume + playlist
do
-- speaker icon
local sp=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(17,222),Size=UDim2.fromOffset(5,7),BackgroundColor3=C.Muted,BorderSizePixel=0},cg)
corner(sp,1)
label({AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(22,222),Size=UDim2.fromOffset(9,9),Text="▶",TextSize=9,TextColor3=C.Muted,Rotation=180,TextTruncate=Enum.TextTruncate.None},cg)
U.vol=makeSlider({parent=cg,x=36,y=222,width=PW-36-14,min=0,max=100,value=M.vol,onChange=function(v)
	M.vol=v
	snd.Volume=v/100*0.8
	savePref("mpvol",v)
end})
U.list=new("ScrollingFrame",{Position=UDim2.fromOffset(8,240),Size=UDim2.new(1,-16,1,-248),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=2,ScrollBarImageColor3=C.White,ScrollBarImageTransparency=0.6,CanvasSize=UDim2.new(0,0,0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y},cg)
new("UIListLayout",{Padding=UDim.new(0,3),SortOrder=Enum.SortOrder.LayoutOrder},U.list)
U.empty=label({AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,244),Size=UDim2.new(1,-24,0,64),Text="",TextSize=10,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextWrapped=true,TextTruncate=Enum.TextTruncate.None,Visible=false},cg)
end

------------------------------------------------ the toggle button in the title bar (drawn note)
do
U.mb=iconBtn(-76)
dragArea.Size=UDim2.new(1,-116,1,0)
hover(U.mb,C.White,0.8)
U.note={}
local function part(props)
	props.BackgroundColor3=C.Text
	props.BorderSizePixel=0
	props.ZIndex=2
	local f=new("Frame",props,U.mb)
	U.note[#U.note+1]=f
	return f
end
corner(part({AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,-3,0.5,5),Size=UDim2.fromOffset(8,6),Rotation=-20}),3)
corner(part({AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,1,0.5,4),Size=UDim2.fromOffset(2,12)}),1)
corner(part({AnchorPoint=Vector2.new(0,0),Position=UDim2.new(0.5,1,0.5,-8),Size=UDim2.fromOffset(6,3),Rotation=25}),1)
U.mb.Activated:Connect(function()
	M.open=not M.open
	savePref("mpopen",M.open)
	sfx("switch",0.4,M.open and 1.25 or 0.8)
	if M.open then M.dirty=true end
end)
end

------------------------------------------------ playback logic
function M.rebuild()
	for _,r in ipairs(U.rows) do r.b:Destroy() end
	U.rows={}
	for i,f in ipairs(M.files) do
		local b=new("TextButton",{LayoutOrder=i,Size=UDim2.new(1,-4,0,24),BackgroundColor3=C.White,BackgroundTransparency=0.93,Text="",AutoButtonColor=false,BorderSizePixel=0,ClipsDescendants=true},U.list)
		corner(b,8)
		local sel=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},b)
		corner(sel,8)
		tgrad(sel,0)
		label({Position=UDim2.fromOffset(7,0),Size=UDim2.fromOffset(16,24),Text=tostring(i),TextSize=9,Font=Enum.Font.Gotham,TextColor3=C.Muted,ZIndex=2},b)
		local nm=label({Position=UDim2.fromOffset(26,0),Size=UDim2.new(1,-54,1,0),Text=f.name,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=2},b)
		local eq={}
		for k=1,3 do
			local e=new("Frame",{AnchorPoint=Vector2.new(0,1),Position=UDim2.new(1,-22+(k-1)*5,1,-7),Size=UDim2.fromOffset(3,3),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=2},b)
			corner(e,1)
			eq[k]=e
		end
		b.InputBegan:Connect(function(inp) if isPress(inp) then ripple(b,inp) end end)
		b.Activated:Connect(function()
			sfx("click",0.35,1.2)
			M.load(i,true)
		end)
		U.rows[i]={b=b,sel=sel,nm=nm,eq=eq,on=false}
	end
	U.count.Text=#M.files.." "..tr("mp_tracks")
	if #M.files==0 then
		local noapi=not (getcustomasset or getsynasset) or not listfiles
		U.empty.Text=noapi and tr("mp_noapi") or (tr("mp_empty").."\n"..tr("mp_hint"))
		U.empty.Visible=true
	else
		U.empty.Visible=false
	end
end

-- starts track i (pushHist = remember the previous one for the "prev" button)
function M.load(i,pushHist)
	local f=M.files[i]
	if not f then return end
	local id=S.asset(f.path)
	if not id then
		toast(tr("mp_noapi"))
		return
	end
	if pushHist and M.idx>0 and M.idx~=i then
		M.hist[#M.hist+1]=M.idx
		if #M.hist>40 then table.remove(M.hist,1) end
	end
	M.switching=true
	pcall(function() snd:Stop() end)
	M.idx=i
	snd.SoundId=id
	snd.TimePosition=0
	snd.Looped=(M.loop=="one")
	snd:Play()
	M.started=true
	M.arm=1
	U.title.Text=f.name
	task.delay(0.3,function() M.switching=false end)
end
function M.next(auto)
	local n=#M.files
	if n==0 then return end
	local ni
	if M.shuffle then
		if n==1 then
			ni=1
		else
			repeat ni=math.random(n) until ni~=M.idx
		end
	else
		ni=M.idx+1
		if ni>n then
			if auto and M.loop=="off" then
				M.started=false
				M.playing=false
				pcall(function() snd:Stop() end)
				return
			end
			ni=1
		end
	end
	M.load(ni,true)
end
function M.prev()
	if M.idx>0 and snd.TimePosition>3 then
		snd.TimePosition=0
		return
	end
	local h=table.remove(M.hist)
	if h and M.files[h] then
		M.load(h,false)
	elseif M.idx>1 then
		M.load(M.idx-1,false)
	elseif #M.files>0 then
		M.load(#M.files,false)
	end
end
function M.toggle()
	if #M.files==0 then
		sfx("ping",0.4,0.6)
		return
	end
	sfx("click",0.35,1.2)
	if M.idx==0 or not M.started then
		M.load(M.shuffle and math.random(#M.files) or math.max(M.idx,1),false)
	elseif snd.IsPlaying then
		snd:Pause()
	elseif snd.IsPaused then
		snd:Resume()
	else
		snd:Play()
	end
end
function M.setShuffle(on)
	M.shuffle=on
	savePref("mpshuf",on)
	sfx("switch",0.4,on and 1.25 or 0.8)
end
function M.cycleLoop()
	M.loop=(M.loop=="off") and "all" or ((M.loop=="all") and "one" or "off")
	snd.Looped=(M.loop=="one")
	savePref("mploop",M.loop)
	sfx("switch",0.4,M.loop=="off" and 0.8 or 1.25)
end
snd.Ended:Connect(function()
	if M.switching or not M.started then return end
	M.next(true)
end)
S.onFilesReady=function() M.dirty=true end
-- small read-only hooks for the Home page (name of the current track, is it playing, play / pause)
function S.mpInfo()
	local f=M.files[M.idx]
	return f and f.name or nil,M.playing
end
function S.mpToggle() M.toggle() end
-- read / write the player settings (used by the Config tab)
function S.mpGet() return M.vol,M.loop,M.shuffle end
function S.mpApply(vol,loop,shuffle)
	if vol then
		M.vol=math.clamp(vol,0,100)
		snd.Volume=M.vol/100*0.8
		savePref("mpvol",M.vol)
		if U.vol then U.vol.set(M.vol,true) end
	end
	if loop=="off" or loop=="all" or loop=="one" then
		M.loop=loop
		snd.Looped=(loop=="one")
		savePref("mploop",loop)
	end
	M.shuffle=(shuffle==true)
	savePref("mpshuf",M.shuffle)
end

------------------------------------------------ per-frame animation
connect(RunService.RenderStepped,function(dt)
	local t=os.clock()
	M.playing=snd.IsPlaying
	M.arm=math.max(0,M.arm-dt*2)
	M.spd=M.spd+((M.playing and 1 or 0)-M.spd)*math.min(1,dt*3)

	-- the note button in the title bar glows while music plays
	local nc=M.playing and T.A1:Lerp(C.White,0.5+0.5*math.sin(t*5)) or C.Text
	for _,f in ipairs(U.note) do f.BackgroundColor3=nc end

	-- slide in / out
	M.ap=M.ap+((M.open and 1 or 0)-M.ap)*math.min(1,dt*9)
	local ap=M.ap
	local show=ap>0.01 and not minimized
	shell.Visible=show
	if not show then return end
	shell.Position=UDim2.new(0,-PW/2-10+(1-ap)*34,0.5,0)
	pScale.Scale=0.9+0.1*eb(ap)
	shell.BackgroundTransparency=1-0.95*ap
	shellS.Transparency=1-0.65*ap
	cg.GroupTransparency=1-ap
	shellG.Rotation=(t*50)%360

	-- rescan the folder
	M.scanT=M.scanT-dt
	if M.dirty or M.scanT<=0 then
		M.dirty=false
		M.scanT=6
		local list=scan()
		local sig=""
		for _,f in ipairs(list) do sig=sig..f.path.."|" end
		if sig~=M.sig then
			local curPath=M.files[M.idx] and M.files[M.idx].path
			M.sig=sig
			M.files=list
			M.hist={}
			M.idx=0
			if curPath then
				for i,f in ipairs(list) do if f.path==curPath then M.idx=i end end
				if M.idx==0 then
					M.started=false
					M.switching=true
					pcall(function() snd:Stop() end)
					task.delay(0.3,function() M.switching=false end)
				end
			end
			M.rebuild()
		end
	end

	-- vinyl + tonearm
	M.rot=(M.rot+dt*150*M.spd)%360
	U.spin.Rotation=M.rot
	U.labG.Rotation=(t*90*M.spd+M.rot)%360
	U.halo.BackgroundTransparency=1-(0.1+0.14*M.spd+0.05*math.sin(t*3)*M.spd+0.1*M.arm)
	local want=M.playing and -22 or -50
	U.arm.Rotation=U.arm.Rotation+(want-U.arm.Rotation)*math.min(1,dt*4)

	-- visualizer from the real loudness
	local loud=M.playing and snd.PlaybackLoudness or 0
	M.lv=M.lv+(math.clamp(loud/450,0,1)-M.lv)*math.min(1,dt*10)
	for i=1,14 do
		local shape=0.55+0.45*math.sin(math.pi*(i-0.5)/14)
		local wob=0.55+0.45*(0.5+0.5*math.sin(t*(5+i*0.7)+i*1.9))
		local h=3+(M.playing and 4*(0.5+0.5*math.sin(t*3+i)) or 0)+30*M.lv*shape*wob
		U.bars[i].Size=UDim2.fromOffset(5,math.floor(h+0.5))
		U.bars[i].BackgroundTransparency=M.playing and 0.05 or 0.6
	end
	for i=1,3 do
		U.hq[i].Size=UDim2.fromOffset(3,math.floor(4+(M.playing and (4+8*M.lv)*(0.5+0.5*math.sin(t*6+i*1.7)) or 0)))
	end

	-- title marquee + time + seek
	local f=M.files[M.idx]
	local tb=U.title.TextBounds.X
	local clipW=U.tclip.AbsoluteSize.X/math.max(uiScale.Scale,0.01)
	if tb>clipW+2 then
		local over=tb-clipW
		local ph=(t*0.35)%2
		local k=(ph<1) and ph or (2-ph)
		k=math.clamp((k-0.15)/0.7,0,1)
		U.title.Position=UDim2.fromOffset(-over*k,0)
	else
		U.title.Position=UDim2.fromOffset(0,0)
	end
	if f then
		U.info.Text=string.upper(f.ext).."  ·  "..(M.shuffle and "shuffle" or ("#"..M.idx))
		local len=snd.TimeLength
		U.cur.Text=fmt(snd.TimePosition)
		U.tot.Text=fmt(len)
		if len>0 and t-M.seekT>0.4 then
			U.seek.set(math.floor(snd.TimePosition/len*1000),true)
		end
	else
		if U.title.Text~="" then U.title.Text="" end
		U.info.Text=""
		U.cur.Text="0:00"
		U.tot.Text="0:00"
		U.seek.set(0,true)
	end
	if #M.files>0 and not f then
		U.title.Text=tr("mp_pick")
	end

	-- play / pause icon + toggle colors
	U.plA.TextTransparency=M.playing and 1 or 0
	for _,p in ipairs(U.pause) do p.BackgroundTransparency=M.playing and 0 or 1 end
	local lit=T.A1
	for _,p in ipairs(U.shufParts) do
		if p:IsA("TextLabel") then p.TextColor3=M.shuffle and lit or C.Text else p.BackgroundColor3=M.shuffle and lit or C.Text end
	end
	U.bShuf.BackgroundTransparency=M.shuffle and 0.8 or 0.92
	local lc=(M.loop=="off") and C.Muted or lit
	U.loopS.Color=lc
	U.loopA.TextColor3=lc
	U.loopOne.TextColor3=lit
	U.loopOne.TextTransparency=(M.loop=="one") and 0 or 1
	U.bLoop.BackgroundTransparency=(M.loop=="off") and 0.92 or 0.8

	-- playlist: highlight + mini equalizer on the current row
	for i,r in ipairs(U.rows) do
		local on=(i==M.idx)
		if on~=r.on then
			r.on=on
			tween(r.sel,0.25,{BackgroundTransparency=on and 0.55 or 1})
		end
		for k=1,3 do
			local e=r.eq[k]
			if on then
				e.BackgroundTransparency=0
				e.Size=UDim2.fromOffset(3,math.floor(3+(M.playing and 8*(0.5+0.5*math.sin(t*7+k*2)) or 1)))
			else
				e.BackgroundTransparency=1
			end
		end
	end
end)

gui.Destroying:Connect(function()
	pcall(function() snd:Stop() end)
end)
end -- [E:S:music]


-------------------------------------------------- COMBAT TAB  (aim lock + FOV circle + target marker)
-- (block-scoped: registers pages[4] and the S.cb* hooks the quick dial uses)
-- The lock is "arm and wait": press LOCK ON and it locks the first valid target that enters the FOV.
do -- [S:combat]
local cb=S.cb
local P1,P2=S.pal.cb1,S.pal.cb2     -- default palette (buttons / chips); circle + marker use X.cols()
local X={}
local U={}

-- shared helper: a labeled switch row (used by the Combat, Visual and Misc tabs)
function S.mkRow(parent,y,key,init,fn)
	bindText(label({AnchorPoint=Vector2.new(0,0.5),Position=UDim2.fromOffset(16,y),Size=UDim2.fromOffset(190,18),Text="",TextSize=13,TextXAlignment=Enum.TextXAlignment.Left},parent),key)
	local sw=makeSwitch(parent,UDim2.new(1,-14,0,y),init)
	local btn=new("TextButton",{Position=UDim2.fromOffset(0,y-18),Size=UDim2.new(1,0,0,36),BackgroundTransparency=1,Text="",AutoButtonColor=false,ClipsDescendants=true},parent)
	btn.InputBegan:Connect(function(i) if isPress(i) then ripple(btn,i) end end)
	btn.Activated:Connect(function() fn() end)
	return sw
end

------------------------------------------------ targets: players + (optional) NPCs
do -- [cb:core]
local PARTS={Head={"Head"},Torso={"UpperTorso","Torso"},Root={"HumanoidRootPart"},Feet={"LeftFoot","RightFoot","Left Leg","Right Leg"}}
local RND={"Head","Torso","Root","Feet"}
local rp=RaycastParams.new()
rp.FilterType=Enum.RaycastFilterType.Exclude
pcall(function() rp.RespectCanCollide=true end)
local ents={}          -- character -> entity {char,hum,plr,name}
X.npcs={}              -- model -> humanoid (filled while "Lock NPCs" has been used)

-- the body part that is aimed at right now ("Random" re-rolls every second or so)
function X.sel()
	if cb.part=="Random" then return cb.rnd end
	return cb.part
end
function X.roll()
	cb.rnd=RND[math.random(#RND)]
	cb.rndT=os.clock()+0.8+math.random()*0.8
end
function X.getPart(char,sel)
	for _,n in ipairs(PARTS[sel] or PARTS.Head) do
		local p=char:FindFirstChild(n)
		if p and p:IsA("BasePart") then return p end
	end
	return char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head")
end
function X.entOf(char,plr)
	local hum=char:FindFirstChildOfClass("Humanoid")
	local e=ents[char]
	if not e then
		if not hum then return nil end
		e={char=char,hum=hum,plr=plr,name=plr and plr.DisplayName or char.Name}
		ents[char]=e
	elseif hum and e.hum~=hum then
		e.hum=hum
	end
	return e
end
function X.prune()
	for ch in pairs(ents) do
		if not ch.Parent then ents[ch]=nil end
	end
end
function X.alive(e)
	return e.char.Parent~=nil and e.hum.Parent~=nil and e.hum.Health>0
end
function X.sameTeam(plr)
	return player.Team~=nil and plr.Team==player.Team
end
-- players on the ignore list are never targeted (and never get a bigger hitbox)
function S.cbIgnore(plr,on)
	cb.ign[plr.UserId]=on or nil
	local ids={}
	for id in pairs(cb.ign) do ids[#ids+1]=tostring(id) end
	savePref("cbign",table.concat(ids,","))
end
-- While the camera is forced onto a target the "virtual aim" (cb.V) keeps following the user's own input.
-- FOV checks are measured from it, so a target that walks away - or a camera pulled away - leaves the FOV.
function X.look()
	local c=workspace.CurrentCamera
	if cb.O and cb.V then return cb.V end
	return c.CFrame.LookVector
end
-- pixel offset of a world position from the user's aim (nil when it is behind the camera)
function X.offsetPx(pos)
	local c=workspace.CurrentCamera
	if not c then return nil end
	local o=c.CFrame.Position
	local rel=CFrame.new(o,o+X.look()):PointToObjectSpace(pos)
	if rel.Z>-0.05 then return nil end
	local f=(c.ViewportSize.Y/2)/math.tan(math.rad(c.FieldOfView/2))
	return Vector2.new(rel.X/-rel.Z*f,-rel.Y/-rel.Z*f)
end

-- colors of the FOV circle / marker / combat dial: idle, idle 2, locked
function X.cols()
	local h1=cb.h1
	return Color3.fromHSV(h1/360,0.72,1),Color3.fromHSV(((h1+45)%360)/360,0.75,1),Color3.fromHSV(cb.h2/360,0.84,1)
end
S.cbCols=X.cols

-- NPC tracking: every Humanoid in the workspace that does not belong to a player
do
local tracking=false
local function consider(inst)
	if inst:IsA("Humanoid") then
		local m=inst.Parent
		if m and m:IsA("Model") and not Players:GetPlayerFromCharacter(m) and m~=player.Character then
			X.npcs[m]=inst
		end
	end
end
function X.trackNpcs()
	if tracking then return end
	tracking=true
	connect(workspace.DescendantAdded,consider)
	connect(workspace.DescendantRemoving,function(inst)
		if inst:IsA("Humanoid") and inst.Parent then X.npcs[inst.Parent]=nil end
	end)
	task.spawn(function()
		local n=0
		for _,d in ipairs(workspace:GetDescendants()) do
			consider(d)
			n=n+1
			if n%1500==0 then task.wait() end
		end
	end)
end
end

S.cbTrackNpcs=X.trackNpcs

-- all entities that may be targeted right now (team filter applies to players)
function X.cands()
	local list={}
	for _,plr in ipairs(Players:GetPlayers()) do
		if plr~=player and not cb.ign[plr.UserId] and not (cb.team and X.sameTeam(plr)) then
			local ch=plr.Character
			if ch then
				local e=X.entOf(ch,plr)
				if e then list[#list+1]=e end
			end
		end
	end
	if cb.npc then
		for m,hum in pairs(X.npcs) do
			if not m.Parent or not hum.Parent then
				X.npcs[m]=nil
			elseif not Players:GetPlayerFromCharacter(m) and m~=player.Character then
				local e=X.entOf(m,nil)
				if e then list[#list+1]=e end
			end
		end
	end
	return list
end

-- characters never count as walls for the wall check
function X.buildFilter()
	local list={}
	for _,p in ipairs(Players:GetPlayers()) do
		if p.Character then list[#list+1]=p.Character end
	end
	if cb.npc then
		for m in pairs(X.npcs) do list[#list+1]=m end
	end
	rp.FilterDescendantsInstances=list
end
function X.visible(part)
	local c=workspace.CurrentCamera
	if not c then return true end
	local o=c.CFrame.Position
	return workspace:Raycast(o,part.Position-o,rp)==nil
end

-- best candidate inside the FOV circle. Priority: closest to the crosshair / nearest / farthest
function X.pick(exclude)
	local c=workspace.CurrentCamera
	if not c then return nil end
	local center=c.ViewportSize/2
	local cpos=c.CFrame.Position
	local sel=X.sel()
	if cb.wall then X.buildFilter() end
	local best,bs=nil,nil
	for _,e in ipairs(X.cands()) do
		if e~=exclude and X.alive(e) then
			local part=X.getPart(e.char,sel)
			if part then
				local off=X.offsetPx(part.Position)
				if off then
					local sd=off.Magnitude
					if sd<=cb.fov and (not cb.wall or X.visible(part)) then
						local wd=(part.Position-cpos).Magnitude
						local score=sd
						if cb.prio=="Near" then score=wd elseif cb.prio=="Far" then score=-wd end
						if bs==nil or score<bs then
							best,bs=e,score
						end
					end
				end
			end
		end
	end
	return best
end
-- every valid candidate inside the FOV, best first (used by the "next target" button)
function X.ranked(exclude)
	local c=workspace.CurrentCamera
	if not c then return {} end
	local center=c.ViewportSize/2
	local cpos=c.CFrame.Position
	local sel=X.sel()
	if cb.wall then X.buildFilter() end
	local arr={}
	for _,e in ipairs(X.cands()) do
		if e~=exclude and X.alive(e) then
			local part=X.getPart(e.char,sel)
			if part then
				local off=X.offsetPx(part.Position)
				if off then
					local sd=off.Magnitude
					if sd<=cb.fov and (not cb.wall or X.visible(part)) then
						local wd=(part.Position-cpos).Magnitude
						local score=sd
						if cb.prio=="Near" then score=wd elseif cb.prio=="Far" then score=-wd end
						arr[#arr+1]={e=e,s=score}
					end
				end
			end
		end
	end
	table.sort(arr,function(a,b) return a.s<b.s end)
	local out={}
	for i,v in ipairs(arr) do out[i]=v.e end
	return out
end
end -- [E:cb:core]

------------------------------------------------ FOV circle on screen (radar scope)
do -- [cb:fov]
local NT2=72
local GREY1,GREY2=Color3.fromRGB(150,160,190),Color3.fromRGB(110,120,150)
local Fv={fa=0,fr=cb.fov,ap=-1,c1=P1,c2=P2,flash=0,rip=0,hold=0,ox=0,oy=0}

local fov=new("Frame",{Name="FovCircle",AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),BackgroundTransparency=1,BorderSizePixel=0,Visible=false,ZIndex=3},gui)
local fScale=new("UIScale",{Scale=0.9},fov)
local function disc(z)
	local f=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=z},fov)
	corner(f,999)
	return f
end
local d1,d2,r1,r2=disc(1),disc(1),disc(2),disc(2)
local r1s=stroke(r1,C.White,1.4,1)
local r2s=stroke(r2,C.White,1,1)

local function holder(z)
	return new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=z},fov)
end
-- bezel ticks (rotate slowly, a bright comet runs around them)
local tkHold=holder(3)
local ticks={}
for k=1,NT2 do
	local rot=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),Rotation=(k-1)*360/NT2,BackgroundTransparency=1,BorderSizePixel=0},tkHold)
	ticks[k]=new("Frame",{AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0.5,-100),Size=UDim2.fromOffset(2,6),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},rot)
end
-- radar sweep: 14 fading beams trailing a rotating line
local swHold=holder(2)
local sweeps={}
for k=1,14 do
	local rot=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),Rotation=-(k-1)*3.4,BackgroundTransparency=1,BorderSizePixel=0},swHold)
	local bar=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-50),Size=UDim2.fromOffset(2,100),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},rot)
	new("UIGradient",{Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(1,1)})},bar)
	sweeps[k]=bar
end
-- tiny crosshair in the middle
local crossHold=holder(3)
local cross={}
for k=0,3 do
	local rot=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),Rotation=k*90,BackgroundTransparency=1,BorderSizePixel=0},crossHold)
	cross[k+1]=new("Frame",{AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,0.5,-5),Size=UDim2.fromOffset(2,8),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},rot)
end
local cdot=disc(3)

local function applyRadius(fr)
	Fv.ap=fr
	local d=fr*2
	d1.Size=UDim2.fromOffset(d,d)
	local s2=d*0.72
	d2.Size=UDim2.fromOffset(s2,s2)
	r1.Size=UDim2.fromOffset(d,d)
	local s3=d*0.84
	r2.Size=UDim2.fromOffset(s3,s3)
	for k=1,NT2 do ticks[k].Position=UDim2.new(0.5,0,0.5,-fr) end
	local w=math.max(2,fr*0.058)
	for k=1,14 do
		sweeps[k].Position=UDim2.new(0.5,0,0.5,-fr/2)
		sweeps[k].Size=UDim2.fromOffset(w,fr)
	end
end

function X.fovFrame(t,dt)
	local want=cb.dialOpen or (cb.showFov and (cb.lock or (activeTab==4 and uiVisible and not minimized))) or t<Fv.hold
	Fv.fa=Fv.fa+((want and 1 or 0)-Fv.fa)*math.min(1,dt*7)
	local fa=Fv.fa
	if fa<0.01 then
		fov.Visible=false
		Fv.fr=cb.fov
		Fv.ap=-1
		return
	end
	fov.Visible=true
	-- while the camera is forced onto a target, the circle slides to where the user is really aiming
	local tx,ty=0,0
	if cb.lock and cb.tgt and cb.O and cb.dev then
		local cam=workspace.CurrentCamera
		local half=(cam and cam.ViewportSize or Vector2.new(1280,720))/2
		tx=math.clamp(-cb.dev.X,-half.X,half.X)
		ty=math.clamp(-cb.dev.Y,-half.Y,half.Y)
	end
	local kp=math.min(1,dt*14)
	Fv.ox=Fv.ox+(tx-Fv.ox)*kp
	Fv.oy=Fv.oy+(ty-Fv.oy)*kp
	fov.Position=UDim2.new(0.5,Fv.ox,0.5,Fv.oy)
	Fv.fr=Fv.fr+(cb.fov-Fv.fr)*math.min(1,dt*10)
	if math.abs(Fv.fr-Fv.ap)>0.4 then applyRadius(Fv.fr) end
	local fr=Fv.fr

	local i1,i2,lk=X.cols()
	local locked=cb.lock and cb.tgt~=nil
	local searching=cb.lock and cb.tgt==nil
	local t1,t2
	if cb.lock then
		if cb.tgt then
			if cb.blocked then t1,t2=GREY1,GREY2 else t1,t2=lk,i1 end
		else
			t1,t2=i2,i2
		end
	elseif t<cb.prevLockT+0.7 then
		t1,t2=lk,i1                       -- previewing the "locked" color while its slider is moved
	else
		t1,t2=i1,i2
	end
	local kk=math.min(1,dt*8)
	Fv.c1=Fv.c1:Lerp(t1,kk)
	Fv.c2=Fv.c2:Lerp(t2,kk)
	local c1,c2=Fv.c1,Fv.c2
	Fv.flash=math.max(0,Fv.flash-dt*2.2)
	local fl=Fv.flash
	local pulse=math.sin(t*2.2)

	fScale.Scale=0.9+0.1*fa+0.04*fl
	d1.BackgroundColor3=c1
	d1.BackgroundTransparency=1-math.clamp((0.06+0.03*pulse+0.2*fl)*fa,0,1)
	d2.BackgroundColor3=c2
	d2.BackgroundTransparency=1-math.clamp((0.05+0.02*pulse+0.08*fl)*fa,0,1)
	r1s.Color=c1
	r1s.Transparency=1-math.clamp((0.6+0.3*fl)*fa,0,1)
	r2s.Color=c2
	r2s.Transparency=1-0.28*fa

	-- ticks + comet
	tkHold.Rotation=(t*(locked and 22 or 6))%360
	local head=((t*(searching and 1.1 or 0.45))%1)*NT2
	for k=1,NT2 do
		local major=(k%6==1)
		local dd=math.abs(k-head)
		dd=math.min(dd,NT2-dd)
		local boost=math.max(0,1-dd/9)
		local al=math.clamp(((major and 0.75 or 0.4)+boost*0.6+fl*0.3)*fa,0,1)
		local tk=ticks[k]
		tk.BackgroundTransparency=1-al
		tk.BackgroundColor3=c1:Lerp(c2,math.sin((k-1)/NT2*math.pi)):Lerp(C.White,boost*0.7)
		tk.Size=UDim2.fromOffset(2,(major and 12 or 6)+boost*7)
	end

	-- radar sweep (fast while searching, dim while locked)
	swHold.Rotation=(t*(searching and 220 or 75))%360
	local sa=(locked and 0.3 or 1)*fa
	for k=1,14 do
		local bar=sweeps[k]
		bar.BackgroundColor3=c1
		bar.BackgroundTransparency=1-sa*0.5*(1-(k-1)/14)^1.6
	end

	-- crosshair
	crossHold.Rotation=(t*(locked and 120 or 20))%360
	for k=1,4 do
		cross[k].BackgroundColor3=c1
		cross[k].BackgroundTransparency=1-0.55*fa
	end
	local cs=3+(locked and 3 or 0)+pulse
	cdot.Size=UDim2.fromOffset(cs,cs)
	cdot.BackgroundColor3=locked and lk or c1
	cdot.BackgroundTransparency=1-0.8*fa

	-- ripple rings while the radius is being changed
	if t-cb.fovT<0.3 and t>Fv.rip then
		Fv.rip=t+0.11
		shockwave(fov,UDim2.fromScale(0.5,0.5),fr*2,fr*2+70,1.5,0.5,0,{a1=c1},0.4)
	end
end

function X.fovFx(kind)
	Fv.hold=os.clock()+0.9
	local i1,i2,lk=X.cols()
	local mid=UDim2.fromScale(0.5,0.5)
	local d=Fv.fr*2
	if kind=="lock" then
		Fv.flash=1
		shockwave(fov,mid,d,40,3,0.5,0,{a1=lk},0.05)
		shockwave(fov,mid,60,d+90,1.5,0.7,0.15,{a1=i2},0.3)
	elseif kind=="arm" then
		Fv.flash=0.6
		shockwave(fov,mid,40,d+40,2,0.6,0,{a1=i2},0.2)
	elseif kind=="switch" then
		Fv.flash=0.7
		shockwave(fov,mid,60,d+60,2,0.5,0,{a1=i2},0.2)
	else -- "drop"
		shockwave(fov,mid,60,d+120,2,0.6,0,{a1=i1},0.3)
	end
end
end -- [E:cb:fov]

------------------------------------------------ target marker (icon on the locked target)
do -- [cb:marker]
local GREY=Color3.fromRGB(150,160,190)
local mk={}

local function arcRing(parent,d,th)
	local f=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(d,d),BackgroundTransparency=1,BorderSizePixel=0},parent)
	corner(f,999)
	local s=stroke(f,C.White,th,1)
	local g=new("UIGradient",{Color=ColorSequence.new(P1,P2),Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(0.38,1),NumberSequenceKeypoint.new(1,1)})},s)
	return s,g
end

function X.newMarker(e,part,style)
	local bb=new("BillboardGui",{Name="NeonFlyBB",Adornee=part,AlwaysOnTop=true,Size=UDim2.fromOffset(190,190),LightInfluence=0,ResetOnSpawn=false},playerGui)
	local root=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(120,120),BackgroundTransparency=1,BorderSizePixel=0},bb)
	local scl=new("UIScale",{Scale=2.4},root)
	local sA,gA=arcRing(root,100,2.2)
	local sB,gB=arcRing(root,72,1.6)

	-- four corner brackets that snap in
	local brk=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),BackgroundTransparency=1,BorderSizePixel=0},root)
	local bars={}
	for k=0,3 do
		local pv=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),Rotation=k*90,BackgroundTransparency=1,BorderSizePixel=0},brk)
		bars[#bars+1]=new("Frame",{Position=UDim2.new(0.5,-40,0.5,-40),Size=UDim2.fromOffset(14,2),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},pv)
		bars[#bars+1]=new("Frame",{Position=UDim2.new(0.5,-40,0.5,-40),Size=UDim2.fromOffset(2,14),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},pv)
	end
	-- crosshair ticks + glowing core
	local tks={}
	for k=0,3 do
		local pv=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),Rotation=k*90,BackgroundTransparency=1,BorderSizePixel=0},root)
		tks[k+1]=new("Frame",{AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,0.5,-16),Size=UDim2.fromOffset(2,9),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},pv)
	end
	local glow=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(20,20),BackgroundColor3=P1,BackgroundTransparency=1,BorderSizePixel=0},root)
	corner(glow,999)
	local dot=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(6,6),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},root)
	corner(dot,999)
	-- name / distance / health under the reticle
	local lbl=label({AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0.5,64),Size=UDim2.fromOffset(180,14),Text=e.name,TextSize=12,Font=Enum.Font.GothamBold,TextTransparency=1},bb)
	local lblS=tstroke(lbl,C.Ink,1.6)
	local hpBg=new("Frame",{AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0.5,81),Size=UDim2.fromOffset(72,5),BackgroundColor3=C.Ink,BackgroundTransparency=1,BorderSizePixel=0},bb)
	corner(hpBg,3)
	local hpFill=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(110,255,170),BackgroundTransparency=1,BorderSizePixel=0},hpBg)
	corner(hpFill,3)

	local M={e=e,part=part,bb=bb,root=root,scl=scl,sA=sA,sB=sB,gA=gA,gB=gB,brk=brk,bars=bars,tks=tks,
		glow=glow,dot=dot,lbl=lbl,lblS=lblS,hpBg=hpBg,hpFill=hpFill,age=0,a=0,dying=false,style=style,cs=-1,hp=1,acc=1}
	mk[#mk+1]=M

	-- lock-in effect
	local i1,i2,lk=X.cols()
	local mid=UDim2.fromScale(0.5,0.5)
	if style=="lock" then
		shockwave(root,mid,30,170,2.5,0.6,0,{a1=lk},0.1)
		shockwave(root,mid,20,120,1.5,0.5,0.12,{a1=i2},0.2)
		burst(root,mid,12,{a1=lk,a2=i2},70)
	else
		shockwave(root,mid,24,130,2,0.45,0,{a1=i2},0.15)
	end
	return M
end

function X.killMarker(M,style)
	if not M or M.dying then return end
	M.dying=true
	M.style=style
	if style=="kill" then
		local _,i2,lk=X.cols()
		local mid=UDim2.fromScale(0.5,0.5)
		shockwave(M.root,mid,40,190,3,0.6,0,{a1=lk},0.05)
		burst(M.root,mid,18,{a1=lk,a2=i2},80)
	end
end

local function applyAlpha(M,a)
	M.sA.Transparency=1-a
	M.sB.Transparency=1-a*0.8
	for _,b in ipairs(M.bars) do b.BackgroundTransparency=1-a end
	for _,tk in ipairs(M.tks) do tk.BackgroundTransparency=1-a*0.8 end
	M.dot.BackgroundTransparency=1-a
	M.glow.BackgroundTransparency=1-0.45*a
	M.lbl.TextTransparency=1-a
	M.lblS.Transparency=1-0.65*a
	M.hpBg.BackgroundTransparency=1-0.6*a
	M.hpFill.BackgroundTransparency=1-a
end

local function hpColor(r)
	if r>0.5 then
		return Color3.fromRGB(255,214,70):Lerp(Color3.fromRGB(110,255,170),(r-0.5)*2)
	end
	return Color3.fromRGB(255,80,90):Lerp(Color3.fromRGB(255,214,70),r*2)
end

function X.markerFrame(t,dt)
	for i=#mk,1,-1 do
		local M=mk[i]
		M.age=M.age+dt
		if M.dying then
			local kill=(M.style=="kill")
			M.a=M.a-dt*(kill and 1.7 or 4.2)
			if M.a<=0 then
				M.bb:Destroy()
				table.remove(mk,i)
			else
				M.scl.Scale=kill and (1+(1-M.a)*1.2) or (1-(1-M.a)*0.35)
				if kill then M.brk.Rotation=M.brk.Rotation+dt*260 end
				applyAlpha(M,M.a)
			end
		else
			M.a=math.min(1,M.a+dt*7)
			local blocked=cb.blocked
			local a=M.a*(blocked and 0.55 or 1)
			local _,i2,lk=X.cols()
			local c1,c2=lk,i2
			if blocked then c1,c2=GREY,GREY end
			M.gA.Color=ColorSequence.new(c1,c2)
			M.gB.Color=ColorSequence.new(c2,c1)
			M.glow.BackgroundColor3=c1
			local intro=math.max(0,1-M.age/0.55)
			M.scl.Scale=1+1.4*intro*intro
			M.gA.Rotation=(t*150)%360
			M.gB.Rotation=(-t*105)%360
			M.brk.Rotation=(t*28+170*intro)%360
			local bs=38+30*intro*intro+2*math.sin(t*4)
			local bc=C.White:Lerp(c1,math.clamp(M.age*3,0,1))
			for _,b in ipairs(M.bars) do
				b.Position=UDim2.new(0.5,-bs,0.5,-bs)
				b.BackgroundColor3=bc
			end
			for _,tk in ipairs(M.tks) do tk.BackgroundColor3=bc end
			local ds=6+3*math.sin(t*6)
			M.dot.Size=UDim2.fromOffset(ds,ds)
			local gs=18+8*math.sin(t*6+1)
			M.glow.Size=UDim2.fromOffset(gs,gs)
			applyAlpha(M,a)

			-- name / distance / health (a few times per second)
			M.acc=M.acc+dt
			if M.acc>0.15 then
				M.acc=0
				local cam=workspace.CurrentCamera
				local dist=(cam and M.part.Parent) and (cam.CFrame.Position-M.part.Position).Magnitude or 0
				M.lbl.Text=M.e.name.."  ·  "..math.floor(dist).." st"
				M.lbl.TextColor3=blocked and GREY or C.White
				if M.e.hum.Parent then M.hpT=math.clamp(M.e.hum.Health/math.max(M.e.hum.MaxHealth,1),0,1) end
			end
			M.hp=M.hp+((M.hpT or 1)-M.hp)*math.min(1,dt*8)
			M.hpFill.Size=UDim2.fromScale(M.hp,1)
			M.hpFill.BackgroundColor3=hpColor(M.hp)
		end
	end
end

function X.clearMarkers()
	for _,M in ipairs(mk) do
		if M.bb then M.bb:Destroy() end
	end
	mk={}
end
end -- [E:cb:marker]

------------------------------------------------ lock logic: arm -> wait for a target -> lock -> auto switch
do -- [cb:logic]
local curM=nil
local aimOn=false
local scan=0
local prune=0

local function aimStep()
	local c=workspace.CurrentCamera
	if not c then return end
	local E=c.CFrame
	-- the user's own aim keeps following their input even while the camera is forced onto a target
	if cb.O then
		local Er=E-E.Position
		local Or=cb.O-cb.O.Position
		cb.V=(Er*Or:Inverse()):VectorToWorldSpace(cb.V)
		if E.LookVector:Dot(cb.O.LookVector)<0.9 then cb.V=E.LookVector end   -- custom camera script: resync
	else
		cb.V=E.LookVector
	end
	if cb.snapV then
		-- a target was released: give the camera back to where the user was really aiming
		c.CFrame=CFrame.new(E.Position,E.Position+cb.snapV)
		cb.snapV=nil
		cb.O=nil
		cb.V=c.CFrame.LookVector
		return
	end
	local e=cb.tgt
	local part=e and X.getPart(e.char,X.sel())
	if not part then
		cb.O=nil
		return
	end
	if cb.wall then
		X.buildFilter()
		if not X.visible(part) then
			cb.blocked=true
			cb.O=nil
			return
		end
	end
	cb.blocked=false
	c.CFrame=CFrame.new(E.Position,part.Position)
	cb.O=c.CFrame
end
local function bindAim()
	if aimOn then return end
	aimOn=true
	pcall(function() RunService:UnbindFromRenderStep("NeonFlyAim") end)
	RunService:BindToRenderStep("NeonFlyAim",Enum.RenderPriority.Camera.Value+1,aimStep)
end
local function unbindAim()
	if not aimOn then return end
	aimOn=false
	pcall(function() RunService:UnbindFromRenderStep("NeonFlyAim") end)
end

local function spawnMarker(e,style)
	local part=X.getPart(e.char,X.sel())
	if not part then return end
	if curM then X.killMarker(curM,"drop") end
	curM=X.newMarker(e,part,style)
end
local function tgtOk(e)
	return e.char.Parent~=nil and e.hum.Parent~=nil and e.hum.Health>0 and X.getPart(e.char,X.sel())~=nil
end

-- a target was found: lock it
local function acquire(e,style)
	cb.tgt=e
	cb.blocked=false
	spawnMarker(e,style)
	X.fovFx(style=="lock" and "lock" or "switch")
	sfx("ping",0.5,style=="lock" and 1.6 or 1.2)
	sfx("switch",0.4,1.4)
	toast(tr("cb_locked").."  "..e.name)
end
-- armed: keeps scanning until something enters the FOV
local function arm()
	cb.lock=true
	cb.tgt=nil
	cb.blocked=false
	cb.O=nil
	cb.snapV=nil
	cb.outT=0
	if cb.npc then X.trackNpcs() end
	bindAim()
	X.fovFx("arm")
	sfx("switch",0.5,1.3)
	local e=X.pick(nil)
	if e then acquire(e,"lock") end
end
local function disarm()
	cb.lock=false
	cb.tgt=nil
	cb.blocked=false
	cb.O=nil
	cb.V=nil
	cb.snapV=nil
	cb.dev=nil
	cb.outT=0
	unbindAim()
	if curM then
		X.killMarker(curM,"drop")
		curM=nil
	end
	X.fovFx("drop")
	sfx("switch",0.4,0.8)
end

function S.cbToggle()
	if cb.lock then disarm() else arm() end
end
-- jump to the next target (in priority order) without unlocking; arms first if it was off
function S.cbNext()
	if not cb.lock then
		arm()
		return
	end
	local list=X.ranked(nil)
	if #list==0 then
		sfx("ping",0.4,0.6)
		X.fovFx("arm")
		return
	end
	local cur=cb.tgt
	local pick=list[1]
	if cur then
		for i,e in ipairs(list) do
			if e==cur then
				pick=list[i%#list+1]
				break
			end
		end
		if pick==cur then
			sfx("ping",0.4,0.6)
			return
		end
	end
	acquire(pick,"switch")
end
-- lock one specific player (from the player list); tapping the same player again unlocks
function S.cbLockPlayer(plr)
	if cb.ign[plr.UserId] then
		sfx("ping",0.4,0.6)
		return
	end
	local ch=plr.Character
	local e=ch and X.entOf(ch,plr)
	if not e or not X.alive(e) then
		sfx("ping",0.4,0.6)
		return
	end
	if cb.lock and cb.tgt==e then
		disarm()
	elseif cb.lock then
		acquire(e,"switch")
	else
		cb.lock=true
		cb.blocked=false
		bindAim()
		acquire(e,"lock")
	end
end

-- the target is no longer wanted (left the FOV / was put on the ignore list): jump to the best other target
-- by the chosen priority (crosshair / nearest / farthest), or fall back to scanning
local function dropTarget()
	local old=cb.tgt
	if curM then
		X.killMarker(curM,"drop")
		curM=nil
	end
	cb.tgt=nil
	cb.outT=0
	cb.dev=nil
	sfx("tick",0.35,0.7)
	local n=X.pick(old)
	if n then
		acquire(n,"switch")
	elseif cb.O and cb.V then
		cb.snapV=cb.V
		X.fovFx("drop")
	end
end

-- the current target died / left / lost its body part
local function lost()
	if curM then
		X.killMarker(curM,"kill")
		curM=nil
	end
	cb.tgt=nil
	sfx("ping",0.4,0.7)
	if cb.auto then
		local n=X.pick(nil)
		if n then acquire(n,"switch") end   -- otherwise it simply keeps scanning
	else
		disarm()
	end
end

function S.setFov(v)
	v=math.clamp(math.floor(v+0.5),30,600)
	if v==cb.fov then return end
	cb.fov=v
	cb.fovT=os.clock()
	savePref("cbfov",v)
	if S.fovUI then S.fovUI(v) end
end

connect(RunService.RenderStepped,function(dt)
	local t=os.clock()
	if cb.part=="Random" and t>cb.rndT then X.roll() end
	cb.dev=nil
	if cb.lock then
		if cb.tgt then
			if not tgtOk(cb.tgt) then
				lost()
			else
				local e=cb.tgt
				local part=X.getPart(e.char,X.sel())
				if e.plr and cb.ign[e.plr.UserId] then
					dropTarget()
				else
					-- where the target is relative to the user's real aim
					cb.dev=part and X.offsetPx(part.Position) or nil
					if cb.drop and ((not cb.dev) or cb.dev.Magnitude>cb.fov) then
						cb.outT=cb.outT+dt
						if cb.outT>0.12 then dropTarget() end
					else
						cb.outT=0
					end
					-- the body part changed (menu or random roll): move the marker
					if curM and cb.tgt==e and part and part~=curM.part then
						curM.part=part
						curM.bb.Adornee=part
						sfx("tick",0.3,1.5)
					end
				end
			end
		else
			scan=scan+dt
			if scan>0.15 then
				scan=0
				local n=X.pick(nil)
				if n then acquire(n,"lock") end
			end
		end
	end
	prune=prune+dt
	if prune>6 then
		prune=0
		X.prune()
	end
	X.fovFrame(t,dt)
	X.markerFrame(t,dt)
end)

gui.Destroying:Connect(function()
	unbindAim()
	X.clearMarkers()
end)
end -- [E:cb:logic]

------------------------------------------------ hitbox expander (other players only, client side)
do -- [cb:hitbox]
local hb=S.hb
local saved={}     -- part -> its original look / size
local acc=0
local function restore(part)
	local o=saved[part]
	saved[part]=nil
	if o and part.Parent then
		part.Size=o.Size
		part.Transparency=o.Transparency
		part.CanCollide=o.CanCollide
		part.Material=o.Material
		part.Color=o.Color
	end
end
local function apply(part,col)
	if not saved[part] then
		saved[part]={Size=part.Size,Transparency=part.Transparency,CanCollide=part.CanCollide,Material=part.Material,Color=part.Color}
	end
	local s=Vector3.new(hb.size,hb.size,hb.size)
	if part.Size~=s then part.Size=s end
	local tr=hb.tr/100
	if part.Transparency~=tr then part.Transparency=tr end
	if part.CanCollide then part.CanCollide=false end
	if part.Material~=Enum.Material.Neon then part.Material=Enum.Material.Neon end
	if part.Color~=col then part.Color=col end
end
local function pass()
	local col=X.cols()
	local seen={}
	if hb.on then
		local pname=(hb.part=="Head") and "Head" or "HumanoidRootPart"
		for _,plr in ipairs(Players:GetPlayers()) do
			if plr~=player and not cb.ign[plr.UserId] and not (cb.team and X.sameTeam(plr)) then
				local ch=plr.Character
				local part=ch and ch:FindFirstChild(pname)
				if part and part:IsA("BasePart") then
					apply(part,col)
					seen[part]=true
				end
			end
		end
	end
	for part in pairs(saved) do
		if not seen[part] then restore(part) end
	end
end
connect(RunService.Heartbeat,function(dt)
	acc=acc+dt
	if acc<0.15 then return end
	acc=0
	pcall(pass)
end)
gui.Destroying:Connect(function()
	hb.on=false
	pcall(pass)
end)
end -- [E:cb:hitbox]

------------------------------------------------ the tab itself
do -- [cb:ui]
local page=new("ScrollingFrame",{
	Position=UDim2.fromScale(3,0),Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,
	ScrollBarThickness=3,ScrollBarImageColor3=C.White,ScrollBarImageTransparency=0.6,
	CanvasSize=UDim2.new(0,0,0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y},pagesHolder)
pages[4]=page
new("UIListLayout",{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder,HorizontalAlignment=Enum.HorizontalAlignment.Center},page)
new("UIPadding",{PaddingTop=UDim.new(0,10),PaddingBottom=UDim.new(0,12)},page)

local function title(parent,key)
	local l=bindText(label({Position=UDim2.fromOffset(14,8),Size=UDim2.new(1,-28,0,18),Text="",TextSize=14,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Left},parent),key)
	grad(l,P1,P2,0)
	return l
end

-- a row of equal chips; `get` returns the selected key, `set` changes it
local function chipRow(parent,y,keys,tkeys,w,get,set)
	local grid=new("Frame",{Position=UDim2.fromOffset(8,y),Size=UDim2.fromOffset(300,70),BackgroundTransparency=1,BorderSizePixel=0},parent)
	new("UIGridLayout",{CellSize=UDim2.fromOffset(w,30),CellPadding=UDim2.fromOffset(9,6),SortOrder=Enum.SortOrder.LayoutOrder},grid)
	local chips={}
	local function paint(instant)
		for _,c in ipairs(chips) do
			local sel=(get()==c.key)
			local tp=sel and 0 or 1
			local tc=sel and C.White or C.Text
			if instant then
				c.fill.BackgroundTransparency=tp
				c.lbl.TextColor3=tc
			else
				tween(c.fill,0.25,{BackgroundTransparency=tp})
				tween(c.lbl,0.25,{TextColor3=tc})
			end
		end
	end
	for idx,key in ipairs(keys) do
		local b=new("TextButton",{LayoutOrder=idx,BackgroundColor3=C.White,BackgroundTransparency=0.93,Text="",AutoButtonColor=false,BorderSizePixel=0,ClipsDescendants=true},grid)
		corner(b,10)
		local f=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},b)
		corner(f,10)
		grad(f,P1,P2,0)
		local l=bindText(label({Size=UDim2.fromScale(1,1),Text="",TextSize=12,TextColor3=C.Text,ZIndex=2},b),tkeys[idx])
		chips[idx]={key=key,fill=f,lbl=l}
		b.InputBegan:Connect(function(i) if isPress(i) then ripple(b,i) end end)
		b.Activated:Connect(function()
			sfx("click",0.4,1.1)
			if get()~=key then
				set(key)
				paint(false)
			end
		end)
	end
	paint(true)
	S.addSync(function() paint(true) end)
end

-- 1) the big LOCK button ---------------------------------------------------------
do
local lc=card(page,112,nil,1)
title(lc,"cb_aim")
U.info=label({AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-14,0,9),Size=UDim2.fromOffset(190,14),Text="",TextSize=10,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Right},lc)
local btn=new("TextButton",{Position=UDim2.fromOffset(14,34),Size=UDim2.fromOffset(W-24-28-72,64),BackgroundColor3=C.White,Text="",AutoButtonColor=false,BorderSizePixel=0,ClipsDescendants=true},lc)
corner(btn,14)
local bfill=grad(btn,P1,P2,0)
local veil=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=C.Ink,BackgroundTransparency=0.5,BorderSizePixel=0,ZIndex=1},btn)
corner(veil,14)
local bstroke=stroke(btn,C.White,2,0.35)
local bsg=new("UIGradient",{Color=ColorSequence.new({ColorSequenceKeypoint.new(0,C.White),ColorSequenceKeypoint.new(0.5,P2),ColorSequenceKeypoint.new(1,C.White)})},bstroke)

-- animated reticle icon
local ret=new("Frame",{AnchorPoint=Vector2.new(0,0.5),Position=UDim2.new(0,18,0.5,0),Size=UDim2.fromOffset(40,40),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=3},btn)
local retScale=new("UIScale",{Scale=1},ret)
local ring=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(26,26),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=3},ret)
corner(ring,999)
stroke(ring,C.White,2,0)
for k=0,3 do
	local pv=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),Rotation=k*90,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=3},ret)
	new("Frame",{AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,0.5,-12),Size=UDim2.fromOffset(2,8),BackgroundColor3=C.White,BorderSizePixel=0,ZIndex=3},pv)
end
local rdot=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(6,6),BackgroundColor3=C.White,BorderSizePixel=0,ZIndex=3},ret)
corner(rdot,999)

local btnL=label({Position=UDim2.fromOffset(72,11),Size=UDim2.new(1,-84,0,24),Text="",TextSize=17,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=3},btn)
U.sub=label({Position=UDim2.fromOffset(72,36),Size=UDim2.new(1,-84,0,14),Text="",TextSize=10,Font=Enum.Font.Gotham,TextColor3=C.Text,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=3},btn)

btn.InputBegan:Connect(function(i) if isPress(i) then ripple(btn,i) end end)
btn.Activated:Connect(function()
	sfx("click",0.4,1.1)
	S.cbToggle()
end)

-- NEXT: switch to another target without unlocking
local nb=new("TextButton",{Position=UDim2.fromOffset(14+(W-24-28-72)+8,34),Size=UDim2.fromOffset(64,64),BackgroundColor3=C.White,Text="",AutoButtonColor=false,BorderSizePixel=0,ClipsDescendants=true},lc)
corner(nb,14)
local nbF=grad(nb,P2,P1,0)
local nbV=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=C.Ink,BackgroundTransparency=0.55,BorderSizePixel=0,ZIndex=1},nb)
corner(nbV,14)
local nbS=stroke(nb,C.White,2,0.5)
local nbC={}
for k=1,2 do
	nbC[k]=label({AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,(k-1.5)*9,0.42,0),Size=UDim2.fromOffset(16,16),Text="▶",TextSize=16,TextColor3=C.White,TextTruncate=Enum.TextTruncate.None,ZIndex=3},nb)
end
bindText(label({AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,1,-6),Size=UDim2.new(1,0,0,12),Text="",TextSize=9,Font=Enum.Font.GothamBlack,TextColor3=C.Text,ZIndex=3},nb),"cb_next")
nb.InputBegan:Connect(function(i) if isPress(i) then ripple(nb,i) end end)
nb.Activated:Connect(function()
	sfx("click",0.4,1.4)
	S.cbNext()
end)

local lkv,wasLock=0,nil
local function paintText()
	btnL.Text=cb.lock and tr("cb_unlock") or tr("cb_lock")
end
onLang(function() wasLock=nil paintText() end)
connect(RunService.RenderStepped,function(dt)
	if not (activeTab==4 and uiVisible and not minimized) then return end
	local t=os.clock()
	if wasLock~=cb.lock then
		wasLock=cb.lock
		paintText()
	end
	local _,_,lk=X.cols()
	lkv=lkv+((cb.lock and 1 or 0)-lkv)*math.min(1,dt*8)
	bfill.Color=ColorSequence.new(P1:Lerp(lk,lkv),P2:Lerp(P1,lkv))
	bsg.Rotation=(t*(90+120*lkv))%360
	bstroke.Transparency=0.35-0.2*lkv*(0.5+0.5*math.sin(t*6))
	ret.Rotation=(t*(40+300*lkv))%360
	retScale.Scale=1-0.16*lkv+0.05*math.sin(t*5)
	rdot.BackgroundColor3=C.White:Lerp(lk,lkv)
	-- NEXT button: chevrons slide while a lock is armed, dim otherwise
	for k=1,2 do
		nbC[k].Position=UDim2.new(0.5,(k-1.5)*9+3*lkv*math.sin(t*7-k),0.42,0)
		nbC[k].TextTransparency=0.6-0.6*lkv
	end
	nbS.Transparency=0.55-0.35*lkv
	nbF.Color=ColorSequence.new(P2:Lerp(lk,lkv),P1:Lerp(lk,lkv))
end)
end

-- 2) body part (Head / Torso / Root / Feet / Random) -------------------------------------
do
local pc=card(page,108,nil,2)
title(pc,"cb_part")
chipRow(pc,32,{"Head","Torso","Root","Feet","Random"},{"cb_head","cb_torso","cb_root","cb_feet","cb_random"},94,
	function() return cb.part end,
	function(k)
		cb.part=k
		savePref("cbpart",k)
		if k=="Random" then X.roll() end
	end)
end

-- 3) priority: crosshair / nearest / farthest ---------------------------------------------
do
local pc=card(page,76,nil,3)
title(pc,"cb_prio")
chipRow(pc,32,{"Cross","Near","Far"},{"cb_pcross","cb_pnear","cb_pfar"},94,
	function() return cb.prio end,
	function(k)
		cb.prio=k
		savePref("cbprio",k)
	end)
end

-- 4) filters -----------------------------------------------------------------------
do
local fc=card(page,260,nil,4)
title(fc,"cb_filters")
local function row(y,key,field,pk,after)
	local sw
	sw=S.mkRow(fc,y,key,cb[field],function()
		cb[field]=not cb[field]
		sw.set(cb[field])
		savePref(pk,cb[field])
		sfx("switch",0.6,cb[field] and 1.25 or 0.8)
		if after then after(cb[field]) end
	end)
	S.addSync(function() sw.set(cb[field],true) end)
end
row(48,"cb_wall","wall","cbwall")
row(86,"cb_team","team","cbteam")
row(124,"cb_auto","auto","cbauto")
row(162,"cb_npc","npc","cbnpc",function(on) if on then X.trackNpcs() end end)
row(200,"cb_showfov","showFov","cbshow")
row(238,"cb_drop","drop","cbdrop")
if cb.npc then X.trackNpcs() end
end

-- 5) FOV slider --------------------------------------------------------------------
do
local fc=card(page,70,nil,5)
bindText(label({Position=UDim2.fromOffset(16,10),Size=UDim2.fromOffset(150,16),Text="",TextSize=12,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},fc),"cb_fov")
local fv=label({AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-16,0,7),Size=UDim2.fromOffset(80,22),Text=tostring(cb.fov),TextSize=18,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Right},fc)
grad(fv,P1,P2,0)
local sl=makeSlider({parent=fc,x=16,y=48,width=W-24-32,min=30,max=600,value=cb.fov,scroller=page,onChange=function(v,a)
	S.setFov(v)
	tickSfx(a)
end})
function S.fovUI(v)
	fv.Text=tostring(v)
	sl.set(v,true)
end
S.addSync(function() S.fovUI(cb.fov) end)
end

-- 5b) hitbox expander -------------------------------------------------------------------
do
local hc=card(page,214,nil,6)
title(hc,"cb_hitbox")
local sw
sw=S.mkRow(hc,48,"cb_hbon",S.hb.on,function()
	S.hb.on=not S.hb.on
	sw.set(S.hb.on)
	savePref("hbon",S.hb.on)
	sfx("switch",0.6,S.hb.on and 1.25 or 0.8)
end)
S.addSync(function() sw.set(S.hb.on,true) end)
local function sliderRow(y,key,mn,mx,val,fmt,onChange,getv)
	bindText(label({Position=UDim2.fromOffset(16,y),Size=UDim2.fromOffset(170,14),Text="",TextSize=11,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},hc),key)
	local vl=label({AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-16,0,y-3),Size=UDim2.fromOffset(70,20),Text=fmt(val),TextSize=15,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Right},hc)
	grad(vl,P1,P2,0)
	local hsl=makeSlider({parent=hc,x=16,y=y+26,width=W-24-32,min=mn,max=mx,value=val,scroller=page,onChange=function(v,a)
		vl.Text=fmt(v)
		onChange(v)
		tickSfx(a)
	end})
	S.addSync(function()
		local nv=getv()
		hsl.set(nv,true)
		vl.Text=fmt(nv)
	end)
end
sliderRow(76,"cb_hbsize",2,40,S.hb.size,function(v) return tostring(math.floor(v+0.5)) end,function(v) S.hb.size=v savePref("hbsize",v) end,function() return S.hb.size end)
sliderRow(122,"cb_hbtr",0,100,S.hb.tr,function(v) return math.floor(v+0.5).."%" end,function(v) S.hb.tr=v savePref("hbtr",v) end,function() return S.hb.tr end)
chipRow(hc,170,{"Root","Head"},{"cb_root","cb_head"},94,
	function() return S.hb.part end,
	function(k)
		S.hb.part=k
		savePref("hbpart",k)
	end)
end

-- 6) FOV colors (idle + locked) ------------------------------------------------------
do
local cc=card(page,136,nil,7)
title(cc,"cb_colors")
local sw={}
local function hueRow(y,key,field,pk,isLock)
	bindText(label({Position=UDim2.fromOffset(16,y),Size=UDim2.fromOffset(150,14),Text="",TextSize=11,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},cc),key)
	local s=new("Frame",{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-16,0,y-1),Size=UDim2.fromOffset(36,14),BackgroundColor3=C.White,BorderSizePixel=0},cc)
	corner(s,7)
	local hs=makeSlider({parent=cc,x=16,y=y+26,width=W-24-32,min=0,max=359,value=cb[field],rainbow=true,scroller=page,onChange=function(v)
		cb[field]=v
		savePref(pk,v)
		if isLock then cb.prevLockT=os.clock() end
		tickSfx(v/359)
	end})
	S.addSync(function() hs.set(cb[field],true) end)
	return s
end
sw.idle=hueRow(34,"cb_cidle","h1","cbh1",false)
sw.lock=hueRow(86,"cb_clock","h2","cbh2",true)
connect(RunService.RenderStepped,function()
	if not (activeTab==4 and uiVisible and not minimized) then return end
	local i1,_,lk=X.cols()
	sw.idle.BackgroundColor3=i1
	sw.lock.BackgroundColor3=lk
end)
end

-- 7) pick a player -----------------------------------------------------------------
do
local pc=card(page,172,nil,8)
title(pc,"cb_players")
local list=new("ScrollingFrame",{Position=UDim2.fromOffset(8,32),Size=UDim2.fromOffset(300,132),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=2,ScrollBarImageColor3=C.White,ScrollBarImageTransparency=0.6,CanvasSize=UDim2.new(0,0,0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y},pc)
new("UIListLayout",{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder},list)
local empty=bindText(label({Position=UDim2.fromOffset(0,40),Size=UDim2.new(1,0,0,20),Text="",TextSize=11,Font=Enum.Font.Gotham,TextColor3=C.Muted,Visible=false},pc),"cb_noplayers")
local rows,order={},0

local function makeRow(plr)
	order=order+1
	local b=new("TextButton",{LayoutOrder=order,Size=UDim2.new(1,-6,0,28),BackgroundColor3=C.White,BackgroundTransparency=0.93,Text="",AutoButtonColor=false,BorderSizePixel=0,ClipsDescendants=true},list)
	corner(b,8)
	local sel=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},b)
	corner(sel,8)
	grad(sel,P1,P2,0)
	local nm=label({Position=UDim2.fromOffset(10,0),Size=UDim2.new(1,-122,1,0),Text=plr.DisplayName,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=2},b)
	local ds=label({AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-58,0,0),Size=UDim2.fromOffset(54,28),Text="",TextSize=10,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Right,ZIndex=2},b)
	-- SKIP: this player is ignored by the lock (and by the hitbox expander)
	local ig=new("TextButton",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-6,0.5,0),Size=UDim2.fromOffset(46,18),BackgroundColor3=Color3.fromRGB(255,60,80),BackgroundTransparency=0.88,Text="",AutoButtonColor=false,BorderSizePixel=0,ZIndex=3},b)
	corner(ig,9)
	stroke(ig,C.White,1,0.8)
	local igL=bindText(label({Size=UDim2.fromScale(1,1),Text="",TextSize=9,TextColor3=C.Text,ZIndex=4},ig),"cb_ign")
	ig.Activated:Connect(function()
		sfx("click",0.35,1.3)
		S.cbIgnore(plr,not cb.ign[plr.UserId])
	end)
	b.InputBegan:Connect(function(i) if isPress(i) then ripple(b,i) end end)
	b.Activated:Connect(function()
		sfx("click",0.4,1.1)
		S.cbLockPlayer(plr)
	end)
	rows[plr]={b=b,sel=sel,nm=nm,ds=ds,ig=ig,igL=igL,on=false}
end

local function sync()
	local cam=workspace.CurrentCamera
	local n=0
	for plr,r in pairs(rows) do
		if not plr.Parent then
			r.b:Destroy()
			rows[plr]=nil
		end
	end
	for _,plr in ipairs(Players:GetPlayers()) do
		if plr~=player then
			n=n+1
			if not rows[plr] then makeRow(plr) end
			local r=rows[plr]
			local ch=plr.Character
			local hum=ch and ch:FindFirstChildOfClass("Humanoid")
			local alive=hum~=nil and hum.Health>0
			local part=alive and ch:FindFirstChild("HumanoidRootPart")
			if part and cam then
				r.ds.Text=math.floor((cam.CFrame.Position-part.Position).Magnitude).." st"
			else
				r.ds.Text="–"
			end
			local ign=cb.ign[plr.UserId]==true
			r.nm.TextTransparency=(not alive) and 0.55 or (ign and 0.4 or 0)
			r.ig.BackgroundTransparency=ign and 0.1 or 0.88
			r.igL.TextColor3=ign and C.White or C.Text
			local on=(cb.lock and cb.tgt~=nil and cb.tgt.plr==plr)
			if on~=r.on then
				r.on=on
				tween(r.sel,0.25,{BackgroundTransparency=on and 0.45 or 1})
			end
		end
	end
	empty.Visible=(n==0)
end

local acc=1
connect(RunService.RenderStepped,function(dt)
	if not (activeTab==4 and uiVisible and not minimized) then return end
	acc=acc+dt
	if acc>0.4 then
		acc=0
		pcall(sync)
		-- one-line summary on the lock card
		local txt="–"
		if cb.lock then
			if cb.tgt then
				txt=cb.tgt.name..(cb.blocked and "  ·  wall" or "")
			else
				txt=tr("cb_scan")
			end
		end
		U.info.Text=txt
		U.sub.Text=tr("cb_"..string.lower(cb.part)).."  ·  FOV "..cb.fov
	end
end)
end
end -- [E:cb:ui]
end -- [E:S:combat]


-------------------------------------------------- VISUAL TAB  (ESP: box / lines / health bar / names)
-- (block-scoped: registers pages[4] and the S.setEsp / S.setHue hooks the quick dial uses)
do -- [S:visual]
local vz=S.vz

------------------------------------------------ ESP engine
do -- [vz:esp]
local ents={}
local order=0
-- full-screen holder for the tracer lines + scan waves (sits under the window)
local hold=new("Frame",{Name="EspLines",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=2},gui)

local function cols()
	local h=vz.hue
	return Color3.fromHSV(h/360,0.85,1),Color3.fromHSV(((h+55)%360)/360,0.8,1)
end
local function hpColor(r)
	if r>0.5 then
		return Color3.fromRGB(255,214,70):Lerp(Color3.fromRGB(110,255,170),(r-0.5)*2)
	end
	return Color3.fromRGB(255,80,90):Lerp(Color3.fromRGB(255,214,70),r*2)
end
local function kill(E)
	if E.bb then E.bb:Destroy() end
	if E.tb then E.tb:Destroy() end
	if E.tr then E.tr:Destroy() end
end

-- one entity per enemy: box billboard + name/health billboard + screen-space tracer line
local function make(plr,ch)
	local hrp=ch:FindFirstChild("HumanoidRootPart")
	local hum=ch:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum then return nil end
	local head=ch:FindFirstChild("Head") or hrp
	order=order+1
	local E={plr=plr,char=ch,hrp=hrp,hum=hum,sB=0,sN=0,sH=0,sL=0,hp=1,ph=math.random(),d=(order%12)*0.05,hv=-1}

	-- box (the billboard is 4 x 6 studs, so it scales with distance)
	E.bb=new("BillboardGui",{Name="NeonFlyBB",Adornee=hrp,AlwaysOnTop=true,Size=UDim2.new(4,0,6,0),LightInfluence=0,ResetOnSpawn=false,Enabled=false},playerGui)
	E.box=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromScale(1,1),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},E.bb)
	E.us=new("UIScale",{Scale=1.5},E.box)
	new("UIGradient",{Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0.92),NumberSequenceKeypoint.new(1,0.65)})},E.box)
	E.bs=stroke(E.box,C.White,1.4,1)
	E.bsg=new("UIGradient",{},E.bs)
	E.cor={}
	for _,c in ipairs({{0,0},{1,0},{0,1},{1,1}}) do
		local ax,ay=c[1],c[2]
		E.cor[#E.cor+1]=new("Frame",{AnchorPoint=Vector2.new(ax,ay),Position=UDim2.fromScale(ax,ay),Size=UDim2.new(0.3,0,0,3),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},E.box)
		E.cor[#E.cor+1]=new("Frame",{AnchorPoint=Vector2.new(ax,ay),Position=UDim2.fromScale(ax,ay),Size=UDim2.new(0,3,0.2,0),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},E.box)
	end

	-- name + health bar (fixed pixel size, floats above the head)
	E.tb=new("BillboardGui",{Name="NeonFlyBB",Adornee=head,AlwaysOnTop=true,Size=UDim2.fromOffset(150,34),StudsOffsetWorldSpace=Vector3.new(0,2.5,0),LightInfluence=0,ResetOnSpawn=false,Enabled=false},playerGui)
	E.nm=label({AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,0),Size=UDim2.fromOffset(150,16),Text=plr.DisplayName,TextSize=13,Font=Enum.Font.GothamBold,TextTransparency=1},E.tb)
	E.nms=tstroke(E.nm,C.Ink,1.6)
	E.hb=new("Frame",{AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,21),Size=UDim2.fromOffset(74,6),BackgroundColor3=C.Ink,BackgroundTransparency=1,BorderSizePixel=0,ClipsDescendants=true},E.tb)
	corner(E.hb,3)
	E.hf=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(110,255,170),BackgroundTransparency=1,BorderSizePixel=0},E.hb)
	corner(E.hf,3)
	E.shine=new("Frame",{Size=UDim2.fromScale(0.3,1),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},E.hb)
	new("UIGradient",{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(0.5,0.3),NumberSequenceKeypoint.new(1,1)})},E.shine)
	E.hbs=stroke(E.hb,C.White,1,1)

	-- tracer: a glowing line from the bottom of the screen with a pulse running along it
	E.tr=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(0,2),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0,Visible=false},hold)
	E.trg=new("UIGradient",{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0.9),NumberSequenceKeypoint.new(1,0)})},E.tr)
	E.pl=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(7,7),Position=UDim2.new(0,0,0.5,0),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},E.tr)
	corner(E.pl,999)
	E.ed=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(9,9),Position=UDim2.new(1,0,0.5,0),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},E.tr)
	corner(E.ed,999)
	return E
end

local function upd(E,t,dt,c1,c2,cam,vp)
	local alive=E.hum.Health>0
	local en=(vz.on and alive and t>=vz.tOn+E.d) and 1 or 0
	local k=math.min(1,dt*6)
	E.sB=E.sB+(en*(vz.box and 1 or 0)-E.sB)*k
	E.sN=E.sN+(en*(vz.name and 1 or 0)-E.sN)*k
	E.sH=E.sH+(en*(vz.hp and 1 or 0)-E.sH)*k
	E.sL=E.sL+(en*(vz.lines and 1 or 0)-E.sL)*k

	if E.hv~=vz.hue then
		E.hv=vz.hue
		E.bsg.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,c1),ColorSequenceKeypoint.new(0.5,c2),ColorSequenceKeypoint.new(1,c1)})
		E.box.BackgroundColor3=c1
		for _,f in ipairs(E.cor) do f.BackgroundColor3=c1 end
		E.nm.TextColor3=c1:Lerp(C.White,0.45)
		E.trg.Color=ColorSequence.new(c2,c1)
		E.ed.BackgroundColor3=c1
	end

	-- box: corners snap in from a bigger box, border gradient keeps rotating
	local eB=E.sB
	E.bb.Enabled=eB>0.02
	if eB>0.02 then
		local inv=1-eB
		E.us.Scale=1+0.6*inv*inv
		E.box.BackgroundTransparency=1-eB
		E.bs.Transparency=1-eB
		E.bsg.Rotation=(t*90+E.ph*360)%360
		local br=0.3+0.025*math.sin(t*3+E.ph*6)
		for i,f in ipairs(E.cor) do
			f.BackgroundTransparency=1-eB
			if i%2==1 then
				f.Size=UDim2.new(br,0,0,3)
			else
				f.Size=UDim2.new(0,3,br*0.66,0)
			end
		end
	end

	-- name + health bar
	local eN,eH=E.sN,E.sH
	local tagOn=(eN>0.02 or eH>0.02)
	E.tb.Enabled=tagOn
	if tagOn then
		E.nm.TextTransparency=1-eN
		E.nms.Transparency=1-0.65*eN
		E.nm.Position=UDim2.new(0.5,0,0,6*(1-eN))
		local ratio=math.clamp(E.hum.Health/math.max(E.hum.MaxHealth,1),0,1)
		E.hp=E.hp+(ratio-E.hp)*math.min(1,dt*8)
		E.hf.Size=UDim2.new(E.hp,0,1,0)
		E.hf.BackgroundColor3=hpColor(E.hp)
		E.hb.BackgroundTransparency=1-0.6*eH
		E.hf.BackgroundTransparency=1-eH
		E.hbs.Transparency=1-0.5*eH
		E.shine.BackgroundTransparency=1-0.6*eH
		E.shine.Position=UDim2.new((t*0.9+E.ph)%1.6-0.3,0,0,0)
	end

	-- tracer (draws itself in from the bottom of the screen)
	local eL=E.sL
	if eL>0.02 then
		local v=cam:WorldToViewportPoint(E.hrp.Position)
		local px,py=v.X,v.Y
		if v.Z<0 then
			px=vp.X-px
			py=vp.Y-py
		end
		local ox,oy=vp.X/2,vp.Y
		local dx,dy=px-ox,py-oy
		local len=math.sqrt(dx*dx+dy*dy)
		if len>4 then
			local l2=len*eL
			E.tr.Visible=true
			E.tr.Position=UDim2.fromOffset(ox+dx/len*l2/2,oy+dy/len*l2/2)
			E.tr.Size=UDim2.fromOffset(l2,2)
			E.tr.Rotation=math.deg(math.atan2(dy,dx))
			E.tr.BackgroundTransparency=1-eL*0.9
			E.pl.Position=UDim2.new((t*0.7+E.ph)%1,0,0.5,0)
			E.pl.BackgroundTransparency=1-eL
			E.ed.BackgroundTransparency=1-eL
		else
			E.tr.Visible=false
		end
	else
		E.tr.Visible=false
	end
end

-- screen-wide scan wave when ESP is switched on / off
function S.espPulse(on)
	local c1,c2=cols()
	local cam=workspace.CurrentCamera
	local vp=cam and cam.ViewportSize or screenSize()
	local m=math.max(vp.X,vp.Y)*1.6
	local mid=UDim2.fromScale(0.5,0.5)
	if on then
		shockwave(hold,mid,40,m,3,1.0,0,{a1=c1},0.1)
		shockwave(hold,mid,40,m,2,1.2,0.12,{a1=c2},0.3)
		shockwave(hold,mid,40,m,1.5,1.4,0.26,{a1=c1},0.5)
	else
		shockwave(hold,mid,m*0.6,40,2.5,0.7,0,{a1=c1},0.2)
	end
end

function S.setEsp(on)
	if vz.on==on then return end
	vz.on=on
	if on then vz.tOn=os.clock() end
	S.espPulse(on)
	sfx("switch",0.6,on and 1.25 or 0.8)
	sfx("whoosh",0.3,on and 1.8 or 0.8)
	if S.espUI then S.espUI(on) end
	if S.onEspState then S.onEspState(on) end
end
function S.setHue(h)
	h=math.floor(((h%360)+360)%360+0.5)%360
	if h==vz.hue then return end
	vz.hue=h
	savePref("vzhue",h)
	if S.hueUI then S.hueUI(h) end
end

local acc=0
connect(RunService.RenderStepped,function(dt)
	local t=os.clock()
	acc=acc+dt
	if acc>0.35 then
		acc=0
		for plr,E in pairs(ents) do
			if not plr.Parent or plr.Character~=E.char or not E.hrp.Parent then
				kill(E)
				ents[plr]=nil
			end
		end
		if vz.on then
			for _,plr in ipairs(Players:GetPlayers()) do
				if plr~=player and not ents[plr] and plr.Character then
					local E=make(plr,plr.Character)
					if E then ents[plr]=E end
				end
			end
		end
	end
	if next(ents)==nil then return end
	local cam=workspace.CurrentCamera
	if not cam then return end
	local vp=cam.ViewportSize
	local c1,c2=cols()
	for plr,E in pairs(ents) do
		upd(E,t,dt,c1,c2,cam,vp)
		if not vz.on and E.sB<0.01 and E.sN<0.01 and E.sH<0.01 and E.sL<0.01 then
			kill(E)
			ents[plr]=nil
		end
	end
end)

gui.Destroying:Connect(function()
	for _,E in pairs(ents) do kill(E) end
	ents={}
end)
end -- [E:vz:esp]

------------------------------------------------ the tab itself
do -- [vz:ui]
local page=new("ScrollingFrame",{
	Position=UDim2.fromScale(3,0),Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,
	ScrollBarThickness=3,ScrollBarImageColor3=C.White,ScrollBarImageTransparency=0.6,
	CanvasSize=UDim2.new(0,0,0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y},pagesHolder)
pages[5]=page
new("UIListLayout",{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder,HorizontalAlignment=Enum.HorizontalAlignment.Center},page)
new("UIPadding",{PaddingTop=UDim.new(0,10),PaddingBottom=UDim.new(0,12)},page)

-- these are filled in below and animated by the loop at the end of this block
local R={}

-- 1) ESP master card: eye icon that opens, title, switch, scanning bar -------------------
do
local mc=card(page,86,nil,1)
mc.ClipsDescendants=true
R.mcStroke=mc:FindFirstChildOfClass("UIStroke")
R.eye=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(40,36),Size=UDim2.fromOffset(40,5),BackgroundTransparency=1,BorderSizePixel=0},mc)
corner(R.eye,20)
R.eyeS=stroke(R.eye,C.White,2,0)
R.pupil=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(0,0),BackgroundColor3=C.White,BorderSizePixel=0},R.eye)
corner(R.pupil,999)
R.glint=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,3,0.5,-3),Size=UDim2.fromOffset(0,0),BackgroundColor3=C.Ink,BorderSizePixel=0,ZIndex=2},R.eye)
corner(R.glint,999)
R.title=label({Position=UDim2.fromOffset(74,14),Size=UDim2.fromOffset(150,24),Text="ESP",TextSize=20,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Left},mc)
bindText(label({Position=UDim2.fromOffset(74,40),Size=UDim2.fromOffset(170,14),Text="",TextSize=10,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},mc),"vz_sub")
R.mSw=makeSwitch(mc,UDim2.new(1,-14,0,36),vz.on)
local mb=new("TextButton",{Size=UDim2.new(1,0,0,72),BackgroundTransparency=1,Text="",AutoButtonColor=false,ClipsDescendants=true},mc)
mb.InputBegan:Connect(function(i) if isPress(i) then ripple(mb,i) end end)
mb.Activated:Connect(function() S.setEsp(not vz.on) end)
-- scanning bar sweeping along the bottom edge while ESP is on
R.scan=new("Frame",{Position=UDim2.new(-0.4,0,1,-3),Size=UDim2.new(0.4,0,0,3),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},mc)
R.scanG=new("UIGradient",{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(0.5,0),NumberSequenceKeypoint.new(1,1)})},R.scan)
end

-- 2) feature toggles ---------------------------------------------------------------------
do
local fc=card(page,184,nil,2)
local tt=bindText(label({Position=UDim2.fromOffset(14,8),Size=UDim2.new(1,-28,0,18),Text="",TextSize=14,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Left},fc),"vz_feat")
tgrad(tt,0)
local function row(y,key,field,pk)
	local sw
	sw=S.mkRow(fc,y,key,vz[field],function()
		vz[field]=not vz[field]
		sw.set(vz[field])
		savePref(pk,vz[field])
		sfx("switch",0.6,vz[field] and 1.25 or 0.8)
	end)
	S.addSync(function() sw.set(vz[field],true) end)
end
row(48,"vz_lines","lines","vzlines")
row(86,"vz_box","box","vzbox")
row(124,"vz_hp","hp","vzhp")
row(162,"vz_name","name","vzname")
end

-- 3) color: hue slider (same value as the third quick dial) + animated preview -----------
do
local cc=card(page,104,nil,3)
R.cTitle=bindText(label({Position=UDim2.fromOffset(16,10),Size=UDim2.fromOffset(150,16),Text="",TextSize=12,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},cc),"vz_color")
R.cVal=label({AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-16,0,7),Size=UDim2.fromOffset(80,22),Text="",TextSize=18,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Right},cc)
R.hueSl=makeSlider({parent=cc,x=16,y=48,width=W-24-32,min=0,max=359,value=vz.hue,rainbow=true,scroller=page,onChange=function(v)
	S.setHue(v)
end})
-- preview bar with a flowing gradient and a bright streak
R.prev=new("Frame",{Position=UDim2.fromOffset(16,72),Size=UDim2.fromOffset(W-24-32,18),BackgroundColor3=C.White,BorderSizePixel=0,ClipsDescendants=true},cc)
corner(R.prev,9)
R.prevG=new("UIGradient",{},R.prev)
R.streak=new("Frame",{Position=UDim2.new(-0.3,0,0,0),Size=UDim2.new(0.3,0,1,0),BackgroundColor3=C.White,BackgroundTransparency=0.45,BorderSizePixel=0},R.prev)
new("UIGradient",{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(0.5,0),NumberSequenceKeypoint.new(1,1)})},R.streak)
end

-- hooks used by S.setEsp / S.setHue (also called from the quick dial)
local open=vz.on and 1 or 0
function S.espUI(on)
	R.mSw.set(on)
end
function S.hueUI(h)
	R.hueSl.set(h,true)
end

connect(RunService.RenderStepped,function(dt)
	if not (activeTab==5 and uiVisible and not minimized) then return end
	local t=os.clock()
	local h=vz.hue
	local c1=Color3.fromHSV(h/360,0.85,1)
	local c2=Color3.fromHSV(((h+55)%360)/360,0.8,1)
	open=open+((vz.on and 1 or 0.12)-open)*math.min(1,dt*6)
	-- eye: lid opens, pupil grows and breathes, slow blink every few seconds
	local blink=(t%4.5<0.16) and 0.15 or 1
	local eh=5+19*open*blink
	R.eye.Size=UDim2.fromOffset(40,eh)
	R.eyeS.Color=c1
	local ps=math.max(0,(9+3*math.sin(t*3)*(vz.on and 1 or 0))*open*blink)
	R.pupil.Size=UDim2.fromOffset(ps,ps)
	R.pupil.BackgroundColor3=c1
	local gs=ps*0.35
	R.glint.Size=UDim2.fromOffset(gs,gs)
	R.title.TextColor3=vz.on and c1 or C.Muted
	if R.mcStroke then R.mcStroke.Color=vz.on and c1 or C.White end
	-- scanning bar
	if vz.on then
		R.scan.BackgroundColor3=c1
		R.scan.BackgroundTransparency=0
		R.scan.Position=UDim2.new(((t*0.9)%1.5)-0.4,0,1,-3)
	else
		R.scan.BackgroundTransparency=1
	end
	-- value + preview
	R.cVal.Text=h.."°"
	R.cVal.TextColor3=c1
	R.prevG.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,c1),ColorSequenceKeypoint.new(0.5,c2),ColorSequenceKeypoint.new(1,c1)})
	R.prevG.Offset=Vector2.new(math.sin(t*1.4)*0.35,0)
	R.streak.Position=UDim2.new(((t*0.7)%1.6)-0.3,0,0,0)
end)
end -- [E:vz:ui]
end -- [E:S:visual]


-------------------------------------------------- PLAYER TAB  (walk speed / jump power / gravity)
-- (block-scoped: registers pages[3] and the S.setPl / S.setPlOn hooks the quick dial uses)
do -- [S:player]
local pl=S.pl
local KEYS={"speed","jump","grav"}
local TKEY={"pl_speed","pl_jump","pl_grav"}
local COL={Color3.fromRGB(90,200,255),Color3.fromRGB(120,255,150),Color3.fromRGB(190,130,255)}
local DEF={speed="defS",jump="defJ",grav="defG"}

------------------------------------------------ engine: applies the values every frame
do -- [pl:engine]
-- "def*" always follows what the game itself sets, so switching the mods off (or pressing reset)
-- hands control back to the game with its own values.
local last={}
local jumpMod=false
local origUse=nil
connect(RunService.Heartbeat,function()
	local ch=player.Character
	local hum=ch and ch:FindFirstChildOfClass("Humanoid")
	if hum then
		-- walk speed
		if hum.WalkSpeed~=last.speed then pl.defS=hum.WalkSpeed end
		local tgt=(pl.on and pl.speed~=pl.defS) and pl.speed or pl.defS
		if hum.WalkSpeed~=tgt then hum.WalkSpeed=tgt end
		last.speed=tgt
		-- jump power (switches the humanoid to JumpPower mode while a custom value is active)
		if pl.on and pl.jump~=pl.defJ then
			if not jumpMod then
				jumpMod=true
				origUse=hum.UseJumpPower
			end
			if not hum.UseJumpPower then hum.UseJumpPower=true end
			if hum.JumpPower~=pl.jump then hum.JumpPower=pl.jump end
		elseif jumpMod then
			jumpMod=false
			if origUse==false then hum.UseJumpPower=false end
			hum.JumpPower=pl.defJ
		else
			pl.defJ=hum.JumpPower
		end
	end
	-- gravity
	local g=workspace.Gravity
	if g~=last.grav then pl.defG=g end
	local tg=(pl.on and pl.grav~=pl.defG) and pl.grav or pl.defG
	if g~=tg then workspace.Gravity=tg end
	last.grav=tg
end)

-- noclip: the character stops colliding with the world (the humanoid still stands on the floor)
local ncParts={}
connect(RunService.Stepped,function()
	if pl.nc then
		local ch=player.Character
		if ch then
			for _,p in ipairs(ch:GetDescendants()) do
				if p:IsA("BasePart") and p.CanCollide then
					ncParts[p]=true
					p.CanCollide=false
				end
			end
		end
	elseif next(ncParts) then
		for p in pairs(ncParts) do
			ncParts[p]=nil
			if p.Parent then p.CanCollide=true end
		end
	end
end)

gui.Destroying:Connect(function()
	for p in pairs(ncParts) do
		ncParts[p]=nil
		if p.Parent then p.CanCollide=true end
	end
	local ch=player.Character
	local hum=ch and ch:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed=pl.defS
		if jumpMod then
			if origUse==false then hum.UseJumpPower=false end
			hum.JumpPower=pl.defJ
		end
	end
	workspace.Gravity=pl.defG
end)
end -- [E:pl:engine]

------------------------------------------------ setters (used by the tab and by the quick dial)
function S.setPl(key,v)
	v=math.clamp(math.floor(v+0.5),pl.lo[key],pl.hi[key])
	if v==pl[key] then return end
	pl[key]=v
	savePref("pl"..key,v)
	if not pl.on then S.setPlOn(true,true) end
	if S.plUI then S.plUI(key,v) end
end
function S.plReset(key)
	pl[key]=pl[DEF[key]]
	savePref("pl"..key,pl[key])
	if S.plUI then S.plUI(key,pl[key]) end
end
function S.setPlOn(on,quiet)
	if pl.on==on then return end
	pl.on=on
	savePref("plon",on)
	if S.plOnUI then S.plOnUI(on) end
	if not quiet then
		sfx("switch",0.6,on and 1.25 or 0.8)
		if S.onPlState then S.onPlState(on) end
	end
end

function S.setNoclip(on)
	if pl.nc==on then return end
	pl.nc=on
	savePref("plnc",on)
	sfx("switch",0.6,on and 1.25 or 0.8)
	if S.ncUI then S.ncUI(on) end
end

------------------------------------------------ the tab itself
do -- [pl:ui]
local page=new("ScrollingFrame",{
	Position=UDim2.fromScale(2,0),Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,
	ScrollBarThickness=3,ScrollBarImageColor3=C.White,ScrollBarImageTransparency=0.6,
	CanvasSize=UDim2.new(0,0,0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y},pagesHolder)
pages[3]=page
new("UIListLayout",{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder,HorizontalAlignment=Enum.HorizontalAlignment.Center},page)
new("UIPadding",{PaddingTop=UDim.new(0,10),PaddingBottom=UDim.new(0,12)},page)

local U={}
local function fmt(key,v)
	if key=="grav" then return tostring(math.floor(v+0.5)) end
	return tostring(math.floor(v+0.5))
end

-- master card: three little level bars + switch -------------------------------------------
do
local mc=card(page,68,nil,1)
local ttl=bindText(label({Position=UDim2.fromOffset(74,12),Size=UDim2.fromOffset(170,20),Text="",TextSize=16,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Left},mc),"pl_mods")
tgrad(ttl,0)
bindText(label({Position=UDim2.fromOffset(74,36),Size=UDim2.fromOffset(170,14),Text="",TextSize=10,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},mc),"pl_sub")
U.bars={}
for i=1,3 do
	local x=18+(i-1)*17
	local track=new("Frame",{Position=UDim2.fromOffset(x,16),Size=UDim2.fromOffset(10,38),BackgroundColor3=C.White,BackgroundTransparency=0.9,BorderSizePixel=0},mc)
	corner(track,4)
	local fill=new("Frame",{AnchorPoint=Vector2.new(0,1),Position=UDim2.fromScale(0,1),Size=UDim2.fromScale(1,0.5),BackgroundColor3=COL[i],BorderSizePixel=0},track)
	corner(fill,4)
	U.bars[i]=fill
end
local sw=makeSwitch(mc,UDim2.new(1,-14,0,34),pl.on)
local btn=new("TextButton",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Text="",AutoButtonColor=false,ClipsDescendants=true},mc)
btn.InputBegan:Connect(function(i) if isPress(i) then ripple(btn,i) end end)
btn.Activated:Connect(function() S.setPlOn(not pl.on) end)
function S.plOnUI(on) sw.set(on) end
end

-- noclip card: a ghost that drifts through a wall while noclip is on ---------------------------
do
local c=card(page,80,nil,2)
local ico=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(46,40),Size=UDim2.fromOffset(60,56),BackgroundTransparency=1,BorderSizePixel=0},c)
local wall=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.66,0.5),Size=UDim2.fromOffset(6,48),BackgroundColor3=C.White,BorderSizePixel=0},ico)
corner(wall,3)
local ghost=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.3,0.5),Size=UDim2.fromOffset(22,28),BackgroundTransparency=1,BorderSizePixel=0},ico)
local gparts={}
local body=new("Frame",{Size=UDim2.new(1,0,0,22),BackgroundColor3=C.White,BorderSizePixel=0},ghost)
corner(body,11)
gparts[1]=body
for k=0,2 do
	local b=new("Frame",{Position=UDim2.fromOffset(k*7.5,16),Size=UDim2.fromOffset(7,12),BackgroundColor3=C.White,BorderSizePixel=0},ghost)
	corner(b,4)
	gparts[#gparts+1]=b
end
for k=0,1 do
	local e=new("Frame",{Position=UDim2.fromOffset(5+k*8,8),Size=UDim2.fromOffset(4,5),BackgroundColor3=C.Ink,BorderSizePixel=0,ZIndex=2},ghost)
	corner(e,2)
end
local ttl=bindText(label({Position=UDim2.fromOffset(90,18),Size=UDim2.fromOffset(150,20),Text="",TextSize=16,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Left},c),"pl_nc")
tgrad(ttl,0)
bindText(label({Position=UDim2.fromOffset(90,41),Size=UDim2.fromOffset(150,14),Text="",TextSize=10,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},c),"pl_ncsub")
local sw=makeSwitch(c,UDim2.new(1,-14,0,40),pl.nc)
local btn=new("TextButton",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Text="",AutoButtonColor=false,ClipsDescendants=true},c)
btn.InputBegan:Connect(function(i) if isPress(i) then ripple(btn,i) end end)
btn.Activated:Connect(function() S.setNoclip(not pl.nc) end)
function S.ncUI(on) sw.set(on) end
local a=pl.nc and 1 or 0
connect(RunService.RenderStepped,function(dt)
	if not (activeTab==3 and uiVisible and not minimized) then return end
	local t=os.clock()
	a=a+((pl.nc and 1 or 0)-a)*math.min(1,dt*7)
	local gray=Color3.fromRGB(110,118,146)
	local col=gray:Lerp(T.A1,a)
	local x=0.3+0.4*a*(0.5+0.5*math.sin(t*1.8))
	ghost.Position=UDim2.fromScale(x,0.5+0.03*math.sin(t*3))
	local overlap=math.clamp(1-math.abs(x-0.66)/0.16,0,1)*a
	for _,p in ipairs(gparts) do
		p.BackgroundColor3=col
		p.BackgroundTransparency=0.55*overlap
	end
	wall.BackgroundColor3=gray:Lerp(T.A2,a*overlap)
	wall.BackgroundTransparency=0.3*(1-overlap)
end)
end

-- one card per value --------------------------------------------------------------------
local function statCard(idx)
	local key=KEYS[idx]
	local c=card(page,98,nil,idx+2)
	bindText(label({Position=UDim2.fromOffset(16,10),Size=UDim2.fromOffset(150,16),Text="",TextSize=12,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},c),TKEY[idx])
	local val=label({AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-16,0,7),Size=UDim2.fromOffset(120,22),Text=fmt(key,pl[key]),TextSize=18,Font=Enum.Font.GothamBlack,TextColor3=COL[idx],TextXAlignment=Enum.TextXAlignment.Right},c)
	local sl=makeSlider({parent=c,x=16,y=48,width=W-24-32,min=pl.lo[key],max=pl.hi[key],value=pl[key],scroller=page,onChange=function(v,a)
		S.setPl(key,v)
		tickSfx(a)
	end})
	local rb=new("TextButton",{Position=UDim2.fromOffset(16,68),Size=UDim2.fromOffset(130,22),BackgroundColor3=C.White,BackgroundTransparency=0.93,Text="",AutoButtonColor=false,BorderSizePixel=0,ClipsDescendants=true},c)
	corner(rb,11)
	local rl=label({Size=UDim2.fromScale(1,1),Text="",TextSize=10,TextColor3=C.Text},rb)
	rb.InputBegan:Connect(function(i) if isPress(i) then ripple(rb,i) end end)
	rb.Activated:Connect(function()
		sfx("click",0.4,1.1)
		S.plReset(key)
	end)
	U[key]={val=val,sl=sl,rl=rl}
end
for idx=1,3 do statCard(idx) end

function S.plUI(key,v)
	local u=U[key]
	if not u then return end
	u.val.Text=fmt(key,v)
	u.sl.set(v,true)
end

local acc=1
connect(RunService.RenderStepped,function(dt)
	if not (activeTab==3 and uiVisible and not minimized) then return end
	local t=os.clock()
	for i=1,3 do
		local key=KEYS[i]
		local f=math.clamp((pl[key]-pl.lo[key])/(pl.hi[key]-pl.lo[key]),0,1)
		local wave=pl.on and 0.04*math.sin(t*4+i*1.4) or 0
		U.bars[i].Size=UDim2.fromScale(1,math.clamp(f*0.9+0.1+wave,0.08,1))
		U.bars[i].BackgroundTransparency=pl.on and 0 or 0.65
	end
	acc=acc+dt
	if acc>0.4 then
		acc=0
		for i=1,3 do
			local key=KEYS[i]
			U[key].rl.Text=tr("pl_reset").."  ("..fmt(key,pl[DEF[key]])..")"
		end
	end
end)
end -- [E:pl:ui]
end -- [E:S:player]


-------------------------------------------------- ATMOSPHERE TAB  (Fullbright / No Fog)
-- (block-scoped: registers pages[6])
do -- [S:atmo]
local at=S.at
local L=Lighting

------------------------------------------------ engine
-- drive() owns a property while a switch is on and gives the game's own value back when it is turned off
do -- [at:engine]
local last,orig={},{}
local function drive(key,inst,prop,want)
	local cur=inst[prop]
	if want~=nil then
		if last[key]==nil or cur~=last[key] then orig[key]=cur end   -- the game changed it: remember its new value
		if cur~=want then inst[prop]=want end
		last[key]=want
	elseif last[key]~=nil then
		if cur==last[key] then inst[prop]=orig[key] end
		last[key]=nil
	end
end
local function on(flag,v)
	if flag then return v end
	return nil
end
local function pass()
	local fb,nf=at.fb,at.nf
	drive("br",L,"Brightness",on(fb,at.str))
	drive("ct",L,"ClockTime",on(fb,14))
	drive("gs",L,"GlobalShadows",on(fb,false))
	drive("am",L,"Ambient",on(fb,Color3.fromRGB(170,170,170)))
	drive("oa",L,"OutdoorAmbient",on(fb,Color3.fromRGB(190,190,190)))
	drive("fe",L,"FogEnd",on(nf,1e9))
	drive("fs",L,"FogStart",on(nf,1e9))
	local atm=L:FindFirstChildOfClass("Atmosphere")
	if atm then
		drive("ad",atm,"Density",on(nf,0))
		drive("ah",atm,"Haze",on(nf,0))
	end
end
connect(RunService.Heartbeat,function() pcall(pass) end)
gui.Destroying:Connect(function()
	at.fb=false
	at.nf=false
	pcall(pass)
end)
end -- [E:at:engine]

-- soft full-screen flash when a switch is turned on
local flash=new("Frame",{Name="AtmoFlash",Size=UDim2.fromScale(1,1),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=2,Active=false},gui)
local function pulse(col,a)
	flash.BackgroundColor3=col
	flash.BackgroundTransparency=a
	tween(flash,0.7,{BackgroundTransparency=1},Enum.EasingStyle.Quint)
end

function S.setFb(on)
	if at.fb==on then return end
	at.fb=on
	savePref("atfb",on)
	sfx("switch",0.6,on and 1.25 or 0.8)
	if on then
		sfx("whoosh",0.25,1.9)
		pulse(Color3.fromRGB(255,244,200),0.55)
	end
	if S.fbUI then S.fbUI(on) end
end
function S.setNf(on)
	if at.nf==on then return end
	at.nf=on
	savePref("atnf",on)
	sfx("switch",0.6,on and 1.25 or 0.8)
	if on then
		sfx("whoosh",0.25,1.6)
		pulse(Color3.fromRGB(200,230,255),0.6)
	end
	if S.nfUI then S.nfUI(on) end
end

------------------------------------------------ the tab
do -- [at:ui]
local page=new("ScrollingFrame",{
	Position=UDim2.fromScale(5,0),Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,
	ScrollBarThickness=3,ScrollBarImageColor3=C.White,ScrollBarImageTransparency=0.6,
	CanvasSize=UDim2.new(0,0,0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y},pagesHolder)
pages[6]=page
new("UIListLayout",{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder,HorizontalAlignment=Enum.HorizontalAlignment.Center},page)
new("UIPadding",{PaddingTop=UDim.new(0,10),PaddingBottom=UDim.new(0,12)},page)

local GRAYC=Color3.fromRGB(110,118,146)
local A={fb=at.fb and 1 or 0,nf=at.nf and 1 or 0}
local I={}     -- icon parts

-- a card with an icon holder (56 x 56) on the left, title, subtitle and a switch
local function header(order,h,tkey,skey,get,set,hookName)
	local c=card(page,h,nil,order)
	local ico=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(44,38),Size=UDim2.fromOffset(56,56),BackgroundTransparency=1,BorderSizePixel=0},c)
	local t=bindText(label({Position=UDim2.fromOffset(84,18),Size=UDim2.fromOffset(150,20),Text="",TextSize=16,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Left},c),tkey)
	tgrad(t,0)
	bindText(label({Position=UDim2.fromOffset(84,40),Size=UDim2.fromOffset(150,14),Text="",TextSize=10,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},c),skey)
	local sw=makeSwitch(c,UDim2.new(1,-14,0,38),get())
	local btn=new("TextButton",{Size=UDim2.new(1,0,0,76),BackgroundTransparency=1,Text="",AutoButtonColor=false,ClipsDescendants=true},c)
	btn.InputBegan:Connect(function(i) if isPress(i) then ripple(btn,i) end end)
	btn.Activated:Connect(function() set(not get()) end)
	S[hookName]=function(on) sw.set(on) end
	return c,ico
end

-- 1) Fullbright: animated sun ---------------------------------------------------------------
do
local c,ico=header(1,132,"at_fb","at_fbsub",function() return at.fb end,S.setFb,"fbUI")
I.sunGlow=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(56,56),BackgroundColor3=Color3.fromRGB(255,214,90),BackgroundTransparency=1,BorderSizePixel=0},ico)
corner(I.sunGlow,999)
I.rays=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),BackgroundTransparency=1,BorderSizePixel=0},ico)
I.rayB={}
for k=0,9 do
	local pv=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),Rotation=k*36,BackgroundTransparency=1,BorderSizePixel=0},I.rays)
	I.rayB[k+1]=new("Frame",{AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,0.5,-17),Size=UDim2.fromOffset(3,6),BackgroundColor3=C.White,BorderSizePixel=0},pv)
	corner(I.rayB[k+1],2)
end
I.core=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(24,24),BackgroundColor3=C.White,BorderSizePixel=0},ico)
corner(I.core,999)
-- brightness slider
bindText(label({Position=UDim2.fromOffset(16,80),Size=UDim2.fromOffset(150,16),Text="",TextSize=12,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},c),"at_str")
local vl=label({AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-16,0,77),Size=UDim2.fromOffset(60,20),Text=tostring(at.str),TextSize=15,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Right},c)
tgrad(vl,0)
local strSl=makeSlider({parent=c,x=16,y=108,width=W-24-32,min=1,max=8,value=at.str,scroller=page,onChange=function(v,a)
	at.str=v
	vl.Text=tostring(v)
	savePref("atstr",v)
	tickSfx(a)
end})
S.addSync(function()
	strSl.set(at.str,true)
	vl.Text=tostring(at.str)
end)
end

-- 2) No Fog: drifting fog banks that clear away ---------------------------------------------
do
local c,ico=header(2,78,"at_nf","at_nfsub",function() return at.nf end,S.setNf,"nfUI")
I.fog={}
for k,d in ipairs({{40,10,-9},{30,10,0},{36,10,9}}) do
	local f=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,d[3]),Size=UDim2.fromOffset(d[1],d[2]),BackgroundColor3=GRAYC,BorderSizePixel=0},ico)
	corner(f,5)
	I.fog[k]={f=f,y=d[3]}
end
I.sparks={}
for k=1,3 do
	local s=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,(k-2)*14,0.5,(k%2==0) and -6 or 5),Size=UDim2.fromOffset(4,4),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},ico)
	corner(s,999)
	tgrad(s,45)
	I.sparks[k]=s
end
end

connect(RunService.RenderStepped,function(dt)
	if not (activeTab==6 and uiVisible and not minimized) then return end
	local t=os.clock()
	local k=math.min(1,dt*6)
	A.fb=A.fb+((at.fb and 1 or 0)-A.fb)*k
	A.nf=A.nf+((at.nf and 1 or 0)-A.nf)*k
	-- sun: rays spin faster and grow, the core warms up, the glow breathes
	local fb=A.fb
	local warm=Color3.fromRGB(255,214,90):Lerp(Color3.fromRGB(255,150,60),0.5+0.5*math.sin(t*2))
	local col=GRAYC:Lerp(warm,fb)
	I.rays.Rotation=(t*(18+110*fb))%360
	for i,r in ipairs(I.rayB) do
		local len=5+8*fb*(0.6+0.4*math.sin(t*4+i))
		r.Size=UDim2.fromOffset(3,len)
		r.BackgroundColor3=col
	end
	I.core.BackgroundColor3=col
	local cs=22+3*fb*math.sin(t*3)
	I.core.Size=UDim2.fromOffset(cs,cs)
	local gs=40+16*fb+4*fb*math.sin(t*3)
	I.sunGlow.Size=UDim2.fromOffset(gs,gs)
	I.sunGlow.BackgroundTransparency=1-0.28*fb
	-- fog: banks drift; when "No Fog" is on they fade away and sparkles appear
	local nf=A.nf
	for i,b in ipairs(I.fog) do
		b.f.Position=UDim2.new(0.5,math.sin(t*0.9+i*1.7)*6*(1-nf),0.5,b.y)
		b.f.BackgroundTransparency=0.15+0.85*nf
	end
	for i,s in ipairs(I.sparks) do
		local sz=(3+2*math.sin(t*5+i*2))*nf
		s.Size=UDim2.fromOffset(sz,sz)
		s.BackgroundTransparency=1-nf*(0.6+0.4*math.sin(t*4+i))
	end
end)
end -- [E:at:ui]
end -- [E:S:atmo]


-------------------------------------------------- MISC TAB  (shift lock, crosshair, anti AFK, auto execute, servers)
-- (block-scoped: registers pages[6])
do -- [S:misc]
local ms=S.ms
local xh=S.xh
local M={}

------------------------------------------------ utilities: anti AFK, auto execute, rejoin, server finder
do -- [ms:util]
local HttpService=game:GetService("HttpService")
local TeleportService=game:GetService("TeleportService")

-- Anti AFK: answers Roblox's idle check, plus a gentle nudge every minute
local VU=nil
pcall(function() VU=game:GetService("VirtualUser") end)
local function nudge()
	if not VU or not ms.afk then return end
	pcall(function()
		VU:CaptureController()
		VU:ClickButton2(Vector2.new(0,0))
	end)
end
connect(player.Idled,nudge)
task.spawn(function()
	while alive do
		task.wait(55)
		if ms.afk then nudge() end
	end
end)

-- Auto Execute: queue the script again for the next teleport / rejoin / server hop.
-- It needs the loader line once (paste it in the Misc tab) or getgenv().XyclopSource.
local function aexSource()
	local s=ms.asrc
	if type(s)=="string" and #s>0 then
		if s:match("^https?://") then
			return 'loadstring(game:HttpGet("'..s..'"))()'
		end
		return s
	end
	if getgenv then
		local g=getgenv()
		if g and g.XyclopSource then return tostring(g.XyclopSource) end
	end
	return nil
end
function S.aexSource() return aexSource() end
function S.aexQueue()
	local src=aexSource()
	if not src then return false end
	-- executors that have an autoexec folder inside the workspace run it on every fresh join
	pcall(function()
		if writefile and isfolder and isfolder("autoexec") then writefile("autoexec/XyclopUltimate.lua",src) end
	end)
	local q=queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
	if not q then return false end
	return (pcall(q,src))
end
function S.aexClear()
	pcall(function()
		if delfile and isfile and isfile("autoexec/XyclopUltimate.lua") then delfile("autoexec/XyclopUltimate.lua") end
	end)
end
connect(player.OnTeleport,function()
	if ms.aex then S.aexQueue() end
end)
if ms.aex then task.defer(S.aexQueue) end

-- HTTP through whatever the executor offers
local function httpGet(url)
	local ok,res=pcall(function()
		local req=(syn and syn.request) or http_request or request or (fluxus and fluxus.request)
		if req then
			local r=req({Url=url,Method="GET"})
			return r and r.Body
		end
		return game:HttpGet(url)
	end)
	if ok and type(res)=="string" and #res>0 then return res end
	return nil
end
function S.fetchServers(order,limit)
	local url="https://games.roblox.com/v1/games/"..game.PlaceId.."/servers/Public?sortOrder="..order.."&excludeFullGames=true&limit="..limit
	local body=httpGet(url)
	if not body then return nil end
	local ok,data=pcall(function() return HttpService:JSONDecode(body) end)
	if ok and type(data)=="table" and type(data.data)=="table" then return data.data end
	return nil
end
function S.tpServer(id)
	pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId,id,player) end)
end
function S.rejoin()
	pcall(function()
		if #Players:GetPlayers()<=1 then
			player:Kick("\nRejoining...")
			task.wait()
			TeleportService:Teleport(game.PlaceId,player)
		else
			TeleportService:TeleportToPlaceInstance(game.PlaceId,game.JobId,player)
		end
	end)
end
-- returns true, or false + reason ("http" / "none")
local function pickServer(order,fewest)
	local list=S.fetchServers(order,100)
	if not list then return false,"http" end
	local pool={}
	for _,s in ipairs(list) do
		if s.id~=game.JobId and s.playing and s.maxPlayers and s.playing<s.maxPlayers then pool[#pool+1]=s end
	end
	if #pool==0 then return false,"none" end
	local s
	if fewest then
		table.sort(pool,function(a,b) return a.playing<b.playing end)
		s=pool[math.random(1,math.min(3,#pool))]
	else
		s=pool[math.random(1,#pool)]
	end
	S.tpServer(s.id)
	return true
end
function S.smallestServer() return pickServer("Asc",true) end
function S.hopServer() return pickServer("Desc",false) end
end -- [E:ms:util]

------------------------------------------------ anti fling
-- 1) other players' bodies stop colliding with you (nobody can push or fling you)
-- 2) if something still throws you (huge speed / spin) the velocity is cancelled and you are put back
do -- [ms:af]
local made={}        -- parts of other players that were made non-collidable
local safe=nil       -- last position where everything was calm
S.af={count=0}
connect(RunService.Stepped,function()
	if ms.af then
		for _,plr in ipairs(Players:GetPlayers()) do
			local ch=(plr~=player) and plr.Character
			if ch then
				for _,p in ipairs(ch:GetChildren()) do
					if p:IsA("BasePart") and p.CanCollide then
						made[p]=true
						p.CanCollide=false
					end
				end
			end
		end
	elseif next(made) then
		for p in pairs(made) do
			made[p]=nil
			if p.Parent then p.CanCollide=true end
		end
	end
end)
connect(RunService.Heartbeat,function()
	local ch=player.Character
	local hrp=ch and ch:FindFirstChild("HumanoidRootPart")
	local hum=ch and ch:FindFirstChildOfClass("Humanoid")
	if not (ms.af and hrp and hum and hum.Health>0) then
		safe=nil
		return
	end
	if flying then
		safe=hrp.CFrame
		return
	end
	local v=hrp.AssemblyLinearVelocity
	local lat=Vector3.new(v.X,0,v.Z).Magnitude
	-- normal speed limits follow the Player tab values so jumping / running fast is not mistaken for a fling
	local pm=S.pl.on
	local limit=math.max(220,(pm and S.pl.speed or 16)*2.5,(pm and S.pl.jump or 50)*1.8)
	if hrp.AssemblyAngularVelocity.Magnitude>40 or lat>limit or math.abs(v.Y)>600 then
		hrp.AssemblyLinearVelocity=Vector3.new(0,0,0)
		hrp.AssemblyAngularVelocity=Vector3.new(0,0,0)
		if safe and (hrp.Position-safe.Position).Magnitude>20 then hrp.CFrame=safe end
		S.af.count=S.af.count+1
	else
		safe=hrp.CFrame
	end
end)
gui.Destroying:Connect(function()
	for p in pairs(made) do
		made[p]=nil
		if p.Parent then p.CanCollide=true end
	end
end)
function S.setAf(on)
	if ms.af==on then return end
	ms.af=on
	savePref("msaf",on)
	sfx("switch",0.6,on and 1.25 or 0.8)
	if S.afUI then S.afUI(on) end
end
end -- [E:ms:af]

------------------------------------------------ crosshair (factory: used on screen and in the preview card)
do -- [ms:xh]
local STY={
	{arms=4},                           -- 1 Cross
	{ring=true,big=true},               -- 2 Dot
	{arms=4,ring=true,short=true},      -- 3 Ring
	{brk=true},                         -- 4 Bracket
	{chev=true},                        -- 5 Chevron
	{orbit=true,arcs=true},             -- 6 Orbit
	{arms=8,ring=true,faint=true},      -- 7 Star
}
M.names={"Cross","Dot","Ring","Bracket","Chevron","Orbit","Star"}

local function pivot(parent,rot)
	return new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),Rotation=rot or 0,BackgroundTransparency=1,BorderSizePixel=0},parent)
end
local function bar(parent,pos,size,anchor)
	local f=new("Frame",{AnchorPoint=anchor or Vector2.new(0,0),Position=pos,Size=size,BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},parent)
	return f,stroke(f,C.Ink,1,1)
end

function M.build(parent,z)
	local o={}
	o.root=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),BackgroundTransparency=1,BorderSizePixel=0,Visible=false,ZIndex=z},parent)
	o.us=new("UIScale",{Scale=1},o.root)
	o.glow=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(10,10),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},o.root)
	corner(o.glow,999)
	o.spin=pivot(o.root,0)
	-- eight arms (cross uses 4, star uses 8)
	o.arm={}
	for k=0,7 do
		local pv=pivot(o.spin,k*45)
		local b,s=bar(pv,UDim2.new(0.5,0,0.5,-8),UDim2.fromOffset(2,10),Vector2.new(0.5,1))
		o.arm[k+1]={bar=b,os=s}
	end
	-- four chevrons (two bars each)
	o.chev={}
	for k=0,3 do
		local pv=pivot(o.spin,k*90)
		local list={}
		for _,sgn in ipairs({-1,1}) do
			local tip=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-10),Size=UDim2.fromOffset(4,4),Rotation=sgn*40,BackgroundTransparency=1,BorderSizePixel=0},pv)
			local b,s=bar(tip,UDim2.fromScale(0.5,0.5),UDim2.fromOffset(2,8),Vector2.new(0.5,1))
			list[#list+1]={tip=tip,bar=b,os=s}
		end
		o.chev[k+1]=list
	end
	-- four corner brackets
	o.brk={}
	for k=0,3 do
		local pv=pivot(o.spin,k*90)
		local h,hs=bar(pv,UDim2.new(0.5,-20,0.5,-20),UDim2.fromOffset(10,2))
		local v,vs=bar(pv,UDim2.new(0.5,-20,0.5,-20),UDim2.fromOffset(2,10))
		o.brk[k+1]={h=h,v=v,hs=hs,vs=vs}
	end
	-- ring, center dot
	o.ring=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(40,40),BackgroundTransparency=1,BorderSizePixel=0},o.root)
	corner(o.ring,999)
	o.ringS=stroke(o.ring,C.White,2,1)
	o.dot=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},o.root)
	corner(o.dot,999)
	o.dotS=stroke(o.dot,C.Ink,1,1)
	-- orbit: four beads on a rotating circle + two rotating arcs
	o.orb=pivot(o.root,0)
	o.beads={}
	for k=0,3 do
		local pv=pivot(o.orb,k*90)
		local d=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-20),Size=UDim2.fromOffset(4,4),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},pv)
		corner(d,999)
		o.beads[k+1]=d
	end
	o.arcs={}
	for k=1,2 do
		local f=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(40,40),BackgroundTransparency=1,BorderSizePixel=0},o.root)
		corner(f,999)
		local s=stroke(f,C.White,2,1)
		local g=new("UIGradient",{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(k==1 and 0.4 or 0.6,1),NumberSequenceKeypoint.new(1,1)})},s)
		o.arcs[k]={f=f,s=s,g=g}
	end

	-- P = settings table, lk = locked-on factor 0..1, fl = flash 0..1, am = overall alpha 0..1
	function o.update(P,t,lk,fl,am)
		local st=STY[P.style] or STY[1]
		local hue=P.rainbow and (t*60)%360 or P.hue
		local c1=Color3.fromHSV(hue/360,0.85,1)
		local c2=Color3.fromHSV(((hue+45)%360)/360,0.8,1)
		local react=P.react and lk or 0
		if react>0.01 and S.cbCols then
			local _,_,rd=S.cbCols()
			c1=c1:Lerp(rd,react)
			c2=c2:Lerp(C.White,react*0.4)
		end
		local alpha=math.clamp(P.op/100*am,0,1)
		local R=P.size/2
		local th=P.thick
		local gap=P.gap*(1-0.4*react)
		local olT=P.outline and (1-0.8*alpha) or 1
		o.us.Scale=1+0.035*math.sin(t*3)+0.06*fl
		o.spin.Rotation=(t*P.spin)%360

		-- soft glow
		if P.glow then
			local gs=P.size*1.6
			o.glow.Size=UDim2.fromOffset(gs,gs)
			o.glow.BackgroundColor3=c1
			o.glow.BackgroundTransparency=1-math.clamp(0.1*alpha+0.12*fl,0,1)
		else
			o.glow.BackgroundTransparency=1
		end

		-- arms
		local an=st.arms or 0
		for k=1,8 do
			local a=o.arm[k]
			local on=(an==8) or (an==4 and k%2==1)
			if on then
				local len=math.max(2,(R-gap)*((an==8 and k%2==0) and 0.55 or 1)*(st.short and 0.35 or 1))
				a.bar.Position=UDim2.new(0.5,0,0.5,-gap)
				a.bar.Size=UDim2.fromOffset(th,len)
				a.bar.BackgroundColor3=(an==8 and k%2==0) and c2 or c1
				a.bar.BackgroundTransparency=1-alpha
				a.os.Transparency=olT
			else
				a.bar.BackgroundTransparency=1
				a.os.Transparency=1
			end
		end
		-- chevrons
		for k=1,4 do
			for _,ar in ipairs(o.chev[k]) do
				if st.chev then
					ar.tip.Position=UDim2.new(0.5,0,0.5,-(gap+R*0.18))
					ar.bar.Size=UDim2.fromOffset(th,math.max(3,R*0.3))
					ar.bar.BackgroundColor3=c1
					ar.bar.BackgroundTransparency=1-alpha
					ar.os.Transparency=olT
				else
					ar.bar.BackgroundTransparency=1
					ar.os.Transparency=1
				end
			end
		end
		-- brackets
		for k=1,4 do
			local b=o.brk[k]
			if st.brk then
				local off=R*0.7+gap*0.2
				local len=R*0.4
				b.h.Position=UDim2.new(0.5,-off,0.5,-off)
				b.v.Position=UDim2.new(0.5,-off,0.5,-off)
				b.h.Size=UDim2.fromOffset(len,th)
				b.v.Size=UDim2.fromOffset(th,len)
				b.h.BackgroundColor3=c1
				b.v.BackgroundColor3=c1
				b.h.BackgroundTransparency=1-alpha
				b.v.BackgroundTransparency=1-alpha
				b.hs.Transparency=olT
				b.vs.Transparency=olT
			else
				b.h.BackgroundTransparency=1
				b.v.BackgroundTransparency=1
				b.hs.Transparency=1
				b.vs.Transparency=1
			end
		end
		-- ring
		if st.ring then
			local d=P.size*(st.faint and 0.9 or (st.big and 0.55 or 1))
			o.ring.Size=UDim2.fromOffset(d,d)
			o.ringS.Color=c1
			o.ringS.Thickness=th*(st.faint and 0.6 or 1)
			o.ringS.Transparency=1-alpha*(st.faint and 0.45 or (st.big and 0.5 or 0.95))
		else
			o.ringS.Transparency=1
		end
		-- center dot
		if P.dot or st.big then
			local ds=st.big and (th*3+5) or (th*2+1)
			o.dot.Size=UDim2.fromOffset(ds,ds)
			o.dot.BackgroundColor3=c2
			o.dot.BackgroundTransparency=1-alpha
			o.dotS.Transparency=olT
		else
			o.dot.BackgroundTransparency=1
			o.dotS.Transparency=1
		end
		-- orbit beads + arcs
		o.orb.Rotation=(-t*(80+P.spin))%360
		for k=1,4 do
			local d=o.beads[k]
			if st.orbit then
				local ds=th*2+2
				d.Position=UDim2.new(0.5,0,0.5,-R*0.85)
				d.Size=UDim2.fromOffset(ds,ds)
				d.BackgroundColor3=(k%2==1) and c1 or c2
				d.BackgroundTransparency=1-alpha
			else
				d.BackgroundTransparency=1
			end
		end
		for k=1,2 do
			local a=o.arcs[k]
			if st.arcs then
				local d=P.size*(k==1 and 1 or 0.74)
				a.f.Size=UDim2.fromOffset(d,d)
				a.s.Color=(k==1) and c1 or c2
				a.s.Thickness=math.max(1,th*0.8)
				a.s.Transparency=1-alpha*0.9
				a.g.Rotation=(t*(k==1 and 150 or -110))%360
			else
				a.s.Transparency=1
			end
		end
	end
	return o
end

-- the crosshair on the screen (shown when "Crosshair" is on, or while Shift Lock is active)
local main=M.build(gui,4)
local xa,lkv,fl,wasLocked=0,0,0,false
connect(RunService.RenderStepped,function(dt)
	local t=os.clock()
	local locked=S.cb.lock and S.cb.tgt~=nil
	lkv=lkv+((locked and 1 or 0)-lkv)*math.min(1,dt*8)
	if locked~=wasLocked then
		wasLocked=locked
		fl=1
	end
	fl=math.max(0,fl-dt*2.5)
	local show=xh.on or (xh.withSl and ms.slOn)
	xa=xa+((show and 1 or 0)-xa)*math.min(1,dt*8)
	if xa<0.01 then
		main.root.Visible=false
	else
		main.root.Visible=true
		main.update(xh,t,lkv,fl,xa)
	end
	-- live preview inside the Misc tab
	if M.prev and activeTab==7 and uiVisible and not minimized then
		M.prev.root.Visible=true
		M.prev.update(xh,t,lkv,fl,1)
	elseif M.prev then
		M.prev.root.Visible=false
	end
end)
end -- [E:ms:xh]

------------------------------------------------ Shift Lock: floating shortcut button
-- tap = lock / unlock the camera over the shoulder, drag = move, pin = cannot be moved,
-- hold = a ring opens around the button to resize it
do -- [ms:sl]
local SMIN,SMAX=36,120
local GRAY=Color3.fromRGB(150,160,190)
local function eb(x) -- easeOutBack
	x=math.clamp(x,0,1)-1
	return 1+2.70158*x*x*x+1.70158*x*x
end

-- padlock drawn with frames: the shackle slides up when "open"
local function lockGlyph(parent,k)
	local g={parts={}}
	g.root=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromScale(k,k),BackgroundTransparency=1,BorderSizePixel=0},parent)
	g.shk=new("Frame",{Position=UDim2.fromScale(0,0),Size=UDim2.fromScale(1,0.55),BackgroundTransparency=1,BorderSizePixel=0},g.root)
	local function part(x,y,w,h,r,par)
		local f=new("Frame",{Position=UDim2.fromScale(x,y),Size=UDim2.fromScale(w,h),BackgroundColor3=C.White,BorderSizePixel=0},par)
		corner(f,r)
		g.parts[#g.parts+1]=f
		return f
	end
	part(0.2,0.12,0.14,0.88,3,g.shk)
	part(0.66,0.12,0.14,0.88,3,g.shk)
	part(0.2,0,0.6,0.22,4,g.shk)
	part(0.06,0.45,0.88,0.55,5,g.root)
	g.key=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.72),Size=UDim2.fromScale(0.14,0.14),BackgroundColor3=C.Ink,BorderSizePixel=0},g.root)
	corner(g.key,999)
	function g.setOpen(f) g.shk.Position=UDim2.fromScale(0,-0.34*f) end
	function g.setColor(c) for _,p in ipairs(g.parts) do p.BackgroundColor3=c end end
	function g.setAlpha(a)
		for _,p in ipairs(g.parts) do p.BackgroundTransparency=1-a end
		g.key.BackgroundTransparency=1-a
	end
	return g
end

------------------------------------------------ the button
local pos0=UDim2.fromOffset(math.max(60,sz0.X-46),math.floor(sz0.Y*0.58))
if ms.slX>=0 and ms.slY>=0 then pos0=UDim2.fromOffset(ms.slX,ms.slY) end
local B=new("Frame",{Name="ShiftLockBtn",AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(ms.slSize,ms.slSize),Position=pos0,BackgroundTransparency=1,BorderSizePixel=0,Visible=false,ZIndex=55},gui)
local bScale=new("UIScale",{Scale=0},B)
local V={}
do
local glow=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromScale(1.6,1.6),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},B)
corner(glow,999)
tgrad(glow,45)
local body=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=C.White,BorderSizePixel=0},B)
corner(body,999)
grad(body,Color3.fromRGB(34,37,62),Color3.fromRGB(12,13,22),90)
local bst=stroke(body,C.White,2.4,0.1)
local bsg=new("UIGradient",{},bst)
local gl=lockGlyph(body,0.46)
-- small padlock badge in the corner while the button is pinned
local badge=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.86,0.14),Size=UDim2.fromScale(0.34,0.34),BackgroundColor3=C.Ink,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=3},B)
corner(badge,999)
local badgeS=stroke(badge,C.White,1.5,1)
local bgl=lockGlyph(badge,0.6)
bgl.setOpen(0)

function V.paint(t,act,bd)
	local col=GRAY:Lerp(T.A1,act)
	bsg.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,col),ColorSequenceKeypoint.new(0.5,GRAY:Lerp(T.A2,act)),ColorSequenceKeypoint.new(1,col)})
	bsg.Rotation=(t*(50+130*act))%360
	gl.setColor(GRAY:Lerp(C.White,act*0.9))
	gl.setOpen(1-act)
	glow.BackgroundTransparency=1-act*(0.24+0.06*math.sin(t*4))
	badge.BackgroundTransparency=1-0.8*bd
	badgeS.Transparency=1-0.7*bd
	bgl.setAlpha(bd)
	bgl.setColor(T.A1)
end
end
local bt=new("TextButton",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Text="",AutoButtonColor=false,ZIndex=4},B)

------------------------------------------------ the resize ring (opens on long press)
local E=new("Frame",{Name="ShiftLockRing",AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(4,4),Position=pos0,BackgroundTransparency=1,BorderSizePixel=0,Visible=false,ZIndex=54},gui)
local eScale=new("UIScale",{Scale=0.4},E)
local NE=48                       -- ring from 30 to 330 degrees, the gap on top holds the pin button
local Rr=ms.slSize/2+24
local ED={}
local ed={open=false,ap=0,idle=0,rg=false,lastF=0,stepOn=false,off=0}
local ringBegin

local pinB=new("TextButton",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-Rr),Size=UDim2.fromOffset(30,30),BackgroundColor3=C.Ink,BackgroundTransparency=0.15,Text="",AutoButtonColor=false,BorderSizePixel=0,ZIndex=3},E)
corner(pinB,15)
local pinS=stroke(pinB,C.White,1.6,0.3)
local pinG=lockGlyph(pinB,0.5)
local rdL=label({AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,Rr+16),Size=UDim2.fromOffset(70,16),Text="",TextSize=13,Font=Enum.Font.GothamBlack,TextTransparency=1,ZIndex=3},E)
tgrad(rdL,0)

for k=1,NE do
	local a=30+(k-0.5)/NE*300
	local rot=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),Rotation=a,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=2},E)
	local bar=new("Frame",{AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,0.5,-Rr),Size=UDim2.fromOffset(2,0),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=2},rot)
	corner(bar,1)
	local zone=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-Rr),Size=UDim2.fromOffset(10,30),BackgroundTransparency=1,BorderSizePixel=0,Active=true,ZIndex=3},rot)
	zone.InputBegan:Connect(function(i)
		if isPress(i) then ringBegin(i,a) end
	end)
	ED[k]={bar=bar,zone=zone}
end

local function applyR()
	for k=1,NE do
		ED[k].bar.Position=UDim2.new(0.5,0,0.5,-Rr)
		ED[k].zone.Position=UDim2.new(0.5,0,0.5,-Rr)
	end
	pinB.Position=UDim2.new(0.5,0,0.5,-Rr)
	rdL.Position=UDim2.new(0.5,0,0.5,Rr+16)
end

local function setSize(v)
	v=math.clamp(math.floor(v+0.5),SMIN,SMAX)
	if v==ms.slSize then return end
	ms.slSize=v
	B.Size=UDim2.fromOffset(v,v)
	Rr=v/2+24
	applyR()
	savePref("mssize",v)
	if S.slSizeUI then S.slSizeUI(v) end
end
S.setSlSize=setSize

local function ringTo(v)
	if v.Magnitude<6 then return end
	ed.idle=0
	local a=math.deg(math.atan2(v.X,-v.Y))
	local r=(a+540)%360-180
	local f
	if math.abs(r)<30 then
		f=(ed.lastF>=0.5) and 1 or 0
	else
		local u=(r<0) and (r+360) or r
		f=math.clamp((u-30)/300,0,1)
	end
	ed.lastF=f
	local ns=math.floor(SMIN+f*(SMAX-SMIN)+0.5)
	if ns~=ms.slSize then
		setSize(ns)
		sfx("tick",0.15,0.8+f*1.2)
	end
end
function ringBegin(i,a)
	if ed.rg or not ed.open then return end
	ed.rg=true
	ed.idle=0
	ed.P0=i.Position
	local rr=math.rad(a)
	local cx,cy=B.Position.X.Offset,B.Position.Y.Offset
	ed.G0=Vector2.new(cx+math.sin(rr)*Rr*eScale.Scale,cy-math.cos(rr)*Rr*eScale.Scale)
	ed.lastF=(ms.slSize-SMIN)/(SMAX-SMIN)
	sfx("click",0.25,1.4)
	ringTo(ed.G0-Vector2.new(cx,cy))
	i.Changed:Connect(function()
		if i.UserInputState==Enum.UserInputState.End then ed.rg=false end
	end)
end

local function openEdit()
	if ed.open then return end
	ed.open=true
	ed.idle=0
	E.Visible=true
	sfx("whoosh",0.35,1.5)
	sfx("ping",0.3,1.2)
	shockwave(E,UDim2.fromScale(0.5,0.5),ms.slSize,ms.slSize*2+60,2.5,0.6,0,nil,0.1)
end
local function closeEdit()
	if not ed.open then return end
	ed.open=false
	ed.rg=false
	sfx("switch",0.3,0.8)
end

------------------------------------------------ shift lock itself (camera over the shoulder, body follows the camera)
local function step()
	local ch=player.Character
	local hum=ch and ch:FindFirstChildOfClass("Humanoid")
	local hrp=ch and ch:FindFirstChild("HumanoidRootPart")
	local cam=workspace.CurrentCamera
	if not (hum and hrp and cam) then return end
	ed.off=ed.off+((ms.slOn and ms.slOff or 0)-ed.off)*0.2
	if not ms.slOn and math.abs(ed.off)<0.02 then
		ed.off=0
		hum.CameraOffset=Vector3.new(0,0,0)
		hum.AutoRotate=true
		UIS.MouseBehavior=Enum.MouseBehavior.Default
		ed.stepOn=false
		pcall(function() RunService:UnbindFromRenderStep("NeonFlySL") end)
		return
	end
	hum.CameraOffset=Vector3.new(ed.off,0,0)
	if ms.slOn then
		UIS.MouseBehavior=Enum.MouseBehavior.LockCenter
		if not flying and hum.Health>0 and not hum.Sit then
			hum.AutoRotate=false
			local lv=cam.CFrame.LookVector
			hrp.CFrame=CFrame.new(hrp.Position)*CFrame.Angles(0,math.atan2(-lv.X,-lv.Z),0)
		end
	end
end
local function bindStep()
	if ed.stepOn then return end
	ed.stepOn=true
	pcall(function() RunService:UnbindFromRenderStep("NeonFlySL") end)
	RunService:BindToRenderStep("NeonFlySL",Enum.RenderPriority.Camera.Value+2,step)
end
local function setSl(on)
	if on and not ms.sl then return end
	if ms.slOn==on then return end
	ms.slOn=on
	bindStep()
	sfx("switch",0.6,on and 1.25 or 0.8)
	shockwave(B,UDim2.fromScale(0.5,0.5),ms.slSize*0.6,ms.slSize*1.8,2.5,0.6,0,{a1=on and T.A1 or GRAY},0.2)
end
S.setSl=setSl

-- moves the button to the stored position (used when a config is loaded)
function S.slPosUI()
	if ms.slX>=0 and ms.slY>=0 then
		B.Position=UDim2.fromOffset(ms.slX,ms.slY)
		E.Position=B.Position
	end
end
function S.setSlFeature(on)
	ms.sl=on
	savePref("mssl",on)
	if not on then
		setSl(false)
		closeEdit()
	end
	sfx("switch",0.6,on and 1.25 or 0.8)
	if S.slFeatureUI then S.slFeatureUI(on) end
end
function S.setSlLock(on)
	ms.slLock=on
	savePref("mslock",on)
	sfx("switch",0.5,on and 1.3 or 0.8)
	shockwave(E,UDim2.fromScale(0.5,0.5),30,ms.slSize+80,2,0.5,0,{a1=on and T.A1 or GRAY},0.2)
	if S.slPinUI then S.slPinUI(on) end
end
pinB.Activated:Connect(function()
	ed.idle=0
	S.setSlLock(not ms.slLock)
end)

-- keyboard: LeftShift toggles it while the feature is enabled
connect(UIS.InputBegan,function(i,gp)
	if gp then return end
	if ms.sl and i.KeyCode==Enum.KeyCode.LeftShift then setSl(not ms.slOn) end
end)

------------------------------------------------ press / drag / hold on the button
local P={drag=false,moved=false,longp=false,tok=0}
local sh={act=0,Ba=0,press=1,shake=0,bd=0}
bt.InputBegan:Connect(function(i)
	if isPress(i) and not P.drag then
		P.drag=true P.moved=false P.longp=false P.start=i.Position P.p0=B.Position
		P.tok=P.tok+1
		local my=P.tok
		ed.idle=0
		task.delay(0.45,function()
			if my==P.tok and P.drag and not P.moved and not P.longp then
				P.longp=true
				if ed.open then closeEdit() else openEdit() end
			end
		end)
		i.Changed:Connect(function()
			if i.UserInputState==Enum.UserInputState.End then
				P.drag=false
				P.tok=P.tok+1
				if P.moved then
					if not ms.slLock then
						ms.slX=B.Position.X.Offset
						ms.slY=B.Position.Y.Offset
						savePref("mslx",ms.slX)
						savePref("msly",ms.slY)
					end
				elseif not P.longp then
					if ed.open then closeEdit() else setSl(not ms.slOn) end
				end
			end
		end)
	end
end)
connect(UIS.InputChanged,function(i)
	if P.drag and not P.longp and isMove(i) then
		local d=i.Position-P.start
		if not P.moved and d.Magnitude>6 then
			P.moved=true
			if ms.slLock then
				sh.shake=1
				sfx("ping",0.3,0.6)
			end
		end
		if P.moved and not ms.slLock then
			local s=screenSize()
			local h=ms.slSize/2
			B.Position=UDim2.fromOffset(math.clamp(P.p0.X.Offset+d.X,h,s.X-h),math.clamp(P.p0.Y.Offset+d.Y,h,s.Y-h))
		end
	end
	if ed.rg and isMove(i) then
		local d=Vector2.new(i.Position.X-ed.P0.X,i.Position.Y-ed.P0.Y)
		local c=Vector2.new(B.Position.X.Offset,B.Position.Y.Offset)
		ringTo(ed.G0+d-c)
	end
end)

------------------------------------------------ per-frame animation
connect(RunService.RenderStepped,function(dt)
	local t=os.clock()
	local want=ms.sl and revealed
	sh.Ba=sh.Ba+((want and 1 or 0)-sh.Ba)*math.min(1,dt*9)
	if sh.Ba<0.02 then
		B.Visible=false
		if ed.open then closeEdit() end
	else
		B.Visible=true
		sh.press=sh.press+((P.drag and not P.moved and 0.9 or 1)-sh.press)*math.min(1,dt*16)
		bScale.Scale=eb(sh.Ba)*sh.press
		sh.act=sh.act+((ms.slOn and 1 or 0)-sh.act)*math.min(1,dt*8)
		sh.shake=math.max(0,sh.shake-dt*2.5)
		B.Rotation=math.sin(t*55)*9*sh.shake
		sh.bd=sh.bd+((ms.slLock and 1 or 0)-sh.bd)*math.min(1,dt*10)
		V.paint(t,sh.act,sh.bd)
	end

	-- resize ring
	E.Position=B.Position
	if ed.open then
		ed.idle=ed.idle+dt
		if ed.idle>5 and not ed.rg then closeEdit() end
	end
	ed.ap=ed.ap+((ed.open and 1 or 0)-ed.ap)*math.min(1,dt*9)
	if ed.ap<0.01 then
		E.Visible=false
	else
		E.Visible=true
		local ap=ed.ap
		eScale.Scale=0.4+0.6*eb(ap)
		local f=(ms.slSize-SMIN)/(SMAX-SMIN)
		local c1,c2=T.A1,T.A2
		for k=1,NE do
			local lit=math.clamp(f*NE-(k-1),0,1)
			local pop=math.clamp((ap-(k-1)/NE*0.5)/0.5,0,1)
			local wave=0.5+0.5*math.sin(t*5-k*0.4)
			local bar=ED[k].bar
			local h=math.max((6+8*lit+5*lit*wave+((k%4==1) and 4 or 0))*eb(pop),0)
			bar.Size=UDim2.fromOffset(2,h)
			bar.BackgroundColor3=C.White:Lerp(c1:Lerp(c2,k/NE),lit)
			bar.BackgroundTransparency=1-pop*(0.25+0.75*lit)
		end
		pinB.BackgroundTransparency=1-0.85*ap
		pinS.Transparency=1-0.7*ap
		pinG.setAlpha(ap)
		pinG.setColor(ms.slLock and T.A1 or GRAY)
		pinG.setOpen(ms.slLock and 0 or 1)
		rdL.Text=tostring(ms.slSize)
		rdL.TextTransparency=1-ap
	end
end)

gui.Destroying:Connect(function()
	pcall(function() RunService:UnbindFromRenderStep("NeonFlySL") end)
	local ch=player.Character
	local hum=ch and ch:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.CameraOffset=Vector3.new(0,0,0)
		hum.AutoRotate=true
	end
	UIS.MouseBehavior=Enum.MouseBehavior.Default
end)
end -- [E:ms:sl]

------------------------------------------------ the tab itself
do -- [ms:ui]
local page=new("ScrollingFrame",{
	Position=UDim2.fromScale(5,0),Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,
	ScrollBarThickness=3,ScrollBarImageColor3=C.White,ScrollBarImageTransparency=0.6,
	CanvasSize=UDim2.new(0,0,0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y},pagesHolder)
pages[7]=page
new("UIListLayout",{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder,HorizontalAlignment=Enum.HorizontalAlignment.Center},page)
new("UIPadding",{PaddingTop=UDim.new(0,10),PaddingBottom=UDim.new(0,12)},page)

local function title(parent,key)
	local l=bindText(label({Position=UDim2.fromOffset(14,8),Size=UDim2.new(1,-28,0,18),Text="",TextSize=14,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Left},parent),key)
	tgrad(l,0)
	return l
end
-- label + value + slider (the slider sits 28px under y)
local function sliderRow(card_,y,key,mn,mx,val,fmt,onChange,rainbow,getv)
	bindText(label({Position=UDim2.fromOffset(16,y),Size=UDim2.fromOffset(150,16),Text="",TextSize=12,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},card_),key)
	local vl=label({AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-16,0,y-3),Size=UDim2.fromOffset(90,20),Text=fmt(val),TextSize=15,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Right},card_)
	tgrad(vl,0)
	local sl=makeSlider({parent=card_,x=16,y=y+28,width=W-24-32,min=mn,max=mx,value=val,rainbow=rainbow,scroller=page,onChange=function(v,a)
		vl.Text=fmt(v)
		onChange(v)
		tickSfx(a)
	end})
	if getv then
		S.addSync(function()
			local nv=getv()
			sl.set(nv,true)
			vl.Text=fmt(nv)
		end)
	end
	return sl,vl
end
local function px(v) return tostring(math.floor(v+0.5)) end
local function pct(v) return math.floor(v+0.5).."%" end
local function deg(v) return math.floor(v+0.5).."°" end
local function dps(v) return math.floor(v+0.5).."°/s" end
local function switchRow(card_,y,key,get,set,after)
	local sw
	sw=S.mkRow(card_,y,key,get(),function()
		set(not get())
		sw.set(get())
		sfx("switch",0.6,get() and 1.25 or 0.8)
		if after then after(get()) end
	end)
	S.addSync(function() sw.set(get(),true) end)
	return sw
end

-- 1) Shift Lock ---------------------------------------------------------------------
do
local c=card(page,168,nil,1)
title(c,"ms_sl")
local sw1=S.mkRow(c,46,"ms_slbtn",ms.sl,function() S.setSlFeature(not ms.sl) end)
local sw2=S.mkRow(c,84,"ms_pin",ms.slLock,function() S.setSlLock(not ms.slLock) end)
local sl,vl=sliderRow(c,112,"ms_slsize",36,120,ms.slSize,px,function(v) S.setSlSize(v) end)
function S.slFeatureUI(on) sw1.set(on) end
function S.slPinUI(on) sw2.set(on) end
function S.slSizeUI(v)
	vl.Text=px(v)
	sl.set(v,true)
end
end

-- 2) Crosshair: live preview + on/off ---------------------------------------------------
do
local c=card(page,214,nil,2)
title(c,"ms_xh")
local pv=new("Frame",{Position=UDim2.fromOffset(14,32),Size=UDim2.fromOffset(W-24-28,96),BackgroundColor3=C.Ink,BackgroundTransparency=0.35,BorderSizePixel=0,ClipsDescendants=true},c)
corner(pv,12)
stroke(pv,C.White,1,0.85)
for k=1,3 do
	new("Frame",{Position=UDim2.fromScale(k/4,0),Size=UDim2.new(0,1,1,0),BackgroundColor3=C.White,BackgroundTransparency=0.94,BorderSizePixel=0},pv)
end
new("Frame",{Position=UDim2.fromScale(0,0.5),Size=UDim2.new(1,0,0,1),BackgroundColor3=C.White,BackgroundTransparency=0.94,BorderSizePixel=0},pv)
local holder=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0},pv)
local fit=new("UIScale",{Scale=1},holder)
M.prev=M.build(holder,2)
connect(RunService.RenderStepped,function()
	if activeTab==7 then fit.Scale=math.min(1,76/math.max(xh.size*1.15,20)) end
end)
switchRow(c,152,"ms_xhon",function() return xh.on end,function(v) xh.on=v savePref("xhon",v) end)
switchRow(c,190,"ms_xhsl",function() return xh.withSl end,function(v) xh.withSl=v savePref("xhsl",v) end)
end

-- 3) Crosshair style ----------------------------------------------------------------
do
local c=card(page,150,nil,3)
title(c,"ms_style")
local grid=new("Frame",{Position=UDim2.fromOffset(8,32),Size=UDim2.fromOffset(300,108),BackgroundTransparency=1,BorderSizePixel=0},c)
new("UIGridLayout",{CellSize=UDim2.fromOffset(94,30),CellPadding=UDim2.fromOffset(9,6),SortOrder=Enum.SortOrder.LayoutOrder},grid)
local chips={}
local function paint(instant)
	for _,ch in ipairs(chips) do
		local sel=(xh.style==ch.idx)
		local tp=sel and 0 or 1
		local tc=sel and C.Ink or C.Text
		if instant then
			ch.fill.BackgroundTransparency=tp
			ch.lbl.TextColor3=tc
		else
			tween(ch.fill,0.25,{BackgroundTransparency=tp})
			tween(ch.lbl,0.25,{TextColor3=tc})
		end
	end
end
for idx,name in ipairs(M.names) do
	local b=new("TextButton",{LayoutOrder=idx,BackgroundColor3=C.White,BackgroundTransparency=0.93,Text="",AutoButtonColor=false,BorderSizePixel=0,ClipsDescendants=true},grid)
	corner(b,10)
	local f=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},b)
	corner(f,10)
	tgrad(f,0)
	local l=label({Size=UDim2.fromScale(1,1),Text=name,TextSize=12,TextColor3=C.Text,ZIndex=2},b)
	chips[idx]={idx=idx,fill=f,lbl=l}
	b.InputBegan:Connect(function(i) if isPress(i) then ripple(b,i) end end)
	b.Activated:Connect(function()
		sfx("click",0.4,1.1)
		if xh.style~=idx then
			xh.style=idx
			savePref("xhstyle",idx)
			paint(false)
		end
	end)
end
paint(true)
S.addSync(function() paint(true) end)
end

-- 4) Crosshair shape -----------------------------------------------------------------
do
local c=card(page,294,nil,4)
title(c,"ms_shape")
sliderRow(c,40,"ms_size",16,200,xh.size,px,function(v) xh.size=v savePref("xhsize",v) end,nil,function() return xh.size end)
sliderRow(c,90,"ms_thick",1,8,xh.thick,px,function(v) xh.thick=v savePref("xhthick",v) end,nil,function() return xh.thick end)
sliderRow(c,140,"ms_gap",0,60,xh.gap,px,function(v) xh.gap=v savePref("xhgap",v) end,nil,function() return xh.gap end)
sliderRow(c,190,"ms_op",20,100,xh.op,pct,function(v) xh.op=v savePref("xhop",v) end,nil,function() return xh.op end)
sliderRow(c,240,"ms_spin",0,240,xh.spin,dps,function(v) xh.spin=v savePref("xhspin",v) end,nil,function() return xh.spin end)
end

-- 5) Crosshair color + effects ------------------------------------------------------------
do
local c=card(page,288,nil,5)
title(c,"ms_color")
sliderRow(c,40,"ms_hue",0,359,xh.hue,deg,function(v) xh.hue=v savePref("xhhue",v) end,true,function() return xh.hue end)
switchRow(c,114,"ms_rainbow",function() return xh.rainbow end,function(v) xh.rainbow=v savePref("xhrb",v) end)
switchRow(c,152,"ms_dot",function() return xh.dot end,function(v) xh.dot=v savePref("xhdot",v) end)
switchRow(c,190,"ms_outline",function() return xh.outline end,function(v) xh.outline=v savePref("xhout",v) end)
switchRow(c,228,"ms_glow",function() return xh.glow end,function(v) xh.glow=v savePref("xhglow",v) end)
switchRow(c,266,"ms_react",function() return xh.react end,function(v) xh.react=v savePref("xhreact",v) end)
end

-- 6) Anti AFK + Auto Execute ---------------------------------------------------------------
do
local c=card(page,184,nil,6)
title(c,"ms_util")
switchRow(c,46,"ms_afk",function() return ms.afk end,function(v) ms.afk=v savePref("msafk",v) end)
switchRow(c,84,"ms_aex",function() return ms.aex end,function(v) ms.aex=v savePref("msaex",v) end,function(on)
	if on then
		if not S.aexSource() then
			toast(tr("ms_nosrc"))
		elseif not S.aexQueue() then
			toast(tr("ms_noq"))
		end
	else
		S.aexClear()
	end
end)
local tb=new("TextBox",{Position=UDim2.fromOffset(14,110),Size=UDim2.fromOffset(W-24-28,30),BackgroundColor3=C.White,BackgroundTransparency=0.93,Text=ms.asrc or "",PlaceholderText=[[loadstring(game:HttpGet("https://..."))()  or a URL]],PlaceholderColor3=C.Muted,TextColor3=C.Text,Font=Enum.Font.Code,TextSize=11,ClearTextOnFocus=false,TextXAlignment=Enum.TextXAlignment.Left,BorderSizePixel=0,ClipsDescendants=true},c)
corner(tb,8)
new("UIPadding",{PaddingLeft=UDim.new(0,8),PaddingRight=UDim.new(0,8)},tb)
stroke(tb,C.White,1,0.9)
tb.FocusLost:Connect(function()
	ms.asrc=tb.Text
	savePref("msasrc",tb.Text)
	if ms.aex then S.aexQueue() end
end)
S.addSync(function() tb.Text=ms.asrc or "" end)
bindText(label({Position=UDim2.fromOffset(16,146),Size=UDim2.new(1,-32,0,30),Text="",TextSize=10,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,TextTruncate=Enum.TextTruncate.None},c),"ms_aexhint")
end

-- 6b) Anti Fling ---------------------------------------------------------------------------
do
local c=card(page,88,nil,7)
local ico=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(44,44),Size=UDim2.fromOffset(52,58),BackgroundTransparency=1,BorderSizePixel=0,ClipsDescendants=true},c)
local halo=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(50,50),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},ico)
corner(halo,999)
tgrad(halo,45)
-- shield: a rounded top + a rotated square for the point
local parts={}
parts[1]=new("Frame",{AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,5),Size=UDim2.fromOffset(34,26),BackgroundColor3=C.White,BorderSizePixel=0},ico)
corner(parts[1],9)
parts[2]=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0,35),Size=UDim2.fromOffset(24,24),Rotation=45,BackgroundColor3=C.White,BorderSizePixel=0},ico)
corner(parts[2],6)
local i1=new("Frame",{AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,10),Size=UDim2.fromOffset(22,17),BackgroundColor3=C.Ink,BackgroundTransparency=0.55,BorderSizePixel=0,ZIndex=2},ico)
corner(i1,6)
local i2=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0,35),Size=UDim2.fromOffset(15,15),Rotation=45,BackgroundColor3=C.Ink,BackgroundTransparency=0.55,BorderSizePixel=0,ZIndex=2},ico)
corner(i2,4)
local sheen=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(-0.3,0,0.5,0),Size=UDim2.fromOffset(10,64),Rotation=20,BackgroundColor3=C.White,BackgroundTransparency=0.75,BorderSizePixel=0,ZIndex=3},ico)

local ttl=bindText(label({Position=UDim2.fromOffset(90,16),Size=UDim2.fromOffset(150,20),Text="",TextSize=16,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Left},c),"ms_af")
tgrad(ttl,0)
bindText(label({Position=UDim2.fromOffset(90,38),Size=UDim2.fromOffset(150,14),Text="",TextSize=10,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},c),"ms_afdesc")
local cnt=label({Position=UDim2.fromOffset(90,58),Size=UDim2.fromOffset(150,14),Text="",TextSize=10,Font=Enum.Font.Code,TextColor3=C.Text,TextXAlignment=Enum.TextXAlignment.Left},c)
local sw=makeSwitch(c,UDim2.new(1,-14,0,44),ms.af)
local btn=new("TextButton",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Text="",AutoButtonColor=false,ClipsDescendants=true},c)
btn.InputBegan:Connect(function(i) if isPress(i) then ripple(btn,i) end end)
btn.Activated:Connect(function() S.setAf(not ms.af) end)
function S.afUI(on) sw.set(on) end

local a,flash,last=ms.af and 1 or 0,0,S.af.count
connect(RunService.RenderStepped,function(dt)
	if not (activeTab==7 and uiVisible and not minimized) then return end
	local t=os.clock()
	a=a+((ms.af and 1 or 0)-a)*math.min(1,dt*7)
	if S.af.count>last then
		last=S.af.count
		flash=1
		sfx("ping",0.4,0.7)
		shockwave(ico,UDim2.fromScale(0.5,0.5),20,70,2,0.5,0,{a1=T.A1},0.1)
	end
	flash=math.max(0,flash-dt*3)
	local gray=Color3.fromRGB(110,118,146)
	local col=gray:Lerp(T.A1,a):Lerp(C.White,flash*0.8)
	for _,p in ipairs(parts) do p.BackgroundColor3=col end
	halo.BackgroundTransparency=1-math.clamp(a*(0.2+0.05*math.sin(t*3))+0.3*flash,0,1)
	local hs=50+5*a*math.sin(t*3)+8*flash
	halo.Size=UDim2.fromOffset(hs,hs)
	sheen.Position=UDim2.new(-0.3+((t*0.5)%1.6)*0.8,0,0.5,0)
	sheen.BackgroundTransparency=1-0.3*a
	cnt.Text=tr("ms_afblk").."  "..S.af.count
end)
end

-- 7) Rejoin / smallest server / server hop ---------------------------------------------------
do
local c=card(page,108,nil,8)
title(c,"ms_servers")
local grid=new("Frame",{Position=UDim2.fromOffset(8,32),Size=UDim2.fromOffset(300,36),BackgroundTransparency=1,BorderSizePixel=0},c)
new("UIGridLayout",{CellSize=UDim2.fromOffset(94,30),CellPadding=UDim2.fromOffset(9,6),SortOrder=Enum.SortOrder.LayoutOrder},grid)
local stat=label({Position=UDim2.fromOffset(16,76),Size=UDim2.new(1,-32,0,24),Text="",TextSize=10,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,TextTruncate=Enum.TextTruncate.None},c)
M.stat=stat
local busy=false
local function run(fn)
	if busy then return end
	busy=true
	stat.Text=tr("ms_busy")
	task.spawn(function()
		local ok,res,why=pcall(fn)
		busy=false
		if not ok then
			stat.Text=tr("ms_nohttp")
		elseif res==false then
			stat.Text=(why=="http") and tr("ms_nohttp") or tr("ms_nosrv")
		else
			stat.Text=tr("ms_joining")
		end
	end)
end
local function button(order,key,fn)
	local b=new("TextButton",{LayoutOrder=order,BackgroundColor3=C.White,BackgroundTransparency=0.93,Text="",AutoButtonColor=false,BorderSizePixel=0,ClipsDescendants=true},grid)
	corner(b,10)
	local f=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=C.White,BackgroundTransparency=0.15,BorderSizePixel=0},b)
	corner(f,10)
	tgrad(f,0)
	bindText(label({Size=UDim2.fromScale(1,1),Text="",TextSize=12,TextColor3=C.Ink,ZIndex=2},b),key)
	b.InputBegan:Connect(function(i) if isPress(i) then ripple(b,i) end end)
	b.Activated:Connect(function()
		sfx("click",0.4,1.2)
		fn()
	end)
end
button(1,"ms_rejoin",function() run(function() S.rejoin() return true end) end)
button(2,"ms_small",function() run(S.smallestServer) end)
button(3,"ms_hop",function() run(S.hopServer) end)
end

-- 8) Server browser ----------------------------------------------------------------------
do
local c=card(page,240,nil,9)
title(c,"ms_list")
local order="Asc"
local rows={}
local busy=false
local list=new("ScrollingFrame",{Position=UDim2.fromOffset(8,72),Size=UDim2.fromOffset(300,160),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=2,ScrollBarImageColor3=C.White,ScrollBarImageTransparency=0.6,CanvasSize=UDim2.new(0,0,0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y},c)
new("UIListLayout",{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder},list)
local note=label({Position=UDim2.fromOffset(16,112),Size=UDim2.new(1,-32,0,40),Text="",TextSize=11,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextWrapped=true,TextTruncate=Enum.TextTruncate.None},c)

local function clear()
	for _,r in ipairs(rows) do r:Destroy() end
	rows={}
end
local function addRow(idx,s)
	local b=new("TextButton",{LayoutOrder=idx,Size=UDim2.new(1,-6,0,28),BackgroundColor3=C.White,BackgroundTransparency=0.93,Text="",AutoButtonColor=false,BorderSizePixel=0,ClipsDescendants=true},list)
	corner(b,8)
	local here=(s.id==game.JobId)
	label({Position=UDim2.fromOffset(10,0),Size=UDim2.fromOffset(70,28),Text=(here and "• " or "")..s.playing.."/"..s.maxPlayers,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=2},b)
	label({Position=UDim2.fromOffset(84,0),Size=UDim2.fromOffset(90,28),Text=s.ping and (math.floor(s.ping).." ms") or "",TextSize=10,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=2},b)
	local pill=new("Frame",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-6,0.5,0),Size=UDim2.fromOffset(54,20),BackgroundColor3=C.White,BorderSizePixel=0,ZIndex=2},b)
	corner(pill,10)
	tgrad(pill,0)
	bindText(label({Size=UDim2.fromScale(1,1),Text="",TextSize=10,TextColor3=C.Ink,ZIndex=3},pill),"ms_join")
	b.InputBegan:Connect(function(i) if isPress(i) then ripple(b,i) end end)
	b.Activated:Connect(function()
		sfx("click",0.4,1.2)
		note.Text=tr("ms_joining")
		note.Visible=true
		S.tpServer(s.id)
	end)
	rows[#rows+1]=b
end
local function refresh()
	if busy then return end
	busy=true
	clear()
	note.Text=tr("ms_busy")
	note.Visible=true
	task.spawn(function()
		local data=S.fetchServers(order,50)
		busy=false
		if not data then
			note.Text=tr("ms_nohttp")
		elseif #data==0 then
			note.Text=tr("ms_nosrv")
		else
			note.Visible=false
			for idx,s in ipairs(data) do
				if idx>40 then break end
				if s.playing and s.maxPlayers then addRow(idx,s) end
			end
		end
	end)
end

-- sort chips (fewest / most players) + refresh
local chipsFx={}
local function paint(instant)
	for _,ch in ipairs(chipsFx) do
		local sel=(order==ch.key)
		local tp=sel and 0 or 1
		local tc=sel and C.Ink or C.Text
		if instant then
			ch.fill.BackgroundTransparency=tp
			ch.lbl.TextColor3=tc
		else
			tween(ch.fill,0.25,{BackgroundTransparency=tp})
			tween(ch.lbl,0.25,{TextColor3=tc})
		end
	end
end
local function chip(x,w,key,tkey,isAction)
	local b=new("TextButton",{Position=UDim2.fromOffset(x,34),Size=UDim2.fromOffset(w,30),BackgroundColor3=C.White,BackgroundTransparency=0.93,Text="",AutoButtonColor=false,BorderSizePixel=0,ClipsDescendants=true},c)
	corner(b,10)
	local f=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=C.White,BackgroundTransparency=isAction and 0.15 or 1,BorderSizePixel=0},b)
	corner(f,10)
	tgrad(f,0)
	local l=bindText(label({Size=UDim2.fromScale(1,1),Text="",TextSize=12,TextColor3=isAction and C.Ink or C.Text,ZIndex=2},b),tkey)
	if not isAction then chipsFx[#chipsFx+1]={key=key,fill=f,lbl=l} end
	b.InputBegan:Connect(function(i) if isPress(i) then ripple(b,i) end end)
	b.Activated:Connect(function()
		sfx("click",0.4,1.1)
		if isAction then
			refresh()
		elseif order~=key then
			order=key
			paint(false)
			refresh()
		end
	end)
end
chip(8,94,"Asc","ms_fewest",false)
chip(111,94,"Desc","ms_most",false)
chip(214,94,"","ms_refresh",true)
paint(true)
note.Text=tr("ms_listhint")
end
end -- [E:ms:ui]
end -- [E:S:misc]


-------------------------------------------------- CONFIG TAB  (profiles: save / load / auto / share / undo / reset)
-- Every setting of every tab is described once in a registry (key, default, get, set).
-- A profile is a snapshot of all of them. Profiles live in  workspace/XyclopXR/Configs.json
-- (or in memory only when the executor has no file access).
-- (block-scoped: registers pages[8])
do -- [S:config]
local HttpService=game:GetService("HttpService")
local cb,vz,pl,at,ms,xh,hb=S.cb,S.vz,S.pl,S.at,S.ms,S.xh,S.hb
local P1,P2=Color3.fromRGB(110,255,170),Color3.fromRGB(255,190,70)   -- saved / modified colors
local DANGER=Color3.fromRGB(255,84,104)

------------------------------------------------ 1) the registry of every setting
local R
do
R={}
local function add(key,def,get,set) R[#R+1]={key=key,def=def,get=get,set=set} end
local function coerce(kind,v,old,mn,mx)
	if kind=="b" then return v==true end
	local n=tonumber(v)
	if not n then return old end
	if kind=="i" then n=math.floor(n+0.5) end
	if mn then n=math.clamp(n,mn,mx) end
	return n
end
-- a plain field of a state table, saved under the pref key pk
local function fld(t,f,key,pk,def,kind,mn,mx,after)
	add(key,def,function() return t[f] end,function(v)
		local nv=coerce(kind,v,t[f],mn,mx)
		t[f]=nv
		savePref(pk,nv)
		if after then after(nv) end
	end)
end
local function enum(t,f,key,pk,def,list)
	add(key,def,function() return t[f] end,function(v)
		for _,x in ipairs(list) do
			if x==v then
				t[f]=v
				savePref(pk,v)
				return
			end
		end
	end)
end
local function isCode(v)
	for _,lg in ipairs(LANGS) do if lg.code==v then return true end end
	return false
end

-- Settings tab
add("sfx",true,function() return S.sfx end,function(v) S.sfx=(v==true) savePref("sfx",S.sfx) end)
add("vfx",true,function() return S.vfx end,function(v) S.vfx=(v==true) savePref("vfx",S.vfx) end)
add("volume",80,function() return S.volume end,function(v)
	S.volume=coerce("i",v,S.volume,0,100)
	savePref("vol",S.volume)
end)
add("float",true,function() return floatOn end,function(v)
	setFloat(v==true)
	savePref("float",floatOn)
end)
add("loader",1,function() return loaderStyle end,function(v)
	loaderStyle=coerce("i",v,loaderStyle,1,#LSTYLES)
	savePref("loader",loaderStyle)
end)
add("lang","en",function() return lang end,function(v)
	if type(v)=="string" and isCode(v) and v~=lang then
		lang=v
		savePref("lang",v)
		applyLang(true)
	end
end)
add("theme",{i=1,h=190},function() return {i=themeIdx,h=tonumber(pref("hue",190)) or 190} end,function(v)
	if type(v)~="table" then return end
	local i=math.floor(tonumber(v.i) or 1)
	local h=tonumber(v.h) or 190
	savePref("hue",h)
	if THEMES[i] then
		themeIdx=i
		savePref("theme",i)
		setTheme(THEMES[i][2],THEMES[i][3])
	else
		themeIdx=0
		savePref("theme",0)
		local a1,a2=hueColors(h)
		setTheme(a1,a2)
	end
end)
add("rainbow",false,function() return S.rainbow end,function(v) S.setRainbow(v==true,true,true) end)
add("flyspeed",60,function() return speed end,function(v)
	local n=tonumber(v)
	if n and S.setSpeed then S.setSpeed(n) end
end)

-- Player tab
for _,k in ipairs({"speed","jump","grav"}) do
	local defs={speed=16,jump=50,grav=196.2}
	local dk={speed="defS",jump="defJ",grav="defG"}
	add("pl."..k,defs[k],function() return pl[k] end,function(v)
		local n=tonumber(v)
		if not n then return end
		if math.abs(n-pl[dk[k]])<0.6 then S.plReset(k) else S.setPl(k,n) end   -- the game's own value = reset
	end)
end
add("pl.on",true,function() return pl.on end,function(v) S.setPlOn(v==true,true) end)
add("pl.nc",false,function() return pl.nc end,function(v) S.setNoclip(v==true) end)

-- Combat tab
enum(cb,"part","cb.part","cbpart","Head",{"Head","Torso","Root","Feet","Random"})
enum(cb,"prio","cb.prio","cbprio","Cross",{"Cross","Near","Far"})
fld(cb,"wall","cb.wall","cbwall",true,"b")
fld(cb,"team","cb.team","cbteam",true,"b")
fld(cb,"auto","cb.auto","cbauto",true,"b")
fld(cb,"npc","cb.npc","cbnpc",false,"b",nil,nil,function(on) if on and S.cbTrackNpcs then S.cbTrackNpcs() end end)
fld(cb,"showFov","cb.show","cbshow",true,"b")
fld(cb,"drop","cb.drop","cbdrop",true,"b")
add("cb.fov",220,function() return cb.fov end,function(v)
	local n=tonumber(v)
	if n and S.setFov then S.setFov(n) end
end)
fld(cb,"h1","cb.h1","cbh1",351,"i",0,359)
fld(cb,"h2","cb.h2","cbh2",354,"i",0,359)
add("cb.ign",{},function()
	local a={}
	for id in pairs(cb.ign) do a[#a+1]=id end
	table.sort(a)
	return a
end,function(v)
	if type(v)~="table" then return end
	for id in pairs(cb.ign) do cb.ign[id]=nil end
	local ids={}
	for _,id in ipairs(v) do
		local n=tonumber(id)
		if n then
			cb.ign[n]=true
			ids[#ids+1]=tostring(n)
		end
	end
	savePref("cbign",table.concat(ids,","))
end)
fld(hb,"on","hb.on","hbon",false,"b")
fld(hb,"size","hb.size","hbsize",8,"i",2,40)
fld(hb,"tr","hb.tr","hbtr",70,"i",0,100)
enum(hb,"part","hb.part","hbpart","Root",{"Root","Head"})

-- Visual tab
fld(vz,"lines","vz.lines","vzlines",true,"b")
fld(vz,"box","vz.box","vzbox",true,"b")
fld(vz,"hp","vz.hp","vzhp",true,"b")
fld(vz,"name","vz.name","vzname",true,"b")
add("vz.hue",200,function() return vz.hue end,function(v)
	local n=tonumber(v)
	if n and S.setHue then S.setHue(n) end
end)
add("vz.on",false,function() return vz.on end,function(v) if S.setEsp then S.setEsp(v==true) end end)

-- Atmosphere tab
fld(at,"str","at.str","atstr",3,"i",1,8)
add("at.fb",false,function() return at.fb end,function(v) S.setFb(v==true) end)
add("at.nf",false,function() return at.nf end,function(v) S.setNf(v==true) end)

-- Misc tab: shift lock, crosshair, utilities
add("ms.slSize",58,function() return ms.slSize end,function(v)
	local n=tonumber(v)
	if n and S.setSlSize then S.setSlSize(n) end
end)
add("ms.pos",{x=-1,y=-1},function() return {x=ms.slX,y=ms.slY} end,function(v)
	if type(v)~="table" then return end
	ms.slX=tonumber(v.x) or -1
	ms.slY=tonumber(v.y) or -1
	savePref("mslx",ms.slX)
	savePref("msly",ms.slY)
	if S.slPosUI then S.slPosUI() end
end)
add("ms.slLock",false,function() return ms.slLock end,function(v) S.setSlLock(v==true) end)
add("ms.sl",false,function() return ms.sl end,function(v) S.setSlFeature(v==true) end)
fld(xh,"on","xh.on","xhon",false,"b")
fld(xh,"withSl","xh.sl","xhsl",true,"b")
fld(xh,"style","xh.style","xhstyle",1,"i",1,7)
fld(xh,"hue","xh.hue","xhhue",170,"i",0,359)
fld(xh,"rainbow","xh.rb","xhrb",false,"b")
fld(xh,"size","xh.size","xhsize",64,"i",16,200)
fld(xh,"thick","xh.thick","xhthick",2,"i",1,8)
fld(xh,"gap","xh.gap","xhgap",8,"i",0,60)
fld(xh,"op","xh.op","xhop",100,"i",20,100)
fld(xh,"spin","xh.spin","xhspin",0,"i",0,240)
fld(xh,"dot","xh.dot","xhdot",true,"b")
fld(xh,"outline","xh.out","xhout",true,"b")
fld(xh,"glow","xh.glow","xhglow",true,"b")
fld(xh,"react","xh.react","xhreact",true,"b")
fld(ms,"afk","ms.afk","msafk",true,"b")
add("ms.aex",false,function() return ms.aex end,function(v)
	ms.aex=(v==true)
	savePref("msaex",ms.aex)
	if ms.aex and S.aexQueue then S.aexQueue() end
end)
add("ms.asrc","",function() return ms.asrc end,function(v)
	ms.asrc=tostring(v)
	savePref("msasrc",ms.asrc)
end)
add("ms.af",false,function() return ms.af end,function(v) S.setAf(v==true) end)

-- Music player
add("mp",{vol=60,loop="all",shuffle=false},function()
	if S.mpGet then
		local v,l,s=S.mpGet()
		return {vol=v,loop=l,shuffle=s}
	end
	return {vol=60,loop="all",shuffle=false}
end,function(v)
	if type(v)=="table" and S.mpApply then S.mpApply(tonumber(v.vol),v.loop,v.shuffle==true) end
end)

local tw=S.tw
fld(tw,"mode","tw.mode","twmode",1,"i",1,5)
fld(tw,"speed","tw.speed","twspeed",150,"i",20,1000)
fld(tw,"pause","tw.pause","twpause",0,"i",0,50)
fld(tw,"camH","tw.cam","twcam",300,"i",60,1500)
fld(tw,"loop","tw.loop","twloop",false,"b")
fld(tw,"nc","tw.nc","twnc",true,"b")
end -- [registry]

local Core
do
local function snapshot()
	local d={}
	for _,e in ipairs(R) do d[e.key]=e.get() end
	return d
end
local function defaults()
	local d={}
	for _,e in ipairs(R) do d[e.key]=e.def end
	return d
end
local function apply(d)
	for _,e in ipairs(R) do
		local v=d[e.key]
		if v~=nil then pcall(e.set,v) end
	end
	S.runSync()   -- every tab refreshes its switches / sliders / chips
end
local function same(a,b)
	if type(a)~=type(b) then return false end
	if type(a)=="number" then return math.abs(a-b)<1e-6 end
	if type(a)~="table" then return a==b end
	for k,v in pairs(a) do
		if not same(v,b[k]) then return false end
	end
	for k in pairs(b) do
		if a[k]==nil then return false end
	end
	return true
end
local function countDiff(cur,ref)
	local n=0
	for _,e in ipairs(R) do
		local rv=ref[e.key]
		if rv~=nil and not same(cur[e.key],rv) then n=n+1 end
	end
	return n
end
Core={snapshot=snapshot,defaults=defaults,apply=apply,countDiff=countDiff}
end -- [Core]

------------------------------------------------ 2) share codes (url-safe base64 of the snapshot)
local Enc
do
local B64="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
local REV={}
for i=1,#B64 do REV[B64:sub(i,i)]=i-1 end
local function b64enc(s)
	local out={}
	for i=1,#s,3 do
		local a,b,c=s:byte(i,i+2)
		local n=a*65536+(b or 0)*256+(c or 0)
		local c1,c2,c3,c4=math.floor(n/262144)%64,math.floor(n/4096)%64,math.floor(n/64)%64,n%64
		out[#out+1]=B64:sub(c1+1,c1+1)..B64:sub(c2+1,c2+1)..(b and B64:sub(c3+1,c3+1) or "")..(c and B64:sub(c4+1,c4+1) or "")
	end
	return table.concat(out)
end
local function b64dec(s)
	local out={}
	local i=1
	while i<=#s do
		local c1,c2=REV[s:sub(i,i)],REV[s:sub(i+1,i+1)]
		local c3,c4=REV[s:sub(i+2,i+2)],REV[s:sub(i+3,i+3)]
		if not c1 or not c2 then return nil end
		local n=c1*262144+c2*4096+(c3 or 0)*64+(c4 or 0)
		out[#out+1]=string.char(math.floor(n/65536)%256)
		if c3 then out[#out+1]=string.char(math.floor(n/256)%256) end
		if c4 then out[#out+1]=string.char(n%256) end
		i=i+4
	end
	return table.concat(out)
end
local function exportCode(d)
	local ok,txt=pcall(function() return HttpService:JSONEncode({v=1,d=d}) end)
	if not ok then return nil end
	return "XYC1."..b64enc(txt)
end
local function importCode(code)
	code=tostring(code or ""):gsub("%s+","")
	if code:sub(1,5)~="XYC1." then return nil end
	local raw=b64dec(code:sub(6))
	if not raw then return nil end
	local ok,data=pcall(function() return HttpService:JSONDecode(raw) end)
	if ok and type(data)=="table" and type(data.d)=="table" then return data.d end
	return nil
end
Enc={export=exportCode,import=importCode}
end -- [Enc]

------------------------------------------------ 3) profile storage
local Persist
local store={autoload=nil,autosave=false,active=nil,profiles={}}
local H={persist=false,baseline=nil,undo=nil,undoT=0,busy=0,flashLed=0,checkA=0,lastWrite=0,n=0,dirtyN=0,dirtySince=nil,tok=0}

do
local PATH="XyclopXR/Configs.json"
local ALT="XyclopUltimate_configs.json"
local function readStore()
	for _,p in ipairs({PATH,ALT}) do
		local ok,txt=pcall(function()
			if isfile and readfile and isfile(p) then return readfile(p) end
		end)
		if ok and type(txt)=="string" and #txt>2 then
			local ok2,d=pcall(function() return HttpService:JSONDecode(txt) end)
			if ok2 and type(d)=="table" then
				store.autoload=(type(d.autoload)=="string") and d.autoload or nil
				store.autosave=(d.autosave==true)
				store.active=(type(d.active)=="string") and d.active or nil
				store.profiles=(type(d.profiles)=="table") and d.profiles or {}
				H.persist=true
				return true
			end
		end
	end
	return false
end
local saveTok=0
local function writeStore()
	saveTok=saveTok+1
	local my=saveTok
	task.delay(0.4,function()
		if my~=saveTok then return end
		local ok,txt=pcall(function() return HttpService:JSONEncode(store) end)
		if not ok then return end
		local wrote=false
		if writefile then
			for _,p in ipairs({PATH,ALT}) do
				if pcall(writefile,p,txt) then
					wrote=true
					break
				end
			end
		end
		H.persist=wrote
		H.lastWrite=os.clock()
	end)
end
Persist={read=readStore,write=writeStore,path=PATH}
end -- [Persist]

local Fmt
do
local function names()
	local list={}
	for n in pairs(store.profiles) do list[#list+1]=n end
	table.sort(list,function(a,b)
		local ta,tb=store.profiles[a].t or 0,store.profiles[b].t or 0
		if ta~=tb then return ta>tb end
		return a:lower()<b:lower()
	end)
	return list
end
local function cleanName(n)
	n=tostring(n or ""):gsub("^%s+",""):gsub("%s+$","")
	n=n:sub(1,22)
	if n=="" then
		local i=1
		while store.profiles["Config "..i] do i=i+1 end
		n="Config "..i
	end
	return n
end
local function ago(ts)
	local d=os.time()-(ts or 0)
	if d<60 then return "now" end
	if d<3600 then return math.floor(d/60).."m" end
	if d<86400 then return math.floor(d/3600).."h" end
	return math.floor(d/86400).."d"
end
local function keyCount(d)
	local n=0
	for _ in pairs(d or {}) do n=n+1 end
	return n
end
Fmt={names=names,cleanName=cleanName,ago=ago,keyCount=keyCount}
end -- [Fmt]

------------------------------------------------ 4) the page + shared UI pieces
local page=new("ScrollingFrame",{
	Position=UDim2.fromScale(7,0),Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,
	ScrollBarThickness=3,ScrollBarImageColor3=C.White,ScrollBarImageTransparency=0.6,
	CanvasSize=UDim2.new(0,0,0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y},pagesHolder)
pages[8]=page
new("UIListLayout",{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder,HorizontalAlignment=Enum.HorizontalAlignment.Center},page)
new("UIPadding",{PaddingTop=UDim.new(0,10),PaddingBottom=UDim.new(0,12)},page)
local CW=W-24

local UIK
do
local function eb(x)
	x=math.clamp(x,0,1)-1
	return 1+2.70158*x*x*x+1.70158*x*x
end
local function cap(parent,key,x,y)
	return bindText(label({Position=UDim2.fromOffset(x or 14,y or 9),Size=UDim2.fromOffset(200,14),Text="",TextSize=10,Font=Enum.Font.GothamBlack,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},parent),key)
end
-- button: kind = "primary" (theme gradient), "ghost", "danger"
local function mkBtn(parent,x,y,w,h,kind,key,fn,anchor)
	local b=new("TextButton",{AnchorPoint=anchor or Vector2.new(0,0),Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundColor3=C.White,BackgroundTransparency=0.92,Text="",AutoButtonColor=false,BorderSizePixel=0,ClipsDescendants=true},parent)
	corner(b,math.min(10,h/2))
	local s=stroke(b,C.White,1,0.86)
	local fill=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},b)
	corner(fill,math.min(10,h/2))
	local tcol=C.Text
	if kind=="primary" then
		fill.BackgroundTransparency=0.1
		tgrad(fill,0)
		tcol=C.Ink
	elseif kind=="danger" then
		fill.BackgroundColor3=DANGER
		fill.BackgroundTransparency=0.82
		s.Color=DANGER
		s.Transparency=0.5
		tcol=C.Text
	end
	local l=bindText(label({Size=UDim2.fromScale(1,1),Text="",TextSize=10,Font=Enum.Font.GothamBlack,TextColor3=tcol,ZIndex=2},b),key)
	b.InputBegan:Connect(function(i) if isPress(i) then ripple(b,i) end end)
	b.Activated:Connect(function()
		sfx("click",0.35,1.2)
		if fn then fn() end
	end)
	return {b=b,l=l,fill=fill,s=s,kind=kind,key=key}
end
-- a destructive button: first tap asks "SURE?", second tap (within 2.5s) does it
local function confirmable(btn,fn)
	local armed=0
	return function()
		if os.clock()<armed then
			armed=0
			btn.l.Text=tr(btn.key)
			fn()
		else
			armed=os.clock()+2.5
			btn.l.Text=tr("cfg_sure")
			sfx("ping",0.35,0.7)
			task.delay(2.6,function()
				if armed~=0 and os.clock()>=armed then
					armed=0
					btn.l.Text=tr(btn.key)
				end
			end)
		end
	end
end
local function inputBox(parent,x,y,w,h,placeholder,text)
	local tb=new("TextBox",{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundColor3=C.White,BackgroundTransparency=0.93,Text=text or "",PlaceholderText=placeholder,PlaceholderColor3=C.Muted,TextColor3=C.Text,Font=Enum.Font.GothamBold,TextSize=12,ClearTextOnFocus=false,TextXAlignment=Enum.TextXAlignment.Left,BorderSizePixel=0,ClipsDescendants=true},parent)
	corner(tb,10)
	new("UIPadding",{PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,10)},tb)
	local s=stroke(tb,C.White,1,0.88)
	tb.Focused:Connect(function() tween(s,0.2,{Transparency=0.3}) end)
	tb.FocusLost:Connect(function() tween(s,0.2,{Transparency=0.88}) end)
	return tb
end
-- soft full-screen pulse when a profile is loaded / reset
local flash=new("Frame",{Name="CfgFlash",Size=UDim2.fromScale(1,1),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=2,Active=false},gui)
local function screenPulse(col,a)
	flash.BackgroundColor3=col
	flash.BackgroundTransparency=a
	tween(flash,0.8,{BackgroundTransparency=1},Enum.EasingStyle.Quint)
end
UIK={eb=eb,cap=cap,mkBtn=mkBtn,confirmable=confirmable,inputBox=inputBox,pulse=screenPulse}
end -- [UIK]

local U={rows={}}
local act   -- forward declarations of the actions used by the UI
local rebuild

------------------------------------------------ 5) hero card: status, icon, SAVE / SAVE AS / RESET
do
local hero=card(page,150,nil,1)
hero.ClipsDescendants=true
-- aurora
local function blob(x,y,d,rot,dx,dy,dur)
	local h=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(d,d),BackgroundTransparency=1,BorderSizePixel=0},hero)
	for k=1,3 do
		local s=d*(1-(k-1)*0.28)
		local c=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(s,s),BackgroundColor3=C.White,BackgroundTransparency=0.93-(k-1)*0.02,BorderSizePixel=0},h)
		corner(c,999) tgrad(c,rot)
	end
	TS:Create(h,TweenInfo.new(dur,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Position=UDim2.fromOffset(x+dx,y+dy)}):Play()
end
blob(40,30,150,45,26,-12,6)
blob(290,120,150,225,-30,-14,7)
-- a band that sweeps over the card when something is loaded
U.sweep=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(-0.3,0,0.5,0),Size=UDim2.new(0.25,0,2,0),Rotation=18,BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=10},hero)
U.sweepG=new("UIGradient",{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(0.5,0),NumberSequenceKeypoint.new(1,1)})},U.sweep)

-- floppy icon with a ring of ticks that spins while saving / loading
local ico=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(50,50),Size=UDim2.fromOffset(4,4),BackgroundTransparency=1,BorderSizePixel=0},hero)
U.icoS=new("UIScale",{Scale=1},ico)
local function disc(d,z)
	local f=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(d,d),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=z},ico)
	corner(f,999)
	return f
end
U.halo=disc(86,1) tgrad(U.halo,45)
U.NT=24
U.tk=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=2},ico)
U.ticks={}
for k=1,U.NT do
	local pv=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),Rotation=(k-1)*360/U.NT,BackgroundTransparency=1,BorderSizePixel=0},U.tk)
	U.ticks[k]=new("Frame",{AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,0.5,-36),Size=UDim2.fromOffset(2,4),BackgroundColor3=C.White,BackgroundTransparency=0.5,BorderSizePixel=0},pv)
end
local body=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(40,40),BackgroundColor3=C.White,BorderSizePixel=0,ZIndex=3},ico)
corner(body,8)
tgrad(body,45)
local slot=new("Frame",{AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,-2,0,3),Size=UDim2.fromOffset(22,11),BackgroundColor3=C.White,BackgroundTransparency=0.15,BorderSizePixel=0,ZIndex=4},body)
corner(slot,3)
local slotBar=new("Frame",{Position=UDim2.new(0.62,0,0,2),Size=UDim2.fromOffset(4,7),BackgroundColor3=C.Ink,BackgroundTransparency=0.4,BorderSizePixel=0,ZIndex=5},slot)
corner(slotBar,1)
local lab=new("Frame",{AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,1,-3),Size=UDim2.fromOffset(28,17),BackgroundColor3=C.Ink,BackgroundTransparency=0.35,BorderSizePixel=0,ZIndex=4},body)
corner(lab,3)
-- check mark that pops after a save
U.check={}
for _,d in ipairs({{-4,3,45,6},{3,0,-45,12}}) do
	local f=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,d[1],0.5,d[2]),Size=UDim2.fromOffset(0,3),Rotation=d[3],BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=7},ico)
	corner(f,2)
	U.check[#U.check+1]={f=f,len=d[4]}
end
-- status LED
U.led=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,22,0.5,-22),Size=UDim2.fromOffset(10,10),BackgroundColor3=C.Muted,BorderSizePixel=0,ZIndex=8},ico)
corner(U.led,999)
stroke(U.led,C.Ink,2,0)
U.ledH=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,22,0.5,-22),Size=UDim2.fromOffset(16,16),BackgroundColor3=C.Muted,BackgroundTransparency=0.7,BorderSizePixel=0,ZIndex=7},ico)
corner(U.ledH,999)
U.ico=ico

-- text
UIK.cap(hero,"cfg_cap",98,12)
U.name=label({Position=UDim2.fromOffset(98,26),Size=UDim2.fromOffset(150,24),Text="",TextSize=18,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Left},hero)
tgrad(U.name,0)
U.status=label({Position=UDim2.fromOffset(98,52),Size=UDim2.fromOffset(160,14),Text="",TextSize=11,Font=Enum.Font.GothamBold,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},hero)
U.meta=label({Position=UDim2.fromOffset(98,68),Size=UDim2.fromOffset(200,14),Text="",TextSize=10,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},hero)
-- UNDO pill (shows for a few seconds after a load / reset / import)
U.undo=UIK.mkBtn(hero,CW-12,10,64,20,"primary","cfg_undo",function() act.undo() end,Vector2.new(1,0))
U.undo.b.Visible=false

-- buttons
U.bSave=UIK.mkBtn(hero,14,106,90,30,"primary","cfg_save",function() act.saveActive() end)
U.bSaveAs=UIK.mkBtn(hero,113,106,90,30,"ghost","cfg_saveas",function() act.saveAs() end)
U.bReset=UIK.mkBtn(hero,212,106,90,30,"danger","cfg_reset",nil)
local doReset=UIK.confirmable(U.bReset,function() act.reset() end)
U.bReset.b.Activated:Connect(doReset)
end

------------------------------------------------ 6) new profile (name box + CREATE)
do
local c=card(page,78,nil,2)
UIK.cap(c,"cfg_new")
U.nameBox=UIK.inputBox(c,14,30,196,34,tr("cfg_name"),"")
onLang(function() U.nameBox.PlaceholderText=tr("cfg_name") end)
UIK.mkBtn(c,CW-14,30,86,34,"primary","cfg_create",function() act.create(U.nameBox.Text) end,Vector2.new(1,0))
end

------------------------------------------------ 7) profile list
do
local c=card(page,262,nil,3)
U.listCap=UIK.cap(c,"cfg_profiles")
U.count=label({AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-14,0,9),Size=UDim2.fromOffset(80,14),Text="",TextSize=10,Font=Enum.Font.GothamBold,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Right},c)
U.list=new("ScrollingFrame",{Position=UDim2.fromOffset(8,30),Size=UDim2.fromOffset(CW-16,224),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=2,ScrollBarImageColor3=C.White,ScrollBarImageTransparency=0.6,CanvasSize=UDim2.new(0,0,0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y},c)
new("UIListLayout",{Padding=UDim.new(0,5),SortOrder=Enum.SortOrder.LayoutOrder},U.list)
U.empty=bindText(label({AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.55),Size=UDim2.new(1,-30,0,40),Text="",TextSize=11,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextWrapped=true,TextTruncate=Enum.TextTruncate.None,Visible=false},c),"cfg_empty")
end

------------------------------------------------ 8) automation
do
local c=card(page,92,nil,4)
UIK.cap(c,"cfg_autocap")
bindText(label({Position=UDim2.fromOffset(16,30),Size=UDim2.fromOffset(150,14),Text="",TextSize=12,TextColor3=C.Text,TextXAlignment=Enum.TextXAlignment.Left},c),"cfg_autoload")
U.autoName=label({AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-16,0,29),Size=UDim2.fromOffset(120,16),Text="",TextSize=12,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Right},c)
tgrad(U.autoName,0)
local sw
sw=S.mkRow(c,66,"cfg_autosave",store.autosave,function()
	store.autosave=not store.autosave
	sw.set(store.autosave)
	Persist.write()
	sfx("switch",0.6,store.autosave and 1.25 or 0.8)
end)
U.autoSw=sw
end

------------------------------------------------ 9) share codes
do
local c=card(page,142,nil,5)
UIK.cap(c,"cfg_share")
U.code=UIK.inputBox(c,14,30,CW-28,32,tr("cfg_code"),"")
onLang(function() U.code.PlaceholderText=tr("cfg_code") end)
UIK.mkBtn(c,14,70,90,30,"primary","cfg_export",function() act.export() end)
UIK.mkBtn(c,113,70,90,30,"ghost","cfg_import",function() act.import(U.code.Text) end)
UIK.mkBtn(c,212,70,90,30,"ghost","cfg_clear",function() U.code.Text="" end)
U.shareMsg=label({Position=UDim2.fromOffset(16,108),Size=UDim2.new(1,-32,0,26),Text="",TextSize=10,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,TextTruncate=Enum.TextTruncate.None},c)
end

------------------------------------------------ 10) tools + storage info
do
local c=card(page,128,nil,6)
UIK.cap(c,"cfg_tools")
UIK.mkBtn(c,14,28,142,30,"ghost","cfg_reload",function() act.reloadFile() end)
local bDel=UIK.mkBtn(c,CW-14,28,142,30,"danger","cfg_delall",nil,Vector2.new(1,0))
bDel.b.Activated:Connect(UIK.confirmable(bDel,function() act.deleteAll() end))
U.info1=label({Position=UDim2.fromOffset(16,68),Size=UDim2.new(1,-32,0,14),Text="",TextSize=10,Font=Enum.Font.Code,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},c)
U.info2=label({Position=UDim2.fromOffset(16,84),Size=UDim2.new(1,-32,0,14),Text="",TextSize=10,Font=Enum.Font.Code,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},c)
U.info3=label({Position=UDim2.fromOffset(16,100),Size=UDim2.new(1,-32,0,14),Text="",TextSize=10,Font=Enum.Font.Code,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},c)
end

------------------------------------------------ 11) actions
local function fxSave()
	H.busy=1
	H.checkA=1
	H.flashLed=1
	U.icoS.Scale=1.25
	tween(U.icoS,0.5,{Scale=1},Enum.EasingStyle.Back)
	shockwave(U.ico,UDim2.fromScale(0.5,0.5),46,170,2.5,0.8,0,{a1=P1},0.1)
	shockwave(U.ico,UDim2.fromScale(0.5,0.5),40,120,1.5,0.6,0.12,nil,0.3)
	burst(U.ico,UDim2.fromScale(0.5,0.5),16,{a1=P1,a2=T.A1},62)
	sfx("ping",0.4,1.0)
	task.delay(0.08,function() sfx("ping",0.38,1.5) end)
	task.delay(0.16,function() sfx("ping",0.4,2.0) end)
end
local function fxLoad()
	H.busy=1
	H.flashLed=1
	U.sweep.Position=UDim2.new(-0.3,0,0.5,0)
	U.sweep.BackgroundTransparency=0.85
	tween(U.sweep,0.9,{Position=UDim2.new(1.3,0,0.5,0)},Enum.EasingStyle.Quint)
	shockwave(U.ico,UDim2.fromScale(0.5,0.5),46,190,2.5,0.9,0,nil,0.1)
	burst(U.ico,UDim2.fromScale(0.5,0.5),18,{a1=T.A1,a2=T.A2},70)
	UIK.pulse(T.A1:Lerp(C.White,0.6),0.7)
	sfx("whoosh",0.35,1.6)
	task.delay(0.1,function() sfx("ping",0.4,1.26) end)
	task.delay(0.2,function() sfx("ping",0.4,1.5) end)
end
local function say(msg)
	toast(msg)
end

act={}
function act.saveProfile(name)
	name=Fmt.cleanName(name)
	local d=Core.snapshot()
	store.profiles[name]={t=os.time(),d=d}
	store.active=name
	H.baseline=d
	Persist.write()
	fxSave()
	rebuild(name)
	return name
end
function act.saveActive()
	if store.active and store.profiles[store.active] then
		say(tr("cfg_savedt").."  "..act.saveProfile(store.active))
	else
		say(tr("cfg_savedt").."  "..act.saveProfile(U.nameBox.Text))
		U.nameBox.Text=""
	end
end
function act.saveAs()
	say(tr("cfg_savedt").."  "..act.saveProfile(U.nameBox.Text))
	U.nameBox.Text=""
end
function act.create(name)
	say(tr("cfg_savedt").."  "..act.saveProfile(name))
	U.nameBox.Text=""
end
function act.load(name)
	local p=store.profiles[name]
	if not p then return end
	H.undo=Core.snapshot()
	H.undoT=os.clock()+12
	Core.apply(p.d)
	store.active=name
	task.delay(0.15,function() H.baseline=Core.snapshot() end)
	H.baseline=Core.snapshot()
	Persist.write()
	fxLoad()
	rebuild(name)
	say(tr("cfg_loaded").."  "..name)
end
function act.overwrite(name)
	if not store.profiles[name] then return end
	act.saveProfile(name)
	say(tr("cfg_savedt").."  "..name)
end
function act.delete(name)
	store.profiles[name]=nil
	if store.active==name then store.active=nil end
	if store.autoload==name then store.autoload=nil end
	Persist.write()
	sfx("land",0.4,1.2)
	rebuild()
	say(tr("cfg_deleted").."  "..name)
end
function act.setAuto(name)
	store.autoload=(store.autoload==name) and nil or name
	Persist.write()
	sfx("switch",0.5,store.autoload and 1.25 or 0.8)
	rebuild()
end
function act.undo()
	if not H.undo then return end
	local d=H.undo
	H.undo=nil
	Core.apply(d)
	task.delay(0.15,function() H.baseline=Core.snapshot() end)
	fxLoad()
	say(tr("cfg_undo"))
end
function act.reset()
	H.undo=Core.snapshot()
	H.undoT=os.clock()+12
	Core.apply(Core.defaults())
	task.delay(0.15,function() H.baseline=Core.snapshot() end)
	fxLoad()
	say(tr("cfg_reset"))
end
function act.export()
	local code=Enc.export(Core.snapshot())
	if not code then return end
	U.code.Text=code
	local fn=setclipboard or toclipboard
	if fn then
		pcall(fn,code)
		U.shareMsg.Text=tr("cfg_copied").."  ("..#code..")"
		sfx("ping",0.4,1.5)
	else
		U.shareMsg.Text=tr("cfg_nocb")
	end
	shockwave(U.ico,UDim2.fromScale(0.5,0.5),46,140,2,0.6,0,nil,0.2)
end
function act.import(code)
	local d=Enc.import(code)
	if not d then
		U.shareMsg.Text=tr("cfg_bad")
		sfx("ping",0.4,0.6)
		return
	end
	H.undo=Core.snapshot()
	H.undoT=os.clock()+12
	Core.apply(d)
	U.shareMsg.Text=tr("cfg_imported").."  ("..Fmt.keyCount(d)..")"
	fxLoad()
end
function act.reloadFile()
	Persist.read()
	rebuild()
	sfx("ping",0.35,1.3)
end
function act.deleteAll()
	store.profiles={}
	store.active=nil
	store.autoload=nil
	Persist.write()
	sfx("land",0.5,0.8)
	rebuild()
end

------------------------------------------------ 12) the list of profiles
function rebuild(popName)
	for _,r in ipairs(U.rows) do r.f:Destroy() end
	U.rows={}
	local list=Fmt.names()
	for i,name in ipairs(list) do
		local p=store.profiles[name]
		local f=new("Frame",{LayoutOrder=i,Size=UDim2.new(1,-6,0,44),BackgroundColor3=C.White,BackgroundTransparency=0.94,BorderSizePixel=0,ClipsDescendants=true},U.list)
		corner(f,12)
		local fs=stroke(f,C.White,1,0.9)
		local sc=new("UIScale",{Scale=(name==popName) and 0.9 or 1},f)
		local glow=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},f)
		corner(glow,12)
		tgrad(glow,0)
		local accent=new("Frame",{Position=UDim2.fromOffset(0,8),Size=UDim2.fromOffset(3,28),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},f)
		corner(accent,2)
		tgrad(accent,90)
		local nm=label({Position=UDim2.fromOffset(12,6),Size=UDim2.new(1,-190,0,16),Text=name,TextSize=12,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=2},f)
		local meta=label({Position=UDim2.fromOffset(12,24),Size=UDim2.new(1,-190,0,12),Text=Fmt.ago(p.t).."  ·  "..Fmt.keyCount(p.d).." keys",TextSize=9,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=2},f)
		-- buttons from the right: DEL, SAVE, AUTO, LOAD
		local bDel=UIK.mkBtn(f,-8,22,24,22,"danger","cfg_x",nil,Vector2.new(1,0.5))
		bDel.b.Position=UDim2.new(1,-8,0.5,0)
		bDel.b.ZIndex=3
		bDel.b.Activated:Connect(UIK.confirmable(bDel,function() act.delete(name) end))
		local bSave=UIK.mkBtn(f,0,0,38,22,"ghost","cfg_overwrite",function() act.overwrite(name) end,Vector2.new(1,0.5))
		bSave.b.Position=UDim2.new(1,-38,0.5,0)
		local bAuto=UIK.mkBtn(f,0,0,42,22,"ghost","cfg_auto",function() act.setAuto(name) end,Vector2.new(1,0.5))
		bAuto.b.Position=UDim2.new(1,-82,0.5,0)
		local bLoad=UIK.mkBtn(f,0,0,46,22,"primary","cfg_load",function() act.load(name) end,Vector2.new(1,0.5))
		bLoad.b.Position=UDim2.new(1,-130,0.5,0)
		for _,bt in ipairs({bSave,bAuto,bLoad,bDel}) do bt.b.ZIndex=3 bt.l.ZIndex=4 end
		U.rows[#U.rows+1]={f=f,name=name,glow=glow,accent=accent,fs=fs,sc=sc,bAuto=bAuto,pop=(name==popName) and 1 or 0}
	end
	U.empty.Visible=(#list==0)
	H.n=#list
	U.count.Text=#list.." "..tr("cfg_n")
end

------------------------------------------------ 13) per-frame animation + status
local acc=0
local function status()
	local a=store.active and store.profiles[store.active]
	if a then
		if H.dirtyN==0 then return tr("cfg_saved"),P1,false end
		return H.dirtyN.." "..tr("cfg_changes"),P2,true
	end
	return tr("cfg_none"),C.Muted,false
end

connect(RunService.RenderStepped,function(dt)
	-- housekeeping that must run even when the tab is closed
	acc=acc+dt
	if acc>=0.5 then
		acc=0
		if H.baseline then
			H.dirtyN=Core.countDiff(Core.snapshot(),H.baseline)
			if H.dirtyN>0 then
				H.dirtySince=H.dirtySince or os.clock()
				-- auto-save: write the active profile once the changes have been stable for a moment
				if store.autosave and store.active and store.profiles[store.active] and os.clock()-H.dirtySince>1.5 then
					H.dirtySince=nil
					act.saveProfile(store.active)
				end
			else
				H.dirtySince=nil
			end
		end
	end
	if not (activeTab==8 and uiVisible and not minimized) then return end
	local t=os.clock()
	local txt,col,dirty=status()
	H.busy=math.max(0,H.busy-dt*1.4)
	H.checkA=math.max(0,H.checkA-dt*0.8)
	H.flashLed=math.max(0,H.flashLed-dt*2)

	-- header texts
	U.name.Text=store.active or "—"
	U.status.Text=txt
	U.status.TextColor3=col
	local an=store.autoload
	U.meta.Text=H.n.." "..tr("cfg_n").."  ·  "..tr("cfg_autosave"):lower().." "..(store.autosave and "ON" or "OFF")
	U.autoName.Text=an or tr("cfg_off")
	-- LED + halo: green when saved, amber and pulsing when there are unsaved changes
	local pulse=0.5+0.5*math.sin(t*(dirty and 7 or 2.5))
	local ledCol=col:Lerp(C.White,H.flashLed*0.8)
	U.led.BackgroundColor3=ledCol
	U.ledH.BackgroundColor3=ledCol
	local ls=14+6*pulse+8*H.flashLed
	U.ledH.Size=UDim2.fromOffset(ls,ls)
	U.ledH.BackgroundTransparency=0.55+0.3*(1-pulse)
	-- ring of ticks: spins up while busy, comet runs around it
	U.tk.Rotation=(t*(14+240*H.busy))%360
	local head=((t*0.6)%1)*U.NT
	for k=1,U.NT do
		local dd=math.abs(k-head)
		dd=math.min(dd,U.NT-dd)
		local boost=math.max(0,1-dd/5)
		local tkf=U.ticks[k]
		tkf.Size=UDim2.fromOffset(2,4+5*boost+3*H.busy)
		tkf.BackgroundColor3=T.A1:Lerp(T.A2,(k-1)/U.NT):Lerp(C.White,boost*0.7)
		tkf.BackgroundTransparency=0.5-0.5*boost
	end
	local hs=86+6*math.sin(t*2)+14*H.busy
	U.halo.Size=UDim2.fromOffset(hs,hs)
	U.halo.BackgroundTransparency=1-(0.2+0.08*H.busy)
	-- check mark draws itself after a save
	local ca=UIK.eb(math.clamp(1-H.checkA*1.0,0,1))
	for i,c in ipairs(U.check) do
		local k=math.clamp((1-H.checkA)*2-(i-1)*0.6,0,1)
		c.f.Size=UDim2.fromOffset(c.len*k,3)
		c.f.BackgroundTransparency=(H.checkA>0.02) and 0 or 1
	end
	-- UNDO pill
	local showUndo=H.undo~=nil and os.clock()<H.undoT
	if H.undo and not showUndo then H.undo=nil end
	U.undo.b.Visible=showUndo
	-- rows: active glows, the auto-load one is marked, new / loaded rows pop in
	for _,r in ipairs(U.rows) do
		local isAct=(r.name==store.active)
		r.glow.BackgroundTransparency=1-(isAct and (0.12+0.04*math.sin(t*3)) or 0)
		r.accent.BackgroundTransparency=isAct and 0 or 1
		r.fs.Transparency=isAct and 0.35 or 0.9
		local isAuto=(r.name==store.autoload)
		r.bAuto.fill.BackgroundTransparency=isAuto and 0.1 or 1
		r.bAuto.l.TextColor3=isAuto and C.Ink or C.Text
		if r.pop>0 then
			r.pop=math.max(0,r.pop-dt*3)
			r.sc.Scale=1-0.1*r.pop
		end
	end
	-- storage info
	U.info1.Text=tr("cfg_store")..":  "..(H.persist and Persist.path or tr("cfg_mem"))
	U.info2.Text="entries:  "..#R.."   profiles:  "..H.n
	U.info3.Text="share code:  XYC1  ·  "..tr("cfg_savedt"):lower().." "..((H.lastWrite>0) and (math.floor(os.clock()-H.lastWrite).."s") or "–")
end)

-- widgets that already have their own refresh hook
S.addSync(function()
	for _,k in ipairs({"speed","jump","grav"}) do S.plUI(k,pl[k]) end
	S.plOnUI(pl.on)
	S.ncUI(pl.nc)
	if S.hueUI then S.hueUI(vz.hue) end
	if S.espUI then S.espUI(vz.on) end
	if S.fbUI then S.fbUI(at.fb) end
	if S.nfUI then S.nfUI(at.nf) end
	if S.slFeatureUI then S.slFeatureUI(ms.sl) end
	if S.slPinUI then S.slPinUI(ms.slLock) end
	if S.slSizeUI then S.slSizeUI(ms.slSize) end
	if S.afUI then S.afUI(ms.af) end
end)
S.cfg={snapshot=Core.snapshot,apply=Core.apply,defaults=Core.defaults}

------------------------------------------------ 14) startup: read the file, auto-load the chosen profile
Persist.read()
rebuild()
task.defer(function()
	if store.autoload and store.profiles[store.autoload] then
		-- the rest of the script is built by now: apply quietly
		Core.apply(store.profiles[store.autoload].d)
		store.active=store.autoload
	end
	task.delay(0.4,function()
		H.baseline=Core.snapshot()
		rebuild()
	end)
end)
end -- [E:S:config]


-------------------------------------------------- SCRIPT HUB TAB  (search ScriptBlox.com)
-- Browse-only: this searches ScriptBlox's public listing and shows each result's title, game,
-- badges and stats, with a COPY LINK button that copies the ScriptBlox page address to the
-- clipboard. It never downloads or runs a script's code — third-party "hub" scripts are a common
-- way cheat tools get laced with malware (account stealers, backdoors), so Xyclop Ultimate only
-- ever shows you where to look, never executes anything on your behalf.
-- (block-scoped: registers pages[9])
do -- [S:scripthub]
local HttpService=game:GetService("HttpService")
local ACC1,ACC2=Color3.fromRGB(90,200,255),Color3.fromRGB(150,110,255)
local VERC=Color3.fromRGB(80,220,150)
local KEYC=Color3.fromRGB(255,180,70)

------------------------------------------------ fetch + defensive JSON parsing
local Net={busy=false,page=1,pages=1,query="",results={},err=nil,tok=0}
-- find the first array of script-like tables anywhere in a decoded JSON tree (schema-agnostic)
local function findScripts(node,depth)
	if type(node)~="table" or (depth or 0)>6 then return nil end
	if type(node[1])=="table" and (node[1].title or node[1].name) and (node[1].slug or node[1]._id or node[1].game) then
		return node
	end
	for _,v in pairs(node) do
		if type(v)=="table" then
			local r=findScripts(v,(depth or 0)+1)
			if r then return r end
		end
	end
	return nil
end
local function findField(node,key,depth)
	if type(node)~="table" or (depth or 0)>6 then return nil end
	if node[key]~=nil then return node[key] end
	for _,v in pairs(node) do
		if type(v)=="table" then
			local r=findField(v,key,(depth or 0)+1)
			if r~=nil then return r end
		end
	end
	return nil
end
local function field(e,...)
	for _,k in ipairs({...}) do
		if e[k]~=nil and e[k]~="" then return e[k] end
	end
	return nil
end
local function parseEntry(e)
	local game=e.game or {}
	local owner=e.owner or e.user or {}
	local slug=field(e,"slug","_id","id")
	return {
		title=tostring(field(e,"title","name") or "Untitled"),
		game=tostring(field(game,"name","title") or field(e,"gameName") or "Unknown game"),
		verified=(e.verified==true or e.isVerified==true),
		key=(e.key==true or e.isKeySystem==true or e.keySystem==true),
		views=tonumber(field(e,"views","viewCount")) or 0,
		likes=tonumber(field(e,"likeCount","likes")) or 0,
		dislikes=tonumber(field(e,"dislikeCount","dislikes")) or 0,
		uploader=field(owner,"username","name"),
		slug=slug and tostring(slug) or nil,
		url=slug and ("https://scriptblox.com/script/"..tostring(slug)) or "https://scriptblox.com/",
	}
end
local function runSearch(q,pageN,tok)
	local url="https://scriptblox.com/api/script/search?q="..HttpService:UrlEncode(q).."&page="..tostring(pageN)
	local body=S.http(url)
	if tok~=Net.tok then return end
	if not body then
		Net.busy=false
		Net.err="http"
		if S.shUI then S.shUI() end
		return
	end
	local ok,data=pcall(function() return HttpService:JSONDecode(body) end)
	local list=ok and findScripts(data) or nil
	Net.busy=false
	if not list then
		Net.err="parse"
		Net.results={}
	else
		Net.err=nil
		local out={}
		for _,e in ipairs(list) do
			if type(e)=="table" then
				local okE,parsed=pcall(parseEntry,e)
				if okE then out[#out+1]=parsed end
			end
		end
		Net.results=out
		local tp=ok and findField(data,"totalPages")
		Net.pages=math.max(pageN,math.floor(tonumber(tp) or pageN))
	end
	if S.shUI then S.shUI() end
end
function Net.search(q,pageN)
	q=tostring(q or ""):gsub("^%s+",""):gsub("%s+$","")
	if q=="" then return end
	Net.tok=Net.tok+1
	local tok=Net.tok
	Net.query=q
	Net.page=pageN or 1
	Net.busy=true
	Net.err=nil
	if S.shUI then S.shUI() end
	task.spawn(function() runSearch(q,Net.page,tok) end)
end

------------------------------------------------ the page
local page=new("ScrollingFrame",{
	Position=UDim2.fromScale(8,0),Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,
	ScrollBarThickness=3,ScrollBarImageColor3=C.White,ScrollBarImageTransparency=0.6,
	CanvasSize=UDim2.new(0,0,0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y},pagesHolder)
pages[9]=page
new("UIListLayout",{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder,HorizontalAlignment=Enum.HorizontalAlignment.Center},page)
new("UIPadding",{PaddingTop=UDim.new(0,10),PaddingBottom=UDim.new(0,12)},page)
local CW=W-24
local U={rows={},filterVer=false}

------------------------------------------------ 1) hero: search box + animated radar icon
do -- [1:hero]
local hero=card(page,142,nil,1)
hero.ClipsDescendants=true
local function blob(x,y,d,rot,dx,dy,dur)
	local h=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(d,d),BackgroundTransparency=1,BorderSizePixel=0},hero)
	for k=1,3 do
		local s=d*(1-(k-1)*0.28)
		local c=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(s,s),BackgroundColor3=(k%2==0) and ACC1 or ACC2,BackgroundTransparency=0.9-(k-1)*0.02,BorderSizePixel=0},h)
		corner(c,999)
	end
	TS:Create(h,TweenInfo.new(dur,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Position=UDim2.fromOffset(x+dx,y+dy)}):Play()
end
blob(36,26,150,45,24,-10,6)
blob(300,116,150,225,-28,-12,7)

-- radar / magnifier icon
local ico=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(46,42),Size=UDim2.fromOffset(4,4),BackgroundTransparency=1,BorderSizePixel=0},hero)
local halo=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(70,70),BackgroundColor3=ACC1,BackgroundTransparency=0.82,BorderSizePixel=0},ico)
corner(halo,999)
local NT,sweep=28,new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),BackgroundTransparency=1,BorderSizePixel=0},ico)
local ticks={}
for k=1,NT do
	local pv=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),Rotation=(k-1)*360/NT,BackgroundTransparency=1,BorderSizePixel=0},sweep)
	ticks[k]=new("Frame",{AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,0.5,-24),Size=UDim2.fromOffset(2,3),BackgroundColor3=ACC1,BackgroundTransparency=0.5,BorderSizePixel=0},pv)
end
local glassRot=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),Rotation=-45,BackgroundTransparency=1,BorderSizePixel=0},ico)
local ring=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-4),Size=UDim2.fromOffset(28,28),BackgroundColor3=C.White,BackgroundTransparency=0.08,BorderSizePixel=0},glassRot)
corner(ring,999)
local ringS=stroke(ring,ACC1,3,0)
local handle=new("Frame",{AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0.5,10),Size=UDim2.fromOffset(5,16),BackgroundColor3=ACC1,BorderSizePixel=0},glassRot)
corner(handle,2)

local ttl=label({Position=UDim2.fromOffset(94,14),Size=UDim2.fromOffset(180,22),Text="",TextSize=18,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Left},hero)
local ttlG=new("UIGradient",{Color=ColorSequence.new(ACC1,ACC2)},ttl)
bindText(ttl,"sh_title")
bindText(label({Position=UDim2.fromOffset(94,38),Size=UDim2.fromOffset(200,14),Text="",TextSize=10,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},hero),"sh_sub")

U.box=new("TextBox",{Position=UDim2.fromOffset(14,66),Size=UDim2.fromOffset(CW-28-72,34),BackgroundColor3=C.White,BackgroundTransparency=0.92,Text="",PlaceholderText=tr("sh_ph"),PlaceholderColor3=C.Muted,TextColor3=C.White,Font=Enum.Font.GothamBold,TextSize=13,ClearTextOnFocus=false,TextXAlignment=Enum.TextXAlignment.Left,BorderSizePixel=0,ClipsDescendants=true},hero)
corner(U.box,12)
new("UIPadding",{PaddingLeft=UDim.new(0,12),PaddingRight=UDim.new(0,12)},U.box)
local boxS=stroke(U.box,C.White,1,0.86)
U.box.Focused:Connect(function() tween(boxS,0.2,{Transparency=0.3}) end)
U.box.FocusLost:Connect(function(enter)
	tween(boxS,0.2,{Transparency=0.86})
	if enter then Net.search(U.box.Text,1) end
end)
onLang(function() U.box.PlaceholderText=tr("sh_ph") end)

local sBtn=new("TextButton",{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-14,0,66),Size=UDim2.fromOffset(58,34),BackgroundColor3=C.White,Text="",AutoButtonColor=false,BorderSizePixel=0,ClipsDescendants=true},hero)
corner(sBtn,12)
local sFill=new("UIGradient",{Color=ColorSequence.new(ACC1,ACC2)},sBtn)
label({Size=UDim2.fromScale(1,1),Text="🔍",TextSize=16,ZIndex=2},sBtn)
sBtn.InputBegan:Connect(function(i) if isPress(i) then ripple(sBtn,i) end end)
sBtn.Activated:Connect(function()
	sfx("click",0.4,1.2)
	Net.search(U.box.Text,1)
end)
U.ver=new("TextButton",{Position=UDim2.fromOffset(14,110),Size=UDim2.fromOffset(100,22),BackgroundColor3=C.White,BackgroundTransparency=0.92,Text="",AutoButtonColor=false,BorderSizePixel=0,ClipsDescendants=true},hero)
corner(U.ver,11)
local verFill=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=VERC,BackgroundTransparency=1,BorderSizePixel=0},U.ver)
corner(verFill,11)
local verLbl=bindText(label({Size=UDim2.fromScale(1,1),Text="",TextSize=10,Font=Enum.Font.GothamBlack,TextColor3=C.Text,ZIndex=2},U.ver),"sh_veronly")
U.ver.InputBegan:Connect(function(i) if isPress(i) then ripple(U.ver,i) end end)
U.ver.Activated:Connect(function()
	U.filterVer=not U.filterVer
	sfx("switch",0.5,U.filterVer and 1.25 or 0.8)
	if S.shUI then S.shUI() end
end)
U.noteSafe=bindText(label({AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-14,0,110),Size=UDim2.fromOffset(170,22),Text="",TextSize=8,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Right,TextYAlignment=Enum.TextYAlignment.Top,TextTruncate=Enum.TextTruncate.None},hero),"sh_safe")

connect(RunService.RenderStepped,function(dt)
	if not (activeTab==9 and uiVisible and not minimized) then return end
	local t=os.clock()
	sweep.Rotation=(t*(Net.busy and 160 or 24))%360
	glassRot.Rotation=-45+(Net.busy and math.sin(t*6)*10 or 0)
	local hs=70+6*math.sin(t*2)+(Net.busy and 6*math.sin(t*10) or 0)
	halo.Size=UDim2.fromOffset(hs,hs)
	local head=((t*(Net.busy and 1.4 or 0.3))%1)*NT
	for k=1,NT do
		local dd=math.abs(k-head) dd=math.min(dd,NT-dd)
		local boost=math.max(0,1-dd/5)
		ticks[k].BackgroundTransparency=0.5-0.5*boost
		ticks[k].Size=UDim2.fromOffset(2,3+4*boost)
	end
	ttlG.Rotation=(math.sin(t*0.8)*20)
	verFill.BackgroundTransparency=U.filterVer and 0.1 or 1
	verLbl.TextColor3=U.filterVer and C.Ink or C.Text
end)
end -- [1:hero]

------------------------------------------------ 2) results
do -- [2:results]
U.status=label({AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,0),Size=UDim2.new(1,0,0,22),Text="",TextSize=11,Font=Enum.Font.GothamBold,TextColor3=C.Muted,LayoutOrder=1},page)
U.listHolder=new("Frame",{Size=UDim2.fromOffset(CW,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,BorderSizePixel=0,LayoutOrder=2},page)
new("UIListLayout",{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder},U.listHolder)

local function badge(parent,x,txt,col)
	local p=new("Frame",{Position=UDim2.fromOffset(x,8),Size=UDim2.fromOffset(0,16),AutomaticSize=Enum.AutomaticSize.X,BackgroundColor3=col,BackgroundTransparency=0.82,BorderSizePixel=0},parent)
	corner(p,8)
	local s=stroke(p,col,1,0.4)
	local l=label({Position=UDim2.fromOffset(7,0),Size=UDim2.fromOffset(0,16),AutomaticSize=Enum.AutomaticSize.X,Text=txt,TextSize=9,Font=Enum.Font.GothamBlack,TextColor3=col},p)
	new("UIPadding",{PaddingRight=UDim.new(0,7)},l)
	return p
end
local function statIcon(parent,x,emoji,txt)
	label({Position=UDim2.fromOffset(x,0),Size=UDim2.fromOffset(16,16),Text=emoji,TextSize=11,TextTruncate=Enum.TextTruncate.None},parent)
	return label({Position=UDim2.fromOffset(x+16,0),Size=UDim2.fromOffset(60,16),Text=txt,TextSize=10,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},parent)
end
local function fmtNum(n)
	n=math.floor(n+0.5)
	if n>=1000000 then return string.format("%.1fM",n/1000000) end
	if n>=1000 then return string.format("%.1fK",n/1000) end
	return tostring(n)
end

local function buildRow(idx,r)
	local f=new("Frame",{LayoutOrder=idx,Size=UDim2.fromOffset(CW,78),BackgroundColor3=C.White,BackgroundTransparency=0.95,BorderSizePixel=0,ClipsDescendants=true},U.listHolder)
	corner(f,14)
	local fs=stroke(f,C.White,1,0.88)
	local sc=new("UIScale",{Scale=0.9},f)
	local accent=new("Frame",{Position=UDim2.fromOffset(0,10),Size=UDim2.fromOffset(3,58),BackgroundColor3=C.White,BorderSizePixel=0},f)
	corner(accent,2)
	new("UIGradient",{Color=ColorSequence.new(ACC1,ACC2),Rotation=90},accent)
	local title=label({Position=UDim2.fromOffset(14,8),Size=UDim2.new(1,-150,0,18),Text=r.title,TextSize=13,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd},f)
	label({Position=UDim2.fromOffset(14,27),Size=UDim2.new(1,-150,0,14),Text="🎮  "..r.game,TextSize=10,Font=Enum.Font.Gotham,TextColor3=C.Text,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd},f)
	local stats=new("Frame",{Position=UDim2.fromOffset(14,46),Size=UDim2.fromOffset(200,16),BackgroundTransparency=1,BorderSizePixel=0},f)
	statIcon(stats,0,"👁",fmtNum(r.views))
	statIcon(stats,66,"👍",fmtNum(r.likes))
	if r.uploader then
		label({Position=UDim2.fromOffset(132,0),Size=UDim2.fromOffset(120,16),Text="@"..r.uploader,TextSize=10,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd},stats)
	end
	local bx=0
	if r.verified then badge(f,CW-14-62,"✓ VERIFIED",VERC) bx=1 end
	if r.key then badge(f,CW-14-(bx==1 and 124 or 62),"🔑 KEY",KEYC) end

	local copyB=new("TextButton",{AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,-10,1,-10),Size=UDim2.fromOffset(104,24),BackgroundColor3=C.White,Text="",AutoButtonColor=false,BorderSizePixel=0,ClipsDescendants=true},f)
	corner(copyB,12)
	new("UIGradient",{Color=ColorSequence.new(ACC1,ACC2)},copyB)
	bindText(label({Size=UDim2.fromScale(1,1),Text="",TextSize=10,Font=Enum.Font.GothamBlack,TextColor3=C.Ink},copyB),"sh_copy")
	copyB.InputBegan:Connect(function(i) if isPress(i) then ripple(copyB,i) end end)
	copyB.Activated:Connect(function()
		local fn=setclipboard or toclipboard
		if fn then
			pcall(fn,r.url)
			toast(tr("sh_copied"))
			sfx("ping",0.4,1.5)
			shockwave(copyB,UDim2.fromScale(0.5,0.5),10,60,2,0.5,0,{a1=ACC1,a2=ACC2})
		else
			toast(tr("sh_nocb"))
		end
	end)
	U.rows[#U.rows+1]={f=f,sc=sc,fs=fs,pop=1}
end

function S.shUI()
	for _,r in ipairs(U.rows) do r.f:Destroy() end
	U.rows={}
	if Net.err=="http" then
		U.status.Text=tr("sh_nohttp")
	elseif Net.err=="parse" then
		U.status.Text=tr("sh_noparse")
	elseif Net.busy then
		U.status.Text=tr("sh_searching").."  \""..Net.query.."\""
	elseif Net.query=="" then
		U.status.Text=tr("sh_hint")
	else
		local shown=0
		for i,r in ipairs(Net.results) do
			if not (U.filterVer and not r.verified) then
				shown=shown+1
				buildRow(shown,r)
			end
		end
		if shown==0 then
			U.status.Text=tr("sh_none").."  \""..Net.query.."\""
		else
			U.status.Text=shown.." "..tr("sh_results").."  ·  "..tr("sh_page").." "..Net.page.."/"..Net.pages
		end
	end
end
S.shUI()

connect(RunService.RenderStepped,function(dt)
	if not (activeTab==9 and uiVisible and not minimized) then return end
	for _,r in ipairs(U.rows) do
		if r.pop>0 then
			r.pop=math.max(0,r.pop-dt*4)
			local e=1-r.pop
			e=1-(1-e)*(1-e)
			r.sc.Scale=0.9+0.1*e
			r.fs.Transparency=0.88-0.5*e
		end
	end
end)
end -- [2:results]

------------------------------------------------ 3) pager
do -- [3:pager]
local c=card(page,56,nil,3)
local prevB=new("TextButton",{Position=UDim2.fromOffset(14,11),Size=UDim2.fromOffset(90,34),BackgroundColor3=C.White,BackgroundTransparency=0.92,Text="",AutoButtonColor=false,BorderSizePixel=0,ClipsDescendants=true},c)
corner(prevB,12)
bindText(label({Size=UDim2.fromScale(1,1),Text="",TextSize=11,Font=Enum.Font.GothamBlack,TextColor3=C.Text},prevB),"sh_prev")
prevB.InputBegan:Connect(function(i) if isPress(i) then ripple(prevB,i) end end)
prevB.Activated:Connect(function()
	if Net.page>1 then
		sfx("click",0.4,1.0)
		Net.search(Net.query,Net.page-1)
	end
end)
local pg=label({AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(80,20),Text="–",TextSize=13,Font=Enum.Font.GothamBlack,TextColor3=C.White},c)
local nextB=new("TextButton",{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-14,0,11),Size=UDim2.fromOffset(90,34),BackgroundColor3=C.White,Text="",AutoButtonColor=false,BorderSizePixel=0,ClipsDescendants=true},c)
corner(nextB,12)
new("UIGradient",{Color=ColorSequence.new(ACC1,ACC2)},nextB)
bindText(label({Size=UDim2.fromScale(1,1),Text="",TextSize=11,Font=Enum.Font.GothamBlack,TextColor3=C.Ink},nextB),"sh_next")
nextB.InputBegan:Connect(function(i) if isPress(i) then ripple(nextB,i) end end)
nextB.Activated:Connect(function()
	if Net.page<Net.pages then
		sfx("click",0.4,1.3)
		Net.search(Net.query,Net.page+1)
	end
end)
connect(RunService.RenderStepped,function()
	if not (activeTab==9 and uiVisible and not minimized) then return end
	pg.Text=(Net.query=="") and "–" or (Net.page.." / "..Net.pages)
end)
end -- [3:pager]
end -- [S:scripthub]

-------------------------------------------------- TWEEN TAB  (map view + waypoints + travel styles)
-- Switches the camera to a top-down view over the map, lets you tap up to 10 points on it and then
-- travels through them with one of 5 styles: Linear / Smooth / Sky / Blink / Teleport.
-- When you are seated in a vehicle the whole vehicle is moved together with you.
-- (block-scoped: registers pages[10], uses the S.tw state table)
do -- [S:tween]
local tw=S.tw
local MAXP=10
local DANGER=Color3.fromRGB(255,84,104)
local E={tok=0,running=false,idx=0,n=0,total=0,done=0,legLen=0,legFrac=0,single=false}   -- route runner
local M={}                                                                              -- what gets moved
local Cam={on=false,follow=true,cx=0,cz=0,by=0,h=tw.camH}                               -- map camera
local U={rows={},pinPop={},pinAge={},msg="",msgT=0}                                     -- ui refs
local A={}                                                                              -- actions

local function me()
	local ch=player.Character
	if not ch then return end
	return ch,ch:FindFirstChild("HumanoidRootPart"),ch:FindFirstChildOfClass("Humanoid")
end
local function say(text)
	U.msg=text
	U.msgT=os.clock()+2.4
	if not Cam.on then toast(text) end
end
local function eb(x)
	x=math.clamp(x,0,1)-1
	return 1+2.70158*x*x*x+1.70158*x*x
end

------------------------------------------------ 1) the thing that moves: character, or the whole vehicle
do -- [1:mover]
-- lowest visible point of a list of parts (used so a vehicle lands ON the ground, not in it)
local function bottomY(list)
	local y=math.huge
	for _,p in ipairs(list) do
		if p.Parent and p.Transparency<0.95 then
			local cf,sz=p.CFrame,p.Size
			local ext=math.abs(cf.RightVector.Y)*sz.X/2+math.abs(cf.UpVector.Y)*sz.Y/2+math.abs(cf.LookVector.Y)*sz.Z/2
			local b=p.Position.Y-ext
			if b<y then y=b end
		end
	end
	return y
end
-- every part of the vehicle the seat belongs to + the physics roots that have to be moved
local function gather(seat)
	local set,parts,roots,rset={},{},{},{}
	local function add(p)
		if p:IsA("BasePart") and not set[p] then
			set[p]=true
			parts[#parts+1]=p
		end
	end
	local ok,conn=pcall(function() return seat:GetConnectedParts(true) end)
	if ok and conn then
		for _,p in ipairs(conn) do add(p) end
	end
	add(seat)
	-- the biggest model around the seat that still looks like ONE vehicle (never the whole map)
	local best
	local m=seat.Parent
	while m and m~=workspace do
		if m:IsA("Model") and not Players:GetPlayerFromCharacter(m) then
			local ok2,sz=pcall(function() return m:GetExtentsSize() end)
			if ok2 and sz.Magnitude<=260 and #m:GetDescendants()<=3500 then best=m else break end
		end
		m=m.Parent
	end
	if best then
		for _,d in ipairs(best:GetDescendants()) do add(d) end
	end
	for _,p in ipairs(parts) do
		if not (p.Anchored and best and not p:IsDescendantOf(best)) then
			local r=p.AssemblyRootPart or p
			if not rset[r] then
				rset[r]=true
				roots[#roots+1]=r
			end
		end
	end
	return parts,roots
end
M.gather=gather

function M.setNoclip(on)
	if M.stepCon then
		M.stepCon:Disconnect()
		M.stepCon=nil
	end
	if M.orig then
		for p,v in pairs(M.orig) do
			if p.Parent then p.CanCollide=v end
		end
		M.orig=nil
	end
	if not on or not M.ch then return end
	M.orig={}
	for _,p in ipairs(M.parts or {}) do
		if p.CanCollide then
			M.orig[p]=true
			p.CanCollide=false
		end
	end
	local cparts={}
	for _,d in ipairs(M.ch:GetDescendants()) do
		if d:IsA("BasePart") then cparts[#cparts+1]=d end
	end
	-- the Humanoid turns collisions back on every physics step: keep them off
	M.stepCon=RunService.Stepped:Connect(function()
		for _,p in ipairs(cparts) do
			if p.Parent and p.CanCollide then p.CanCollide=false end
		end
	end)
end

function M.begin()
	local ch,hrp,hum=me()
	if not (ch and hrp and hum) or hum.Health<=0 then return false end
	M.ch,M.hrp,M.hum=ch,hrp,hum
	M.seat=hum.SeatPart
	M.parts,M.roots=nil,nil
	if M.seat then
		local ar=M.seat.AssemblyRootPart
		if ar and ar.Anchored then
			hum.Sit=false      -- a fixed chair / bench: step off first
			M.seat=nil
		else
			M.parts,M.roots=gather(M.seat)
		end
	end
	local list=M.parts
	if not list then
		list={}
		for _,d in ipairs(ch:GetDescendants()) do
			if d:IsA("BasePart") then list[#list+1]=d end
		end
	end
	M.clear=math.max(1.5,hrp.Position.Y-bottomY(list))+0.35
	M.setNoclip(tw.nc)
	return true
end

function M.finish()
	M.setNoclip(false)
	M.ch=nil
end

function M.alive()
	local ch,hrp,hum=me()
	return ch~=nil and ch==M.ch and hrp==M.hrp and hrp~=nil and hrp.Parent~=nil and hum~=nil and hum.Health>0
end

-- put the root part at p (and everything that belongs to it: the vehicle, when seated)
function M.moveTo(p,faceDir)
	local hrp=M.hrp
	local d=p-hrp.Position
	if M.roots then
		for _,r in ipairs(M.roots) do
			if r.Parent then
				r.CFrame=r.CFrame+d
				r.AssemblyLinearVelocity=Vector3.zero
				r.AssemblyAngularVelocity=Vector3.zero
			end
		end
	else
		local cf=hrp.CFrame+d
		if faceDir and faceDir.Magnitude>0.01 then
			cf=CFrame.lookAt(cf.Position,cf.Position+faceDir)
		end
		hrp.CFrame=cf
		hrp.AssemblyLinearVelocity=Vector3.zero
		hrp.AssemblyAngularVelocity=Vector3.zero
	end
end
end -- [1:mover]

------------------------------------------------ 2) route runner (the five travel styles)
do -- [2:runner]
local function pointAt(path,lens,s)
	for i=1,#lens do
		if s<=lens[i] or i==#lens then
			local a=(lens[i]>0) and math.clamp(s/lens[i],0,1) or 1
			return path[i]:Lerp(path[i+1],a)
		end
		s=s-lens[i]
	end
	return path[#path]
end
-- keep the position fixed for a moment (arrival / pause) so nothing drifts or rattles
local function hold(pos,secs,my)
	local t=0
	while t<secs and E.tok==my do
		t=t+math.min(RunService.Heartbeat:Wait(),0.1)
		if not M.alive() then return false end
		M.moveTo(pos)
	end
	return E.tok==my
end

-- travel to the ground point `target`; true = arrived, false = cancelled
local function travel(target,my)
	if M.hum.SeatPart~=M.seat then            -- got in / out of a vehicle on the way
		M.finish()
		if not M.begin() then return false end
	end
	local startPos=M.hrp.Position
	local endPos=target+Vector3.new(0,M.clear,0)
	local mode=tw.mode
	local straight=(endPos-startPos).Magnitude
	E.legLen=straight
	E.legFrac=0
	if mode==5 or straight<1 then                                    -- TELEPORT
		if workspace.StreamingEnabled then
			pcall(function() player:RequestStreamAroundAsync(endPos,1.2) end)
		end
		if E.tok~=my or not M.alive() then return false end
		M.moveTo(endPos)
		E.legFrac=1
		U.flash=1
		return hold(endPos,0.3,my)
	end
	local path={startPos,endPos}
	if mode==3 then                                                  -- SKY: up, across, down
		local flat=Vector3.new(endPos.X-startPos.X,0,endPos.Z-startPos.Z).Magnitude
		if flat>20 then
			local alt=math.max(startPos.Y,endPos.Y)+80+math.min(straight*0.12,220)
			path={startPos,Vector3.new(startPos.X,alt,startPos.Z),Vector3.new(endPos.X,alt,endPos.Z),endPos}
		end
	end
	local lens,len={},0
	for i=1,#path-1 do
		lens[i]=(path[i+1]-path[i]).Magnitude
		len=len+lens[i]
	end
	local spd=math.max(tw.speed,1)
	local dist,el,acc=0,0,0
	local dur=math.max(len/spd,0.25)
	local cur=startPos
	while E.tok==my do
		local dt=math.min(RunService.Heartbeat:Wait(),0.1)
		if E.tok~=my or not M.alive() then return false end
		if mode==2 then                                              -- SMOOTH: ease in / out
			el=el+dt
			local a=math.clamp(el/dur,0,1)
			dist=len*(0.5-0.5*math.cos(math.pi*a))
		elseif mode==4 then                                          -- BLINK: short hops
			acc=acc+dt
			if acc>=0.35 then
				acc=0
				dist=math.min(len,dist+spd*0.35)
				U.flash=0.6
			end
		else                                                         -- LINEAR / SKY: constant speed
			dist=math.min(len,dist+spd*dt)
		end
		local np=pointAt(path,lens,dist)
		local dir=Vector3.new(np.X-cur.X,0,np.Z-cur.Z)
		M.moveTo(np,dir)
		cur=np
		E.legFrac=(len>0) and (dist/len) or 1
		if dist>=len-0.001 then break end
	end
	if E.tok~=my then return false end
	return hold(endPos,0.3,my)
end

local function finishRun(natural)
	E.running=false
	E.single=false
	M.finish()
	if natural then
		say(tr("tw_done"))
		sfx("ping",0.4,1.0)
		task.delay(0.1,function() sfx("ping",0.4,1.5) end)
		task.delay(0.2,function() sfx("ping",0.4,2.0) end)
	end
end

function E.stop(silent)
	if not E.running then return end
	E.tok=E.tok+1
	finishRun(false)
	if not silent then say(tr("tw_stopped")) end
end

function E.start(list,single)
	if #list==0 then
		say(tr("tw_none"))
		return false
	end
	if E.running then E.stop(true) end
	if not M.begin() then
		say(tr("tw_nochar"))
		return false
	end
	if flying and S.toggleFly then S.toggleFly() end         -- fly and tween would fight over the character
	E.tok=E.tok+1
	local my=E.tok
	E.running=true
	E.single=single==true
	E.n=#list
	E.idx=0
	E.done=0
	E.legFrac=0
	local total,prev=0,M.hrp.Position
	for _,p in ipairs(list) do
		total=total+(p+Vector3.new(0,M.clear,0)-prev).Magnitude
		prev=p+Vector3.new(0,M.clear,0)
	end
	E.total=math.max(total,1)
	sfx("whoosh",0.4,1.4)
	task.spawn(function()
		local i=1
		while E.tok==my do
			E.idx=i
			local ok=travel(list[i],my)
			if not ok then break end
			E.done=E.done+E.legLen
			E.legFrac=0
			U.pinPop[i]=1
			sfx("ping",0.35,1.1+0.08*i)
			local ps=tw.pause/10
			if ps>0 and (i<#list or (tw.loop and not E.single)) then
				if not hold(M.hrp.Position,ps,my) then break end
			end
			i=i+1
			if i>#list then
				if tw.loop and not E.single then
					i=1
					E.done=0
				else
					break
				end
			end
		end
		if E.tok==my then finishRun(true) end
	end)
	return true
end

function A.route()
	local list={}
	for _,p in ipairs(tw.pts) do list[#list+1]=p.pos end
	return list
end
function A.toggleRun()
	if E.running then
		E.stop()
	else
		E.start(A.route(),false)
	end
end
function A.go1(i)
	local p=tw.pts[i]
	if p then E.start({p.pos},true) end
end
end -- [2:runner]

------------------------------------------------ 3) map camera (top-down)
local ov=new("Frame",{Name="TweenLayer",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=0},gui)
local inp=new("TextButton",{Name="MapInput",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Text="",AutoButtonColor=false,Visible=false,ZIndex=0},ov)
local hud=new("Frame",{Name="TweenHud",AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,1,-22),Size=UDim2.new(1,-20,0,120),BackgroundColor3=C.Ink,BackgroundTransparency=0.14,BorderSizePixel=0,Visible=false,ZIndex=3},gui)
local zoomCol=new("Frame",{Name="TweenZoom",AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-12,0.45,0),Size=UDim2.fromOffset(44,140),BackgroundTransparency=1,BorderSizePixel=0,Visible=false,ZIndex=3},gui)
local topPill=new("Frame",{Name="TweenPill",AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,66),Size=UDim2.fromOffset(176,30),BackgroundColor3=C.Ink,BackgroundTransparency=0.2,BorderSizePixel=0,Visible=false,ZIndex=3},gui)

do -- [3:camera]
function Cam.step(dt)
	local cam=workspace.CurrentCamera
	if not cam or not Cam.on then return end
	if cam.CameraType~=Enum.CameraType.Scriptable then cam.CameraType=Enum.CameraType.Scriptable end
	if Cam.follow then
		local _,hrp=me()
		if hrp then
			local p=hrp.Position
			local k=math.clamp(dt*7,0,1)
			Cam.cx=Cam.cx+(p.X-Cam.cx)*k
			Cam.cz=Cam.cz+(p.Z-Cam.cz)*k
			Cam.by=Cam.by+(p.Y-Cam.by)*k
		end
	end
	Cam.rate=math.min(9,(Cam.rate or 9)+dt*5)
	Cam.h=Cam.h+(tw.camH-Cam.h)*math.clamp(dt*Cam.rate,0,1)
	local pos=Vector3.new(Cam.cx,Cam.by+Cam.h,Cam.cz)
	cam.CFrame=CFrame.lookAt(pos,pos-Vector3.yAxis,Vector3.new(0,0,-1))   -- straight down, north = up
	cam.Focus=CFrame.new(Cam.cx,Cam.by,Cam.cz)                           -- also streams the map under the camera
end

function Cam.enter()
	if Cam.on then return end
	local cam=workspace.CurrentCamera
	if not cam then return end
	local _,hrp=me()
	local c=hrp and hrp.Position or cam.CFrame.Position
	Cam.cx,Cam.cz,Cam.by=c.X,c.Z,c.Y
	Cam.h=math.max(25,tw.camH*0.12)
	Cam.rate=2.5
	Cam.follow=true
	Cam.saved={t=cam.CameraType,fov=cam.FieldOfView,sub=cam.CameraSubject}
	if S.cb and S.cb.lock and S.cbToggle then S.cbToggle() end            -- the aim lock would fight for the camera
	cam.CameraType=Enum.CameraType.Scriptable
	cam.FieldOfView=60
	pcall(function() RunService:UnbindFromRenderStep("XyTweenCam") end)
	RunService:BindToRenderStep("XyTweenCam",Enum.RenderPriority.Camera.Value+3,Cam.step)
	Cam.on=true
	Cam.wasVisible=uiVisible
	if uiVisible and S.setVisible then S.setVisible(false) end
	inp.Visible=true
	hud.Visible=true
	zoomCol.Visible=true
	topPill.Visible=true
	sfx("whoosh",0.4,0.9)
	U.camFx=1
end

function Cam.exit()
	if not Cam.on then return end
	Cam.on=false
	pcall(function() RunService:UnbindFromRenderStep("XyTweenCam") end)
	local cam=workspace.CurrentCamera
	if cam and Cam.saved then
		cam.CameraType=Cam.saved.t
		cam.FieldOfView=Cam.saved.fov
		local _,_,hum=me()
		cam.CameraSubject=hum or Cam.saved.sub
	end
	inp.Visible=false
	hud.Visible=false
	zoomCol.Visible=false
	topPill.Visible=false
	if alive and Cam.wasVisible and S.setVisible and not uiVisible then S.setVisible(true) end
	sfx("whoosh",0.4,1.3)
end

local function setH(v)
	tw.camH=math.clamp(math.floor(v+0.5),60,1500)
	savePref("twcam",tw.camH)
	if U.camSl then U.camSl.set(tw.camH,true) end
	if U.camVal then U.camVal.Text=tw.camH.." st" end
end
Cam.setH=setH

function Cam.pan(dx,dy)
	local cam=workspace.CurrentCamera
	local wpp=2*Cam.h*math.tan(math.rad(cam.FieldOfView/2))/math.max(cam.ViewportSize.Y,1)
	Cam.cx=Cam.cx-dx*wpp
	Cam.cz=Cam.cz-dy*wpp
	Cam.follow=false
end
end -- [3:camera]

------------------------------------------------ 4) tapping the map: add points, pan, pinch / wheel zoom
do -- [4:input]
local rp=RaycastParams.new()
rp.FilterType=Enum.RaycastFilterType.Exclude
pcall(function() rp.RespectCanCollide=true end)

local function excludeList()
	local ex={}
	for _,p in ipairs(Players:GetPlayers()) do
		if p.Character then ex[#ex+1]=p.Character end
	end
	local _,_,hum=me()
	if hum and hum.SeatPart then
		local parts=M.gather(hum.SeatPart)
		for _,p in ipairs(parts) do ex[#ex+1]=p end
	end
	return ex
end
local function pickWorld(sp)
	local cam=workspace.CurrentCamera
	local r=cam:ScreenPointToRay(sp.X,sp.Y)
	rp.FilterDescendantsInstances=excludeList()
	local res=workspace:Raycast(r.Origin,r.Direction*6000,rp)
	if res then return res.Position end
	local _,hrp=me()
	local y=hrp and hrp.Position.Y or 0
	if math.abs(r.Direction.Y)>1e-4 then
		local t=(y-r.Origin.Y)/r.Direction.Y
		if t>0 then return r.Origin+r.Direction*t end
	end
	return nil
end
-- ground right under the character (for "add here")
function A.groundHere()
	local _,hrp=me()
	if not hrp then return nil end
	rp.FilterDescendantsInstances=excludeList()
	local res=workspace:Raycast(hrp.Position,Vector3.new(0,-600,0),rp)
	if res then return res.Position end
	return hrp.Position-Vector3.new(0,3,0)
end

function A.add(pos)
	if not pos then return false end
	if #tw.pts>=MAXP then
		say(tr("tw_full"))
		sfx("ping",0.35,0.6)
		return false
	end
	tw.pts[#tw.pts+1]={pos=pos}
	U.pinAge[#tw.pts]=0
	U.pinPop[#tw.pts]=1
	sfx("ping",0.4,1.0+0.06*#tw.pts)
	if S.twRefresh then S.twRefresh() end
	return true
end
function A.del(i)
	if E.running then E.stop(true) end
	table.remove(tw.pts,i)
	sfx("land",0.35,1.3)
	if S.twRefresh then S.twRefresh() end
end
function A.undo()
	if #tw.pts>0 then A.del(#tw.pts) end
end
function A.clear()
	if E.running then E.stop(true) end
	tw.pts={}
	S.tw.pts=tw.pts
	sfx("land",0.4,0.8)
	if S.twRefresh then S.twRefresh() end
end
function A.addHere()
	A.add(A.groundHere())
end

local touches,drag,pinch={},nil,nil
local function count()
	local n=0
	for _ in pairs(touches) do n=n+1 end
	return n
end
inp.InputBegan:Connect(function(i)
	if not Cam.on then return end
	if i.UserInputType==Enum.UserInputType.Touch then
		touches[i]=Vector2.new(i.Position.X,i.Position.Y)
		local n=count()
		if n==1 then
			drag={input=i,start=touches[i],last=touches[i],t0=os.clock(),moved=0,multi=false}
		elseif n>=2 then
			if drag then drag.multi=true end
			local pts={}
			for _,v in pairs(touches) do pts[#pts+1]=v end
			pinch={d0=math.max((pts[1]-pts[2]).Magnitude,1),h0=tw.camH}
		end
	elseif i.UserInputType==Enum.UserInputType.MouseButton1 then
		local p=Vector2.new(i.Position.X,i.Position.Y)
		drag={input=i,start=p,last=p,t0=os.clock(),moved=0,multi=false,mouse=true}
	end
end)
connect(UIS.InputChanged,function(i)
	if not Cam.on then return end
	if i.UserInputType==Enum.UserInputType.MouseWheel then
		Cam.setH(tw.camH*((i.Position.Z>0) and 0.86 or 1.16))
	elseif i.UserInputType==Enum.UserInputType.Touch and touches[i] then
		local p=Vector2.new(i.Position.X,i.Position.Y)
		touches[i]=p
		if count()>=2 and pinch then
			local pts={}
			for _,v in pairs(touches) do pts[#pts+1]=v end
			local d=math.max((pts[1]-pts[2]).Magnitude,1)
			Cam.h=math.clamp(pinch.h0*pinch.d0/d,60,1500)
			Cam.setH(Cam.h)
		elseif drag and drag.input==i and not drag.multi then
			local d=p-drag.last
			drag.last=p
			drag.moved=drag.moved+d.Magnitude
			if drag.moved>8 then Cam.pan(d.X,d.Y) end
		end
	elseif i.UserInputType==Enum.UserInputType.MouseMovement and drag and drag.mouse then
		local p=Vector2.new(i.Position.X,i.Position.Y)
		local d=p-drag.last
		drag.last=p
		drag.moved=drag.moved+d.Magnitude
		if drag.moved>8 then Cam.pan(d.X,d.Y) end
	end
end)
local function endDrag()
	local d=drag
	drag=nil
	if d and not d.multi and d.moved<10 and os.clock()-d.t0<0.55 and Cam.on then
		local w=pickWorld(d.start)
		if w then A.add(w) end
	end
end
connect(UIS.InputEnded,function(i)
	if i.UserInputType==Enum.UserInputType.Touch then
		if touches[i] then
			touches[i]=nil
			if count()<2 then pinch=nil end
		end
		if drag and drag.input==i then endDrag() end
	elseif i.UserInputType==Enum.UserInputType.MouseButton1 and drag and drag.mouse then
		endDrag()
	end
end)
end -- [4:input]

------------------------------------------------ 5) world overlay: pins, route lines, "you" marker
do -- [5:overlay]
U.pins,U.segs={},{}
for i=1,MAXP do
	local f=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(30,30),BackgroundColor3=C.White,BorderSizePixel=0,Visible=false,ZIndex=3},ov)
	corner(f,999)
	tgrad(f,45)
	local st=stroke(f,C.White,2,0)
	local sc=new("UIScale",{Scale=1},f)
	local ring=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(30,30),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=2},f)
	corner(ring,999)
	local rs=stroke(ring,C.White,2,1)
	label({Size=UDim2.fromScale(1,1),Text=tostring(i),TextSize=14,Font=Enum.Font.GothamBlack,TextColor3=C.Ink,ZIndex=4},f)
	U.pins[i]={f=f,sc=sc,ring=ring,rs=rs,st=st}
end
for k=0,MAXP-1 do
	local l=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(10,3),BackgroundColor3=C.White,BorderSizePixel=0,Visible=false,ZIndex=1},ov)
	corner(l,2)
	local d=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(8,8),BackgroundColor3=C.White,BorderSizePixel=0,Visible=false,ZIndex=2},ov)
	corner(d,999)
	U.segs[k]={l=l,d=d}
end
U.you=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(20,20),BackgroundTransparency=1,BorderSizePixel=0,Visible=false,ZIndex=2},ov)
corner(U.you,999)
U.youS=stroke(U.you,C.White,2.5,0.05)
local yd=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(7,7),BackgroundColor3=C.White,BorderSizePixel=0},U.you)
corner(yd,999)
U.youR=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(20,20),BackgroundTransparency=1,BorderSizePixel=0},U.you)
corner(U.youR,999)
U.youRS=stroke(U.youR,C.White,2,1)

local shown=false
local function hideAll()
	if not shown then return end
	shown=false
	for i=1,MAXP do U.pins[i].f.Visible=false end
	for k=0,MAXP-1 do
		U.segs[k].l.Visible=false
		U.segs[k].d.Visible=false
	end
	U.you.Visible=false
end
connect(RunService.RenderStepped,function(dt)
	if not alive then return end
	local cam=workspace.CurrentCamera
	if not cam or not (Cam.on or E.running or (activeTab==10 and uiVisible and not minimized)) then
		hideAll()
		return
	end
	shown=true
	local t=os.clock()
	local top=Cam.on
	local pts=tw.pts
	local n=#pts
	local sp={}
	for i=1,n do
		local v=cam:WorldToViewportPoint(pts[i].pos+Vector3.new(0,1.5,0))
		sp[i]=(v.Z>0) and Vector2.new(v.X,v.Y) or false
	end
	local ch,hrp=me()
	local you=false
	if hrp then
		local v=cam:WorldToViewportPoint(hrp.Position)
		if v.Z>0 then you=Vector2.new(v.X,v.Y) end
	end
	-- pins
	for i=1,MAXP do
		local P=U.pins[i]
		local p=sp[i]
		if i<=n and p then
			P.f.Visible=true
			P.f.Position=UDim2.fromOffset(p.X,p.Y)
			local base=top and 32 or 26
			P.f.Size=UDim2.fromOffset(base,base)
			U.pinAge[i]=(U.pinAge[i] or 1)+dt
			local born=eb(math.clamp(U.pinAge[i]*3.5,0,1))
			local pop=U.pinPop[i] or 0
			if pop>0 then U.pinPop[i]=math.max(0,pop-dt*2.2) end
			P.sc.Scale=born*(1+0.45*pop)
			local passed=E.running and (i<E.idx)
			local active=E.running and (i==E.idx)
			P.f.BackgroundTransparency=passed and 0.55 or 0
			P.st.Transparency=passed and 0.6 or 0
			if active then
				local ph=(t*1.4)%1
				P.ring.Size=UDim2.fromOffset(base*(1+ph*1.2),base*(1+ph*1.2))
				P.rs.Transparency=ph
				P.rs.Color=T.A1
			else
				P.rs.Transparency=1
			end
		else
			P.f.Visible=false
		end
	end
	-- route lines with a dot that flows along the direction of travel
	for k=0,MAXP-1 do
		local sg=U.segs[k]
		local a=(k==0) and you or sp[k]
		local b=(k+1<=n) and sp[k+1] or false
		local d=(a and b) and (b-a) or nil
		if d and d.Magnitude>2 then
			local active=E.running and (k+1==E.idx)
			sg.l.Visible=true
			sg.l.Position=UDim2.fromOffset((a.X+b.X)/2,(a.Y+b.Y)/2)
			sg.l.Size=UDim2.fromOffset(d.Magnitude,top and 3 or 2)
			sg.l.Rotation=math.deg(math.atan2(d.Y,d.X))
			sg.l.BackgroundColor3=T.A1:Lerp(T.A2,k/MAXP)
			sg.l.BackgroundTransparency=active and 0.05 or ((E.running and k+1<E.idx) and 0.8 or 0.45)
			sg.d.Visible=true
			local ph=(t*(active and 1.1 or 0.5)+k*0.17)%1
			sg.d.Position=UDim2.fromOffset(a.X+d.X*ph,a.Y+d.Y*ph)
			local ds=active and 10 or 7
			sg.d.Size=UDim2.fromOffset(ds,ds)
			sg.d.BackgroundColor3=T.A2:Lerp(C.White,0.5)
		else
			sg.l.Visible=false
			sg.d.Visible=false
		end
	end
	-- you
	if you and (top or E.running) then
		U.you.Visible=true
		U.you.Position=UDim2.fromOffset(you.X,you.Y)
		local fl=U.flash or 0
		if fl>0 then U.flash=math.max(0,fl-dt*3) end
		U.you.Size=UDim2.fromOffset(20+16*fl,20+16*fl)
		U.youS.Color=T.A1
		local ph=(t*1.2)%1
		U.youR.Size=UDim2.fromOffset(20+26*ph,20+26*ph)
		U.youRS.Transparency=0.2+0.8*ph
		U.youRS.Color=T.A2
	else
		U.you.Visible=false
	end
end)
end -- [5:overlay]

------------------------------------------------ 6) generic button used by the page and the HUD
local function btn(parent,pos,size,kind,key,fn,opt)
	opt=opt or {}
	local b=new("TextButton",{AnchorPoint=opt.anchor or Vector2.zero,Position=pos,Size=size,BackgroundColor3=C.White,BackgroundTransparency=0.92,Text="",AutoButtonColor=false,BorderSizePixel=0,ClipsDescendants=true,ZIndex=opt.z or 1},parent)
	local rad=math.min(opt.r or 10,16)
	corner(b,rad)
	local s=stroke(b,C.White,1,0.86)
	local fill=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=(opt.z or 1)},b)
	corner(fill,rad)
	local tcol=C.Text
	if kind=="primary" then
		fill.BackgroundTransparency=0.08
		tgrad(fill,0)
		tcol=C.Ink
	elseif kind=="danger" then
		fill.BackgroundColor3=DANGER
		fill.BackgroundTransparency=0.8
		s.Color=DANGER
		s.Transparency=0.45
	end
	local l=label({Size=UDim2.fromScale(1,1),Text=key and tr(key) or "",TextSize=opt.ts or 10,Font=Enum.Font.GothamBlack,TextColor3=tcol,ZIndex=(opt.z or 1)+1},b)
	if key then bindText(l,key) end
	b.InputBegan:Connect(function(i)
		if isPress(i) then
			if opt.noRipple then
				tween(fill,0.08,{BackgroundTransparency=(kind=="primary") and 0.3 or 0.7})
				task.delay(0.12,function() tween(fill,0.25,{BackgroundTransparency=(kind=="primary") and 0.08 or (kind=="danger" and 0.8 or 1)}) end)
			else
				ripple(b,i)
			end
		end
	end)
	b.Activated:Connect(function()
		sfx("click",0.35,1.2)
		if fn then fn() end
	end)
	return {b=b,l=l,fill=fill,s=s}
end

------------------------------------------------ 7) HUD that sits over the map
do -- [7:hud]
new("UISizeConstraint",{MaxSize=Vector2.new(390,120)},hud)
corner(hud,18)
local hs=stroke(hud,C.White,1.5,0.4)
tgrad(hs,0)
-- row A: style + speed
local modeB=btn(hud,UDim2.new(0,10,0,10),UDim2.new(0.5,-14,0,32),"ghost",nil,function() A.setMode(tw.mode%5+1) end,{z=4,noRipple=true,ts=12})
U.hudMode=modeB.l
local spd=new("Frame",{Position=UDim2.new(0.5,4,0,10),Size=UDim2.new(0.5,-14,0,32),BackgroundColor3=C.White,BackgroundTransparency=0.92,BorderSizePixel=0,ZIndex=4},hud)
corner(spd,10)
local function nudge(f)
	local v=math.clamp(math.floor(tw.speed*f/5+0.5)*5,20,1000)
	if v==tw.speed then v=math.clamp(tw.speed+((f>1) and 5 or -5),20,1000) end
	A.setSpeed(v)
end
btn(spd,UDim2.new(0,0,0,0),UDim2.new(0,34,1,0),"ghost",nil,function() nudge(0.87) end,{z=5,noRipple=true,ts=16}).l.Text="–"
btn(spd,UDim2.new(1,-34,0,0),UDim2.new(0,34,1,0),"ghost",nil,function() nudge(1.15) end,{z=5,noRipple=true,ts=16}).l.Text="+"
U.hudSpeed=label({Position=UDim2.new(0,34,0,0),Size=UDim2.new(1,-68,1,0),Text="",TextSize=12,Font=Enum.Font.GothamBlack,TextColor3=C.White,ZIndex=5},spd)
-- row B: exit / undo / clear / go
local rowB=new("Frame",{Position=UDim2.new(0,10,0,50),Size=UDim2.new(1,-20,0,40),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=4},hud)
local fr={0.2,0.2,0.2,0.4}
local keys={"tw_exit","tw_undo","tw_clear","tw_go"}
local fns={function() Cam.exit() end,function() A.undo() end,function() A.clear() end,function() A.toggleRun() end}
local kinds={"ghost","ghost","danger","primary"}
local cum=0
for k=1,4 do
	local bt=btn(rowB,UDim2.new(cum,3,0,0),UDim2.new(fr[k],-6,1,0),kinds[k],keys[k],fns[k],{z=5,noRipple=true,ts=11})
	if k==4 then U.hudGo=bt.l end
	cum=cum+fr[k]
end
U.hudInfo=label({Position=UDim2.new(0,10,0,96),Size=UDim2.new(1,-20,0,16),Text="",TextSize=10,Font=Enum.Font.GothamBold,TextColor3=C.Muted,ZIndex=4},hud)

-- zoom column
local function zb(y,txt,fn)
	local b=btn(zoomCol,UDim2.new(0,0,0,y),UDim2.fromOffset(44,40),"ghost",nil,fn,{z=4,noRipple=true,ts=18,r=14})
	b.l.Text=txt
	b.b.BackgroundColor3=C.Ink
	b.b.BackgroundTransparency=0.2
	return b
end
zb(0,"+",function() Cam.setH(tw.camH*0.8) end)
zb(50,"–",function() Cam.setH(tw.camH*1.25) end)
U.followB=zb(100,"◎",function()
	Cam.follow=true
	sfx("switch",0.4,1.2)
end)

-- top pill
corner(topPill,15)
local pillS=stroke(topPill,C.White,1.2,0.4)
tgrad(pillS,0)
local pdot=new("Frame",{AnchorPoint=Vector2.new(0,0.5),Position=UDim2.new(0,12,0.5,0),Size=UDim2.fromOffset(8,8),BackgroundColor3=C.White,BorderSizePixel=0,ZIndex=4},topPill)
corner(pdot,999)
tgrad(pdot,0)
bindText(label({Position=UDim2.fromOffset(28,0),Size=UDim2.fromOffset(90,30),Text="",TextSize=11,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=4},topPill),"tw_mapon")
U.pillCount=label({AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-12,0,0),Size=UDim2.fromOffset(50,30),Text="",TextSize=12,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Right,ZIndex=4},topPill)
tgrad(U.pillCount,0)
U.pdot=pdot
end -- [7:hud]

------------------------------------------------ 8) the page inside the window
local page=new("ScrollingFrame",{
	Position=UDim2.fromScale(9,0),Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,
	ScrollBarThickness=3,ScrollBarImageColor3=C.White,ScrollBarImageTransparency=0.6,
	CanvasSize=UDim2.new(0,0,0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y},pagesHolder)
pages[10]=page
new("UIListLayout",{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder,HorizontalAlignment=Enum.HorizontalAlignment.Center},page)
new("UIPadding",{PaddingTop=UDim.new(0,10),PaddingBottom=UDim.new(0,12)},page)
local CW=W-24
local function cap(parent,key,x,y)
	return bindText(label({Position=UDim2.fromOffset(x or 14,y or 9),Size=UDim2.fromOffset(200,14),Text="",TextSize=10,Font=Enum.Font.GothamBlack,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},parent),key)
end
local function blob(parent,x,y,d,rot,dx,dy,dur)
	local h=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(d,d),BackgroundTransparency=1,BorderSizePixel=0},parent)
	for k=1,3 do
		local s=d*(1-(k-1)*0.28)
		local c=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(s,s),BackgroundColor3=C.White,BackgroundTransparency=0.93-(k-1)*0.02,BorderSizePixel=0},h)
		corner(c,999)
		tgrad(c,rot)
	end
	TS:Create(h,TweenInfo.new(dur,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Position=UDim2.fromOffset(x+dx,y+dy)}):Play()
end
local function fmtDist(d)
	if d>=1000 then return string.format("%.1fk",d/1000) end
	return tostring(math.floor(d+0.5))
end

-- 8.1 hero: route icon, status, progress, MAP VIEW + START / STOP
do -- [8.1:hero]
local hero=card(page,168,nil,1)
hero.ClipsDescendants=true
blob(hero,40,30,150,45,26,-12,6)
blob(hero,290,130,150,225,-30,-14,7)
-- animated route icon: nodes joined by a path, a dot runs along it
local ico=new("Frame",{Position=UDim2.fromOffset(14,16),Size=UDim2.fromOffset(92,80),BackgroundTransparency=1,BorderSizePixel=0},hero)
local NODES={Vector2.new(10,64),Vector2.new(34,22),Vector2.new(60,52),Vector2.new(82,14)}
local segs={}
for k=1,#NODES-1 do
	local a,b=NODES[k],NODES[k+1]
	local d=b-a
	local l=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset((a.X+b.X)/2,(a.Y+b.Y)/2),Size=UDim2.fromOffset(d.Magnitude,2),Rotation=math.deg(math.atan2(d.Y,d.X)),BackgroundColor3=C.White,BackgroundTransparency=0.55,BorderSizePixel=0},ico)
	corner(l,2)
	segs[k]=d.Magnitude
end
local nodeF={}
for k,p in ipairs(NODES) do
	local f=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(p.X,p.Y),Size=UDim2.fromOffset(14,14),BackgroundColor3=C.White,BorderSizePixel=0},ico)
	corner(f,999)
	tgrad(f,45)
	stroke(f,C.White,1.5,0.2)
	nodeF[k]=f
end
local runner=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(10,10),BackgroundColor3=C.White,BorderSizePixel=0,ZIndex=3},ico)
corner(runner,999)
local runnerGlow=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(22,22),BackgroundColor3=C.White,BackgroundTransparency=0.7,BorderSizePixel=0,ZIndex=2},runner)
corner(runnerGlow,999)
local trail={}
for k=1,4 do
	local d=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(8-k,8-k),BackgroundColor3=C.White,BackgroundTransparency=0.4+0.14*k,BorderSizePixel=0,ZIndex=2},ico)
	corner(d,999)
	trail[k]=d
end
local totalLen=0
for _,l in ipairs(segs) do totalLen=totalLen+l end
local function iconPos(u)
	local s=(u%1)*totalLen
	for k=1,#segs do
		if s<=segs[k] then return NODES[k]:Lerp(NODES[k+1],s/segs[k]) end
		s=s-segs[k]
	end
	return NODES[#NODES]
end

local ttl=label({Position=UDim2.fromOffset(116,12),Size=UDim2.fromOffset(170,24),Text="",TextSize=20,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Left},hero)
tgrad(ttl,0)
bindText(ttl,"tw_title")
bindText(label({Position=UDim2.fromOffset(116,38),Size=UDim2.fromOffset(186,14),Text="",TextSize=10,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},hero),"tw_sub")
U.status=label({Position=UDim2.fromOffset(116,58),Size=UDim2.fromOffset(186,16),Text="",TextSize=12,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Left},hero)
U.meta=label({Position=UDim2.fromOffset(116,76),Size=UDim2.fromOffset(186,14),Text="",TextSize=10,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},hero)

-- progress bar
local track=new("Frame",{Position=UDim2.fromOffset(14,104),Size=UDim2.fromOffset(CW-28,8),BackgroundColor3=C.White,BackgroundTransparency=0.88,BorderSizePixel=0},hero)
corner(track,999)
U.fill=new("Frame",{Size=UDim2.fromScale(0,1),BackgroundColor3=C.White,BorderSizePixel=0},track)
corner(U.fill,999)
tgrad(U.fill,0)
U.fillGlow=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0,0.5),Size=UDim2.fromOffset(16,16),BackgroundColor3=C.White,BackgroundTransparency=0.6,BorderSizePixel=0},track)
corner(U.fillGlow,999)
U.eta=label({AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-14,0,88),Size=UDim2.fromOffset(120,12),Text="",TextSize=9,Font=Enum.Font.GothamBold,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Right},hero)

-- buttons
U.bMap=btn(hero,UDim2.fromOffset(14,122),UDim2.fromOffset(144,34),"primary","tw_map",function() A.toggleMap() end,{ts=11})
U.bGo=btn(hero,UDim2.fromOffset(CW-14-144,122),UDim2.fromOffset(144,34),"ghost","tw_go",function() A.toggleRun() end,{ts=11})

function U.heroTick(dt,t)
	local run=E.running
	local sp=run and 0.9 or 0.28
	local u=(t*sp)%1
	local p=iconPos(u)
	runner.Position=UDim2.fromOffset(p.X,p.Y)
	runnerGlow.Size=UDim2.fromOffset(20+(run and 10 or 4)*math.sin(t*8),20+(run and 10 or 4)*math.sin(t*8))
	runner.BackgroundColor3=T.A2:Lerp(C.White,0.4)
	for k=1,4 do
		local q=iconPos(u-0.035*k)
		trail[k].Position=UDim2.fromOffset(q.X,q.Y)
		trail[k].BackgroundColor3=T.A1:Lerp(T.A2,k/4)
	end
	for k,f in ipairs(nodeF) do
		local near=math.abs(((u*totalLen)-((function() local s=0 for j=1,k-1 do s=s+segs[j] end return s end)()))/totalLen)
		local pulse=math.max(0,1-near*14)
		f.Size=UDim2.fromOffset(14+7*pulse,14+7*pulse)
	end
end
end -- [8.1:hero]

-- 8.2 waypoints
do -- [8.2:waypoints]
local c=card(page,120,nil,2)
U.wpCard=c
cap(c,"tw_wp")
U.count=label({AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-14,0,9),Size=UDim2.fromOffset(120,14),Text="",TextSize=10,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Right},c)
tgrad(U.count,0)
btn(c,UDim2.fromOffset(14,28),UDim2.fromOffset(92,28),"primary","tw_add",function() A.addHere() end,{ts=10})
btn(c,UDim2.fromOffset(113,28),UDim2.fromOffset(92,28),"ghost","tw_undo",function() A.undo() end,{ts=10})
btn(c,UDim2.fromOffset(212,28),UDim2.fromOffset(92,28),"danger","tw_clear",function() A.clear() end,{ts=10})
U.listFrame=new("Frame",{Position=UDim2.fromOffset(8,64),Size=UDim2.fromOffset(CW-16,40),BackgroundTransparency=1,BorderSizePixel=0},c)
new("UIListLayout",{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder},U.listFrame)
U.empty=label({AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,70),Size=UDim2.new(1,-40,0,30),Text="",TextSize=10,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextWrapped=true,TextTruncate=Enum.TextTruncate.None},c)
bindText(U.empty,"tw_none")
end -- [8.2:waypoints]

function S.twRefresh()
	for _,r in ipairs(U.rows) do r.f:Destroy() end
	U.rows={}
	local n=#tw.pts
	U.empty.Visible=(n==0)
	U.wpCard.Size=UDim2.fromOffset(W-24,(n==0) and 118 or (72+n*38))
	U.listFrame.Size=UDim2.fromOffset(CW-16,math.max(1,n)*38)
	local _,hrp=me()
	local prev=hrp and hrp.Position
	local sum=0
	for i,p in ipairs(tw.pts) do
		local f=new("Frame",{LayoutOrder=i,Size=UDim2.new(1,0,0,34),BackgroundColor3=C.White,BackgroundTransparency=0.94,BorderSizePixel=0},U.listFrame)
		corner(f,10)
		stroke(f,C.White,1,0.9)
		local badge=new("Frame",{AnchorPoint=Vector2.new(0,0.5),Position=UDim2.new(0,6,0.5,0),Size=UDim2.fromOffset(24,24),BackgroundColor3=C.White,BorderSizePixel=0},f)
		corner(badge,999)
		tgrad(badge,45)
		label({Size=UDim2.fromScale(1,1),Text=tostring(i),TextSize=12,Font=Enum.Font.GothamBlack,TextColor3=C.Ink},badge)
		local pos=p.pos
		label({Position=UDim2.fromOffset(38,3),Size=UDim2.new(1,-120,0,14),Text=string.format("X %d   Z %d   Y %d",pos.X,pos.Z,pos.Y),TextSize=10,Font=Enum.Font.GothamBold,TextColor3=C.Text,TextXAlignment=Enum.TextXAlignment.Left},f)
		local d=prev and (pos-prev).Magnitude or 0
		sum=sum+d
		label({Position=UDim2.fromOffset(38,18),Size=UDim2.new(1,-120,0,12),Text="+"..fmtDist(d).." "..tr("tw_dist"),TextSize=9,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Left},f)
		prev=pos
		local go=btn(f,UDim2.new(1,-74,0.5,0),UDim2.fromOffset(40,22),"primary","tw_go1",function() A.go1(i) end,{ts=9,anchor=Vector2.new(0,0.5),z=2})
		btn(f,UDim2.new(1,-30,0.5,0),UDim2.fromOffset(24,22),"danger",nil,function() A.del(i) end,{ts=11,anchor=Vector2.new(0,0.5),z=2}).l.Text="×"
		U.rows[#U.rows+1]={f=f}
	end
	U.count.Text=n.."/"..MAXP
	U.routeLen=sum
end

-- 8.3 travel style
do -- [8.3:style]
local c=card(page,178,nil,3)
cap(c,"tw_style")
U.chips={}
local cw=(CW-28-4*5)/5
for k=1,5 do
	local b=new("TextButton",{Position=UDim2.fromOffset(14+(k-1)*(cw+5),28),Size=UDim2.fromOffset(cw,30),BackgroundColor3=C.White,BackgroundTransparency=0.92,Text="",AutoButtonColor=false,BorderSizePixel=0,ClipsDescendants=true},c)
	corner(b,10)
	local fill=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},b)
	corner(fill,10) tgrad(fill,0)
	local l=label({Size=UDim2.fromScale(1,1),Text="",TextSize=9,Font=Enum.Font.GothamBlack,TextColor3=C.Text,ZIndex=2},b)
	bindText(l,"tw_m"..k)
	b.InputBegan:Connect(function(i) if isPress(i) then ripple(b,i) end end)
	b.Activated:Connect(function()
		sfx("click",0.35,0.9+k*0.1)
		A.setMode(k)
	end)
	U.chips[k]={fill=fill,l=l}
end
U.desc=label({Position=UDim2.fromOffset(16,64),Size=UDim2.new(1,-32,0,26),Text="",TextSize=10,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextWrapped=true,TextTruncate=Enum.TextTruncate.None,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top},c)
-- animated preview of the selected style
local pv=new("Frame",{Position=UDim2.fromOffset(14,96),Size=UDim2.fromOffset(CW-28,70),BackgroundColor3=C.White,BackgroundTransparency=0.95,BorderSizePixel=0,ClipsDescendants=true},c)
corner(pv,12)
stroke(pv,C.White,1,0.92)
local PW,PH=CW-28,70
U.pvA,U.pvB,U.pvTop=Vector2.new(22,PH-16),Vector2.new(PW-22,PH-16),10
U.pvDots={}
for k=1,26 do
	local d=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(3,3),BackgroundColor3=C.White,BorderSizePixel=0},pv)
	corner(d,999)
	U.pvDots[k]=d
end
for _,e in ipairs({U.pvA,U.pvB}) do
	local m=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(e.X,e.Y),Size=UDim2.fromOffset(12,12),BackgroundColor3=C.White,BorderSizePixel=0},pv)
	corner(m,999)
	tgrad(m,45)
	stroke(m,C.White,1.5,0.2)
end
U.pvTrail={}
for k=1,4 do
	local d=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(9-k,9-k),BackgroundColor3=C.White,BorderSizePixel=0},pv)
	corner(d,999)
	U.pvTrail[k]=d
end
U.pvTrav=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(12,12),BackgroundColor3=C.White,BorderSizePixel=0,ZIndex=3},pv)
corner(U.pvTrav,999)
U.pvRing=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(12,12),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=3},pv)
corner(U.pvRing,999)
U.pvRingS=stroke(U.pvRing,C.White,2,1)
end -- [8.3:style]

local function pvPos(mode,u)
	local a,b,top=U.pvA,U.pvB,U.pvTop
	if mode==3 then
		local up=a.Y-top
		local across=b.X-a.X
		local s=math.clamp(u,0,1)*(up+across+up)
		if s<up then return Vector2.new(a.X,a.Y-s) end
		s=s-up
		if s<across then return Vector2.new(a.X+s,top) end
		return Vector2.new(b.X,top+(s-across))
	end
	return a:Lerp(b,u)
end
function U.pvTick(t)
	local mode=tw.mode
	local c1,c2=T.A1,T.A2
	for k,d in ipairs(U.pvDots) do
		local u=(k-1)/(#U.pvDots-1)
		if mode==2 then u=0.5-0.5*math.cos(math.pi*u) end
		local p=pvPos(mode,u)
		d.Position=UDim2.fromOffset(p.X,p.Y)
		d.BackgroundColor3=c1:Lerp(c2,(k-1)/(#U.pvDots-1))
		local show=true
		local sz=3
		if mode==4 then
			show=((k-1)%4==0)
			sz=6
		elseif mode==5 then
			show=(k%2==0)
		end
		d.Visible=show
		d.Size=UDim2.fromOffset(sz,sz)
		d.BackgroundTransparency=(mode==5) and 0.75 or 0.3
	end
	local ph=(t%2.8)/2.8
	local mv=math.clamp(ph/0.78,0,1)
	local u=mv
	if mode==2 then u=0.5-0.5*math.cos(math.pi*mv) end
	if mode==4 then u=math.floor(mv*6+0.0001)/6 end
	if mode==5 then u=(mv<0.5) and 0 or 1 end
	local p=pvPos(mode,u)
	U.pvTrav.Position=UDim2.fromOffset(p.X,p.Y)
	U.pvTrav.BackgroundColor3=c2:Lerp(C.White,0.45)
	local fade=1
	if mode==5 then fade=1-math.clamp(1-math.abs(mv-0.5)*8,0,1)*0.9 end
	U.pvTrav.BackgroundTransparency=1-fade
	for k,d in ipairs(U.pvTrail) do
		if mode==1 or mode==2 or mode==3 then
			local q=pvPos(mode,math.max(0,u-0.03*k))
			d.Visible=true
			d.Position=UDim2.fromOffset(q.X,q.Y)
			d.BackgroundColor3=c1:Lerp(c2,k/4)
			d.BackgroundTransparency=0.35+0.13*k
		else
			d.Visible=false
		end
	end
	if mode==5 then
		local f=math.clamp((mv-0.5)*5,0,1)
		U.pvRing.Position=UDim2.fromOffset(U.pvB.X,U.pvB.Y)
		local s=12+40*f
		U.pvRing.Size=UDim2.fromOffset(s,s)
		U.pvRingS.Transparency=(mv>0.5 and f<1) and f or 1
		U.pvRingS.Color=c1
	elseif mode==4 then
		local hop=(mv*6)%1
		U.pvRing.Position=UDim2.fromOffset(p.X,p.Y)
		local s=10+16*hop
		U.pvRing.Size=UDim2.fromOffset(s,s)
		U.pvRingS.Transparency=(mv<1) and hop or 1
		U.pvRingS.Color=c2
	else
		U.pvRingS.Transparency=1
	end
end

-- 8.4 settings
do -- [8.4:settings]
local c=card(page,266,nil,4)
cap(c,"tw_speed",14,9)
U.spdVal=label({AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-14,0,8),Size=UDim2.fromOffset(120,16),Text="",TextSize=12,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Right},c)
tgrad(U.spdVal,0)
U.spdSl=makeSlider({parent=c,x=16,y=40,width=W-24-32,min=20,max=1000,value=tw.speed,scroller=page,onChange=function(v,a)
	tw.speed=v
	savePref("twspeed",v)
	U.spdVal.Text=v.." "..tr("tw_stud")
	tickSfx(a)
end})
cap(c,"tw_pause",14,64)
U.pauseVal=label({AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-14,0,63),Size=UDim2.fromOffset(120,16),Text="",TextSize=12,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Right},c)
tgrad(U.pauseVal,0)
U.pauseSl=makeSlider({parent=c,x=16,y=95,width=W-24-32,min=0,max=50,value=tw.pause,scroller=page,onChange=function(v,a)
	tw.pause=v
	savePref("twpause",v)
	U.pauseVal.Text=string.format("%.1f s",v/10)
	tickSfx(a)
end})
cap(c,"tw_camh",14,119)
U.camVal=label({AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-14,0,118),Size=UDim2.fromOffset(120,16),Text="",TextSize=12,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextXAlignment=Enum.TextXAlignment.Right},c)
tgrad(U.camVal,0)
U.camSl=makeSlider({parent=c,x=16,y=150,width=W-24-32,min=60,max=1500,value=tw.camH,scroller=page,onChange=function(v,a)
	tw.camH=v
	savePref("twcam",v)
	U.camVal.Text=v.." st"
	tickSfx(a)
end})
local swLoop,swNc
swLoop=S.mkRow(c,188,"tw_loop",tw.loop,function()
	tw.loop=not tw.loop
	savePref("twloop",tw.loop)
	swLoop.set(tw.loop)
	sfx("switch",0.6,tw.loop and 1.25 or 0.8)
end)
swNc=S.mkRow(c,226,"tw_nc",tw.nc,function()
	tw.nc=not tw.nc
	savePref("twnc",tw.nc)
	swNc.set(tw.nc)
	if E.running then M.setNoclip(tw.nc) end
	sfx("switch",0.6,tw.nc and 1.25 or 0.8)
end)
U.swLoop,U.swNc=swLoop,swNc
end -- [8.4:settings]

-- 8.5 vehicle note
do -- [8.5:info]
local c=card(page,62,nil,5)
label({Position=UDim2.fromOffset(14,10),Size=UDim2.fromOffset(30,30),Text="🚗",TextSize=22,TextTruncate=Enum.TextTruncate.None},c)
local l=label({Position=UDim2.fromOffset(50,8),Size=UDim2.new(1,-62,0,46),Text="",TextSize=10,Font=Enum.Font.Gotham,TextColor3=C.Muted,TextWrapped=true,TextTruncate=Enum.TextTruncate.None,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top},c)
bindText(l,"tw_veh")
end -- [8.5:info]

------------------------------------------------ 9) actions the ui calls
function A.setMode(k)
	k=math.clamp(math.floor(k),1,5)
	if tw.mode~=k then
		tw.mode=k
		savePref("twmode",k)
		sfx("click",0.35,0.9+k*0.1)
		U.modeFx=1
	end
	for i,ch in ipairs(U.chips) do
		tween(ch.fill,0.25,{BackgroundTransparency=(i==k) and 0.08 or 1})
		ch.l.TextColor3=(i==k) and C.Ink or C.Text
	end
	U.desc.Text=tr("tw_d"..k)
	U.hudMode.Text="◀  "..tr("tw_m"..k).."  ▶"
end
function A.setSpeed(v)
	v=math.clamp(math.floor(v+0.5),20,1000)
	tw.speed=v
	savePref("twspeed",v)
	if U.spdSl then U.spdSl.set(v,true) end
	U.spdVal.Text=v.." "..tr("tw_stud")
	sfx("click",0.25,0.8+v/1200)
end
function A.toggleMap()
	if Cam.on then Cam.exit() else Cam.enter() end
end
onLang(function()
	U.desc.Text=tr("tw_d"..tw.mode)
	U.hudMode.Text="◀  "..tr("tw_m"..tw.mode).."  ▶"
	U.spdVal.Text=tw.speed.." "..tr("tw_stud")
	U.pauseVal.Text=string.format("%.1f s",tw.pause/10)
	U.camVal.Text=tw.camH.." st"
end)
-- re-read the settings after a config was loaded
S.addSync(function()
	A.setMode(tw.mode)
	U.spdSl.set(tw.speed,true)
	U.pauseSl.set(tw.pause,true)
	U.camSl.set(tw.camH,true)
	U.swLoop.set(tw.loop,true)
	U.swNc.set(tw.nc,true)
	U.spdVal.Text=tw.speed.." "..tr("tw_stud")
	U.pauseVal.Text=string.format("%.1f s",tw.pause/10)
	U.camVal.Text=tw.camH.." st"
end)
S.twStop=function() E.stop(true) end
S.twRefresh()
A.setMode(tw.mode)

------------------------------------------------ 10) per-frame animation + status texts
connect(RunService.RenderStepped,function(dt)
	if not alive then return end
	local t=os.clock()
	-- HUD (only while the map is open)
	if Cam.on then
		local run=E.running
		U.hudGo.Text=run and tr("tw_stop") or tr("tw_go")
		U.hudSpeed.Text=tw.speed.." "..tr("tw_stud")
		U.pillCount.Text=#tw.pts.."/"..MAXP
		local pulse=0.5+0.5*math.sin(t*(run and 8 or 3))
		U.pdot.BackgroundTransparency=0.3*(1-pulse)
		U.followB.b.BackgroundTransparency=Cam.follow and 0.45 or 0.2
		if t<U.msgT then
			U.hudInfo.Text=U.msg
			U.hudInfo.TextColor3=C.White
		elseif run then
			local frac=math.clamp((E.done+E.legFrac*E.legLen)/E.total,0,1)
			U.hudInfo.Text=tr("tw_pt").." "..E.idx.."/"..E.n.."   ·   "..math.floor(frac*100+0.5).."%"
			U.hudInfo.TextColor3=T.A2
		else
			U.hudInfo.Text=tr("tw_hint")
			U.hudInfo.TextColor3=C.Muted
		end
	end
	if not (activeTab==10 and uiVisible and not minimized) then return end
	-- hero
	U.heroTick(dt,t)
	local run=E.running
	local n=#tw.pts
	local frac=0
	if run then frac=math.clamp((E.done+E.legFrac*E.legLen)/E.total,0,1) end
	if run then
		U.status.Text=tr("tw_moving").."  ·  "..tr("tw_pt").." "..E.idx.."/"..E.n
		U.status.TextColor3=T.A2:Lerp(C.White,0.35)
		local left=(E.total-(E.done+E.legFrac*E.legLen))/math.max(tw.speed,1)
		U.eta.Text=(tw.mode==5) and "" or (tw.loop and not E.single and "LOOP" or ("ETA "..math.max(0,math.floor(left+0.5)).." s"))
	elseif Cam.on then
		U.status.Text=tr("tw_mapon")
		U.status.TextColor3=T.A1
		U.eta.Text=""
	else
		U.status.Text=tr("tw_idle")
		U.status.TextColor3=C.White
		local rl=U.routeLen or 0
		U.eta.Text=(n>0) and (tr("tw_total").." "..fmtDist(rl).." "..tr("tw_dist")) or ""
	end
	U.meta.Text=n.."/"..MAXP.."  ·  "..tr("tw_m"..tw.mode).."  ·  "..tw.speed.." "..tr("tw_stud")
	U.fill.Size=UDim2.fromScale(run and frac or 0,1)
	U.fillGlow.Position=UDim2.fromScale(run and frac or 0,0.5)
	U.fillGlow.BackgroundTransparency=run and (0.55+0.25*math.sin(t*9)) or 1
	U.bMap.l.Text=Cam.on and tr("tw_exitmap") or tr("tw_map")
	U.bGo.l.Text=run and tr("tw_stop") or tr("tw_go")
	U.bGo.fill.BackgroundTransparency=run and 0.08 or 1
	U.bGo.l.TextColor3=run and C.Ink or C.Text
	U.pvTick(t)
end)

-- put the camera and the character back if the script is closed while the map is open / a route is running
gui.Destroying:Connect(function()
	pcall(function() E.stop(true) end)
	pcall(function() Cam.exit() end)
	pcall(function() RunService:UnbindFromRenderStep("XyTweenCam") end)
end)
end -- [S:tween]

-------------------------------------------------- [S:egg]
do -- [S:egg]
local EGG_PLACE=129859054452910
local EGG_SRC=[==[
-- hidden scene (client side only)
local TARGET=129859054452910
if game.PlaceId~=TARGET then return end
local genv=(getgenv and getgenv()) or _G
if genv.__XYC_EGG then return end
genv.__XYC_EGG=true
warn("[Xyclop] scene started")

local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local Lighting=game:GetService("Lighting")
local TweenService=game:GetService("TweenService")
local StarterGui=game:GetService("StarterGui")
local UIS=game:GetService("UserInputService")
local SoundService=game:GetService("SoundService")

local player=Players.LocalPlayer
while not player do
	task.wait()
	player=Players.LocalPlayer
end

local function guiParent()
	local ok,h=pcall(function() return gethui and gethui() end)
	if ok and h then return h end
	local ok2,cg=pcall(function() return game:GetService("CoreGui") end)
	if ok2 and cg then
		local test=Instance.new("ScreenGui")
		local ok3=pcall(function() test.Parent=cg end)
		test:Destroy()
		if ok3 then return cg end
	end
	return player:WaitForChild("PlayerGui")
end

-- black cover first, so nothing pops in
local sg=Instance.new("ScreenGui")
sg.Name="XycScene"
sg.IgnoreGuiInset=true
sg.ResetOnSpawn=false
sg.DisplayOrder=100000
sg.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
pcall(function() sg.OnTopOfCoreBlur=true end)
sg.Parent=guiParent()
local cover=Instance.new("Frame")
cover.Name="Cover"
cover.Size=UDim2.fromScale(1,1)
cover.BackgroundColor3=Color3.new(0,0,0)
cover.BorderSizePixel=0
cover.ZIndex=50
cover.Parent=sg

local sounds={}
local finished=false

------------------------------------------------ the end: X background, text, kick
local function finale()
	if finished then return end
	finished=true
	pcall(function() RunService:UnbindFromRenderStep("XycScene") end)
	cover.BackgroundTransparency=0
	for _,s in pairs(sounds) do
		pcall(function() s.Volume=0 end)
	end
	local cam=workspace.CurrentCamera
	local vp=cam and cam.ViewportSize or Vector2.new(1280,720)
	local L=math.min(vp.X,vp.Y)*1.15
	local bars={}
	for i=1,2 do
		local b=Instance.new("Frame")
		b.AnchorPoint=Vector2.new(0.5,0.5)
		b.Position=UDim2.fromScale(0.5,0.5)
		b.Size=UDim2.fromOffset(L,math.max(10,L*0.035))
		b.Rotation=(i==1) and 45 or -45
		b.BackgroundColor3=Color3.fromRGB(235,235,240)
		b.BackgroundTransparency=1
		b.BorderSizePixel=0
		b.ZIndex=51
		b.Parent=sg
		local c=Instance.new("UICorner")
		c.CornerRadius=UDim.new(0,6)
		c.Parent=b
		bars[i]=b
	end
	local txt=Instance.new("TextLabel")
	txt.AnchorPoint=Vector2.new(0.5,0.5)
	txt.Position=UDim2.fromScale(0.5,0.5)
	txt.Size=UDim2.new(0.9,0,0,80)
	txt.BackgroundTransparency=1
	txt.Text="You shouldn't discover this."
	txt.Font=Enum.Font.Creepster
	txt.TextScaled=true
	txt.TextColor3=Color3.fromRGB(230,230,235)
	txt.TextTransparency=1
	txt.TextStrokeColor3=Color3.new(0,0,0)
	txt.TextStrokeTransparency=1
	txt.ZIndex=52
	txt.Parent=sg
	local lim=Instance.new("UITextSizeConstraint")
	lim.MaxTextSize=58
	lim.Parent=txt
	task.spawn(function()
		task.wait(1.2)
		for i=1,2 do
			TweenService:Create(bars[i],TweenInfo.new(2.2),{BackgroundTransparency=0.82}):Play()
		end
		task.wait(1.6)
		TweenService:Create(txt,TweenInfo.new(2),{TextTransparency=0,TextStrokeTransparency=0.35}):Play()
		local t0=os.clock()
		while os.clock()-t0<8 do
			task.wait(0.08)
			local g=math.random()<0.18
			for i=1,2 do
				bars[i].Position=g and UDim2.new(0.5,math.random(-14,14),0.5,math.random(-10,10)) or UDim2.fromScale(0.5,0.5)
			end
			txt.Position=g and UDim2.new(0.5,math.random(-8,8),0.5,math.random(-4,4)) or UDim2.fromScale(0.5,0.5)
			txt.TextColor3=(g and math.random()<0.5) and Color3.fromRGB(255,60,60) or Color3.fromRGB(230,230,235)
		end
		pcall(function() player:Kick("You shouldn't discover this.") end)
		task.wait(3)
		pcall(function() game:Shutdown() end)
	end)
end

-- the scene must never hang: after this long it ends no matter what
task.delay(115,finale)

local function main()
------------------------------------------------ wait for the world
if not game:IsLoaded() then game.Loaded:Wait() end
local cam=workspace.CurrentCamera
while not cam do
	task.wait()
	cam=workspace.CurrentCamera
end
local char=player.Character or player.CharacterAdded:Wait()
local hum=char:WaitForChild("Humanoid",20)
local hrp=char:WaitForChild("HumanoidRootPart",20)
if not (hum and hrp) then
	finale()
	return
end
task.wait(1.2)

------------------------------------------------ helpers
local function setp(o,p,v) pcall(function() o[p]=v end) end
local function sstep(a,b,x)
	local t=math.clamp((x-a)/(b-a),0,1)
	return t*t*(3-2*t)
end
local function lerp(a,b,t) return a+(b-a)*t end
local function shake(t,amp)
	return Vector3.new(math.noise(t*1.3,0.1)*amp,math.noise(t*1.1,5.2)*amp*0.7,math.noise(t*0.9,9.4)*amp)
end

local model=Instance.new("Folder")
model.Name="XycSceneModel"
model.Parent=workspace
local rp=RaycastParams.new()
rp.FilterType=Enum.RaycastFilterType.Exclude
rp.FilterDescendantsInstances={char,model}
local function groundY(p,fallback)
	local r=workspace:Raycast(p+Vector3.new(0,8,0),Vector3.new(0,-60,0),rp)
	return r and r.Position.Y or fallback
end

------------------------------------------------ hide the interface, darken the map
local function hideGuis()
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All,false) end)
	local pg=player:FindFirstChildOfClass("PlayerGui")
	if pg then
		for _,g in ipairs(pg:GetChildren()) do
			if g:IsA("ScreenGui") and g~=sg then setp(g,"Enabled",false) end
		end
		pg.ChildAdded:Connect(function(g)
			if g:IsA("ScreenGui") and g~=sg then
				task.defer(function() setp(g,"Enabled",false) end)
			end
		end)
	end
	setp(UIS,"MouseIconEnabled",false)
end
hideGuis()

local fx={}
local baseAmbient=Color3.fromRGB(22,22,32)
local function darken()
	for _,c in ipairs(Lighting:GetChildren()) do
		if c:IsA("PostEffect") then
			setp(c,"Enabled",false)
		elseif c:IsA("Sky") or c:IsA("Atmosphere") then
			c:Destroy()
		end
	end
	local terr=workspace:FindFirstChildOfClass("Terrain")
	if terr then
		local cl=terr:FindFirstChildOfClass("Clouds")
		if cl then setp(cl,"Enabled",false) end
	end
	setp(Lighting,"ClockTime",0)
	setp(Lighting,"Brightness",0)
	setp(Lighting,"Ambient",baseAmbient)
	setp(Lighting,"OutdoorAmbient",Color3.fromRGB(26,26,38))
	setp(Lighting,"FogColor",Color3.fromRGB(10,10,16))
	setp(Lighting,"FogStart",4)
	setp(Lighting,"FogEnd",170)
	setp(Lighting,"GlobalShadows",true)
	setp(Lighting,"ExposureCompensation",-0.4)
	setp(Lighting,"EnvironmentDiffuseScale",0.1)
	setp(Lighting,"EnvironmentSpecularScale",0.1)
	local sky=Instance.new("Sky")
	for _,f in ipairs({"SkyboxBk","SkyboxDn","SkyboxFt","SkyboxLf","SkyboxRt","SkyboxUp"}) do
		setp(sky,f,"")
	end
	setp(sky,"StarCount",0)
	setp(sky,"CelestialBodiesShown",false)
	sky.Parent=Lighting
	local at=Instance.new("Atmosphere")
	at.Density=0.34
	at.Offset=0
	at.Color=Color3.fromRGB(24,24,36)
	at.Decay=Color3.fromRGB(8,8,14)
	at.Glare=0
	at.Haze=1.4
	at.Parent=Lighting
	local cc=Instance.new("ColorCorrectionEffect")
	cc.Saturation=-0.55
	cc.Contrast=0.22
	cc.Brightness=-0.06
	cc.TintColor=Color3.fromRGB(190,200,232)
	cc.Parent=Lighting
	fx.cc=cc
	local bl=Instance.new("BloomEffect")
	bl.Intensity=0.25
	bl.Size=24
	bl.Threshold=1.1
	bl.Parent=Lighting
	local dof=Instance.new("DepthOfFieldEffect")
	dof.FarIntensity=0.22
	dof.FocusDistance=40
	dof.InFocusRadius=30
	dof.NearIntensity=0
	dof.Parent=Lighting
end
darken()

------------------------------------------------ sounds (only built-in client sounds)
local function mkSound(name,id,vol,speed,loop)
	local s=Instance.new("Sound")
	s.Name=name
	s.SoundId=id
	s.Volume=vol
	s.PlaybackSpeed=speed
	s.Looped=loop or false
	s.Parent=SoundService
	sounds[name]=s
	return s
end
local drone=mkSound("drone","rbxasset://sounds/bass.wav",0,0.25,true)
local wind=mkSound("wind","rbxasset://sounds/action_swim.mp3",0,0.22,true)
local scrape=mkSound("scrape","rbxasset://sounds/action_footsteps_plastic.mp3",0,0.5,true)
local thump=mkSound("thump","rbxasset://sounds/bass.wav",0.8,0.5,false)
local boom=mkSound("boom","rbxasset://sounds/impact_explosion_03.mp3",0.8,0.3,false)
local groan=mkSound("groan","rbxasset://sounds/uuhhh.mp3",0.7,0.55,false)
local hit=mkSound("hit","rbxasset://sounds/impact_water.mp3",0.9,0.45,false)
pcall(function()
	local rev=Instance.new("ReverbSoundEffect")
	rev.DecayTime=4
	rev.Density=1
	rev.Diffusion=1
	rev.DryLevel=-4
	rev.WetLevel=-2
	rev.Parent=drone
end)
drone:Play()
wind:Play()
scrape:Play()
local function playOnce(s,vol,speed)
	pcall(function()
		if vol then s.Volume=vol end
		if speed then s.PlaybackSpeed=speed end
		s.TimePosition=0
		s:Play()
	end)
end
local function heartbeat()
	playOnce(thump,0.8,0.5)
	task.delay(0.16,function() pcall(function() thump:Stop() end) end)
	task.delay(0.24,function()
		playOnce(thump,0.55,0.42)
		task.delay(0.14,function() pcall(function() thump:Stop() end) end)
	end)
end

------------------------------------------------ freeze the character, set up the rig
setp(hum,"WalkSpeed",0)
setp(hum,"JumpPower",0)
setp(hum,"JumpHeight",0)
setp(hum,"AutoRotate",false)
setp(hum,"PlatformStand",true)
pcall(function()
	local an=char:FindFirstChild("Animate")
	if an then an.Disabled=true end
	local animator=hum:FindFirstChildOfClass("Animator")
	if animator then
		for _,tr in ipairs(animator:GetPlayingAnimationTracks()) do tr:Stop(0) end
	end
end)
pcall(function()
	local pm=require(player.PlayerScripts:WaitForChild("PlayerModule",3))
	pm:GetControls():Disable()
end)
hrp.Anchored=true

local isR15=(hum.RigType==Enum.HumanoidRigType.R15)
local joints={}
local function reg(key,name)
	local j=char:FindFirstChild(name,true)
	if j and j:IsA("Motor6D") then joints[key]={j=j,c0=j.C0} end
end
if isR15 then
	reg("neck","Neck") reg("rsh","RightShoulder") reg("lsh","LeftShoulder")
	reg("rel","RightElbow") reg("lel","LeftElbow")
	reg("rhip","RightHip") reg("lhip","LeftHip")
	reg("rkn","RightKnee") reg("lkn","LeftKnee")
else
	reg("neck","Neck") reg("rsh","Right Shoulder") reg("lsh","Left Shoulder")
	reg("rhip","Right Hip") reg("lhip","Left Hip")
end
-- rotate a limb around its joint, expressed in the space of the part it hangs from
local function pose(key,rot)
	local e=joints[key]
	if not e then return end
	local p=e.c0.Position
	e.j.C0=CFrame.new(p)*rot*CFrame.new(-p)*e.c0
end
local function applyPose(ph,amp,look,pitch,fl,t)
	local s1=math.sin(ph)*amp
	local s2=math.sin(ph+math.pi)*amp
	local ra=math.pi-0.45+0.55*s1+fl*1.6*math.sin(t*17)
	local la=math.pi-0.45+0.55*s2+fl*1.6*math.sin(t*15+1)
	pose("rsh",CFrame.Angles(0,0,-0.35-0.5*fl*math.sin(t*13))*CFrame.Angles(ra,0,0))
	pose("lsh",CFrame.Angles(0,0,0.35+0.5*fl*math.sin(t*12+2))*CFrame.Angles(la,0,0))
	pose("rel",CFrame.Angles(-(0.5+0.55*math.max(0,s1)+0.5*fl*math.abs(math.sin(t*14))),0,0))
	pose("lel",CFrame.Angles(-(0.5+0.55*math.max(0,s2)+0.5*fl*math.abs(math.sin(t*13+1))),0,0))
	pose("rhip",CFrame.Angles(0.35*s2+fl*0.9*math.sin(t*16),0,0.08))
	pose("lhip",CFrame.Angles(0.35*s1+fl*0.9*math.sin(t*15+2),0,-0.08))
	pose("rkn",CFrame.Angles(-(0.35+0.6*math.max(0,s2)+0.6*fl*math.abs(math.sin(t*14))),0,0))
	pose("lkn",CFrame.Angles(-(0.35+0.6*math.max(0,s1)+0.6*fl*math.abs(math.sin(t*13+2))),0,0))
	pose("neck",CFrame.Angles(0,0,look)*CFrame.Angles(pitch,0,0))
end

------------------------------------------------ the giant hand
local K=1.5
local hand={parts={},fingers={}}
do
	local skin=Color3.fromRGB(150,146,160)
	local function part(size,shape)
		local p=Instance.new("Part")
		p.Anchored=true
		p.CanCollide=false
		p.CanQuery=false
		p.CanTouch=false
		p.Material=Enum.Material.Slate
		p.Color=skin
		if shape then p.Shape=shape end
		p.Size=size
		p.Transparency=1
		p.Parent=model
		hand.parts[#hand.parts+1]=p
		return p
	end
	hand.palm=part(Vector3.new(30,9,32)*K)
	hand.arm=part(Vector3.new(520,26,26),Enum.PartType.Cylinder)
	hand.wrist=part(Vector3.new(28,28,28),Enum.PartType.Ball)
	local pl=Instance.new("PointLight")
	pl.Brightness=3
	pl.Range=150
	pl.Color=Color3.fromRGB(150,170,255)
	pl.Parent=hand.palm
	local SPEC={
		{x=-11.5,z=-16,yaw=0.10,len={7.5,6.2,4.8},th=7.0,rest=0.10},
		{x=-4.0,z=-16,yaw=0.03,len={8.6,7.0,5.4},th=7.4,rest=0.10},
		{x=3.8,z=-16,yaw=-0.04,len={8.0,6.6,5.0},th=7.0,rest=0.10},
		{x=11.2,z=-16,yaw=-0.12,len={6.4,5.2,4.2},th=6.2,rest=0.10},
		{x=14.5,z=4,yaw=-0.95,len={7.5,6.0},th=8.0,rest=0.0},
	}
	for _,sp in ipairs(SPEC) do
		local f={x=sp.x,z=sp.z,yaw=sp.yaw,len=sp.len,rest=sp.rest,segs={}}
		for i=1,#sp.len do
			local d=sp.th*K*(1-(i-1)*0.08)
			f.segs[i]={
				cyl=part(Vector3.new(sp.len[i]*K,d,d),Enum.PartType.Cylinder),
				ball=part(Vector3.new(d*1.02,d*1.02,d*1.02),Enum.PartType.Ball),
			}
		end
		hand.fingers[#hand.fingers+1]=f
	end
end
function hand.setVisible(v)
	for _,p in ipairs(hand.parts) do p.Transparency=v and 0 or 1 end
end
function hand.update(cf,curl)
	hand.palm.CFrame=cf
	hand.arm.CFrame=cf*CFrame.new(0,0,(16*K)+260)*CFrame.Angles(0,math.pi/2,0)
	hand.wrist.CFrame=cf*CFrame.new(0,0,16*K)
	for _,f in ipairs(hand.fingers) do
		local cur=cf*CFrame.new(f.x*K,0,f.z*K)*CFrame.Angles(0,f.yaw,0)
		local c=math.clamp(curl+f.rest,0,1.1)
		local angs={-1.25*c,-1.45*c,-1.15*c}
		for i=1,#f.len do
			cur=cur*CFrame.Angles(angs[i],0,0)
			local L=f.len[i]*K
			local seg=f.segs[i]
			seg.cyl.CFrame=cur*CFrame.new(0,0,-L/2)*CFrame.Angles(0,math.pi/2,0)
			cur=cur*CFrame.new(0,0,-L)
			seg.ball.CFrame=cur
		end
	end
end

------------------------------------------------ shadow + clouds
local shadow=Instance.new("Part")
shadow.Anchored=true
shadow.CanCollide=false
shadow.CanQuery=false
shadow.CanTouch=false
shadow.CastShadow=false
shadow.Shape=Enum.PartType.Cylinder
shadow.Material=Enum.Material.SmoothPlastic
shadow.Color=Color3.new(0,0,0)
shadow.Size=Vector3.new(0.3,100,100)
shadow.Transparency=1
shadow.Parent=model

local clouds={}
local cloudCenter=hrp.Position
local function buildClouds()
	math.randomseed(77)
	for layer=1,2 do
		for i=1,16 do
			local d=math.random(170,320)
			local p=Instance.new("Part")
			p.Anchored=true
			p.CanCollide=false
			p.CanQuery=false
			p.CanTouch=false
			p.CastShadow=false
			p.Material=Enum.Material.Fabric
			local g=math.random(14,34)
			p.Color=Color3.fromRGB(g,g,g+6)
			p.Size=Vector3.new(d,d,d)
			p.Transparency=0
			local m=Instance.new("SpecialMesh")
			m.MeshType=Enum.MeshType.Sphere
			m.Scale=Vector3.new(0.001,0.001,0.001)
			m.Parent=p
			p.Parent=model
			clouds[#clouds+1]={p=p,m=m,ang=math.random()*math.pi*2,r=math.random(10,520),h=(layer==1) and 380 or 460,spin=(math.random()-0.5)*0.03,delay=math.random()*7,flat=0.42}
		end
	end
end
buildClouds()
local function updateClouds(T,dt,center)
	for _,c in ipairs(clouds) do
		c.ang=c.ang+c.spin*dt
		local grow=sstep(27+c.delay,34+c.delay,T)
		c.m.Scale=Vector3.new(1,c.flat,1)*(0.001+grow)
		c.p.CFrame=CFrame.new(center+Vector3.new(math.cos(c.ang)*c.r,c.h+math.sin(T*0.1+c.ang)*6,math.sin(c.ang)*c.r))
	end
end

------------------------------------------------ scene state
local T=0
local pos0=hrp.Position
local L0=Vector3.new(hrp.CFrame.LookVector.X,0,hrp.CFrame.LookVector.Z)
if L0.Magnitude<0.01 then L0=Vector3.new(0,0,-1) end
L0=L0.Unit
local baseCF=CFrame.lookAt(Vector3.zero,L0)
local function heading(psi) return (baseCF*CFrame.Angles(0,psi,0)).LookVector end
local function psiAt(t) return 0.35*math.sin(t*0.42)+0.12*math.sin(t*1.1) end
local st={pos=Vector3.new(pos0.X,pos0.Y,pos0.Z),y=groundY(pos0,pos0.Y-3)+0.95,ph=0}
local psiEnd=psiAt(18)
local D=heading(psiAt(0))
local lastBeat=0
local flash=0
local flashAt={29.0,32.6,35.6,38.4,41.5,49.0}
local flashDone={}
local grabSound=false
local groan2,groan3=false,false
local camLook=pos0
local camPos=pos0
local errs=0
local camCut=false

local LB={{4.2,1},{9.0,-1},{13.6,1}}

local function proneCF(p,d)
	return CFrame.fromMatrix(p,d:Cross(Vector3.yAxis),d,Vector3.yAxis)
end

-- the hand: where it grabs and from where it comes
local tgt=nil
local function handPlan()
	local d=heading(psiEnd)
	local alpha=math.rad(58)
	local f=-d*math.cos(alpha)+Vector3.new(0,-math.sin(alpha),0)
	local R=CFrame.lookAt(Vector3.zero,f,Vector3.yAxis)
	local grasp=tgt-R*Vector3.new(0,-6.5*K,-10*K)
	return f,R,grasp
end
local handF,handR,handGrasp

local function frame(dt)
	T=T+dt
	cam.CameraType=Enum.CameraType.Scriptable
	-------------------------------------------------- character
	local sp=2.6*sstep(0,2,T)*(1-sstep(15.5,18,T))
	local carry=sstep(50,51.5,T)
	local fl=0
	if T<18 then
		local psi=psiAt(T)
		D=heading(psi)
		st.pos=st.pos+D*sp*dt
		st.y=lerp(st.y,groundY(st.pos,st.y-0.95)+0.95,0.3)
		st.ph=st.ph+dt*sp*2.6
	else
		D=heading(psiEnd)
		if not tgt then
			tgt=Vector3.new(st.pos.X,st.y,st.pos.Z)
			handF,handR,handGrasp=handPlan()
			cloudCenter=tgt+D*60
		end
	end
	local amp=(T<18) and (0.12+0.88*math.min(1,sp/2.6)) or 0.06
	local look=0
	for _,e in ipairs(LB) do
		local k=math.clamp((T-e[1])/1.9,0,1)
		look=look+e[2]*2.3*(math.sin(k*math.pi)^0.6)
	end
	local pitch=1.12+0.06*math.sin(st.ph*2)
	if T>=19.5 then pitch=lerp(1.15,2.75,sstep(19.5,24,T))+0.03*math.sin(T*9) end
	if T>=18 then look=0 end
	fl=sstep(49,50,T)*(1-sstep(58,63,T))*0.9
	applyPose(st.ph,amp,look,pitch,fl,T)
	local bob=0.04*math.sin(T*3)
	local groundCF=proneCF(Vector3.new(st.pos.X,st.y+bob,st.pos.Z),D)
	-------------------------------------------------- hand
	local handCF,curl=nil,0
	local palmPos=nil
	if tgt then
		local s
		if T<54 then
			s=1-sstep(36,49,T)
		else
			local u=sstep(54,63.5,T)
			s=u*u
		end
		-- descend slowly, lift accelerating
		local dist=520*s
		local pos=handGrasp+(-handF)*dist
		pos=pos+Vector3.new(math.sin(T*0.7)*2,math.sin(T*0.9)*1.5,math.cos(T*0.6)*2)*(0.4+s)
		handCF=CFrame.new(pos)*handR
		curl=0.10+0.9*sstep(49,52.5,T)
		if (T>=33)~=hand.shown then
			hand.shown=(T>=33)
			hand.setVisible(hand.shown)
		end
		hand.update(handCF,curl)
		palmPos=pos
		-- shadow on the ground under the hand
		local gy=groundY(tgt,tgt.Y-0.95)
		local hgt=math.max(0,(pos.Y-gy))
		shadow.Size=Vector3.new(0.3,40+hgt*0.35,40+hgt*0.35)
		shadow.CFrame=CFrame.new(tgt.X+handF.X*(-hgt*0.2),gy+0.12,tgt.Z+handF.Z*(-hgt*0.2))*CFrame.Angles(0,0,math.pi/2)
		shadow.Transparency=1-0.65*sstep(34,48,T)*(1-sstep(58,63,T))
	end
	-------------------------------------------------- put the character where it belongs
	if carry>0 and handCF then
		local held=handCF*CFrame.new(0,-6.5*K,-10*K)*CFrame.Angles(0.5*math.sin(T*3.1)*fl,0.6*math.sin(T*2.3)*fl,0.35*math.sin(T*2.7)*fl)
		hrp.CFrame=groundCF:Lerp(held,carry)
		if palmPos and palmPos.Y-tgt.Y>330 then
			for _,p in ipairs(char:GetDescendants()) do
				if p:IsA("BasePart") then p.Transparency=1 end
			end
		end
	else
		hrp.CFrame=groundCF
	end
	hrp.AssemblyLinearVelocity=Vector3.zero
	-------------------------------------------------- camera
	local right=D:Cross(Vector3.yAxis)
	local up=Vector3.yAxis
	local cpos,clook,fov
	local center=Vector3.new(st.pos.X,st.y,st.pos.Z)
	if T<18 then
		local lbk=0
		for _,e in ipairs(LB) do lbk=lbk+math.sin(math.clamp((T-e[1])/1.9,0,1)*math.pi)*e[2] end
		cpos=center-D*(8+0.8*math.sin(T*0.5))+up*(2.3-0.9*math.abs(lbk))+right*(2.6*lbk)
		clook=center+D*2.5+up*0.6
		fov=62-6*math.abs(lbk)
	elseif T<23.4 then
		local k=sstep(18,22,T)
		local behind=center-D*8+up*2.0
		local front=center+D*5.2+right*(-1.6)+up*1.1
		cpos=behind:Lerp(front,k)
		clook=center+D*2.5+up*0.6
		clook=clook:Lerp(center+D*0.6+up*0.5,k)
		fov=lerp(58,46,k)
	else
		local k2=T-23.4
		local dist=26+k2*0.35
		cpos=center-D*dist+up*2.0
		local skyPt=cloudCenter+up*40
		local tilt=sstep(24.5,30,T)
		local base=center+D*4+up*1.5
		clook=base:Lerp(skyPt,tilt*0.8)
		if palmPos and T>=40 then
			local trackK=math.min(1,sstep(40,44,T))
			local focus=palmPos
			if T>=63 then focus=palmPos:Lerp(center+up*2,sstep(63,67.5,T)) end
			clook=clook:Lerp(focus,trackK*0.9)
		elseif T>=63 then
			clook=center+up*2
		end
		fov=lerp(64,84,sstep(34,50,T))
	end
	local prox=0
	if palmPos then prox=math.clamp(1-(palmPos-cpos).Magnitude/260,0,1) end
	local amp2=0.05+0.45*prox+0.5*fl
	cpos=cpos+shake(T,amp2)
	camPos=camPos:Lerp(cpos,math.min(1,dt*10))
	camLook=camLook:Lerp(clook,math.min(1,dt*6))
	cam.CFrame=CFrame.lookAt(camPos,camLook)*CFrame.Angles(0,0,0.03*math.sin(T*0.7)+0.04*prox*math.sin(T*11))
	cam.FieldOfView=fov
	cam.Focus=CFrame.new(camLook)
	-------------------------------------------------- the camera cut at 23.4
	if not camCut and T>=23.4 then
		camCut=true
		camPos=cpos
		cover.BackgroundTransparency=0.2
	end
	-------------------------------------------------- light and fog
	for i,ft in ipairs(flashAt) do
		if not flashDone[i] and T>=ft then
			flashDone[i]=true
			flash=1
			task.delay(0.25+0.2*math.random(),function() playOnce(boom,0.55+0.25*math.random(),0.3+0.1*math.random()) end)
		end
	end
	flash=math.max(0,flash-dt*3.5)
	local fogEnd=170
	if T>=18 then fogEnd=lerp(170,150,sstep(18,24,T)) end
	if T>=27 then fogEnd=lerp(150,1500,sstep(27,38,T)) end
	setp(Lighting,"FogEnd",fogEnd)
	setp(Lighting,"Ambient",baseAmbient:Lerp(Color3.fromRGB(130,140,185),flash*0.8))
	if fx.cc then
		fx.cc.Brightness=-0.06+flash*0.45
	end
	-------------------------------------------------- sound
	local bpm=lerp(64,108,math.min(1,T/18))
	if T>=18 then bpm=lerp(52,40,sstep(18,24,T)) end
	if T>=36 then bpm=lerp(70,125,sstep(36,52,T)) end
	if T<66 and T-lastBeat>60/bpm then
		lastBeat=T
		if T<24 or T>34 then heartbeat() end
	end
	local calm=sstep(18,24,T)*(1-sstep(26,28,T))
	drone.Volume=(0.22+0.2*math.min(1,T/18))*(1-calm*0.95)+0.7*sstep(27,40,T)*(1-sstep(63,67,T))
	drone.PlaybackSpeed=0.25-0.06*sstep(27,48,T)
	wind.Volume=1.1*sstep(36,52,T)*(1-sstep(64,68,T))
	scrape.Volume=0.18*sp/2.6
	if not grabSound and T>=49 then
		grabSound=true
		playOnce(hit,0.9,0.45)
		playOnce(groan,0.8,0.55)
	end
	if not groan2 and T>=55 then
		groan2=true
		playOnce(groan,0.6,0.5)
	end
	if not groan3 and T>=59 then
		groan3=true
		playOnce(groan,0.4,0.45)
	end
	-------------------------------------------------- scenery
	updateClouds(T,dt,cloudCenter)
	-------------------------------------------------- fades
	if T<3 then
		cover.BackgroundTransparency=1-sstep(0.3,3,T)
	elseif T>=66 then
		cover.BackgroundTransparency=1-sstep(66,69,T)
	elseif camCut and T<24.2 then
		cover.BackgroundTransparency=lerp(0.2,1,sstep(23.4,24.2,T))
	else
		cover.BackgroundTransparency=1
	end
	if T>=69.2 then finale() end
end

local started=false
local function step(dt)
	if finished then return end
	local ok=pcall(frame,dt)
	if ok then
		errs=0
	else
		errs=errs+1
		if errs>40 then finale() end
	end
end

cover.BackgroundTransparency=0
RunService:BindToRenderStep("XycScene",Enum.RenderPriority.Camera.Value+5,step)
started=true
end

local okMain,errMain=pcall(main)
if not okMain then
	warn("[Xyclop] scene error: "..tostring(errMain))
	finale()
end

]==]
local TeleportService=game:GetService("TeleportService")
local busy=false
local function note(msg) pcall(function() toast(msg) end) end
local function runHere()
	pcall(function() gui.Enabled=false end)
	local f=loadstring(EGG_SRC)
	if f then task.spawn(f) end
end
-- tell the user why a teleport was refused
connect(TeleportService.TeleportInitFailed,function(p,res,msg)
	if p==player then
		busy=false
		note("Teleport failed: "..tostring(res).." "..tostring(msg))
	end
end)
-- what runs in the new place: wait until the game and loadstring are ready, report any problem
local BOOT_TAIL=[===[
]==]
task.spawn(function()
	local t0=os.clock()
	while (not game:IsLoaded() or type(loadstring)~="function") and os.clock()-t0<40 do task.wait(0.25) end
	task.wait(0.5)
	warn("[Xyclop] scene bootstrap")
	local f,err=loadstring(SRC)
	if not f then warn("[Xyclop] scene compile error: "..tostring(err)) return end
	local ok,e=pcall(f)
	if not ok then warn("[Xyclop] scene error: "..tostring(e)) end
end)
]===]
function S.eggGo()
	if busy then return end
	busy=true
	task.delay(14,function() busy=false end)
	if game.PlaceId==EGG_PLACE then
		runHere()
		return
	end
	-- compile the scene right now: if this executor cannot, say why instead of failing silently later
	local okc,f,cerr=pcall(function() return loadstring(EGG_SRC) end)
	if not okc or not f then
		local why=tostring(okc and cerr or f)
		warn("[Xyclop] scene compile error: "..why)
		note("Scene error: "..why)
		busy=false
		return
	end
	note("Teleporting...")
	local q=queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
	if q then pcall(q,"local SRC=[==["..EGG_SRC.."\n"..BOOT_TAIL) else note("This executor has no queue_on_teleport") end
	local ok,err=pcall(function() TeleportService:Teleport(EGG_PLACE,player) end)
	if not ok then
		note("Teleport error: "..tostring(err))
		local ok2,err2=pcall(function() return TeleportService:TeleportAsync(EGG_PLACE,{player}) end)
		if not ok2 then note("TeleportAsync error: "..tostring(err2)) end
	end
	-- still here after a while: nothing happened, so hand over the link
	task.delay(9,function()
		if game.PlaceId~=EGG_PLACE and not (gui and not gui.Parent) then
			note("Teleport did not start. The game must allow third-party teleports. Link copied.")
			local cb=setclipboard or toclipboard
			if cb then pcall(cb,"https://www.roblox.com/games/"..EGG_PLACE) end
			busy=false
		end
	end)
end
-- arrived in that place with the script running: keep it alive, keep its window hidden
if game.PlaceId==EGG_PLACE then
	task.defer(runHere)
end
end -- [E:S:egg]




-------------------------------------------------- TAB BAR
-- (block-scoped: only tabBar and setTab are needed outside)
local tabBar,setTab
do -- [S:tabs]
local NTAB=13
local TAB_KEYS={"tab_home","tab_fly","tab_player","tab_combat","tab_visual","tab_atmo","tab_misc","tab_config","tab_scripthub","tab_tween","tab_set","tab_log","tab_credit"}
local TAB_ICONS={"home","fly","player","combat","visual","atmo","misc","config","scripthub","tween","set","log","credit"}
tabBar=new("Frame",{Position=UDim2.fromOffset(0,H_OPEN-TAB_H),Size=UDim2.fromOffset(W,TAB_H),BackgroundColor3=C.Ink,BackgroundTransparency=0.45,BorderSizePixel=0,ZIndex=2},win)
new("Frame",{Size=UDim2.new(1,0,0,1),BackgroundColor3=C.White,BackgroundTransparency=0.9,BorderSizePixel=0},tabBar)
local TW=56
local tabScroll=new("ScrollingFrame",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=0,CanvasSize=UDim2.fromOffset(NTAB*TW,0),ScrollingDirection=Enum.ScrollingDirection.X},tabBar)
local indicator=new("Frame",{AnchorPoint=Vector2.new(0.5,0),Position=UDim2.fromOffset(TW/2,0),Size=UDim2.fromOffset(34,3),BackgroundColor3=C.White,BorderSizePixel=0},tabScroll)
corner(indicator,2) tgrad(indicator,0)

local tabs={}
local function mkIcon(kind,parent)
	local h=new("Frame",{AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,5),Size=UDim2.fromOffset(16,16),BackgroundTransparency=1,BorderSizePixel=0},parent)
	local parts={}
	local function part(w,hh,x,y,rot,round)
		local f=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,hh),Rotation=rot or 0,BackgroundColor3=C.Muted,BorderSizePixel=0},h)
		corner(f,round or 2)
		table.insert(parts,f)
	end
	if kind=="home" then
		part(9,2,4.6,5.2,-38) part(9,2,11.4,5.2,38)
		part(2,6,3.5,11.5) part(2,6,12.5,11.5) part(11,2,8,14)
	elseif kind=="fly" then
		part(10,2,5,6,-53) part(10,2,11,6,53)
		part(10,2,5,11,-53) part(10,2,11,11,53)
	elseif kind=="log" then
		part(2,8,8,9) part(6.4,2,5.75,4.75,-45) part(6.4,2,10.25,4.75,45) part(12,2,8,14.5)
	elseif kind=="player" then
		part(5,5,8,3.5,0,3) part(9,5,8,9.5,0,2) part(2.5,4,6.5,14.5) part(2.5,4,9.5,14.5)
	elseif kind=="combat" then
		part(2,5,8,2.5) part(2,5,8,13.5) part(5,2,2.5,8) part(5,2,13.5,8) part(4,4,8,8,0,2)
	elseif kind=="visual" then
		part(8,2,5,6,-30) part(8,2,11,6,30) part(8,2,5,10,30) part(8,2,11,10,-30) part(4,4,8,8,0,2)
	elseif kind=="atmo" then
		part(6,6,8,8,0,3) part(2,3,8,2.5) part(2,3,8,13.5) part(3,2,2.5,8) part(3,2,13.5,8)
	elseif kind=="config" then
		part(12,2,8,2.5) part(12,2,8,13.5) part(2,12,2.5,8) part(2,12,13.5,8) part(6,3,8,5.5) part(6,2,8,11)
	elseif kind=="tween" then
		part(7,7,8,5,0,4) part(4,4,8,10,45,1) part(9,1.6,8,14.5)
	elseif kind=="scripthub" then
		part(8,8,6.5,6.5,0,3) part(5,2,12,12,45)
	elseif kind=="misc" then
		part(5,5,4.5,4.5,0,2) part(5,5,11.5,4.5,0,2) part(5,5,4.5,11.5,0,2) part(5,5,11.5,11.5,0,2)
	elseif kind=="credit" then
		part(12,2,8,8,0) part(12,2,8,8,90)
		part(11,2,8,8,45) part(11,2,8,8,-45)
	else
		part(12,2,8,3) part(12,2,8,8) part(12,2,8,13)
		part(5,5,5,3,0,3) part(5,5,11,8,0,3) part(5,5,6,13,0,3)
	end
	return parts
end
local function paintTab(t,on,instant)
	local col=on and T.A1 or C.Muted
	for _,p in ipairs(t.parts) do
		if instant then p.BackgroundColor3=col else tween(p,0.25,{BackgroundColor3=col}) end
	end
	if instant then t.lbl.TextColor3=col else tween(t.lbl,0.25,{TextColor3=col}) end
end
local function makeTab(idx)
	local b=new("TextButton",{Position=UDim2.fromOffset((idx-1)*TW,0),Size=UDim2.fromOffset(TW,TAB_H),BackgroundTransparency=1,Text="",AutoButtonColor=false,ClipsDescendants=true},tabScroll)
	local parts=mkIcon(TAB_ICONS[idx],b)
	local l=bindText(label({Position=UDim2.fromOffset(0,22),Size=UDim2.new(1,0,0,16),Text="",TextSize=10,TextColor3=C.Muted},b),TAB_KEYS[idx])
	local t={btn=b,parts=parts,lbl=l}
	tabs[idx]=t
	return t
end

-- cinematic tab transition: a themed panel sweeps over the pages and shows the logo + tab name
local trans=new("Frame",{Name="TabTransition",Size=UDim2.fromScale(1,1),Position=UDim2.fromScale(-1.1,0),BackgroundColor3=C.White,BorderSizePixel=0,Visible=false,ZIndex=40,ClipsDescendants=true},pagesHolder)
tgrad(trans,25)
new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=C.Ink,BackgroundTransparency=0.45,BorderSizePixel=0,ZIndex=41},trans)
local bandA=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(-0.3,0.5),Size=UDim2.fromOffset(34,420),Rotation=18,BackgroundColor3=C.White,BackgroundTransparency=0.8,BorderSizePixel=0,ZIndex=42},trans)
local bandB=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(-0.3,0.5),Size=UDim2.fromOffset(12,420),Rotation=18,BackgroundColor3=C.White,BackgroundTransparency=0.7,BorderSizePixel=0,ZIndex=42},trans)
local badge=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,-24),Size=UDim2.fromOffset(60,60),BackgroundColor3=C.Ink,BackgroundTransparency=0.1,BorderSizePixel=0,ZIndex=43},trans)
corner(badge,18)
stroke(badge,C.White,2,0.1)
local badgeScale=new("UIScale",{Scale=0},badge)
local xh=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(34,34),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=44},badge)
makeXMark(xh,"neon")
local nameL=label({AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0.5,16),Size=UDim2.fromOffset(290,26),Text="",TextSize=22,Font=Enum.Font.GothamBlack,TextColor3=C.White,TextTransparency=1,ZIndex=43},trans)
local nameStroke=tstroke(nameL,C.Ink,2)
local lineB=new("Frame",{AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0.5,50),Size=UDim2.fromOffset(0,2),BackgroundColor3=C.White,BorderSizePixel=0,ZIndex=43},trans)
corner(lineB,2)

local transTok=0
local function playTrans(idx)
	transTok=transTok+1
	local tok=transTok
	local function live() return alive and tok==transTok end
	nameL.Text=tr(TAB_KEYS[idx])
	if not trans.Visible then
		trans.Position=UDim2.fromScale(-1.1,0)
		trans.Visible=true
	end
	badgeScale.Scale=0
	xh.Rotation=-180
	nameL.TextTransparency=1
	nameStroke.Transparency=1
	lineB.Size=UDim2.fromOffset(0,2)
	bandA.Position=UDim2.fromScale(-0.3,0.5)
	bandB.Position=UDim2.fromScale(-0.3,0.5)
	tween(trans,0.26,{Position=UDim2.fromScale(0,0)},Enum.EasingStyle.Quint)
	tween(bandA,0.75,{Position=UDim2.fromScale(1.3,0.5)},Enum.EasingStyle.Linear)
	task.delay(0.08,function()
		if live() then tween(bandB,0.7,{Position=UDim2.fromScale(1.3,0.5)},Enum.EasingStyle.Linear) end
	end)
	task.delay(0.24,function()
		if not live() then return end
		-- the panel fully covers the pages now: swap the page instantly underneath it
		for i=1,NTAB do pages[i].Position=UDim2.fromScale(i-idx,0) end
		tween(badgeScale,0.4,{Scale=1},Enum.EasingStyle.Back)
		tween(xh,0.55,{Rotation=0},Enum.EasingStyle.Back)
		tween(nameL,0.25,{TextTransparency=0})
		tween(nameStroke,0.25,{Transparency=0.35})
		tween(lineB,0.45,{Size=UDim2.fromOffset(120,2)},Enum.EasingStyle.Quint)
		sfx("ping",0.2,0.9+idx*0.14)
	end)
	task.delay(0.78,function()
		if not live() then return end
		tween(badgeScale,0.2,{Scale=0.7})
		tween(nameL,0.2,{TextTransparency=1})
		tween(nameStroke,0.2,{Transparency=1})
		tween(trans,0.28,{Position=UDim2.fromScale(1.1,0)},Enum.EasingStyle.Quint,Enum.EasingDirection.In)
		task.delay(0.3,function()
			if live() then trans.Visible=false end
		end)
	end)
end

function setTab(idx,noFx)
	local changed=(idx~=activeTab)
	activeTab=idx
	tween(indicator,0.35,{Position=UDim2.fromOffset((idx-0.5)*TW,0)},Enum.EasingStyle.Quint)
	local tx=math.clamp((idx-0.5)*TW-W/2,0,math.max(0,NTAB*TW-W))
	tween(tabScroll,0.35,{CanvasPosition=Vector2.new(tx,0)},Enum.EasingStyle.Quint)
	for n,t in ipairs(tabs) do paintTab(t,n==idx,false) end
	if changed and not noFx and S.vfx and revealed then
		playTrans(idx)
	else
		for i=1,NTAB do tween(pages[i],0.4,{Position=UDim2.fromScale(i-idx,0)},Enum.EasingStyle.Quint) end
	end
end
for i=1,NTAB do makeTab(i) end
for n,t in ipairs(tabs) do
	t.btn.InputBegan:Connect(function(i) if isPress(i) then ripple(t.btn,i) end end)
	t.btn.Activated:Connect(function()
		if activeTab~=n then
			sfx("click",0.35,0.85+n*0.15)
			if n==13 then task.delay(S.vfx and 0.6 or 0.18,crPlay) end
		end
		setTab(n)
	end)
	paintTab(t,n==activeTab,true)
end
onTheme(function()
	for n,t in ipairs(tabs) do paintTab(t,n==activeTab,true) end
end)
for i=1,NTAB do pages[i].Position=UDim2.fromScale(i-activeTab,0) end
end -- [E:tabs]

-------------------------------------------------- RESIZE GRIP (bottom-right corner)
-- (block-scoped: only grip is needed outside)
local grip
do -- [S:grip]
grip=new("TextButton",{Name="ResizeGrip",AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,-2,1,-2),Size=UDim2.fromOffset(26,26),BackgroundTransparency=1,Text="",AutoButtonColor=false,ZIndex=30},win)
local gripBars={}
for _,b in ipairs({{19,19,6},{15,15,12},{11,11,18}}) do
	local f=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(b[1],b[2]),Size=UDim2.fromOffset(b[3],2),Rotation=-45,BackgroundColor3=C.Muted,BorderSizePixel=0,ZIndex=31},grip)
	corner(f,1)
	table.insert(gripBars,f)
end
local sizeTag=new("Frame",{AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,-34,1,-10),Size=UDim2.fromOffset(54,20),BackgroundColor3=C.Ink,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=31},win)
corner(sizeTag,10)
local sizeTagLbl=label({Size=UDim2.fromScale(1,1),Text="100%",TextSize=11,TextTransparency=1,ZIndex=32},sizeTag)

local resizing=false
local rsStart,rsScale0
local lastRsTick=0
local function gripColor(col)
	for _,b in ipairs(gripBars) do tween(b,0.2,{BackgroundColor3=col}) end
end
grip.MouseEnter:Connect(function() if not resizing then gripColor(T.A1) end end)
grip.MouseLeave:Connect(function() if not resizing then gripColor(C.Muted) end end)

local function endResize()
	if not resizing then return end
	resizing=false
	savePref("scale",uiScale.Scale)
	gripColor(C.Muted)
	tween(sizeTag,0.3,{BackgroundTransparency=1})
	tween(sizeTagLbl,0.3,{TextTransparency=1})
	-- keep the window on screen
	local s=screenSize()
	local sc=uiScale.Scale
	local p=anchor.Position
	local nx=math.clamp(p.X.Offset,0,math.max(0,s.X-W*sc))
	local ny=math.clamp(p.Y.Offset,0,math.max(0,s.Y-H_OPEN*sc))
	tween(anchor,0.25,{Position=UDim2.fromOffset(nx,ny)},Enum.EasingStyle.Quint)
end
grip.InputBegan:Connect(function(i)
	if isPress(i) and not resizing then
		resizing=true
		rsStart=i.Position
		rsScale0=uiScale.Scale
		gripColor(T.A1)
		sfx("tick",0.25,1.3)
		sizeTagLbl.Text=math.floor(rsScale0*100+0.5).."%"
		tween(sizeTag,0.2,{BackgroundTransparency=0.15})
		tween(sizeTagLbl,0.2,{TextTransparency=0})
		i.Changed:Connect(function()
			if i.UserInputState==Enum.UserInputState.End then endResize() end
		end)
	end
end)
connect(UIS.InputChanged,function(i)
	if resizing and isMove(i) then
		local d=i.Position-rsStart
		local s=screenSize()
		local maxS=math.max(MIN_SCALE,math.min(MAX_SCALE,(s.X-4)/W,(s.Y-4)/H_OPEN))
		local ns=math.clamp(rsScale0+(d.X/W+d.Y/H_OPEN)/2,MIN_SCALE,maxS)
		uiScale.Scale=ns
		sizeTagLbl.Text=math.floor(ns*100+0.5).."%"
		local now=os.clock()
		if now-lastRsTick>0.08 then
			lastRsTick=now
			sfx("tick",0.08,0.8+ns*0.6)
		end
	end
end)
end -- [E:grip]

-------------------------------------------------- FLY LOGIC + VFX
local bv,bg
local curVel=Vector3.new(0,0,0)
local controls
local fx,windSnd,baseFov
task.spawn(function()
	pcall(function()
		local ps=player:WaitForChild("PlayerScripts",5)
		local pm=ps and ps:WaitForChild("PlayerModule",5)
		if pm then controls=require(pm):GetControls() end
	end)
end)

local function getChar()
	local ch=player.Character
	if not ch then return end
	return ch,ch:FindFirstChild("HumanoidRootPart"),ch:FindFirstChildOfClass("Humanoid")
end

local function getMove(hum,cam)
	if controls then
		local ok,v=pcall(function() return controls:GetMoveVector() end)
		if ok and v then return v.X,-v.Z end
	end
	local md=hum.MoveDirection
	if md.Magnitude>0 then
		local l,r=cam.CFrame.LookVector,cam.CFrame.RightVector
		local fl,fr=Vector3.new(l.X,0,l.Z),Vector3.new(r.X,0,r.Z)
		if fl.Magnitude>0.01 and fr.Magnitude>0.01 then
			return md:Dot(fr.Unit),md:Dot(fl.Unit)
		end
	end
	return 0,0
end

local function destroyFx()
	if fx then
		for _,o in ipairs(fx.list) do
			if o and o.Parent then o:Destroy() end
		end
		fx=nil
	end
	if windSnd then
		windSnd:Destroy()
		windSnd=nil
	end
end

local function buildFx(hrp)
	destroyFx()
	local f={list={},trails={}}
	local cs=ColorSequence.new(T.A1,T.A2)
	for _,x in ipairs({-1.1,1.1}) do
		local a0=new("Attachment",{Position=Vector3.new(x,0.7,0.6)},hrp)
		local a1=new("Attachment",{Position=Vector3.new(x,-0.9,0.6)},hrp)
		local t=new("Trail",{
			Attachment0=a0,Attachment1=a1,Lifetime=0.55,FaceCamera=true,LightEmission=1,MinLength=0.05,Color=cs,
			Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0.15),NumberSequenceKeypoint.new(1,1)}),
			WidthScale=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(1,0)}),
			Enabled=false},hrp)
		table.insert(f.list,a0) table.insert(f.list,a1) table.insert(f.list,t)
		table.insert(f.trails,t)
	end
	f.emit=new("ParticleEmitter",{
		Rate=0,Lifetime=NumberRange.new(0.5,1.1),Speed=NumberRange.new(1,5),SpreadAngle=Vector2.new(180,180),
		Size=NumberSequence.new({NumberSequenceKeypoint.new(0,0.7),NumberSequenceKeypoint.new(1,0)}),
		Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0.1),NumberSequenceKeypoint.new(1,1)}),
		LightEmission=1,Color=cs,Rotation=NumberRange.new(0,360),RotSpeed=NumberRange.new(-90,90),
		EmissionDirection=Enum.NormalId.Back,LockedToPart=false},hrp)
	table.insert(f.list,f.emit)
	f.light=new("PointLight",{Color=T.A1,Brightness=0,Range=16,Shadows=false},hrp)
	table.insert(f.list,f.light)
	fx=f
end

onTheme(function()
	if fx then
		local cs=ColorSequence.new(T.A1,T.A2)
		for _,t in ipairs(fx.trails) do t.Color=cs end
		fx.emit.Color=cs
		fx.light.Color=T.A1
	end
end)

local function ringBurst(pos,size)
	if not S.vfx then return end
	local parent=workspace.CurrentCamera or workspace
	for n=1,2 do
		local d=size*(n==1 and 1 or 1.6)
		local p=new("Part",{
			Anchored=true,CanCollide=false,CanQuery=false,CanTouch=false,CastShadow=false,
			Material=Enum.Material.Neon,Color=(n==1) and T.A1 or T.A2,Shape=Enum.PartType.Cylinder,
			Size=Vector3.new(0.3,1,1),Transparency=0.3,
			CFrame=CFrame.new(pos)*CFrame.Angles(0,0,math.rad(90))},parent)
		TS:Create(p,TweenInfo.new(0.5+0.15*n,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{Size=Vector3.new(0.3,d,d),Transparency=1}):Play()
		Debris:AddItem(p,1)
	end
end

local function startFly()
	local _,hrp,hum=getChar()
	if not hrp or not hum or hum.Health<=0 then return false end
	local cam=workspace.CurrentCamera
	bv=new("BodyVelocity",{MaxForce=Vector3.new(9e9,9e9,9e9),Velocity=Vector3.new(0,0,0)},hrp)
	bg=new("BodyGyro",{MaxTorque=Vector3.new(9e9,9e9,9e9),P=9e4,D=1e3,CFrame=hrp.CFrame},hrp)
	hum.PlatformStand=true
	curVel=Vector3.new(0,14,0)
	baseFov=cam and cam.FieldOfView or 70
	buildFx(hrp)
	if S.vfx and fx then fx.emit:Emit(40) end
	ringBurst(hrp.Position,16)
	sfx("whoosh",0.5,1.5)
	windSnd=sounds.wind:Clone()
	windSnd.Looped=true
	windSnd.Volume=0
	windSnd.Parent=gui
	windSnd:Play()
	return true
end

local function stopFly(quiet)
	if bv then bv:Destroy() bv=nil end
	if bg then bg:Destroy() bg=nil end
	curVel=Vector3.new(0,0,0)
	touchVert=0
	destroyFx()
	local cam=workspace.CurrentCamera
	if cam and baseFov then
		if quiet then cam.FieldOfView=baseFov else tween(cam,0.5,{FieldOfView=baseFov}) end
	end
	local _,hrp,hum=getChar()
	if hrp then
		local l=hrp.CFrame.LookVector
		local flat=Vector3.new(l.X,0,l.Z)
		if flat.Magnitude>0.01 then hrp.CFrame=CFrame.new(hrp.Position,hrp.Position+flat) end
		hrp.Velocity=Vector3.new(0,0,0)
		if not quiet then
			ringBurst(hrp.Position,10)
			sfx("land",0.5,1)
		end
	end
	if hum then
		hum.PlatformStand=false
		hum:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
end

local function refreshToggle(on)
	flySwitch.set(on)
	tween(dot,0.2,{BackgroundColor3=on and T.A1 or C.Off})
	tween(statusLbl,0.2,{TextColor3=on and T.A1 or C.Muted})
	if uiVisible then tween(mainStroke,0.3,{Transparency=on and 0 or 0.35}) end
	tween(fbDot,0.25,{BackgroundTransparency=on and 0 or 1})
	statusLbl.Text=on and tr("on") or tr("off")
	if S.onFlyState then S.onFlyState(on) end
	if not on then
		dot.Size=UDim2.fromOffset(8,8)
		velLbl.Text="0 st/s"
	end
end

local function setFlying(state,quiet)
	if state==flying then return true end
	if state then
		if not startFly() then
			sfx("ping",0.4,0.6)
			toast(tr("t_fail"))
			return false
		end
	else
		stopFly(false)
	end
	flying=state
	refreshToggle(state)
	if not quiet then
		sfx("switch",0.6,state and 1.25 or 0.8)
		toast(state and tr("t_on") or tr("t_off"))
	end
	return true
end

-- used by the Quick Fly dial (tap on the icon)
function S.toggleFly() setFlying(not flying) end

-------------------------------------------------- BUTTONS / DRAG
toggleBtn.InputBegan:Connect(function(i) if isPress(i) then ripple(toggleBtn,i) end end)
toggleBtn.Activated:Connect(function() setFlying(not flying) end)

local dragging,dragStart,startPos=false,nil,nil
dragArea.InputBegan:Connect(function(i)
	if isPress(i) then
		dragging=true dragStart=i.Position startPos=anchor.Position
		i.Changed:Connect(function()
			if i.UserInputState==Enum.UserInputState.End then dragging=false end
		end)
	end
end)
connect(UIS.InputChanged,function(i)
	if dragging and isMove(i) then
		local d=i.Position-dragStart
		local s=screenSize()
		local sc=uiScale.Scale
		local x=math.clamp(startPos.X.Offset+d.X,-(W*sc-80),s.X-80)
		local y=math.clamp(startPos.Y.Offset+d.Y,0,s.Y-H_MIN*sc)
		anchor.Position=UDim2.fromOffset(x,y)
	end
end)

minBtn.Activated:Connect(function()
	minimized=not minimized
	sfx("click",0.35,minimized and 0.9 or 1.2)
	if minimized then
		grip.Visible=false
		tween(main,0.3,{Size=UDim2.fromOffset(W,H_MIN)},Enum.EasingStyle.Quint)
		tween(plusBar,0.2,{BackgroundTransparency=0})
		task.delay(0.3,function()
			if minimized then pagesHolder.Visible=false tabBar.Visible=false divider.Visible=false end
		end)
	else
		pagesHolder.Visible=true tabBar.Visible=true divider.Visible=true
		grip.Visible=true
		tween(main,0.4,{Size=UDim2.fromOffset(W,H_OPEN)},Enum.EasingStyle.Back)
		tween(plusBar,0.2,{BackgroundTransparency=1})
	end
end)

local cleaned=false
local function cleanup()
	if cleaned then return end
	cleaned=true
	alive=false
	if flying then
		flying=false
		stopFly(true)
	end
	destroyFx()
	for _,c in ipairs(conns) do c:Disconnect() end
	if blurFx then blurFx:Destroy() blurFx=nil end
	if loadGui then loadGui:Destroy() loadGui=nil end
end
gui.Destroying:Connect(cleanup)

closeBtn.Activated:Connect(function()
	if closing then return end
	closing=true
	sfx("switch",0.5,0.7)
	setFlying(false,true)
	tween(main,0.25,{Size=UDim2.fromOffset(W,0),BackgroundTransparency=1},Enum.EasingStyle.Quint,Enum.EasingDirection.In)
	tween(mainStroke,0.25,{Transparency=1})
	tween(fbScale,0.25,{Scale=0})
	task.delay(0.28,function() gui:Destroy() end)
end)

-------------------------------------------------- LOOP
local lastHud=0
local rimT=1
connect(RunService.RenderStepped,function(dt)
	local now0=os.clock()
	strokeGrad.Rotation=(now0*60)%360
	if fb.Visible then fbGrad.Rotation=(now0*80)%360 end
	if activeTab==13 and not minimized and uiVisible then
		crEmb.update(now0)
		crStrokeGrad.Rotation=(now0*50)%360
	end
	local frac=0
	if flying then
		local _,hrp,hum=getChar()
		local cam=workspace.CurrentCamera
		if not hrp or not hum or hum.Health<=0 or not bv or not bv.Parent or not cam then
			setFlying(false)
		else
			local right,fwd=getMove(hum,cam)
			local dir=cam.CFrame.RightVector*right+cam.CFrame.LookVector*fwd
			local vert=touchVert
			if not UIS:GetFocusedTextBox() then
				if UIS:IsKeyDown(Enum.KeyCode.Space) or UIS:IsKeyDown(Enum.KeyCode.E) then vert=vert+1 end
				if UIS:IsKeyDown(Enum.KeyCode.Q) or UIS:IsKeyDown(Enum.KeyCode.LeftControl) then vert=vert-1 end
			end
			dir=dir+Vector3.new(0,vert,0)
			if dir.Magnitude>1 then dir=dir.Unit end
			curVel=curVel:Lerp(dir*speed,math.clamp(dt*12,0,1))
			bv.Velocity=curVel
			bg.CFrame=cam.CFrame

			-- effects
			local vel=curVel.Magnitude
			frac=math.clamp(vel/200,0,1)
			local on=S.vfx
			if fx then
				for _,t in ipairs(fx.trails) do t.Enabled=on and vel>4 end
				fx.emit.Rate=on and frac*80 or 0
				fx.light.Brightness=on and (0.6+frac*1.8) or 0
			end
			if windSnd then
				windSnd.Volume=S.sfx and (0.45*frac*(S.volume/100)) or 0
				windSnd.PlaybackSpeed=0.7+frac*0.8
			end
			local fovT=on and (baseFov+frac*22) or baseFov
			cam.FieldOfView=cam.FieldOfView+(fovT-cam.FieldOfView)*math.min(1,dt*5)

			-- HUD
			local p=(math.sin(os.clock()*6)+1)/2
			dot.Size=UDim2.fromOffset(8+p*4,8+p*4)
			local now=os.clock()
			if now-lastHud>0.08 then
				lastHud=now
				velLbl.Text=math.floor(vel+0.5).." st/s"
			end
		end
	end
	local target=(flying and S.vfx) and (1-0.7*frac) or 1
	rimT=rimT+(target-rimT)*math.min(1,dt*6)
	for _,f in ipairs(rim) do
		f.BackgroundTransparency=rimT
		f.Visible=rimT<0.985
	end
end)

connect(player.CharacterAdded,function()
	if flying then
		flying=false
		bv,bg=nil,nil
		destroyFx()
		touchVert=0
		local cam=workspace.CurrentCamera
		if cam and baseFov then cam.FieldOfView=baseFov end
		refreshToggle(false)
	end
end)

-------------------------------------------------- LOADING SCREEN  (v3.0: bright cinematic intro, 5 bright palettes)
local function reveal()
	if revealed or not alive then return end
	revealed=true
	anchor.Visible=true
	tween(main,0.55,{Size=UDim2.fromOffset(W,H_OPEN)},Enum.EasingStyle.Back)
	setTab(1,true)
	if floatOn then
		fb.Visible=true
		fbScale.Scale=0
		task.delay(0.35,function()
			if alive and floatOn then tween(fbScale,0.5,{Scale=1},Enum.EasingStyle.Back) end
		end)
	end
end

-- styleIdx picks one of the bright palettes (Settings > Loading screen)
-- preview=true plays a shorter version (Settings > Preview) and never touches the real UI
function runLoader(styleIdx,preview)
	local sid=(LSTYLES[styleIdx] and styleIdx) or 1
	local P=LSTYLES[sid].P
	local function wt(s) task.wait(preview and s*0.5 or s) end

	local lg=new("ScreenGui",{Name="NeonFlyLoading",ResetOnSpawn=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,IgnoreGuiInset=true,DisplayOrder=200},playerGui)
	loadGui=lg
	blurFx=new("BlurEffect",{Name="NeonFlyBlur",Size=0},Lighting)
	tween(blurFx,0.6,{Size=14})
	local function liveL() return alive and lg.Parent~=nil end

	-- sky: a bright gradient, nothing dark anywhere
	local bd=new("CanvasGroup",{Size=UDim2.fromScale(1,1),BackgroundColor3=C.White,BackgroundTransparency=0,BorderSizePixel=0,GroupTransparency=1,Active=true},lg)
	grad(bd,P.top,P.bot,65)
	tween(bd,0.45,{GroupTransparency=0})

	------------------------------------------------ background layers
	-- soft drifting bokeh / clouds
	do
		local rnd=Random.new(7)
		local clouds=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,ClipsDescendants=true},bd)
		for n=1,12 do
			local d=rnd:NextInteger(140,440)
			local x,y=rnd:NextNumber(0,1),rnd:NextNumber(0,1)
			local k=n%3
			local col=(k==0) and P.a2 or ((k==1) and C.White or P.a1)
			local f=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(x,y),Size=UDim2.fromOffset(d,d),BackgroundColor3=col,BackgroundTransparency=(k==1) and 0.76 or 0.9,BorderSizePixel=0},clouds)
			corner(f,999)
			TS:Create(f,TweenInfo.new(rnd:NextNumber(6,12),Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Position=UDim2.fromScale(x+rnd:NextNumber(-0.08,0.08),y+rnd:NextNumber(-0.08,0.08))}):Play()
		end
	end
	-- sun rays that turn behind the emblem
	local rays=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.4),Size=UDim2.fromOffset(4,4),BackgroundTransparency=1,BorderSizePixel=0},bd)
	for k=0,13 do
		local pv=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(4,4),Rotation=k*(360/14),BackgroundTransparency=1,BorderSizePixel=0},rays)
		local r=new("Frame",{AnchorPoint=Vector2.new(0.5,1),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(60+(k%3)*40,2200),BackgroundColor3=C.White,BackgroundTransparency=0.8,BorderSizePixel=0},pv)
		new("UIGradient",{Rotation=90,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(0.5,0.6),NumberSequenceKeypoint.new(1,0)})},r)
	end
	-- light streaks flying across
	for n=1,7 do
		task.spawn(function()
			local rnd=Random.new(n*41+5)
			local f=new("Frame",{AnchorPoint=Vector2.new(0,0.5),BackgroundColor3=C.White,BorderSizePixel=0,Visible=false,Rotation=-14},bd)
			new("UIGradient",{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(1,0.15)})},f)
			task.wait(rnd:NextNumber(0,1.5))
			while liveL() do
				local len=rnd:NextInteger(140,360)
				local y=rnd:NextNumber(0.05,0.9)
				local dur=rnd:NextNumber(0.9,1.8)
				f.Size=UDim2.fromOffset(len,rnd:NextInteger(2,3))
				f.BackgroundTransparency=rnd:NextNumber(0.2,0.5)
				f.Position=UDim2.new(-0.2,-len,y,0)
				f.Visible=true
				tween(f,dur,{Position=UDim2.new(1.2,0,y+0.1,0)},Enum.EasingStyle.Linear)
				task.wait(dur+rnd:NextNumber(0.2,1.2))
			end
		end)
	end
	-- twinkling diamonds rising
	for n=1,34 do
		task.spawn(function()
			local rnd=Random.new(n*67+11)
			local sz=rnd:NextInteger(4,9)
			local pool={C.White,P.a1,P.a2,C.White}
			local d=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(sz,sz),Rotation=45,BackgroundColor3=pool[rnd:NextInteger(1,4)],BackgroundTransparency=1,BorderSizePixel=0},bd)
			task.wait(rnd:NextNumber(0,2.5))
			while liveL() do
				local x=rnd:NextNumber(0.03,0.97)
				local dur=rnd:NextNumber(5,10)
				d.Position=UDim2.fromScale(x,1.05)
				d.Rotation=45
				d.BackgroundTransparency=1
				tween(d,dur,{Position=UDim2.fromScale(x+rnd:NextNumber(-0.06,0.06),-0.05),Rotation=405},Enum.EasingStyle.Linear)
				tween(d,dur*0.2,{BackgroundTransparency=rnd:NextNumber(0.05,0.35)})
				task.wait(dur*0.8)
				tween(d,dur*0.2,{BackgroundTransparency=1})
				task.wait(dur*0.2)
			end
		end)
	end

	------------------------------------------------ HUD corner brackets + corner text
	local brackets,cornerTxt={},{}
	local function bracket(ax,ay)
		local h=new("Frame",{AnchorPoint=Vector2.new(ax,ay),Position=UDim2.new(ax,ax==0 and 20 or -20,ay,ay==0 and 20 or -20),Size=UDim2.fromOffset(0,0),BackgroundTransparency=1,BorderSizePixel=0},bd)
		new("Frame",{AnchorPoint=Vector2.new(ax,ay),Position=UDim2.fromScale(ax,ay),Size=UDim2.new(1,0,0,3),BackgroundColor3=P.deep,BackgroundTransparency=0.25,BorderSizePixel=0},h)
		new("Frame",{AnchorPoint=Vector2.new(ax,ay),Position=UDim2.fromScale(ax,ay),Size=UDim2.new(0,3,1,0),BackgroundColor3=P.deep,BackgroundTransparency=0.25,BorderSizePixel=0},h)
		table.insert(brackets,h)
	end
	bracket(0,0) bracket(1,0) bracket(0,1) bracket(1,1)
	local function cornerText(ax,ay,txt)
		local l=label({AnchorPoint=Vector2.new(ax,ay),Position=UDim2.new(ax,ax==0 and 62 or -62,ay,ay==0 and 19 or -19),Size=UDim2.fromOffset(170,14),Text=txt,TextSize=11,Font=Enum.Font.GothamBold,TextColor3=P.deep,TextTransparency=1,TextXAlignment=(ax==0) and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right},bd)
		table.insert(cornerTxt,l)
		return l
	end
	cornerText(0,0,"Xyclop Ultimate")
	cornerText(1,0,"v3.3")
	cornerText(0,1,"Code_Name_Xyclop")
	local stageLbl=cornerText(1,1,"00 / 04")

	------------------------------------------------ center stage (scales with the screen)
	local FH=470
	local EY=118
	local fit=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(360,FH),BackgroundTransparency=1,BorderSizePixel=0},bd)
	local sc=new("UIScale",{Scale=1},fit)

	-- white aura behind the emblem
	local auras={}
	for k,d in ipairs({380,270}) do
		local a=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0,EY),Size=UDim2.fromOffset(d,d),BackgroundColor3=C.White,BackgroundTransparency=(k==1) and 0.84 or 0.74,BorderSizePixel=0},fit)
		corner(a,999)
		auras[k]={f=a,d=d}
	end
	local E=makeEmblem(fit,200,UDim2.new(0.5,0,0,EY),P)

	-- title: white letters with a deep outline (always readable on a bright sky)
	local white=function() return C.White end
	local deepc=function() return P.deep end
	local L1=makeLetters(fit,"XYCLOP",54,Enum.Font.GothamBlack,238,6,white,360,P.deep,true)
	local L2=makeLetters(fit,"ULTIMATE",16,Enum.Font.GothamBold,304,12,deepc,360,nil,true)
	local sheenClip=new("Frame",{AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,236),Size=UDim2.fromOffset(340,68),BackgroundTransparency=1,BorderSizePixel=0,ClipsDescendants=true,ZIndex=20},fit)
	local sheen=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(-0.3,0,0.5,0),Size=UDim2.new(0,46,2,0),Rotation=20,BackgroundColor3=C.White,BackgroundTransparency=0.3,BorderSizePixel=0},sheenClip)
	new("UIGradient",{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(0.5,0),NumberSequenceKeypoint.new(1,1)})},sheen)
	local function sheenPass()
		sheen.Position=UDim2.new(-0.2,0,0.5,0)
		tween(sheen,0.9,{Position=UDim2.new(1.2,0,0.5,0)},Enum.EasingStyle.Quint)
	end

	local status=label({AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,336),Size=UDim2.fromOffset(360,18),Text="",TextSize=14,Font=Enum.Font.GothamBold,TextColor3=P.deep,TextTransparency=1},fit)
	tstroke(status,C.White,2)

	-- progress pill with a shimmer, a glowing head and a trail of sparks
	local BARW=320
	local track=new("Frame",{AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,364),Size=UDim2.fromOffset(BARW,16),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},fit)
	corner(track,999)
	local trackS=stroke(track,P.deep,1.5,1)
	local fill=new("Frame",{Size=UDim2.fromScale(0,1),BackgroundColor3=C.White,BorderSizePixel=0,ClipsDescendants=true},track)
	corner(fill,999)
	new("UIGradient",{Color=ColorSequence.new(P.a1,P.a2)},fill)
	local strip=new("Frame",{Position=UDim2.new(0,-60,0,0),Size=UDim2.new(0,50,1,0),BackgroundColor3=C.White,BorderSizePixel=0},fill)
	new("UIGradient",{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(0.5,0.1),NumberSequenceKeypoint.new(1,1)})},strip)
	TS:Create(strip,TweenInfo.new(1.0,Enum.EasingStyle.Linear,Enum.EasingDirection.Out,-1),{Position=UDim2.new(1,10,0,0)}):Play()
	local head=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0,0,0.5,0),Size=UDim2.fromOffset(32,32),BackgroundColor3=P.a1,BackgroundTransparency=0.6,BorderSizePixel=0,Visible=false},track)
	corner(head,999)
	local headDot=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(12,12),BackgroundColor3=C.White,BorderSizePixel=0},head)
	corner(headDot,999)
	local pct=label({AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,388),Size=UDim2.fromOffset(160,30),Text="0%",TextSize=26,Font=Enum.Font.GothamBlack,TextColor3=P.deep,TextTransparency=1},fit)
	tstroke(pct,C.White,2.5)

	-- tip pill
	local tipBg=new("Frame",{AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,428),Size=UDim2.fromOffset(350,28),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0},fit)
	corner(tipBg,14)
	local tip=label({Size=UDim2.fromScale(1,1),Text="",TextSize=12,Font=Enum.Font.GothamBold,TextColor3=P.deep,TextWrapped=true,TextTransparency=1},tipBg)
	task.spawn(function()
		local n=1
		while liveL() do
			tip.Text="✦  "..tr("tip"..n)
			tween(tipBg,0.3,{BackgroundTransparency=0.45})
			tween(tip,0.3,{TextTransparency=0})
			task.wait(2.3)
			tween(tipBg,0.3,{BackgroundTransparency=1})
			tween(tip,0.3,{TextTransparency=1})
			task.wait(0.4)
			n=n%9+1
		end
	end)

	local flash=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=C.White,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=50},bd)

	------------------------------------------------ effects
	-- confetti bursting out of the emblem, then falling
	local function confetti(n,power)
		local pool={P.a1,P.a2,C.White,P.deep,Color3.fromRGB(255,214,70),Color3.fromRGB(255,120,160)}
		local rnd=Random.new()
		for _=1,n do
			local ang=rnd:NextNumber(0,math.pi*2)
			local dist=rnd:NextNumber(0.4,1)*power
			local p=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0,EY),Size=UDim2.fromOffset(rnd:NextInteger(5,9),rnd:NextInteger(3,5)),Rotation=rnd:NextInteger(0,360),BackgroundColor3=pool[rnd:NextInteger(1,#pool)],BorderSizePixel=0,ZIndex=45},fit)
			local tx,ty=math.cos(ang)*dist,math.sin(ang)*dist
			local r0=p.Rotation
			tween(p,0.55,{Position=UDim2.new(0.5,tx,0,EY+ty),Rotation=r0+rnd:NextInteger(-200,200)},Enum.EasingStyle.Quint)
			task.delay(0.5,function()
				if p.Parent then
					tween(p,0.9,{Position=UDim2.new(0.5,tx*1.15,0,EY+ty+rnd:NextInteger(80,200)),BackgroundTransparency=1,Rotation=r0+rnd:NextInteger(-320,320)},Enum.EasingStyle.Quad,Enum.EasingDirection.In)
				end
			end)
			Debris:AddItem(p,1.6)
		end
	end
	-- a little spark leaving the head of the progress bar
	local function trailSpark(f)
		local rnd=Random.new()
		local s=rnd:NextInteger(3,6)
		local d=new("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(f,0,0.5,0),Size=UDim2.fromOffset(s,s),BackgroundColor3=(rnd:NextInteger(0,1)==0) and P.a1 or P.a2,BorderSizePixel=0,ZIndex=5},track)
		corner(d,999)
		tween(d,0.6,{Position=UDim2.new(f,rnd:NextInteger(-36,-6),0.5,rnd:NextInteger(-34,-10)),BackgroundTransparency=1,Size=UDim2.fromOffset(1,1)},Enum.EasingStyle.Quad)
		Debris:AddItem(d,0.7)
	end
	local function chord()
		sfx("ping",0.45,1.0)
		task.delay(0.07,function() sfx("ping",0.42,1.26) end)
		task.delay(0.14,function() sfx("ping",0.42,1.5) end)
		task.delay(0.21,function() sfx("ping",0.45,2.0) end)
	end

	-- a rising "charge up" sound: the wind loop gets louder and higher while loading
	local rise=sounds.wind:Clone()
	rise.Looped=true
	rise.Volume=0
	rise.PlaybackSpeed=0.6
	rise.Parent=lg
	rise:Play()
	local riseOn=true

	------------------------------------------------ per-frame driver
	local barOn,bob=false,false
	local shown,target=0,0
	local zoom,zoomT=1,1
	local sparkAcc=0
	local t0=os.clock()
	local lc=connect(RunService.RenderStepped,function(dt)
		local t=os.clock()-t0
		local s=screenSize()
		local fs=math.clamp(math.min(s.X/430,s.Y/500),0.45,1.35)
		zoom=zoom+(zoomT-zoom)*math.min(1,dt*7)
		sc.Scale=fs*zoom
		rays.Position=UDim2.new(0.5,0,0.5,(EY-FH/2)*sc.Scale)
		rays.Rotation=(t*6)%360
		E.update(t)
		for k,a in ipairs(auras) do
			local d=a.d*(1+0.04*math.sin(t*1.6+k))
			a.f.Size=UDim2.fromOffset(d,d)
		end
		if bob then
			for i,l in ipairs(L1) do
				l.Position=UDim2.fromOffset(0,math.sin(t*3+i*0.7)*3)
			end
		end
		shown=shown+(target-shown)*math.min(1,dt*4)
		if barOn then
			local f=math.clamp(shown,0,1)
			fill.Size=UDim2.fromScale(f,1)
			head.Position=UDim2.new(f,0,0.5,0)
			head.Visible=f>0.01
			head.BackgroundTransparency=0.6+0.15*math.sin(t*8)
			pct.Text=math.floor(f*100+0.5).."%"
			sparkAcc=sparkAcc+dt
			if sparkAcc>0.1 and f>0.02 and f<0.999 then
				sparkAcc=0
				trailSpark(f)
			end
		end
		if rise.Parent then
			rise.Volume=(S.sfx and riseOn) and (0.3*math.clamp(shown,0,1)*(S.volume/100)) or 0
			rise.PlaybackSpeed=0.6+math.clamp(shown,0,1)*1.1
		end
	end)
	loadConn=lc

	local function setStatus(txt)
		fade(status,0.12,1)
		task.delay(0.12,function()
			if not alive or not status.Parent then return end
			status.Text=txt
			fade(status,0.22,0)
		end)
	end
	local NOTES={1.0,1.26,1.5,2.0}
	local function setStage(n,tg)
		target=tg
		stageLbl.Text=string.format("%02d / 04",n)
		setStatus(tr("ld"..n))
		sfx("ping",0.32,NOTES[n])
		sfx("tick",0.3,0.8+n*0.15)
		shockwave(E.root,UDim2.fromScale(0.5,0.5),120,310,2,0.8,0,P,0.4)
		confetti(8+n*2,90+n*14)
	end
	-- letters drop in with a bounce, each with a rising tick
	local function dropLetters(list,step,pitch)
		for i,l in ipairs(list) do
			task.delay((i-1)*step,function()
				if not liveL() or not l.Parent then return end
				local ls=l:FindFirstChildOfClass("UIStroke")
				l.Position=UDim2.fromOffset(0,-28)
				sfx("tick",0.25,pitch+i*0.12)
				tween(l,0.5,{Position=UDim2.fromOffset(0,0),TextTransparency=0},Enum.EasingStyle.Back)
				if ls then tween(ls,0.4,{Transparency=0.15}) end
			end)
		end
	end

	------------------------------------------------ timeline
	wt(0.3)
	for _,b in ipairs(brackets) do tween(b,0.8,{Size=UDim2.fromOffset(34,34)},Enum.EasingStyle.Quint) end
	for _,l in ipairs(cornerTxt) do tween(l,0.6,{TextTransparency=0}) end
	sfx("tick",0.3,0.6)
	sfx("whoosh",0.3,1.7)
	wt(0.25)

	E.intro()
	sfx("whoosh",0.35,1.4)
	wt(0.35)
	sfx("ping",0.35,0.8)
	shockwave(E.root,UDim2.fromScale(0.5,0.5),90,400,3,1.0,0,P)
	task.spawn(function()
		task.wait(0.6)
		while liveL() do
			shockwave(fit,UDim2.new(0.5,0,0,EY),120,470,2,1.8,0,P,0.5)
			task.wait(1.3)
		end
	end)
	wt(0.5)

	dropLetters(L1,0.08,0.7)
	wt(0.55)
	sheenPass()
	sfx("whoosh",0.25,2.0)
	dropLetters(L2,0.045,1.2)
	wt(0.4)
	bob=true
	-- the bar fades in
	barOn=true
	tween(track,0.4,{BackgroundTransparency=0.45})
	tween(trackS,0.4,{Transparency=0.5})
	fade(pct,0.4,0)
	wt(0.3)

	setStage(1,0.22)
	wt(0.6)

	setStage(2,0.55)
	local list={}
	for _,snd in pairs(sounds) do table.insert(list,snd) end
	local done=preview and true or false
	if not preview then
		task.spawn(function()
			pcall(function() CP:PreloadAsync(list) end)
			done=true
		end)
	end
	wt(0.7)
	local tp=os.clock()
	while alive and not done and os.clock()-tp<4 do task.wait(0.05) end

	setStage(3,0.82)
	sheenPass()
	wt(0.6)

	setStage(4,1)
	wt(0.5)

	------------------------------------------------ finale
	shown=1 target=1
	wt(0.15)
	riseOn=false
	flash.BackgroundTransparency=0.25
	tween(flash,0.8,{BackgroundTransparency=1})
	shockwave(E.root,UDim2.fromScale(0.5,0.5),150,760,4,1.0,0,P)
	shockwave(E.root,UDim2.fromScale(0.5,0.5),120,1000,2.5,1.3,0.1,P)
	shockwave(E.root,UDim2.fromScale(0.5,0.5),100,860,1.5,1.5,0.2,P)
	burst(fit,UDim2.new(0.5,0,0,EY),30,P,280)
	confetti(70,300)
	sheenPass()
	chord()
	sfx("land",0.5,0.6)
	sfx("whoosh",0.4,1.2)
	for i,l in ipairs(L1) do
		task.delay((i-1)*0.05,function()
			if not liveL() or not l.Parent then return end
			tween(l,0.18,{Position=UDim2.fromOffset(0,-14)},Enum.EasingStyle.Quad)
			task.delay(0.18,function()
				if l.Parent then tween(l,0.3,{Position=UDim2.fromOffset(0,0)},Enum.EasingStyle.Bounce) end
			end)
		end)
	end
	bob=false
	zoomT=1.06
	wt(0.8)

	reveal()
	zoomT=1.5
	sfx("whoosh",0.4,1.0)
	tween(bd,0.8,{GroupTransparency=1})
	if blurFx then tween(blurFx,0.8,{Size=0}) end
	task.wait(0.85)
	lc:Disconnect()
	loadConn=nil
	lg:Destroy()
	loadGui=nil
	if blurFx then blurFx:Destroy() blurFx=nil end
end

local okL,errL=pcall(runLoader,loaderStyle,false)
if not okL then
	warn("[NeonFly] loader error: "..tostring(errL))
	if loadConn then loadConn:Disconnect() loadConn=nil end
	if loadGui then loadGui:Destroy() loadGui=nil end
	if blurFx then blurFx:Destroy() blurFx=nil end
	if loaderStyle~=1 and alive then
		okL,errL=pcall(runLoader,1,false)
		if not okL then warn("[NeonFly] fallback loader error: "..tostring(errL)) end
	end
end
if loadConn then loadConn:Disconnect() loadConn=nil end
if loadGui then loadGui:Destroy() loadGui=nil end
if blurFx then blurFx:Destroy() blurFx=nil end
reveal()
