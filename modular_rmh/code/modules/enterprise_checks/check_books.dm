/datum/enterprise_check/tables
	name = "Tables of levels, standings and moods"
	name_ru = "Таблицы уровней, сословий и настроений"
	place = CHECK_ON_PAPER
	var/list/by_level = list(
		"keg_caps",
		"kitchen_buffs",
		"kitchen_stats",
		"kitchen_stats_ru",
		"meal_moods",
		"rest_buffs",
		"rest_prices",
		"rest_stats",
		"rest_stats_ru",
		"stock_caps",
		"upgrade_costs",
	)
	var/list/by_level_with_bare = list(
		"drink_caps",
		"drink_slot_caps",
	)
	var/list/by_owner = list(
		"eviction_times",
		"menu_places",
		"patron_rent_percents",
		"player_shares",
		"whim_chances",
	)
	var/list/by_status = list(
		"favour_fees",
		"purses",
		"rowdy_chances",
		"status_shares",
		"thief_chances",
		"tip_shares",
		"tipsy_chances",
	)
	var/list/by_mood = list(
		"another_chances",
		"mood_payments",
		"tip_chances",
		"tip_sizes",
	)
	var/list/rising = list(
		"another_chances",
		"drink_caps",
		"drink_slot_caps",
		"favour_fees",
		"keg_caps",
		"menu_places",
		"mood_payments",
		"patron_rent_percents",
		"prestige_thresholds",
		"rest_prices",
		"stock_caps",
		"tip_chances",
		"tip_shares",
		"tip_sizes",
		"upgrade_costs",
	)

/datum/enterprise_check/tables/conduct()
	check_lengths(by_level, ENTERPRISE_MAX_LEVEL)
	check_lengths(by_level_with_bare, ENTERPRISE_MAX_LEVEL + 1)
	check_lengths(by_owner, length(enterprise.prestige_thresholds) + 1)
	check_lengths(by_status, ENTERPRISE_STATUS_NOBLE + 1)
	check_lengths(by_mood, ENTERPRISE_MOOD_GREAT - ENTERPRISE_MOOD_AGGRESSIVE + 1)
	for(var/name in rising)
		var/list/table = enterprise.vars[name]
		for(var/index in 2 to length(table))
			CHECK_THAT(table[index] >= table[index - 1], "The table [name] falls at the step [index]")
	for(var/list/shares as anything in enterprise.status_shares)
		CHECK_SAME(length(shares), ENTERPRISE_RENOWN_MAX + 1, "The length of a row of status_shares")
	for(var/list/limits as anything in enterprise.purses)
		CHECK_THAT(length(limits) == 2 && limits[1] > 0 && limits[1] <= limits[2], "A purse goes from [limits[1]] to [limits[2]]")
	for(var/index in 1 to ENTERPRISE_MAX_LEVEL)
		check_texts(enterprise.rest_stats[index], enterprise.rest_stats_ru[index], "The rest buff of the level [index]")
		check_texts(enterprise.kitchen_stats[index], enterprise.kitchen_stats_ru[index], "The kitchen buff of the level [index]")
	check_texts(enterprise.theft_from, enterprise.theft_from_ru, "The name of the house in the tracks")

/datum/enterprise_check/tables/proc/check_lengths(list/names, wanted)
	for(var/name in names)
		CHECK_SAME(length(enterprise.vars[name]), wanted, "The length of the table [name]")

/datum/enterprise_check/people
	name = "Jobs of the owner and the staff"
	name_ru = "Должности владельца и персонала"
	place = CHECK_ON_PAPER

/datum/enterprise_check/people/conduct()
	CHECK_NEEDED(length(enterprise.owner_jobs), "The house has no owner job")
	CHECK_THAT(SSjob.GetJobType(enterprise.owner_jobs[1]), "The owner job [enterprise.owner_jobs[1]] does not exist in the round")
	for(var/job_type in enterprise.owner_jobs | enterprise.manager_jobs | enterprise.staff_jobs)
		CHECK_THAT(ispath(job_type, /datum/job), "[job_type] is not a job")
	for(var/job_type in enterprise.owner_jobs)
		CHECK_THAT(job_type in enterprise.manager_jobs, "The owner job [job_type] does not run the house")
	CHECK_THAT(length(enterprise.get_own_lock_ids()), "The house has no locks of its own")
	for(var/page in enterprise.owner_pages)
		CHECK_THAT(page in enterprise.ledger_pages, "The owner page [page] is not in the book")

/datum/enterprise_check/blueprint
	name = "The test house knows every purpose"
	name_ru = "Учебный дом знает все назначения комнат"
	place = CHECK_ON_PAPER

