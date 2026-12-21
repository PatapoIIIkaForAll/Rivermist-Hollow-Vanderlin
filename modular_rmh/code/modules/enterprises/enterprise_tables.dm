#define ENTERPRISE_TABLE_NORTHEAST_JUNCTION (1<<4)
#define ENTERPRISE_TABLE_SOUTHEAST_JUNCTION (1<<5)
#define ENTERPRISE_TABLE_SOUTHWEST_JUNCTION (1<<6)
#define ENTERPRISE_TABLE_NORTHWEST_JUNCTION (1<<7)
#define ENTERPRISE_TABLE_BIND_TIME (4 SECONDS)

/obj/structure/table/wood/large_joined
	icon = 'modular_rmh/icons/obj/structures/large_tables.dmi'
	icon_state = "largetable"
	smoothing_flags = SMOOTH_BITMASK
	var/trim
	var/hand_trim
	var/level_trim

/obj/structure/table/wood/large_joined/Destroy()
	QUEUE_SMOOTH_NEIGHBORS(src)
	return ..()

/obj/structure/table/wood/large_joined/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	var/obj/item/table_binding/binding = tool
	if(istype(binding) && !user.cmode && binding.try_bind(src, user))
		return ITEM_INTERACT_SUCCESS
	return ..()

/obj/structure/table/wood/large_joined/smooth()
	if(!smoothing_icon)
		smoothing_icon = initial(icon_state)
	var/junction = NONE
	var/tables = NONE
	for(var/direction in GLOB.cardinals)
		if(holds_joined_table(get_step(src, direction)))
			junction |= direction
			tables |= direction
		else if(closes_side(loc, direction))
			junction |= direction
	for(var/corner in GLOB.diagonals)
		var/upright = corner & (NORTH|SOUTH)
		var/sideways = corner & (EAST|WEST)
		if(!(junction & upright) || !(junction & sideways))
			continue
		if((tables & upright) && !closes_side(get_step(src, upright), sideways))
			continue
		if((tables & sideways) && !closes_side(get_step(src, sideways), upright))
			continue
		junction |= corner_junction(corner)
	set_smoothed_icon_state(junction)

/obj/structure/table/wood/large_joined/set_smoothed_icon_state(new_junction)
	icon_state = "[smoothing_icon]-[new_junction][trim ? "_[trim]" : ""]"

/obj/structure/table/wood/large_joined/proc/corner_junction(corner)
	switch(corner)
		if(NORTHEAST)
			return ENTERPRISE_TABLE_NORTHEAST_JUNCTION
		if(SOUTHEAST)
			return ENTERPRISE_TABLE_SOUTHEAST_JUNCTION
		if(SOUTHWEST)
			return ENTERPRISE_TABLE_SOUTHWEST_JUNCTION
		if(NORTHWEST)
			return ENTERPRISE_TABLE_NORTHWEST_JUNCTION
	return NONE

/obj/structure/table/wood/large_joined/proc/holds_joined_table(turf/place)
	var/static/list/joined_tables = typecacheof(list(
		/obj/structure/table/wood/large,
		/obj/structure/table/wood/large_alt,
		/obj/structure/table/wood/large_blue,
		/obj/structure/table/wood/large_joined,
		/obj/structure/table/wood/large_new,
	))
	if(!place)
		return FALSE
	for(var/obj/structure/table/table in place)
		if(table.anchored && !QDELETED(table) && joined_tables[table.type])
			return TRUE
	return FALSE

/obj/structure/table/wood/large_joined/proc/closes_side(turf/place, direction)
	var/turf/next = get_step(place, direction)
	if(!next || isclosedturf(next) || holds_joined_table(next))
		return TRUE
	if(locate(/obj/structure/window) in next)
		return TRUE
	for(var/obj/structure/fluff/railing/railing in place)
		if(railing.dir & direction)
			return TRUE
	var/backwards = REVERSE_DIR(direction)
	for(var/obj/structure/fluff/railing/railing in next)
		if(railing.dir & backwards)
			return TRUE
	return FALSE

/obj/structure/table/wood/large_joined/proc/get_trim_rank(metal)
	var/static/list/ranks = list(ENTERPRISE_TRIM_IRON, ENTERPRISE_TRIM_SILVER, ENTERPRISE_TRIM_GOLD)
	return ranks.Find(metal)

/obj/structure/table/wood/large_joined/proc/can_bind(metal)
	return get_trim_rank(metal) > get_trim_rank(trim)

/obj/structure/table/wood/large_joined/proc/set_level_trim(metal)
	level_trim = metal
	return show_trim()

/obj/structure/table/wood/large_joined/proc/bind_by_hand(metal)
	var/list/obj/structure/table/wood/large_joined/whole = get_whole_table()
	for(var/obj/structure/table/wood/large_joined/part as anything in whole)
		if(part.get_trim_rank(metal) > part.get_trim_rank(part.hand_trim))
			part.hand_trim = metal
			part.show_trim()
	return length(whole)

