return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`Shut Up, Ubersreik Five` mod must be lower than Vermintide Mod Framework in your launcher's load order.")

		new_mod("shutUpUbersreikFive", {
			mod_script       = "scripts/mods/shutUpUbersreikFive/shutUpUbersreikFive",
			mod_data         = "scripts/mods/shutUpUbersreikFive/shutUpUbersreikFive_data",
			mod_localization = "scripts/mods/shutUpUbersreikFive/shutUpUbersreikFive_localization",
		})
	end,
	packages = {
		"resource_packages/shutUpUbersreikFive/shutUpUbersreikFive",
	},
}
