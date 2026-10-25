-- SOPIcons (ReplicatedStorage ModuleScript) — Tab, lane C, Oct 14 2026.
-- ONE table of the game's custom 2D icon asset ids (lane B draws + uploads them; night/ICON-IDS.json is the source).
-- Regenerate the IDS block with:  python3 night/modules/Shared/sync_icons.py   (reads night/ICON-IDS.json)
-- An id of 0 = not uploaded yet: get() returns "" so an ImageLabel shows nothing instead of a broken image, and
-- every HUD draws its own fallback (a clean black-outlined white glyph made of Frames) until the real icon exists.
local Icons = {}

-- BEGIN IDS (generated)
Icons.IDS = {
	act_aim = 127406756791757, act_blessing = 88282825089516, act_boost = 104464473382828, act_dash = 138150454795198,
	act_drink = 85742175013351, act_grapple = 131863768849749, act_place = 118459659138410, act_shield = 76426023665041,
	act_slam = 80575361564956, act_sprint_off = 128315453358579, act_sprint_on = 123745204148510, act_sword = 108889973791888,
	act_throw = 117754224275146, act_use = 90257004801211, act_wind = 134233446558298, bp_claim_all = 129320673673458,
	bp_free = 118498297083427, bp_lock_premium = 91987292359106, bp_premium = 139749258229291, bp_tier_badge = 105018278195230,
	bp_tier_celestial = 110422511545524, bp_tier_gold = 134251669761298, cur_cash = 86574253232412, cur_cash_pile = 94656890437978,
	cur_cash_stack = 113864524578585, cur_roll = 132034209438504, cur_roll2 = 133169358013720, cur_roll3 = 116623951073670,
	cur_xp = 89540706322663, emo_fire = 82276656979110, emo_ghost = 117303900132002, emo_skull = 131233839199357,
	emo_smile = 101483661483412, emo_wave = 91337019424496, emo_zzz = 90627256642782, fx_bubble = 81434648127336,
	fx_bulb = 72676336828434, fx_burst = 122297289894991, fx_feather = 93624976240149, fx_ring = 96543115647296,
	fx_star4 = 99065666106233, hud_alive = 112165457602369, hud_crown = 91387803537919, hud_gift = 77095094093877,
	hud_ko = 111506393557292, hud_skull = 84972506199296, hud_splash = 112071342623441, hud_streak = 72559710570962,
	hud_timer = 80031726661097, hud_trophy = 125136464314563, hud_water = 129695365434330, pot_cash = 102893455034960,
	pot_celestial = 72363061850345, pot_legendary = 130084341271003, pot_luck = 124320132590486, pot_mythic = 80367979447570,
	pot_xp = 96652883009546, set_afk = 137890116920389, set_chat = 129627296048030, set_fx = 80462935077276,
	set_gear = 114627573158362, set_lowgfx = 73172175115230, set_motion = 97326325430723, set_music = 138299052046198,
	set_shake = 122922754035068, set_sound = 124739034029496, set_sound_off = 102595934077666, set_trade = 94953140015886,
	ui_arrow_l = 109230774621742, ui_arrow_r = 88441634407329, ui_book = 105367631010240, ui_calendar = 102489646177023,
	ui_check = 130526356070677, ui_eye = 123421863676139, ui_group = 96989933570121, ui_info = 90412071797549,
	ui_like = 70887214505299, ui_lock = 73745952581785, ui_pin = 109642256848720, ui_reticle = 76870209178185,
	ui_ribbon = 119576936164896, ui_scroll = 85472364967417, ui_skip = 86267072306115, ui_stamp = 90971163336434,
	ui_star_fav = 83348063130072,
}
-- END IDS

function Icons.id(name: string): number
	return tonumber(Icons.IDS[name]) or 0
end

function Icons.get(name: string?): string
	if not name then return "" end
	local id = Icons.id(name)
	if id > 0 then return "rbxassetid://" .. id end
	return ""
end

function Icons.has(name: string?): boolean
	return name ~= nil and Icons.id(name) > 0
end

return Icons
