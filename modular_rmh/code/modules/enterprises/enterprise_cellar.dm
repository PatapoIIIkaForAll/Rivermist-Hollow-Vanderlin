GLOBAL_LIST_INIT(enterprise_trait_registration, register_enterprise_traits())

/proc/register_enterprise_traits()
	GLOB.roguetraits[TRAIT_CELLARMAN] = span_info("I know casks. One look tells me what a barrel holds and how much of it is left.")
	if(islist(GLOB.traits_by_type[/mob]))
		GLOB.traits_by_type[/mob][TRAIT_CELLARMAN] = TRAIT_CELLARMAN
	GLOB.trait_name_map = null
	return list()

/obj/structure/fermentation_keg/examine(mob/user)
	. = ..()
	if(HAS_TRAIT(user, TRAIT_CELLARMAN))
		. += span_notice(get_cellarman_text(user))

/obj/structure/fermentation_keg/proc/get_cellarman_text(mob/user)
	var/russian = get_preferred_ui_language(user) == "ru"
	var/list/parts = list()
	for(var/datum/reagent/held as anything in reagents?.reagent_list)
		var/amount = round(held.volume, 0.1)
		if(amount > 0)
			parts += "[enterprise_shown_name(held.type, user)], [russian ? "[amount] ед." : UNIT_FORM_STRING(amount)]"
	for(var/crop_type in recipe_crop_stocks)
		var/list/stock = recipe_crop_stocks[crop_type]
		var/amount = islist(stock) ? stock["amount"] : stock
		if(amount)
			parts += "[enterprise_shown_name(crop_type, user)] x[amount]"
	if(!length(parts))
		return russian ? "Я вижу: бочка пуста." : "I can tell that the barrel is empty."
	return "[russian ? "Я вижу, что в бочке" : "I can tell what is in the barrel"]: [jointext(parts, "; ")]."