/obj/structure/table/wood/large_joined/proc/get_whole_table()
	var/list/obj/structure/table/wood/large_joined/whole = list(src)
	var/list/seen = list()
	seen[src] = TRUE
	var/position = 1
	while(position <= length(whole))
		var/obj/structure/table/wood/large_joined/current = whole[position]
		position++
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(current, direction)
			if(!next)
				continue
			for(var/obj/structure/table/wood/large_joined/neighbour in next)
				if(seen[neighbour] || QDELETED(neighbour) || !neighbour.anchored)
					continue
				seen[neighbour] = TRUE
				whole += neighbour
	return whole

/obj/structure/table/wood/large_joined/proc/show_trim()
	var/best = get_trim_rank(hand_trim) >= get_trim_rank(level_trim) ? hand_trim : level_trim
	var/changed = best != trim
	trim = best
	switch(trim)
		if(ENTERPRISE_TRIM_IRON)
			name = "iron-bound table"
			desc = "A heavy table of dark wood, its edges bound in iron and studded with rivets."
		if(ENTERPRISE_TRIM_SILVER)
			name = "silver-bound table"
			desc = "A table of dark wood with a band of silver running along its edges."
		if(ENTERPRISE_TRIM_GOLD)
			name = "gold-bound table"
			desc = "A table of dark wood edged with gilded bands and bright studs."
		else
			name = initial(name)
			desc = initial(desc)
	if(changed)
		QUEUE_SMOOTH(src)
	return changed

/obj/item/table_binding
	name = "iron table binding"
	desc = "Corner pieces, bands and rivets for binding the edges of a large table. Lay it on the table to fit it."
	icon = 'modular_rmh/icons/obj/structures/large_tables.dmi'
	icon_state = "binding_iron"
	w_class = WEIGHT_CLASS_SMALL
	sellprice = 30
	var/trim = ENTERPRISE_TRIM_IRON

/obj/item/table_binding/silver
	name = "silver table binding"
	icon_state = "binding_silver"
	sellprice = 70
	trim = ENTERPRISE_TRIM_SILVER

/obj/item/table_binding/gold
	name = "gold table binding"
	icon_state = "binding_gold"
	sellprice = 120
	trim = ENTERPRISE_TRIM_GOLD

/obj/item/table_binding/proc/try_bind(obj/structure/table/wood/large_joined/table, mob/living/user)
	var/russian = get_preferred_ui_language(user) == "ru"
	if(!table.can_bind(trim))
		to_chat(user, span_warning(russian ? "Этот стол уже окован не хуже." : "This table is already bound as well or better."))
		return FALSE
	var/yes = russian ? "Оковать" : "Bind"
	if(tgui_alert(user, russian ? "Оковать стол?" : "Bind the table?", name, list(yes, russian ? "Нет" : "No")) != yes)
		return FALSE
	if(QDELETED(src) || QDELETED(table) || user.get_active_held_item() != src || !user.Adjacent(table) || !table.can_bind(trim))
		return TRUE
	playsound(table, pick('sound/items/bsmith1.ogg', 'sound/items/bsmith2.ogg', 'sound/items/bsmith3.ogg', 'sound/items/bsmith4.ogg'), 70, TRUE)
	if(!do_after(user, ENTERPRISE_TABLE_BIND_TIME, table))
		return TRUE
	if(QDELETED(src) || QDELETED(table) || !table.can_bind(trim))
		return TRUE
	table.bind_by_hand(trim)
	playsound(table, pick('sound/items/bsmith1.ogg', 'sound/items/bsmith2.ogg', 'sound/items/bsmith3.ogg', 'sound/items/bsmith4.ogg'), 70, TRUE)
	user.visible_message(span_notice("[user] binds the table in [trim]."), span_notice(russian ? "Стол окован." : "The table is bound."))
	qdel(src)
	return TRUE

/datum/anvil_recipe/tools/iron/table_binding
	name = "Table Binding (iron)"
	recipe_name = "an iron binding for a large table"
	created_item = /obj/item/table_binding

/datum/anvil_recipe/tools/silver/table_binding
	name = "Table Binding (silver)"
	recipe_name = "a silver binding for a large table"
	created_item = /obj/item/table_binding/silver
	craftdiff = 2

/datum/anvil_recipe/tools/gold/table_binding
	name = "Table Binding (gold)"
	recipe_name = "a golden binding for a large table"
	created_item = /obj/item/table_binding/gold
	craftdiff = 2

#undef ENTERPRISE_TABLE_NORTHEAST_JUNCTION
#undef ENTERPRISE_TABLE_SOUTHEAST_JUNCTION
#undef ENTERPRISE_TABLE_SOUTHWEST_JUNCTION
#undef ENTERPRISE_TABLE_NORTHWEST_JUNCTION
#undef ENTERPRISE_TABLE_BIND_TIME
