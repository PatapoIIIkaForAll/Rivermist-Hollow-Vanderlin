/obj/item/paper/enterprise_order
	name = "order note"
	desc = "A note a guest has left for the house: what to bring to their table."
	var/datum/weakref/order_ref
	var/written

/obj/item/paper/enterprise_order/proc/write_down(datum/enterprise_order/order)
	order_ref = WEAKREF(order)
	written = order.get_note_text()
	info = written
	updateinfolinks()
	update_appearance(UPDATE_ICON_STATE)

/obj/item/paper/enterprise_order/rmh_reader_data(mob/user)
	. = ..()
	var/datum/enterprise_order/order = order_ref?.resolve()
	if(order && info == written)
		var/list/page = .["pages"][1]
		page["html"] = order.get_note_text(user)

/obj/effect/enterprise_meal_bar
	icon = 'icons/effects/progressbar.dmi'
	icon_state = "prog_bar_0"
	plane = ABOVE_HUD_PLANE
	appearance_flags = APPEARANCE_UI_IGNORE_ALPHA | KEEP_APART
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	pixel_y = 32

/datum/enterprise_order
	var/mob/living/simple_animal/enterprise_patron/patron
	var/datum/enterprise/enterprise
	var/goal = ENTERPRISE_PATRON_GOAL_ORDER
	var/state = ENTERPRISE_ORDER_STATE_NOTE
	var/morning = FALSE
	var/obj/item/reagent_containers/food/snacks/dish_type
	var/dish_name
	var/dish_price = 0
	var/datum/reagent/consumable/drink_type
	var/drink_name
	var/drink_price = 0
	var/list/drink_types
	var/wish = FALSE
	var/drunk = FALSE
	var/turf/note_table
	var/turf/note_spot
	var/datum/weakref/note
	var/deadline = 0
	var/meal_until = 0
	var/meal_time = ENTERPRISE_ORDER_MEAL_TIME
	var/meal_emote = "eats."
	var/list/meal_sounds = list('sound/misc/eat.ogg')
	var/thanks_line = ENTERPRISE_PATRON_LINE_ORDER_THANKS
	var/late_line = ENTERPRISE_PATRON_LINE_ORDER_LATE
	var/next_reminder = 0
	var/wish_step = 0
	var/next_wish = 0
	var/wait_time = 0
	var/urgent = FALSE
	var/settled = FALSE
	var/needs_cutlery = FALSE
	var/forgives_throws = FALSE
	var/request_line
	var/bill = 0
	var/list/turf/watched = list()
	var/list/obj/item/plates = list()
	var/obj/effect/enterprise_meal_bar/bar

/datum/enterprise_order/New(mob/living/simple_animal/enterprise_patron/patron, datum/enterprise/enterprise)
	src.patron = patron
	src.enterprise = enterprise
	RegisterSignal(patron, COMSIG_PARENT_QDELETING, PROC_REF(on_patron_gone))
	RegisterSignal(patron, COMSIG_LIVING_DEATH, PROC_REF(on_patron_gone))

/datum/enterprise_order/Destroy()
	unwatch()
	release_cup()
	hide_bar()
	drop_note()
	if(!settled)
		patron?.shift?.note_result(FALSE)
	if(patron)
		UnregisterSignal(patron, list(COMSIG_PARENT_QDELETING, COMSIG_LIVING_DEATH))
		if(patron.meal_order == src)
			patron.meal_order = null
	patron = null
	enterprise = null
	return ..()

/datum/enterprise_order/proc/on_patron_gone(datum/source)
	SIGNAL_HANDLER
	qdel(src)

