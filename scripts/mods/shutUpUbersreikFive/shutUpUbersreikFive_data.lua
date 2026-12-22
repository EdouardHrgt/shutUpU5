local mod = get_mod("shutUpUbersreikFive")

return {
	name = "Shut Up, Ubersreik Five",
	description = mod:localize("mod_description"),
	is_togglable = true,
	options = {
		widgets = {
			{ setting_id = "block_heroes", type = "checkbox", default_value = true },
			{ setting_id = "block_narration", type = "checkbox", default_value = true },
			{ setting_id = "block_reactions", type = "checkbox", default_value = true },
			{ setting_id = "block_alerts", type = "checkbox", default_value = false },
		},
	},
}
