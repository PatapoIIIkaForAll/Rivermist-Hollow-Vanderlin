// Quiet Nest Draught: stops a body forming eggs for an hour; a Brimming Draught wakes it sooner.

/// Whether this body forms eggs on its own, in a womb or an ovipositor.
/mob/living/proc/forms_eggs()
	return (HAS_TRAIT(src, TRAIT_EGG_LAYER) && get_womb()) || get_working_ovipositor(src)

/datum/reagent/fluid_potion/quiet_nest
	name = "Quiet Nest Draught"
	description = "Stops the body forming eggs for an hour."
	color = "#b9c2a8"
	taste_description = "lavender and dry hay"
	scent_description = "lavender and dry hay"
	applied_effect = /datum/status_effect/buff/quiet_nest

/// Works whatever the fluid potion preference says, like the protective draughts.
/datum/reagent/fluid_potion/quiet_nest/try_take_effect(mob/living/carbon/drinker)
	return take_effect(drinker)

/datum/reagent/fluid_potion/quiet_nest/take_effect(mob/living/carbon/drinker)
	if(!drinker.forms_eggs())
		to_chat(drinker, span_notice("The draught settles, but there is no nest in me to quiet."))
		return TRUE
	return ..()

/// Whoever stilled their eggs can wake them, whatever the preference says about the rest of the draught.
/datum/reagent/fluid_potion/surge/try_take_effect(mob/living/carbon/drinker)
	drinker.remove_status_effect(/datum/status_effect/buff/quiet_nest)
	return ..()

/datum/status_effect/buff/quiet_nest
	id = "quiet_nest"
	duration = 1 HOURS
	tick_interval = STATUS_EFFECT_NO_TICK
	alert_type = /atom/movable/screen/alert/status_effect/buff/quiet_nest

/datum/status_effect/buff/quiet_nest/on_apply()
	. = ..()
	ADD_TRAIT(owner, TRAIT_STILLED_NEST, id)
	to_chat(owner, span_notice("A calm settles low in my belly. My body will form no eggs for a while."))

/datum/status_effect/buff/quiet_nest/on_remove()
	REMOVE_TRAIT(owner, TRAIT_STILLED_NEST, id)
	to_chat(owner, span_love("Something stirs low in my belly. My body will form eggs again."))
	return ..()

/atom/movable/screen/alert/status_effect/buff/quiet_nest
	name = "Quiet Nest"
	desc = "My body forms no eggs for a while. A Brimming Draught would wake it sooner."
	icon = 'modular_rmh/icons/mob/screen_alert.dmi'
	icon_state = "quiet_nest"

/obj/item/reagent_containers/glass/bottle/vial/quiet_nest
	name = "Quiet Nest Draught"
	desc = "A vial of pale, hay-scented liquid. The label shows an empty nest and reads: one sip, and for about an hour the body forms no eggs. Those already inside stay until they are laid. A Brimming Draught ends it sooner."
	fancy = TRUE
	list_reagents = list(/datum/reagent/fluid_potion/quiet_nest = 25)

/datum/alch_cauldron_recipe/quiet_nest
	recipe_name = "Quiet Nest Draught"
	smells_like = "lavender and dry hay"
	output_reagents = list(/datum/reagent/fluid_potion/quiet_nest = 25)
	required_essences = list(
		/datum/thaumaturgical_essence/cycle = 3,
		/datum/thaumaturgical_essence/order = 2,
	)

/datum/supply_pack/medicine/quiet_nest
	name = "Quiet Nest Draught"
	cost = 25
	contains = /obj/item/reagent_containers/glass/bottle/vial/quiet_nest

/datum/loadout_item/quiet_nest
	name = "Quiet Nest Draught"
	item_path = /obj/item/reagent_containers/glass/bottle/vial/quiet_nest
	point_cost = 1
