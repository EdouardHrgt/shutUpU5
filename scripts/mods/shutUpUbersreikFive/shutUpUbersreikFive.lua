-- Shut Up, Ubersreik Five
-- Coupe des catégories de dialogues (voix + sous-titres), au choix dans les
-- options du mod (F4) :
--   * discussions entre héros (en mission et au Keep) ;
--   * narration de mission (Lohner, Olesya, PNJ, commentaires du niveau) ;
--   * réactions et capacités (objets ramassés, capacité de carrière...) ;
--   * annonces d'ennemis (« Gutter Runner ! », « Rat-Ogre ! »...).
-- Les répliques des boss eux-mêmes restent toujours actives.
--
-- Le blocage se fait seulement chez toi, au moment où le jeu joue la réplique :
-- les autres joueurs entendent toujours leurs dialogues.
local mod = get_mod("shutUpUbersreikFive")

-- TEST : écrit dans le journal du jeu chaque réplique jouée ou bloquée
-- (lignes [SUUF]). À mettre à false avant la publication.
local DEBUG_LOG = false

local function debug_log(text, ...)
	if DEBUG_LOG then
		print("[SUUF] " .. string.format(text, ...))
	end
end

-- Catégories de dialogues du jeu (DialogueSettings.dialogue_category_config).
local GROUPS = {
	block_heroes = {
		"casual_talk", "story_talk", "story_talk_vce", "story_talk_keep", "story_talk_must_reply",
		"casual_singing_01", "casual_singing_02", "casual_singing_03",
		"special_occasion", "special_occasion_interrupt", "mutator_special_occasion",
	},
	block_narration = {
		"level_talk", "level_talk_must_play", "level_talk_must_play_multiple",
		"level_talk_tutorial", "level_talk_tutorial_interrupt", "guidance",
		"npc_talk", "npc_talk_interrupt", "npc_talk_special", "npc_talk_interrupt_special",
		"cut_scene", "cut_scene_interrupt", "cut_scene_interrupt_two", "cut_scene_interrupt_three",
	},
	block_reactions = {
		"player_feedback", "player_feedback_reply", "seen_items", "activate_ability",
	},
	block_alerts = {
		"enemy_alerts", "enemy_alerts_high", "player_alerts", "player_alerts_boss",
		"player_alerts_overcharge_warning", "player_alerts_overcharge_explode",
	},
}


local blocked = {}

local function refresh_blocked()
	blocked = {}

	for setting_id, categories in pairs(GROUPS) do
		if mod:get(setting_id) ~= false then
			for _, category in ipairs(categories) do
				blocked[category] = true
			end
		end
	end
end

refresh_blocked()

mod.on_setting_changed = refresh_blocked

-- =====================================================================
-- Hook posé dès que la classe existe (chargée en entrant au Keep / en mission).
-- =====================================================================
local pending_hooks = {}

local function apply_pending_hooks()
	for i = #pending_hooks, 1, -1 do
		local entry = pending_hooks[i]
		local object = rawget(_G, entry.class_name)

		if type(object) == "table" and type(object[entry.method]) == "function" then
			mod[entry.kind](mod, object, entry.method, entry.callback)
			table.remove(pending_hooks, i)
		end
	end
end

local function hook_when_ready(kind, class_name, method, callback)
	pending_hooks[#pending_hooks + 1] = { kind = kind, class_name = class_name, method = method, callback = callback }
	apply_pending_hooks()
end

-- Le jeu appelle cette fonction chez chaque joueur pour jouer une réplique
-- (son + sous-titre). Si sa catégorie est coupée, on la laisse « jouer » en
-- silence : le jeu la marque comme jouée pour un personnage qui n'est pas le
-- tien, donc ni son ni sous-titre chez toi.
-- On ne saute PAS la fonction : chez l'hôte, elle note aussi qui est en train
-- de parler. Sans ça, l'hôte croit que personne ne parle, relance aussitôt
-- d'autres répliques, et ses invités les entendent en double (effet d'écho).
local SILENT_PROFILE = "shut_up_ubersreik_five"

hook_when_ready("hook", "DialogueSystem", "rpc_play_dialogue_event", function(func, self, channel_id, go_id, is_level_unit, dialogue_id, dialogue_index, ...)
	local dialogue_name = NetworkLookup.dialogues[dialogue_id]
	local dialogue = dialogue_name and self._dialogues and self._dialogues[dialogue_name]

	if not (dialogue and blocked[dialogue.category]) then
		debug_log("jouée : %s (%s)", tostring(dialogue_name), tostring(dialogue and dialogue.category))

		return func(self, channel_id, go_id, is_level_unit, dialogue_id, dialogue_index, ...)
	end

	debug_log("coupée : %s (%s)", tostring(dialogue_name), tostring(dialogue.category))

	local intended = dialogue.intended_player_profile

	dialogue.intended_player_profile = SILENT_PROFILE

	local ok, result = pcall(func, self, channel_id, go_id, is_level_unit, dialogue_id, dialogue_index, ...)

	dialogue.intended_player_profile = intended

	if not ok then
		error(result, 0)
	end

	return result
end)

-- Répliques déclenchées directement par le script de la carte (son + sous-titre),
-- hors système de catégories : rangées dans la narration de mission.
hook_when_ready("hook", "DialogueSystem", "trigger_sound_event_with_subtitles", function(func, self, sound_event, subtitle_event, speaker_name, ...)
	if blocked.level_talk then
		debug_log("bloquée (script de carte) : %s, %s", tostring(sound_event), tostring(speaker_name))

		return
	end

	debug_log("jouée (script de carte) : %s, %s", tostring(sound_event), tostring(speaker_name))

	return func(self, sound_event, subtitle_event, speaker_name, ...)
end)

-- Briefing de l'écran de chargement (Lohner/Olesya en quittant le Keep, et
-- textes des Tissages) : rangé dans la narration de mission. Sans événement
-- sonore, le jeu n'affiche pas non plus les sous-titres du chargement.
local function block_loading_briefing(func, self, ...)
	if blocked.level_talk then
		debug_log("briefing de chargement bloqué")

		return nil
	end

	debug_log("briefing de chargement joué")

	return func(self, ...)
end

hook_when_ready("hook", "StateLoading", "_trigger_sound_events", block_loading_briefing)
hook_when_ready("hook", "StateLoading", "_trigger_weave_sound_events", block_loading_briefing)

local retry_timer = 0

mod.update = function(dt)
	if #pending_hooks > 0 then
		retry_timer = retry_timer + dt

		if retry_timer >= 1 then
			retry_timer = 0
			apply_pending_hooks()
		end
	end
end

mod.on_game_state_changed = function()
	apply_pending_hooks()
end