/datum/enterprise_check/blueprint/conduct()
	var/datum/enterprise_blueprint/blueprint = get_enterprise_blueprint(enterprise.type)
	CHECK_NEEDED(blueprint, "There is no /datum/enterprise_blueprint for this enterprise: add one, and every check will cover it")
	for(var/row in 1 to blueprint.height)
		CHECK_SAME(length(blueprint.rows[row]), blueprint.width, "The length of the row [row] of the blueprint")
	var/list/unknown = blueprint.find_unknown_keys()
	CHECK_THAT(!length(unknown), "The blueprint uses unknown signs: [jointext(unknown, " ")]")
	var/list/known = list()
	for(var/datum/enterprise_room_template/template as anything in enterprise.get_room_templates())
		known[template.id] = TRUE
	for(var/purpose in blueprint.purposes)
		CHECK_THAT(known[purpose], "The blueprint asks for the unknown purpose [purpose]")
	if(!blueprint.every_purpose)
		return
	for(var/purpose in known)
		CHECK_THAT(blueprint.purposes[purpose], "The blueprint has no room for the purpose [purpose]: add one")

/datum/enterprise_check/templates
	name = "Purposes of rooms"
	name_ru = "Назначения комнат"
	place = CHECK_ON_PAPER

/datum/enterprise_check/templates/conduct()
	var/list/ids = list()
	var/datum/enterprise_room/room = new(1, enterprise)
	for(var/datum/enterprise_room_template/template as anything in enterprise.get_room_templates())
		CHECK_THAT(istext(template.id) && !(template.id in ids), "The purpose [template.type] has no id of its own")
		ids += template.id
		CHECK_THAT(template.name && template.name_ru, "The purpose [template.id] has no name")
		for(var/level in ENTERPRISE_LEVEL_BARE to ENTERPRISE_MAX_LEVEL)
			room.level = level
			var/list/english = template.get_effect(room, level, FALSE)
			var/list/russian = template.get_effect(room, level, TRUE)
			CHECK_THAT(length(english), "The purpose [template.id] gives nothing on the level [level]")
			CHECK_SAME(length(russian), length(english), "The lines about the purpose [template.id] on the level [level]")
			for(var/index in 1 to min(length(english), length(russian)))
				check_texts(english[index], russian[index], "The purpose [template.id] on the level [level]")
		CHECK_THAT(isnull(template.get_effect(room, ENTERPRISE_MAX_LEVEL + 1, FALSE)), "The purpose [template.id] describes a level above the last one")
	qdel(room)

/datum/enterprise_check/furnishings
	name = "Ladders of furniture"
	name_ru = "Лестницы мебели"
	place = CHECK_ON_PAPER

/datum/enterprise_check/furnishings/conduct()
	var/list/owners = list()
	for(var/family_type in subtypesof(/datum/enterprise_furnishing))
		var/datum/enterprise_furnishing/family = new family_type
		CHECK_SAME(length(family.tiers), ENTERPRISE_MAX_LEVEL, "The number of tiers of [family_type]")
		for(var/obj/member as anything in unique_list(family.kinds + family.tiers))
			if(!CHECK_THAT(ispath(member, /obj), "[family_type] lists [member], which is not a thing"))
				continue
			CHECK_THAT(!owners[member], "[member] belongs both to [family_type] and [owners[member]]")
			owners[member] = family_type
			CHECK_THAT(icon_exists(initial(member.icon), initial(member.icon_state)), "[member] has no picture [initial(member.icon_state)]")
		qdel(family)

/datum/enterprise_check/menu_book
	name = "Dishes and drinks of the menu"
	name_ru = "Блюда и напитки меню"
	place = CHECK_ON_PAPER

