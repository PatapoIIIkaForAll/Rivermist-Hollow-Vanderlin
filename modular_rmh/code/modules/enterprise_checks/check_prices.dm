/datum/enterprise_check/prices
	name = "Prices, markups and what guests think of them"
	name_ru = "Цены, наценка и что о ней думают гости"
	needs = list("guest_kinds")

/datum/enterprise_check/prices/conduct()
	var/mob/living/carbon/human/owner = stage.hire_owner()
	var/mob/living/carbon/human/worker = stage.hire(stage.get_staff_job(), owner)
	var/list/item
	for(var/list/candidate as anything in enterprise.get_known_items())
		if(candidate["department"] == ENTERPRISE_MENU_KITCHEN && candidate["price"] >= 20)
			item = candidate
			break
	CHECK_NEEDED(item, "There is no dish to price")
	var/dish_type = enterprise.menu_types[item["id"]]
	var/base = enterprise.get_base_price(enterprise.get_order_dish_price(dish_type))
	CHECK_SAME(item["base"], base, "The base price on the menu")
	CHECK_SAME(item["price"], base, "The price without a markup")
	CHECK_THAT(!use(enterprise, worker, "menu_markup", list("id" = item["id"], "value" = 120)), "A worker may set prices")
	for(var/list/pair as anything in list(list(75, 75), list(70, 75), list(80, 80), list(85, 90), list(100, 100), list(120, 120), list(150, 150), list(500, 150), list(-20, 75), list(102, 100)))
		use(enterprise, owner, "menu_markup", list("id" = item["id"], "value" = pair[1]))
		CHECK_SAME(enterprise.get_markup(dish_type), pair[2], "The markup after asking for [pair[1]]")
		CHECK_SAME(item["price"], max(round(base * pair[2] / 100, 1), 1), "The price at [pair[2]]%")
	var/list/opinions = list("75" = 1, "90" = 1, "100" = 0, "120" = 0, "130" = -1, "150" = -1)
	for(var/markup in opinions)
		use(enterprise, owner, "menu_markup", list("id" = item["id"], "value" = text2num(markup)))
		var/mob/living/simple_animal/enterprise_patron/guest = invite(goals = list(ENTERPRISE_PATRON_GOAL_TABLE))
		CHECK_NEEDED(settle(guest), "The guest has not sat down")
		guest.guest_mood = ENTERPRISE_MOOD_NEUTRAL
		var/datum/enterprise_order/table_service/order = new(guest, enterprise)
		guest.meal_order = order
		order.goal = guest.get_goal()
		order.set_dish(dish_type)
		order.start_waiting()
		CHECK_SAME(guest.guest_mood, opinions[markup], "The mood after an order at [markup]%")
		order.settled = TRUE
		guest.meal_order = null
		qdel(order)
		guest.leave()
	use(enterprise, owner, "menu_markup", list("department" = ENTERPRISE_MENU_BAR, "value" = 130))
	for(var/list/drink as anything in enterprise.get_department_items(ENTERPRISE_MENU_BAR))
		CHECK_SAME(enterprise.get_markup(enterprise.menu_types[drink["id"]]), 130, "The markup of [drink["name"]] after the whole bar was priced")
	use(enterprise, owner, "menu_markup", list("department" = ENTERPRISE_MENU_BAR, "value" = 100))
	use(enterprise, owner, "menu_markup", list("id" = item["id"], "value" = 100))

/datum/enterprise_check/looks
	name = "Looks and names of guests and workers"
	name_ru = "Облики и имена гостей и работников"
	needs = list("guest_kinds")
	place = CHECK_ON_PAPER

/datum/enterprise_check/looks/proc/dress(look, turf/spot, list/worn)
	var/mob/living/carbon/human/dummy/enterprise/dummy = new(spot)
	var/obj/effect/mob_spawn/enterprise_guest/spawner = new look(null, TRUE)
	spawner.special(dummy, dummy, preview_only = TRUE)
	spawner.equip(dummy)
	CHECK_THAT(spawner.is_covered(dummy, CHEST), "The look [look] has a bare chest")
	CHECK_THAT(spawner.is_covered(dummy, GROIN), "The look [look] has bare hips")
	for(var/obj/item/thing in dummy.get_all_contents())
		var/datum/qdel_item/record = SSgarbage.items[thing.type]
		if(isnull(worn[thing.type]))
			worn[thing.type] = record ? record.failures : 0
	qdel(spawner)
	qdel(dummy)

/datum/enterprise_check/looks/conduct()
	var/list/names = list()
	var/given = 0
	var/list/worn = list()
	var/made = 0
	var/turf/spot = locate(5, 5, 2)
	var/patience = SSgarbage.collection_timeout[GC_QUEUE_CHECK]
	SSgarbage.collection_timeout[GC_QUEUE_CHECK] = 10 SECONDS
	for(var/obj/effect/mob_spawn/enterprise_guest/look as anything in subtypesof(/obj/effect/mob_spawn/enterprise_guest))
		if(initial(look.abstract_type) == look || !initial(look.outfit))
			continue
		for(var/attempt in 1 to 3)
			var/name = enterprise_person_name(look)
			CHECK_THAT(istext(name) && length(name) > 2, "The look [look] gets the name [name]")
			names[name] = (names[name] || 0) + 1
			given++
		for(var/variant in 1 to ENTERPRISE_LOOK_VARIANTS)
			dress(look, spot, worn)
			made++
		CHECK_TICK
	var/repeated = 0
	for(var/name in names)
		if(names[name] > 1)
			repeated++
	log_world("ENTERPRISE CHECK: looks dressed: [made], names: [length(names)] different, [repeated] met more than once; for example [jointext(names.Copy(1, min(length(names), 25)), ", ")]")
	CHECK_THAT(length(names) * 2 >= given, "Of [given] names only [length(names)] are different")
	sleep(25 SECONDS)
	SSgarbage.collection_timeout[GC_QUEUE_CHECK] = patience
	for(var/thing_type in worn)
		var/datum/qdel_item/record = SSgarbage.items[thing_type]
		CHECK_THAT(!record || record.failures <= worn[thing_type], "The garbage collector cannot take away [thing_type] after a look has been dressed")
	log_world("ENTERPRISE CHECK: worn things watched by the garbage collector: [length(worn)]")
