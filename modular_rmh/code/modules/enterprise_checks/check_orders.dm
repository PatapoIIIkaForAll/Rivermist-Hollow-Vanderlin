/datum/enterprise_check/evening_order
	name = "An order at the table from the note to the payment"
	name_ru = "Заказ за столом: от записки до оплаты"
	needs = list("guest_kinds")

/datum/enterprise_check/evening_order/conduct()
	fill_menu()
	var/mob/living/simple_animal/enterprise_patron/guest = invite(goals = list(ENTERPRISE_PATRON_GOAL_ORDER))
	CHECK_NEEDED(seat_to_wait(guest), "The guest has not sat down to wait")
	var/datum/enterprise_order/order = guest.meal_order
	CHECK_THAT(order.dish_type && order.drink_type, "The order has no dish or no drink")
	var/obj/item/paper/enterprise_order/note = order.note?.resolve()
	CHECK_THAT(note && get_turf(note) == order.note_table, "There is no order note on the bar")
	GLOB.forced_ui_language = "en"
	var/note_en = order.get_note_text(guest)
	var/wish_en = order.get_wish_text(guest)
	GLOB.forced_ui_language = "ru"
	var/note_ru = order.get_note_text(guest)
	var/wish_ru = order.get_wish_text(guest)
	GLOB.forced_ui_language = null
	check_texts(note_en, note_ru, "The order note")
	check_texts(wish_en, wish_ru, "The wish of the guest")
	CHECK_THAT(findtext(note_ru, order.dish_name) && findtext(note_ru, "title="), "The note has no english name with a translation: [note_ru]")
	CHECK_SAME(note?.info, note_en, "The text of the note")
	CHECK_SAME(length(order.get_wants()), 2, "The pictures of what the guest wants")
	CHECK_THAT(order.deadline - world.time > enterprise.get_order_wait() - 1 MINUTES, "The guest is in too much of a hurry")
	check_board(order)

	guest.guest_mood = ENTERPRISE_MOOD_NEUTRAL
	var/bill = order.dish_price + order.drink_price * 25 / ENTERPRISE_ORDER_DRINK_PORTION
	var/turf/spot = order.get_nearest_spot()
	new order.dish_type(spot)
	CHECK_THAT(!order.check_served(), "The guest eats without the drink")
	var/obj/item/reagent_containers/glass/cup/cup = make_cup(spot, order.drink_type)
	CHECK_THAT(order.check_served(), "The guest does not see what was served")
	CHECK_SAME(order.state, ENTERPRISE_ORDER_STATE_MEAL, "The state of the order")
	order.swallow_rest()
	CHECK_THAT(!QDELETED(cup) && !cup.reagents.total_volume, "The cup holds [cup?.reagents?.total_volume] after the guest drank")
	CHECK_THAT(QDELETED(note), "The order note still lies on the bar")
	CHECK_THAT(order.bar in guest.vis_contents, "The meal has no progress bar")
	var/mood = guest.guest_mood
	var/purse = guest.purse
	CHECK_THAT(abs(order.bill - bill) < 0.1, "The bill is [order.bill] instead of [bill]")
	var/expected = max(round(order.bill * enterprise.get_mood_entry(enterprise.mood_payments, mood) / 100, 1), 1)
	var/earned = enterprise.book_balance
	finish_meal(guest)
	CHECK_SAME(enterprise.book_balance, earned + expected, "The book after the meal")
	CHECK_THAT(guest.purse <= purse - expected, "The guest has not paid from the purse")
	CHECK_THAT(isnull(guest.meal_order) && QDELETED(order), "The order is still there after the meal")
	CHECK_THAT(has_chronicle("order_served"), "The order is not in the chronicle")
	CHECK_THAT(length(enterprise.order_log) && enterprise.order_log[1]["served"], "The order is not in the log of the board")
	CHECK_THAT(!guest.table_set && !guest.buckled, "The guest still sits after the last goal")
	guest.leave()
	check_late_order()
	check_morning_order()

/datum/enterprise_check/evening_order/proc/check_board(datum/enterprise_order/order)
	for(var/russian in list(FALSE, TRUE))
		var/list/orders = enterprise.get_board_orders(russian)
		CHECK_SAME(length(orders), 1, "The orders on the board")
		CHECK_SAME(orders[1]["dish"], order.dish_name, "The dish on the board")
		CHECK_THAT(is_russian(orders[1]["dish_ru"]), "The board has no translation for [order.dish_name]")
	for(var/obj/structure/questboard/tavern/board in get_area_contents())
		var/list/shown = read_window(board, stage.hire(null, board))
		CHECK_SAME(length(shown["orders"]), 1, "The orders in the window of the board")
		return
	CHECK_THAT(FALSE, "There is no order board in the house")