/datum/enterprise_check/menu_book/conduct()
	var/list/items = enterprise.get_menu_items()
	CHECK_SAME(length(items), length(enterprise.menu_types), "The number of menu types")
	var/list/names = list()
	for(var/index in 1 to length(items))
		var/list/item = items[index]
		var/what = "The menu item [item["name"]]"
		CHECK_SAME(item["id"], index, "[what]: the id")
		CHECK_THAT(item["department"] in enterprise.menu, "[what] is in the unknown department [item["department"]]")
		var/key = "[item["department"]] [item["name"]]"
		CHECK_THAT(!names[key], "[what] is listed twice")
		names[key] = TRUE
		CHECK_THAT(item["price"] > 0, "[what] costs [item["price"]]")
		CHECK_THAT(item["tier"] >= 0 && item["tier"] <= ENTERPRISE_ORDER_TOP_TIER, "[what] has the tier [item["tier"]]")
		if(item["department"] == ENTERPRISE_MENU_KITCHEN)
			CHECK_THAT(ispath(enterprise.menu_types[index], /obj/item/reagent_containers/food/snacks), "[what] is not food")
			CHECK_THAT(icon_exists(item["icon"], item["icon_state"]), "[what] has no picture [item["icon_state"]]")
		else
			CHECK_THAT(ispath(enterprise.menu_types[index], /datum/reagent/consumable), "[what] is not a drink")
	for(var/level in 0 to length(enterprise.prestige_thresholds))
		enterprise.set_owner_level(level)
		for(var/department in enterprise.get_departments(enterprise.menu))
			CHECK_THAT(length(enterprise.get_department_items(department)) > enterprise.get_menu_places(), "An owner of the level [level] has nothing to choose from in the [department] menu")
	for(var/drink_type in list(/datum/reagent/consumable/ethanol/gin, /datum/reagent/consumable/ethanol/rum))
		CHECK_SAME(enterprise.get_order_drink_tier(drink_type), 2, "The tier of [drink_type], which is distilled")

/datum/enterprise_check/handbook
	name = "Pictures of the handbook"
	name_ru = "Картинки книги трактирщика"
	house_types = list(/datum/enterprise/tavern)
	place = CHECK_ON_PAPER

/datum/enterprise_check/handbook/conduct()
	var/datum/asset/simple/enterprise_handbook/pictures = get_asset_datum(/datum/asset/simple/enterprise_handbook)
	CHECK_THAT(length(pictures.assets), "The handbook has no pictures")
	for(var/russian in list(FALSE, TRUE))
		var/rows = 0
		for(var/datum/enterprise_book_line/line as anything in enterprise_book_lines(russian))
			CHECK_THAT(line.since <= line.until, "A line in the chapter [line.chapter] of the handbook is never shown: [line.text]")
			var/mark = copytext(line.text, 1, 3)
			switch(mark)
				if("# ", "##")
					rows = 0
				if("! ")
					rows++
					CHECK_THAT(rows <= CHECK_SHEET_PICTURES, "A sheet in the chapter [line.chapter] of the handbook is longer than its page")
			var/list/keys = enterprise_book_picture_keys(line.text)
			for(var/key in keys)
				var/list/look = enterprise_book_look(key)
				CHECK_THAT(icon_exists(look["icon"], look["icon_state"]), "The handbook shows [key], which has no picture")
				CHECK_THAT(pictures.assets[enterprise_book_picture_name(key)], "The picture [key] of the handbook is not sent to the reader")
			if(mark == "= ")
				check_furniture(keys, line.chapter)

/datum/enterprise_check/handbook/proc/check_furniture(list/keys, level)
	var/list/improved = list()
	for(var/family_type in subtypesof(/datum/enterprise_furnishing))
		var/datum/enterprise_furnishing/family = new family_type
		var/look = json_encode(family.get_look(family.get_tier(level), level))
		if(look != json_encode(family.get_look(family.get_tier(level - 1), level - 1)))
			improved[look] = family_type
	for(var/key in keys)
		var/look = json_encode(enterprise_book_look(key))
		CHECK_THAT(improved[look], "The chapter [level] of the handbook shows [key], which does not improve there")
		improved -= look
	for(var/look in improved)
		CHECK_SAME(improved[look], /datum/enterprise_furnishing/candle, "The furniture the chapter [level] of the handbook forgets")

/datum/enterprise_check/guest_book
	name = "Kinds of guests"
	name_ru = "Виды гостей"
	place = CHECK_ON_PAPER

/datum/enterprise_check/guest_book/conduct()
	var/list/kinds = list()
	for(var/mob/living/simple_animal/enterprise_patron/patron_type as anything in enterprise.guest_kinds)
		var/kind = initial(patron_type.guest_kind)
		CHECK_THAT(istext(kind) && !(kind in kinds), "[patron_type] has no kind of its own")
		kinds += kind
		var/status = initial(patron_type.guest_status)
		CHECK_THAT(status >= ENTERPRISE_STATUS_RABBLE && status <= ENTERPRISE_STATUS_NOBLE, "[patron_type] has the status [status]")
	if(length(enterprise.guest_kinds))
		for(var/renown in 0 to ENTERPRISE_RENOWN_MAX)
			var/total = 0
			for(var/patron_type in enterprise.guest_kinds)
				total += enterprise.get_guest_weight(patron_type, renown)
			CHECK_THAT(total > 0, "Nobody comes to a house of the renown [renown]")
	var/list/known = list()
	for(var/enterprise_type in SSenterprises.enterprises)
		var/datum/enterprise/other = SSenterprises.enterprises[enterprise_type]
		known |= other.guest_kinds
	for(var/patron_type in typesof(/mob/living/simple_animal/enterprise_patron))
		CHECK_THAT(patron_type in known, "[patron_type] never comes to any house")
	for(var/obj/effect/mob_spawn/enterprise_guest/look as anything in subtypesof(/obj/effect/mob_spawn/enterprise_guest))
		if(initial(look.abstract_type) == look)
			continue
		CHECK_THAT(ispath(initial(look.outfit), /datum/outfit), "The look [look] has no outfit")
		CHECK_THAT(ispath(initial(look.mob_species), /datum/species), "The look [look] has no species")