/datum/enterprise_order/proc/get_note_text(mob/reader)
	var/russian = get_preferred_ui_language(reader) == "ru"
	var/translated = enterprise_translates(reader)
	var/minutes = round(enterprise.get_order_wait() / (1 MINUTES))
	var/where = patron.table_set?.room?.get_title(russian)
	var/dish = get_noted_name(dish_type, translated)
	var/drink = get_noted_name(drink_type, translated)
	if(russian)
		return "<b>Заказ</b><br>[capitalize(patron.name)][where ? ", стол в комнате «[where]»" : ""].[dish ? "<br>Блюдо: [dish]." : ""]<br>Напиток: [drink], не меньше [ENTERPRISE_ORDER_DRINK_PORTION] ед.[wish ? " По желанию, если найдётся." : ""]<br>Принесите на мой стол. Жду [minutes] мин."
	return "<b>An order</b><br>[capitalize(patron.name)][where ? ", at a table in [where]" : ""].[dish ? "<br>Dish: [dish]." : ""]<br>Drink: [drink], at least [ENTERPRISE_ORDER_DRINK_PORTION] ligulae.[wish ? " Only if the house has any." : ""]<br>Bring it to my table. I shall wait [minutes] minutes."

/datum/enterprise_order/proc/get_noted_name(named_type, translated)
	var/name = enterprise_name_of(named_type)
	return (name && translated) ? "<span title=\"[enterprise_name_of(named_type, TRUE)]\">[name]</span>" : name

/datum/enterprise_order/proc/choose_spot()
	var/datum/enterprise/house = enterprise
	note_spot = house.find_bar_stand(patron) || note_spot
	if(note_spot)
		note_table = house.get_bar_piece(note_spot) || note_table
	return note_spot

/datum/enterprise_order/proc/post_note()
	state = ENTERPRISE_ORDER_STATE_WAIT
	var/obj/item/paper/enterprise_order/paper = new(note_table)
	paper.write_down(src)
	note = WEAKREF(paper)
	patron.remark(ENTERPRISE_PATRON_LINE_ORDER_NOTE)
	log_game("[enterprise.name]: [patron.name] left an order for [dish_name ? "[dish_name] and " : ""][drink_name][wish ? ", the drink if there is any" : ""].")
	enterprise.guests_changed()

/datum/enterprise_order/proc/drop_note()
	var/obj/item/paper/enterprise_order/paper = note?.resolve()
	note = null
	if(!QDELETED(paper))
		qdel(paper)

/datum/enterprise_order/proc/get_wait()
	return wait_time || enterprise.get_order_wait()

/datum/enterprise_order/proc/get_portion()
	return ENTERPRISE_ORDER_DRINK_PORTION

/datum/enterprise_order/proc/can_repeat()
	return FALSE

/datum/enterprise_order/proc/get_dish_name(russian)
	return russian ? enterprise_name_of(dish_type, TRUE) : dish_name

/datum/enterprise_order/proc/get_drink_name(russian)
	return russian ? enterprise_name_of(drink_type, TRUE) : drink_name

/datum/enterprise_order/proc/get_title(russian)
	return get_dish_name(russian) || get_drink_name(russian)

/datum/enterprise_order/proc/is_off_menu()
	return enterprise.is_off_menu(ENTERPRISE_MENU_KITCHEN, dish_type) || enterprise.is_off_menu(ENTERPRISE_MENU_BAR, drink_type)

/datum/enterprise_order/proc/is_tended()
	return !QDELETED(src) && !QDELETED(patron) && patron.get_goal() == goal && patron.goal_stage == ENTERPRISE_PATRON_STAGE_STAY

/datum/enterprise_order/proc/set_dish(obj/item/reagent_containers/food/snacks/dish)
	dish_type = dish
	dish_name = initial(dish.name)
	dish_price = enterprise.get_serving_price(dish)
	note_price(dish, enterprise.get_order_dish_price(dish))

/datum/enterprise_order/proc/set_drink(datum/reagent/consumable/drink)
	drink_type = drink
	drink_name = initial(drink.name)
	drink_types = enterprise.order_drink_families[drink] || list(drink)
	drink_price = enterprise.get_portion_price(drink)
	note_price(drink, enterprise.get_order_drink_price(drink) * ENTERPRISE_ORDER_DRINK_PORTION)

/datum/enterprise_order/proc/start_waiting()
	deadline = world.time + get_wait()
	announce()
	watch()
	judge_prices()
	enterprise.guests_changed()
	if(!patron.leaving)
		remind()