/datum/enterprise_check/evening_order/proc/get_area_contents()
	var/list/found = list()
	for(var/datum/enterprise_floor/floor as anything in enterprise.floors)
		for(var/turf/member as anything in floor?.turfs)
			found += member.contents
	return found

/datum/enterprise_check/evening_order/proc/check_late_order()
	var/mob/living/simple_animal/enterprise_patron/guest = invite(goals = list(ENTERPRISE_PATRON_GOAL_ORDER))
	CHECK_NEEDED(seat_to_wait(guest), "The second guest has not sat down to wait")
	guest.guest_mood = ENTERPRISE_MOOD_NEUTRAL
	guest.meal_order.deadline = world.time
	guest.tend_order()
	CHECK_THAT(isnull(guest.meal_order), "The guest still waits for a late order")
	CHECK_SAME(guest.guest_mood, ENTERPRISE_MOOD_NEUTRAL - 1, "The mood after a late order")
	CHECK_THAT(has_chronicle("order_failed"), "The late order is not in the chronicle")
	guest.leave()

/datum/enterprise_check/evening_order/proc/check_morning_order()
	var/mob/living/simple_animal/enterprise_patron/guest = invite(goals = list(ENTERPRISE_PATRON_GOAL_ROOM))
	CHECK_NEEDED(settle(guest), "The lodger has not settled in")
	CHECK_SAME(enterprise.call_lodgers_to_order(100), 1, "The lodgers who came out to order")
	CHECK_SAME(guest.get_goal(), ENTERPRISE_PATRON_GOAL_ORDER, "The goal of a lodger in the morning")
	CHECK_NEEDED(seat_to_wait(guest), "The lodger has not sat down to wait")
	CHECK_THAT(guest.meal_order.morning && guest.lodging, "The morning order is not a morning one")
	guest.guest_mood = ENTERPRISE_MOOD_NEUTRAL
	guest.meal_order.fail()
	CHECK_SAME(guest.guest_mood, ENTERPRISE_MOOD_NEUTRAL, "The mood after a late morning order")
	if(!guest.leaving)
		CHECK_SAME(guest.get_goal(), ENTERPRISE_PATRON_GOAL_ROOM, "The goal of a lodger after the morning order")
	guest.leave()

/datum/enterprise_check/every_dish
	name = "Every dish and every drink can be served"
	name_ru = "Можно подать каждое блюдо и каждый напиток"
	needs = list("guest_kinds")

/datum/enterprise_check/every_dish/conduct()
	var/mob/living/simple_animal/enterprise_patron/guest = invite(goals = list(ENTERPRISE_PATRON_GOAL_TABLE))
	CHECK_NEEDED(settle(guest), "The guest has not sat down")
	guest.stay_until = INFINITY
	guest.leaves_at = INFINITY
	for(var/list/item as anything in enterprise.get_menu_items())
		check_item(guest, item)
		CHECK_TICK
	guest.leave()

/datum/enterprise_check/every_dish/proc/check_item(mob/living/simple_animal/enterprise_patron/guest, list/item)
	var/what = "The [item["department"]] item [item["name"]]"
	var/item_type = enterprise.menu_types[item["id"]]
	var/datum/enterprise_order/table_service/order = new(guest, enterprise)
	guest.meal_order = order
	order.goal = guest.get_goal()
	guest.guest_mood = ENTERPRISE_MOOD_NEUTRAL
	guest.purse = CHECK_PURSE
	guest.drunkenness = 0
	var/price = item["price"]
	if(item["department"] == ENTERPRISE_MENU_BAR)
		price = price * 25 / ENTERPRISE_ORDER_DRINK_PORTION
	if(item["department"] == ENTERPRISE_MENU_KITCHEN)
		order.set_dish(item_type)
	else
		order.set_drink(item_type)
	order.next_reminder = INFINITY
	order.start_waiting()
	guest.remarks.Cut()
	CHECK_SAME(order.state, ENTERPRISE_ORDER_STATE_WAIT, "[what]: the order before serving")
	CHECK_THAT(length(order.get_wants()), "[what] has no picture over the head")
	CHECK_THAT(serve(order), "[what] is not recognised on the table")
	order.swallow_rest()
	CHECK_THAT(abs(order.bill - price) <= 1, "[what] costs [price] on the menu and [order.bill] at the table")
	order.settled = TRUE
	guest.meal_order = null
	qdel(order)
	for(var/datum/enterprise_fixture/table as anything in guest.table_set?.tables)
		for(var/obj/item/left in table.home)
			if(!istype(left, /obj/item/plate))
				qdel(left)

