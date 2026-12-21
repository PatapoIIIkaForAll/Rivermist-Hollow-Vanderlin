/datum/enterprise_check/large_tables
	name = "Large tables: joining, walls and bindings"
	name_ru = "Большие столы: стыки, стены и оковка"

/datum/enterprise_check/large_tables/conduct()
	check_forge()
	var/list/turf/pair = find_pair()
	CHECK_NEEDED(length(pair) == 2, "The house has no two free floor tiles side by side")
	var/obj/structure/table/wood/large_joined/left = new(pair[1])
	var/obj/structure/table/wood/large_joined/right = new(pair[2])
	left.smooth_icon()
	right.smooth_icon()
	CHECK_THAT(get_junction(left) & EAST, "The left table does not join the right one: [left.icon_state]")
	CHECK_THAT(get_junction(right) & WEST, "The right table does not join the left one: [right.icon_state]")
	CHECK_THAT(icon_exists(left.icon, left.icon_state), "There is no picture [left.icon_state]")
	CHECK_SAME(left.trim, null, "The binding of a new table")
	CHECK_THAT(left.can_bind(ENTERPRISE_TRIM_SILVER), "A plain table cannot be bound in silver")
	CHECK_SAME(left.bind_by_hand(ENTERPRISE_TRIM_SILVER), 2, "The tiles of the table bound at once")
	CHECK_SAME(right.trim, ENTERPRISE_TRIM_SILVER, "The binding of the other tile of the table")
	right.smooth_icon()
	CHECK_SAME(copytext(right.icon_state, -7), "_silver", "The end of the state of a table bound in silver")
	CHECK_THAT(icon_exists(right.icon, right.icon_state), "There is no picture [right.icon_state]")
	CHECK_SAME(right.name, "silver-bound table", "The name of a table bound in silver")
	CHECK_THAT(!right.can_bind(ENTERPRISE_TRIM_IRON), "A table bound in silver takes iron")
	var/datum/enterprise_furnishing/large_table/ladder = enterprise.get_furnishing(/obj/structure/table/wood/large_joined)
	CHECK_NEEDED(istype(ladder), "The large table has no ladder")
	ladder.dress(left, ENTERPRISE_LEVEL_GOLD)
	CHECK_SAME(left.trim, ENTERPRISE_TRIM_GOLD, "A table bound in silver in a golden room")
	ladder.dress(left, ENTERPRISE_LEVEL_IRON)
	CHECK_SAME(left.trim, ENTERPRISE_TRIM_SILVER, "A table bound in silver in an iron room")
	ladder.dress(left, ENTERPRISE_LEVEL_WOOD)
	CHECK_SAME(left.trim, ENTERPRISE_TRIM_SILVER, "A table bound in silver in a wooden room")
	qdel(right)
	left.smooth_icon()
	CHECK_THAT(!(get_junction(left) & EAST), "The table still joins a removed one: [left.icon_state]")
	qdel(left)
	check_wall()

/datum/enterprise_check/large_tables/proc/check_forge()
	var/list/recipes = list(
		/datum/anvil_recipe/tools/iron/table_binding = ENTERPRISE_TRIM_IRON,
		/datum/anvil_recipe/tools/silver/table_binding = ENTERPRISE_TRIM_SILVER,
		/datum/anvil_recipe/tools/gold/table_binding = ENTERPRISE_TRIM_GOLD,
	)
	for(var/datum/anvil_recipe/recipe as anything in recipes)
		var/obj/item/table_binding/made = initial(recipe.created_item)
		CHECK_THAT(ispath(made, /obj/item/table_binding), "[recipe] makes [made]")
		CHECK_SAME(initial(made.trim), recipes[recipe], "The metal of [made]")
		CHECK_THAT(icon_exists(initial(made.icon), initial(made.icon_state)), "[made] has no picture [initial(made.icon_state)]")

/datum/enterprise_check/large_tables/proc/check_wall()
	for(var/datum/enterprise_room/room as anything in enterprise.rooms)
		for(var/turf/spot as anything in room.turfs)
			if(!stage.is_free(spot))
				continue
			for(var/direction in GLOB.cardinals)
				if(!isclosedturf(get_step(spot, direction)))
					continue
				var/obj/structure/table/wood/large_joined/table = new(spot)
				table.smooth_icon()
				CHECK_THAT(get_junction(table) & direction, "A table does not reach the wall [dir2text(direction)] of it: [table.icon_state]")
				qdel(table)
				return
	CHECK_THAT(FALSE, "The house has no free floor by a wall")

/datum/enterprise_check/large_tables/proc/find_pair()
	for(var/datum/enterprise_room/room as anything in enterprise.rooms)
		for(var/turf/spot as anything in room.turfs)
			var/turf/next = get_step(spot, EAST)
			if(stage.is_free(spot) && stage.is_free(next))
				return list(spot, next)
	return list()

/datum/enterprise_check/large_tables/proc/get_junction(obj/structure/table/wood/large_joined/table)
	var/list/parts = splittext(table.icon_state, "-")
	if(length(parts) < 2)
		return NONE
	var/list/number = splittext(parts[2], "_")
	return text2num(number[1])