/datum/enterprise_order/proc/get_served_turfs()
	if(goal == ENTERPRISE_PATRON_GOAL_BAR)
		return get_counter_turfs()
	var/list/turf/spots = list()
	var/datum/enterprise_seating/seating = patron.table_set
	for(var/datum/enterprise_fixture/fixture as anything in seating?.tables)
		var/obj/structure/table/table = fixture.get_present(seating.room)
		var/turf/spot = table ? get_turf(table) : fixture.home
		if(spot)
			spots |= spot
	return spots

/datum/enterprise_order/proc/watch()
	for(var/turf/spot as anything in get_served_turfs())
		if(spot in watched)
			continue
		watched += spot
		RegisterSignal(spot, COMSIG_ATOM_ENTERED, PROC_REF(on_table_entered))
		for(var/obj/item/thing in spot)
			if(is_platter(thing))
				watch_plate(thing)
	watch_trays()

/datum/enterprise_order/proc/unwatch()
	for(var/turf/spot as anything in watched)
		UnregisterSignal(spot, COMSIG_ATOM_ENTERED)
	watched.Cut()
	for(var/turf/spot as anything in tray_spots)
		UnregisterSignal(spot, COMSIG_ATOM_ENTERED)
	tray_spots.Cut()
	for(var/obj/item/plate as anything in plates)
		UnregisterSignal(plate, list(COMSIG_ATOM_ENTERED, COMSIG_PARENT_QDELETING))
	plates.Cut()

/datum/enterprise_order/proc/watch_plate(obj/item/plate)
	if(plate in plates)
		return
	plates += plate
	RegisterSignal(plate, COMSIG_ATOM_ENTERED, PROC_REF(on_plate_entered))
	RegisterSignal(plate, COMSIG_PARENT_QDELETING, PROC_REF(on_plate_gone))

/datum/enterprise_order/proc/on_table_entered(turf/source, atom/movable/arrived)
	SIGNAL_HANDLER
	if(isitem(arrived))
		handed = WEAKREF(arrived)
	if(is_platter(arrived))
		watch_plate(arrived)
	queue_check(arrived.throwing ? 5 : 1)

/datum/enterprise_order/proc/on_plate_entered(obj/item/source, atom/movable/arrived)
	SIGNAL_HANDLER
	var/turf/spot = get_turf(source)
	if((spot in watched) || (spot in tray_spots))
		queue_check()

/datum/enterprise_order/proc/on_plate_gone(obj/item/source)
	SIGNAL_HANDLER
	plates -= source
	UnregisterSignal(source, list(COMSIG_ATOM_ENTERED, COMSIG_PARENT_QDELETING))

/datum/enterprise_order/proc/queue_check(delay = 1)
	addtimer(CALLBACK(src, PROC_REF(look_over)), delay, TIMER_UNIQUE)

/datum/enterprise_order/proc/is_dish(obj/item/thing)
	return istype(thing, /obj/item/reagent_containers/food/snacks) && initial(thing.name) == dish_name

/datum/enterprise_order/proc/check_served()
	if(!is_tended())
		return FALSE
	if(state == ENTERPRISE_ORDER_STATE_MEAL)
		if(!wish || drunk)
			return FALSE
		var/obj/item/reagent_containers/late_drink = find_served(TRUE)
		if(!late_drink)
			return FALSE
		var/verdict = judge_drink(late_drink)
		patron.change_mood(verdict, verdict > 0 ? ENTERPRISE_MOOD_CAUSE_ORDER_GOOD : ENTERPRISE_MOOD_CAUSE_ORDER_BAD)
		start_drinking(late_drink)
		unwatch()
		return TRUE
	if(state != ENTERPRISE_ORDER_STATE_WAIT)
		return FALSE
	var/obj/item/reagent_containers/food/snacks/dish = dish_type ? find_served(FALSE) : null
	var/obj/item/reagent_containers/cup = drink_type ? find_served(TRUE) : null
	if((dish_type && !dish) || (drink_type && !cup && !wish) || (needs_cutlery && !has_cutlery()))
		return FALSE
	start_meal(dish, cup)
	return TRUE