/datum/enterprise_check/shift_book
	name = "Rules of shifts, pranks and neighbours"
	name_ru = "Правила смен, выходок и соседних заведений"
	needs = list("shift_types")
	place = CHECK_ON_PAPER

/datum/enterprise_check/shift_book/conduct()
	var/list/ids = list()
	for(var/list/rules as anything in enterprise.get_shift_rules())
		var/id = rules["id"]
		CHECK_THAT(istext(id) && !(id in ids), "A shift has no id of its own")
		ids += id
		var/datum/enterprise_shift/shift = enterprise.get_shift(id)
		CHECK_THAT(shift.interval > 0 && rules["crowd"] > 0, "The [id] shift lets nobody in")
		CHECK_THAT(rules["wait"] > 0 && rules["urgent_wait"] > 0 && rules["urgent_wait"] <= rules["wait"], "The [id] shift has odd waiting times")
		CHECK_THAT(length(rules["departments"]), "The [id] shift serves nothing")
		for(var/department in rules["departments"])
			CHECK_THAT(department in enterprise.menu, "The [id] shift serves from the unknown menu [department]")
	CHECK_SAME(length(ids), length(enterprise.shift_types), "The number of shifts")
	var/list/prank_ids = list()
	for(var/datum/enterprise_prank/prank as anything in enterprise.get_pranks())
		CHECK_THAT(istext(prank.id) && !(prank.id in prank_ids), "[prank.type] has no id of its own")
		prank_ids += prank.id
		CHECK_THAT(prank.weight > 0, "[prank.type] never happens")
		for(var/role in prank.roles)
			CHECK_THAT(role in ids, "[prank.type] is meant for the unknown shift [role]")
		var/datum/enterprise_prank/advance/advance = prank
		if(istype(advance) && advance.offer_ru)
			check_texts(advance.get_offer(FALSE), advance.get_offer(TRUE), "The offer of [prank.type]")
			CHECK_THAT(length(GLOB.enterprise_folk_lines[ENTERPRISE_PATRON_LINE_ADVANCE + advance.id]), "[prank.type] has nothing to say")
	var/list/purposes = list()
	for(var/datum/enterprise_room_template/template as anything in enterprise.get_room_templates())
		purposes += template.id
	var/list/annexes = enterprise.get_annexes()
	CHECK_SAME(length(annexes), length(enterprise.annex_types), "The number of neighbouring houses")
	for(var/id in annexes)
		var/datum/enterprise_annex/annex = annexes[id]
		for(var/purpose in annex.purposes)
			CHECK_THAT(purpose in purposes, "The neighbour [id] is known by the unknown purpose [purpose]")

/datum/enterprise_check/perks
	name = "What the owner level gives"
	name_ru = "Что даёт уровень владельца"
	place = CHECK_ON_PAPER

/datum/enterprise_check/perks/conduct()
	var/list/perks = enterprise.get_level_perks()
	CHECK_SAME(length(perks), length(enterprise.prestige_thresholds) + 1, "The number of owner levels")
	for(var/list/perk as anything in perks)
		for(var/key in perk)
			var/endless = key == "player_limit" && perk["id"] == length(enterprise.prestige_thresholds)
			CHECK_THAT(endless ? isnull(perk[key]) : isnum(perk[key]), "The perk [key] of the level [perk["id"]] is [show_value(perk[key])]")
	for(var/level in 0 to length(enterprise.prestige_thresholds))
		var/threshold = level ? enterprise.prestige_thresholds[level] : 0
		CHECK_SAME(enterprise.get_prestige_level(threshold), level, "The owner level for [threshold] earned")
	var/list/day = enterprise.get_day_data()
	CHECK_THAT(isnull(day) || (day["part"] && day["next"]), "The day has no parts")
	CHECK_THAT(length(json_encode(enterprise.ui_static_data(null))) > 2, "The still part of the book does not turn into JSON")