/datum/enterprise_check/serving
	name = "Serving by hand, on a plate and the wrong thing"
	name_ru = "Подача из рук, на тарелке и не того"
	needs = list("guest_kinds")

/datum/enterprise_check/serving/proc/make_order(list/goals)
	RETURN_TYPE(/mob/living/simple_animal/enterprise_patron)
	var/mob/living/simple_animal/enterprise_patron/guest = invite(goals = goals)
	if(!seat_to_wait(guest))
		guest.leave()
		return null
	return guest

/datum/enterprise_check/serving/conduct()
	fill_menu()
	check_bar()
	check_plate()

/datum/enterprise_check/serving/proc/check_bar()
	var/mob/living/simple_animal/enterprise_patron/guest = make_order(list(ENTERPRISE_PATRON_GOAL_BAR))
	CHECK_NEEDED(guest, "The guest at the bar asks for nothing")
	var/mob/living/simple_animal/enterprise_patron/neighbour = make_order(list(ENTERPRISE_PATRON_GOAL_BAR))
	CHECK_NEEDED(neighbour, "The second guest at the bar asks for nothing")
	var/datum/enterprise_order/order = guest.meal_order
	var/mob/living/carbon/human/server = stage.hire(stage.get_staff_job(), stage.get_spot_by(guest))
	var/obj/item/reagent_containers/glass/cup/wrong = make_cup(get_turf(server), /datum/reagent/water)
	server.put_in_hands(wrong)
	CHECK_SAME(guest.item_interaction(server, wrong), ITEM_INTERACT_BLOCKING, "The answer to a wrong drink")
	CHECK_THAT(wrong in server.held_items, "The guest took a wrong drink")
	server.dropItemToGround(wrong, TRUE)
	qdel(wrong)
	var/obj/item/reagent_containers/glass/cup/little = make_cup(order.get_nearest_spot(), order.drink_type, ENTERPRISE_ORDER_DRINK_PORTION - 5)
	CHECK_THAT(!order.check_served(), "The guest is content with less than a portion")
	qdel(little)
	neighbour.meal_order.set_drink(order.drink_type)
	var/obj/item/reagent_containers/glass/cup/right = make_cup(get_turf(server), order.drink_type)
	server.put_in_hands(right)
	CHECK_SAME(guest.item_interaction(server, right), ITEM_INTERACT_SUCCESS, "The answer to the right drink")
	CHECK_THAT(order.check_served() || order.state == ENTERPRISE_ORDER_STATE_MEAL, "The guest does not drink what was handed over")
	neighbour.meal_order.check_served()
	CHECK_SAME(neighbour.meal_order.state, ENTERPRISE_ORDER_STATE_WAIT, "The order of a neighbour after someone else was served")
	guest.guest_mood = ENTERPRISE_MOOD_GREAT
	guest.rounds_had = ENTERPRISE_BAR_ROUNDS
	CHECK_SAME(order.server?.resolve(), server, "The one who served the guest")
	order.give_tip(5)
	CHECK_SAME(count_coins(list(server)), 5, "The coins of the one who served")
	finish_meal(guest)
	CHECK_THAT(enterprise.book_balance > 0, "The drink was not paid for")
	guest.leave()
	neighbour.leave()

/datum/enterprise_check/serving/proc/check_plate()
	var/mob/living/simple_animal/enterprise_patron/guest = make_order(list(ENTERPRISE_PATRON_GOAL_ORDER))
	CHECK_NEEDED(guest, "The guest at the table asks for nothing")
	var/datum/enterprise_order/order = guest.meal_order
	var/turf/spot = order.get_nearest_spot()
	new /obj/item/kitchen/fork(spot)
	CHECK_THAT(serve(order, TRUE), "The guest does not see a dish on a plate")
	guest.leave()
	var/mob/living/simple_animal/enterprise_patron/noble = make_order(list(ENTERPRISE_PATRON_GOAL_ORDER))
	CHECK_NEEDED(noble, "The next guest at the table asks for nothing")
	order = noble.meal_order
	order.wish = TRUE
	spot = order.get_nearest_spot()
	new order.dish_type(spot)
	CHECK_THAT(order.check_served(), "The guest does not eat without a drink that is only wished for")
	CHECK_THAT(!order.drunk, "The guest drank what was not there")
	make_cup(spot, order.drink_type)
	CHECK_THAT(order.check_served() && order.drunk, "The guest does not take the wished drink during the meal")
	noble.leave()