/datum/enterprise_order/proc/start_meal(obj/item/reagent_containers/food/snacks/dish, obj/item/reagent_containers/cup)
	judge_service(dish, cup)
	if(!is_tended())
		return
	state = ENTERPRISE_ORDER_STATE_MEAL
	served_at = get_turf(dish || cup)
	meal_until = world.time + meal_time
	bill += dish_price
	if(dish)
		take_off_tray(dish, served_at)
		qdel(dish)
	if(cup)
		start_drinking(cup)
	if(!wish || drunk)
		unwatch()
	drop_note()
	if(meal_time)
		show_bar()
		set_bar(0)
	else
		hide_bar()
	if(dish || !cup)
		patron.manual_emote(meal_emote)
	playsound(patron, pick(meal_sounds), 50, TRUE)
	enterprise.guests_changed()

/datum/enterprise_order/proc/show_bar()
	if(bar)
		return
	bar = new
	patron.vis_contents += bar

/datum/enterprise_order/proc/set_bar(percent, tint)
	if(!bar)
		return
	var/wanted = "prog_bar_[clamp(round(percent, 5), 0, 100)]"
	if(bar.icon_state != wanted)
		bar.icon_state = wanted
	if(bar.color != tint)
		bar.color = tint

/datum/enterprise_order/proc/update_bar()
	if(state == ENTERPRISE_ORDER_STATE_MEAL && meal_time)
		set_bar(100 - (meal_until - world.time) * 100 / meal_time)
	else if(state == ENTERPRISE_ORDER_STATE_WAIT && urgent)
		show_bar()
		set_bar((deadline - world.time) * 100 / get_wait(), ENTERPRISE_ORDER_HURRY_COLOR)

/datum/enterprise_order/proc/hide_bar()
	if(!bar)
		return
	patron?.vis_contents -= bar
	QDEL_NULL(bar)

/datum/enterprise_order/proc/get_reward(paid)
	return enterprise.roll_tip(patron, paid)

/datum/enterprise_order/proc/finish()
	swallow_rest()
	if(QDELETED(src) || patron.leaving)
		return
	var/mob/living/simple_animal/enterprise_patron/eater = patron
	var/datum/enterprise/house = enterprise
	var/paid = bill > 0 ? eater.spend(max(round(bill * house.get_mood_entry(house.mood_payments, eater.guest_mood) / 100, 1), 1)) : 0
	var/tip = cup_lost ? 0 : eater.spend(get_reward(paid))
	log_game("[house.name]: [eater.name] had [get_title()][(dish_type && drunk) ? " with [drink_name]" : ""] and paid [paid][tip ? " with a tip of [tip]" : ""].")
	house.log_order(src, TRUE, paid || tip, tip)
	if(eater.robbed && paid < bill)
		eater.miss_purse()
	else if(!tip && !cup_lost)
		eater.mutter(eater.guest_mood < ENTERPRISE_MOOD_NEUTRAL ? ENTERPRISE_PATRON_LINE_SHORT_PAY : thanks_line)
	if(tip)
		give_tip(tip)
	eater.note_meal(src)
	house.earn(paid)
	settled = TRUE
	eater.shift?.note_result(TRUE, paid, tip)
	if(!cup_lost && wants_another() && order_again())
		qdel(src)
		return
	eater.end_order()
	eater.next_goal()

/datum/enterprise_order/proc/get_stay_chance()
	return morning ? 100 - enterprise.get_order_leave_chance() : ENTERPRISE_ORDER_STAY_CHANCE

/datum/enterprise_order/proc/fail()
	var/mob/living/simple_animal/enterprise_patron/waiter = patron
	var/datum/enterprise/house = enterprise
	var/stays = prob(get_stay_chance())
	var/forgiving = morning
	var/complaint = late_line
	log_game("[house.name]: [waiter.name] waited in vain for [get_title()] and [stays ? "stayed on" : "left"].")
	house.log_order(src, FALSE, 0)
	waiter.meals_missed++
	waiter.end_order()
	if(!forgiving)
		waiter.change_mood(-1, ENTERPRISE_MOOD_CAUSE_LATE)
	if(waiter.leaving)
		return
	waiter.mutter(complaint)
	if(stays)
		waiter.next_goal()
	else
		waiter.start_leaving()

