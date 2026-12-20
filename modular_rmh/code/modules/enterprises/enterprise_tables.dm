#define ENTERPRISE_TABLE_NORTHEAST_JUNCTION (1<<4)
#define ENTERPRISE_TABLE_SOUTHEAST_JUNCTION (1<<5)
#define ENTERPRISE_TABLE_SOUTHWEST_JUNCTION (1<<6)
#define ENTERPRISE_TABLE_NORTHWEST_JUNCTION (1<<7)

/obj/structure/table/wood/large_joined
	icon = 'modular_rmh/icons/obj/structures/large_tables.dmi'
	icon_state = "largetable_wood"
	smoothing_flags = SMOOTH_BITMASK

/obj/structure/table/wood/large_joined/iron
	name = "iron-bound table"
	desc = "A heavy table of dark wood, its edges bound in iron and studded with rivets."
	icon_state = "largetable_iron"

/obj/structure/table/wood/large_joined/silver
	name = "silver-trimmed table"
	desc = "A table of dark wood with a band of silver running along its edges."
	icon_state = "largetable_silver"

/obj/structure/table/wood/large_joined/gold
	name = "gold-trimmed table"
	desc = "A table of dark wood edged with gilded bands and bright studs."
	icon_state = "largetable_gold"

/obj/structure/table/wood/large_joined/Destroy()
	QUEUE_SMOOTH_NEIGHBORS(src)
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

#undef ENTERPRISE_TABLE_NORTHEAST_JUNCTION
#undef ENTERPRISE_TABLE_SOUTHEAST_JUNCTION
#undef ENTERPRISE_TABLE_SOUTHWEST_JUNCTION
#undef ENTERPRISE_TABLE_NORTHWEST_JUNCTION