/datum/enterprise_check/menu_rules
	name = "Writing the menu and ordering past it"
	name_ru = "Составление меню и заказы мимо него"
	owner_level = 2
	needs = list("guest_kinds")

/datum/enterprise_check/menu_rules/conduct()
	var/mob/living/carbon/human/worker = stage.hire(stage.get_staff_job(), enterprise.ledgers[1])
	var/max_tier = enterprise.get_order_max_tier()
	var/list/allowed = list()
	var/list/forbidden = list()
	for(var/list/item as anything in enterprise.get_menu_items())
		if(item["department"] != ENTERPRISE_MENU_KITCHEN)
			continue
		if(item["tier"] <= max_tier)
			allowed += list(item)
		else
			forbidden += list(item)
	var/places = enterprise.get_menu_places()
	CHECK_NEEDED(length(allowed) > places, "There is nothing to choose from")
	var/whole = length(enterprise.get_offer(ENTERPRISE_MENU_KITCHEN))
	CHECK_SAME(whole, length(allowed), "The dishes of a house without a menu")
	if(length(forbidden))
		use(enterprise, worker, "menu_set", list("id" = forbidden[1]["id"], "listed" = TRUE))
		CHECK_SAME(length(enterprise.menu[ENTERPRISE_MENU_KITCHEN]), 0, "The menu after a dish above the owner's level")
	for(var/index in 1 to places)
		CHECK_THAT(!enterprise.is_menu_set(ENTERPRISE_MENU_KITCHEN), "The menu is ready too early")
		CHECK_THAT(use(enterprise, worker, "menu_set", list("id" = allowed[index]["id"], "listed" = TRUE)), "The dish [allowed[index]["name"]] cannot be listed")
		CHECK_SAME(length(enterprise.get_offer(ENTERPRISE_MENU_KITCHEN)), index, "The dishes guests choose from with [index] on the menu")
	CHECK_THAT(enterprise.is_menu_set(ENTERPRISE_MENU_KITCHEN), "The menu is not ready with [places] dishes")
	CHECK_SAME(length(enterprise.get_offer(ENTERPRISE_MENU_KITCHEN)), places, "The dishes guests choose from")
	CHECK_THAT(!use(enterprise, worker, "menu_set", list("id" = allowed[1]["id"], "listed" = TRUE)), "The same dish is listed twice")
	CHECK_THAT(!use(enterprise, worker, "menu_set", list("id" = allowed[places + 1]["id"], "listed" = TRUE)), "The menu takes more dishes than it has places")
	for(var/bad in list(0, -1, 1.5, "1", null, 1000000))
		use(enterprise, worker, "menu_set", list("id" = bad, "listed" = TRUE))
	CHECK_SAME(length(enterprise.menu[ENTERPRISE_MENU_KITCHEN]), places, "The menu after odd requests")
	CHECK_THAT(use(enterprise, worker, "menu_set", list("id" = allowed[1]["id"], "listed" = FALSE)), "A dish cannot be taken off")
	CHECK_THAT(use(enterprise, worker, "menu_set", list("id" = allowed[places + 1]["id"], "listed" = TRUE)), "The place that was freed cannot be filled")
	check_trimming(allowed)
	CHECK_THAT(use(enterprise, worker, "menu_clear", list("department" = ENTERPRISE_MENU_KITCHEN)), "The menu cannot be cleared")
	CHECK_SAME(length(enterprise.menu[ENTERPRISE_MENU_KITCHEN]), 0, "The menu after clearing it")
	use(enterprise, worker, "menu_clear", list("department" = "nonsense"))
	check_ready_items(worker)
	var/mob/living/simple_animal/enterprise_patron/poor = invite()
	var/list/offer = enterprise.get_offer(ENTERPRISE_MENU_KITCHEN)
	CHECK_THAT(isnull(enterprise.pick_from_offer(offer, poor, 0)), "A guest without money picks a dish")
	var/cheapest = enterprise.get_cheapest_price(offer)
	var/picked = enterprise.pick_from_offer(offer, poor, cheapest)
	CHECK_THAT(picked && enterprise.get_serving_price(picked) <= cheapest, "A guest picks a dish above the purse")
	check_whims(poor)
	poor.leave()