/mob/living/simple_animal/enterprise_patron
	var/datum/enterprise_order/meal_order
	var/order_tried = FALSE
	var/morning_order = FALSE

/mob/living/simple_animal/enterprise_patron/proc/plan_order()
	if(meal_order || order_tried || !enterprise)
		return meal_order
	order_tried = TRUE
	meal_order = shift ? shift.make_order(src) : enterprise.make_order(src, morning_order)
	return meal_order

/mob/living/simple_animal/enterprise_patron/proc/end_order()
	order_tried = FALSE
	morning_order = FALSE
	free_table()
	QDEL_NULL(meal_order)

/mob/living/simple_animal/enterprise_patron/proc/abandon_order()
	if(meal_order)
		meal_order.settled = TRUE
	end_order()

/mob/living/simple_animal/enterprise_patron/proc/tend_order()
	var/datum/enterprise_order/order = meal_order
	if(!order || order.state == ENTERPRISE_ORDER_STATE_NOTE)
		if(!stay_until)
			stay_until = world.time + table_time
		else if(world.time >= stay_until)
			next_goal()
		return
	switch(order.state)
		if(ENTERPRISE_ORDER_STATE_WAIT)
			if(!order.deadline)
				order.start_waiting()
			else if(world.time >= order.deadline)
				order.fail()
			else
				order.remind()
				order.update_bar()
		if(ENTERPRISE_ORDER_STATE_MEAL)
			if(world.time >= order.meal_until)
				order.finish()
			else
				order.update_bar()
				order.keep_drinking()

/mob/living/simple_animal/enterprise_patron/proc/come_out_to_order()
	end_order()
	morning_order = TRUE
	goals.Insert(1, ENTERPRISE_PATRON_GOAL_ORDER)
	goal_stage = ENTERPRISE_PATRON_STAGE_SEEK
	stay_until = 0
	walk_until = 0
	stop_walking()
	leave_seat()

/mob/living/simple_animal/enterprise_patron/proc/get_order_data()
	if(!meal_order || get_goal() != meal_order.goal)
		return null
	return list(
		"state" = meal_order.state,
		"time_left" = meal_order.deadline ? max(meal_order.deadline - world.time, 0) : null,
		"morning" = meal_order.morning,
		"dish" = meal_order.dish_name,
		"dish_ru" = meal_order.get_dish_name(TRUE),
		"drink" = meal_order.drink_name,
		"drink_ru" = meal_order.get_drink_name(TRUE),
		"portion" = meal_order.get_portion(),
		"wish" = meal_order.wish,
		"urgent" = meal_order.urgent,
		"cutlery" = meal_order.needs_cutlery,
		"wait" = meal_order.get_wait(),
	)

/datum/ai_planning_subtree/enterprise_patron/find_table/order
	goal = ENTERPRISE_PATRON_GOAL_ORDER
	walk_type = /datum/ai_behavior/enterprise_patron_walk/order

/datum/ai_planning_subtree/enterprise_patron/find_table/order/SelectBehaviors(datum/ai_controller/controller, seconds_per_tick)
	var/mob/living/simple_animal/enterprise_patron/patron = controller.pawn
	if(!istype(patron))
		return
	if(patron.get_goal() != goal)
		if(patron.meal_order ? patron.meal_order.goal != patron.get_goal() : patron.order_tried)
			patron.end_order()
		return
	if(!patron.enterprise)
		return
	if(patron.goal_stage == ENTERPRISE_PATRON_STAGE_STAY)
		patron.tend_order()
		return SUBTREE_RETURN_FINISH_PLANNING
	var/datum/enterprise_order/order = patron.meal_order
	if(patron.goal_stage == ENTERPRISE_PATRON_STAGE_WALK && order?.state == ENTERPRISE_ORDER_STATE_NOTE && patron.z == order.note_table?.z && get_dist(patron, order.note_table) <= 1)
		patron.goal_stage = ENTERPRISE_PATRON_STAGE_SEEK
		patron.walk_until = 0
		patron.stop_walking()
		order.post_note()
		return SUBTREE_RETURN_FINISH_PLANNING
	return ..()