/datum/enterprise_check/menu_rules/proc/check_trimming(list/allowed)
	var/list/listing = enterprise.menu[ENTERPRISE_MENU_KITCHEN]
	var/list/plain = list(allowed[1]["id"], allowed[2]["id"])
	listing.Cut()
	listing += allowed[length(allowed)]["id"]
	listing += plain
	enterprise.set_owner_level(1)
	CHECK_SAME(json_encode(listing), json_encode(plain), "The menu after the owner's level fell")
	enterprise.set_owner_level(0)
	CHECK_SAME(length(listing), 0, "The dishes on the menu of a house without a kitchen")
	enterprise.set_owner_level(owner_level)
	listing += plain

/datum/enterprise_check/menu_rules/proc/check_whims(mob/living/simple_animal/enterprise_patron/guest)
	var/list/usual = enterprise.whim_chances
	for(var/department in enterprise.menu)
		enterprise.menu[department] = list()
		CHECK_THAT(enterprise.pick_order(department, guest, CHECK_PURSE), "A guest finds nothing in the [department] section that is not written yet")
	fill_menu()
	for(var/chance in list(0, 100))
		enterprise.whim_chances = list(chance)
		for(var/department in enterprise.menu)
			for(var/attempt in 1 to 10)
				var/picked = enterprise.pick_order(department, guest, CHECK_PURSE)
				CHECK_THAT(enterprise.get_known_item(enterprise.menu_types.Find(picked)), "A guest asks for [picked], which the house does not know yet")
				CHECK_SAME(!!enterprise.is_off_menu(department, picked), !!chance, "A guest orders past the [department] menu with the chance [chance]")
	var/cheapest = enterprise.get_cheapest_price(enterprise.get_offer(ENTERPRISE_MENU_KITCHEN))
	CHECK_THAT(enterprise.get_serving_price(enterprise.pick_order(ENTERPRISE_MENU_KITCHEN, guest, cheapest)) <= cheapest, "A guest orders past the menu above the purse")
	enterprise.whim_chances = usual

/datum/enterprise_check/menu_rules/proc/check_ready_items(mob/living/carbon/human/worker)
	var/list/listing = enterprise.menu[ENTERPRISE_MENU_KITCHEN]
	CHECK_THAT(!use(enterprise, worker, "menu_ready", list("department" = ENTERPRISE_MENU_KITCHEN)), "Dishes are listed although nothing is ready")
	var/list/turf/spots = enterprise.get_pass_turfs() | enterprise.get_bar_turfs()
	CHECK_NEEDED(length(spots), "There is no table for ready dishes")
	var/list/wanted = enterprise.get_department_items(ENTERPRISE_MENU_KITCHEN)[1]
	var/dish_type = enterprise.menu_types[wanted["id"]]
	var/obj/item/dish = new dish_type(spots[1])
	CHECK_THAT(use(enterprise, worker, "menu_ready", list("department" = ENTERPRISE_MENU_KITCHEN)), "A ready dish cannot be listed")
	CHECK_THAT((wanted["id"] in listing) && length(listing) == 1, "The menu after listing what is ready: [json_encode(listing)]")
	CHECK_THAT(!use(enterprise, worker, "menu_ready", list("department" = ENTERPRISE_MENU_KITCHEN)), "The same dish is listed twice")
	CHECK_THAT(!use(enterprise, worker, "menu_ready", list("department" = "nonsense")), "A department that is not there has a menu")
	var/mob/living/carbon/human/stranger = stage.hire(null, worker)
	listing.Cut()
	CHECK_THAT(!use(enterprise, stranger, "menu_ready", list("department" = ENTERPRISE_MENU_KITCHEN)), "A stranger writes the menu")
	for(var/list/item as anything in enterprise.get_department_items(ENTERPRISE_MENU_KITCHEN))
		if(item["id"] != wanted["id"] && enterprise.get_free_places(ENTERPRISE_MENU_KITCHEN))
			listing += item["id"]
	CHECK_THAT(!use(enterprise, worker, "menu_ready", list("department" = ENTERPRISE_MENU_KITCHEN)), "A ready dish is listed on a full menu")
	CHECK_SAME(length(listing), enterprise.get_menu_places(), "The full menu after the button of ready dishes")
	stage.dismiss(stranger)
	qdel(dish)