/datum/ai_planning_subtree/enterprise_patron/find_table/order/find_target(mob/living/simple_animal/enterprise_patron/patron)
	. = ..()
	if(!.)
		return
	var/datum/enterprise_order/order = patron.plan_order()
	if(order?.state != ENTERPRISE_ORDER_STATE_NOTE)
		return
	patron.claim_seat(null)
	return order.choose_spot()

/datum/ai_planning_subtree/enterprise_patron/find_table/order/nothing_found(mob/living/simple_animal/enterprise_patron/patron)
	if(!patron.morning_order)
		return ..()
	patron.mutter(ENTERPRISE_PATRON_LINE_NO_TABLE)
	patron.next_goal()

/datum/ai_behavior/enterprise_patron_walk/order/finish_action(datum/ai_controller/controller, succeeded, target_key)
	var/mob/living/simple_animal/enterprise_patron/patron = controller.pawn
	if(succeeded && istype(patron) && !QDELETED(patron) && patron.goal_stage == ENTERPRISE_PATRON_STAGE_WALK && patron.meal_order?.state == ENTERPRISE_ORDER_STATE_NOTE)
		patron.goal_stage = ENTERPRISE_PATRON_STAGE_SEEK
		patron.walk_until = 0
		patron.meal_order.post_note()
	return ..()

/datum/enterprise/proc/get_order_max_tier(level = owner_level)
	return clamp(level, 1, ENTERPRISE_ORDER_TOP_TIER)

/datum/enterprise/proc/get_order_wait(level = owner_level)
	return max(level, 1) * ENTERPRISE_ORDER_WAIT_PER_LEVEL

/datum/enterprise/proc/get_order_leave_chance(level = owner_level)
	return clamp(ENTERPRISE_ORDER_MORNING_LEAVE_BASE - ENTERPRISE_ORDER_MORNING_LEAVE_STEP * level, 0, 100)

/datum/enterprise/proc/get_order_morning_chance(level = owner_level)
	return level * ENTERPRISE_ORDER_MORNING_CHANCE

/datum/enterprise/proc/has_patron_room_left()
	var/list/lodging = get_lodging_data()
	return (lodging["taken"] + 1) * 2 <= lodging["rooms"]

/datum/enterprise/proc/make_order(mob/living/simple_animal/enterprise_patron/patron, morning)
	if(!find_bar_stand(patron) || patron.leaving || patron.enterprise != src)
		return null
	var/list/drinks = get_offer(ENTERPRISE_MENU_BAR)
	var/dish = pick_order(ENTERPRISE_MENU_KITCHEN, patron, patron.purse - get_cheapest_price(drinks))
	var/drink = null
	if(dish)
		drink = pick_from_offer(drinks, patron, patron.purse - get_serving_price(dish))
	else if(!length(get_offer(ENTERPRISE_MENU_KITCHEN)))
		drink = pick_order(ENTERPRISE_MENU_BAR, patron, patron.purse)
	if(!drink)
		patron.mutter(ENTERPRISE_PATRON_LINE_TOO_DEAR)
		return null
	var/datum/enterprise_order/order = new(patron, src)
	order.morning = morning
	if(dish)
		order.set_dish(dish)
	order.set_drink(drink)
	order.wish = dish && get_order_drink_tier(drink) >= ENTERPRISE_ORDER_WISH_TIER
	return order

/datum/enterprise/proc/send_lodgers_to_order()
	return call_lodgers_to_order(get_order_morning_chance())

/datum/enterprise/proc/call_lodgers_to_order(chance)
	if(chance <= 0)
		return 0
	var/count = 0
	for(var/mob/living/simple_animal/enterprise_patron/patron as anything in patrons)
		if(patron.leaving || !patron.lodging || patron.get_goal() != ENTERPRISE_PATRON_GOAL_ROOM || patron.goal_stage != ENTERPRISE_PATRON_STAGE_STAY || !prob(chance))
			continue
		patron.come_out_to_order()
		count++
	if(count)
		log_game("[name]: [count] of the lodgers came out to order.")
		guests_changed()
	return count
