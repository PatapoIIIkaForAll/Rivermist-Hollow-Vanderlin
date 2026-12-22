/datum/enterprise_order
	var/datum/weakref/hand_ref
	var/retry_at = 0

/datum/enterprise_order/proc/is_free_for(datum/enterprise_hand/hand)
	if(world.time < retry_at)
		return FALSE
	var/datum/enterprise_hand/other = hand_ref?.resolve()
	return !other || other == hand || !other.on_duty

/datum/enterprise_order/proc/can_be_filled()
	if(dish_type && !find_served(FALSE) && !enterprise.find_ready_dish(dish_type))
		return FALSE
	return !drink_type || wish || find_served(TRUE) || enterprise.has_drink(drink_types, get_portion())

/datum/enterprise_order/proc/gather(mob/living/worker)
	var/list/obj/item/gathered = list()
	var/obj/item/dish
	if(dish_type && !find_served(FALSE))
		dish = enterprise.find_ready_dish(dish_type)
		if(!dish)
			return null
	if(drink_type && !find_served(TRUE))
		var/obj/item/cup = enterprise.pour_drink(drink_types, get_portion(), worker)
		if(cup)
			gathered += cup
		else if(!wish)
			return null
	if(dish)
		dish.forceMove(worker)
		gathered += dish
	if(needs_cutlery && !has_cutlery())
		var/obj/item/kitchen/fork/fork = new(worker)
		ADD_TRAIT(fork, TRAIT_ENTERPRISE_HOUSEWARE, "house")
		gathered += fork
	return gathered

/datum/enterprise_order/proc/receive(mob/living/worker, list/obj/item/gathered)
	var/turf/table = get_nearest_spot()
	if(!table || !length(gathered))
		return FALSE
	for(var/obj/item/thing as anything in gathered)
		if(!QDELETED(thing))
			thing.forceMove(table)
	server = WEAKREF(worker)
	queue_check()
	return TRUE

/datum/enterprise/proc/get_waiting_orders(goal)
	var/list/datum/enterprise_order/found = list()
	for(var/mob/living/simple_animal/enterprise_patron/patron as anything in patrons)
		var/datum/enterprise_order/order = patron.meal_order
		if(order && order.goal == goal && order.state == ENTERPRISE_ORDER_STATE_WAIT && order.deadline && order.is_tended() && !istype(order, /datum/enterprise_order/special_drink))
			found += order
	return found

/datum/enterprise/proc/get_most_urgent(list/datum/enterprise_order/orders)
	var/datum/enterprise_order/best
	for(var/datum/enterprise_order/order as anything in orders)
		if(!best || order.deadline < best.deadline)
			best = order
	return best

/datum/enterprise/proc/find_house_keg(list/drink_types, amount)
	for(var/datum/enterprise_room/room as anything in rooms)
		for(var/obj/structure/fermentation_keg/keg as anything in room.get_interior(/obj/structure/fermentation_keg))
			if(keg.brewing || !keg.reagents)
				continue
			for(var/drink_type in drink_types)
				if(keg.reagents.get_reagent_amount(drink_type) >= amount)
					return list(keg, drink_type)
	return null

/datum/enterprise/proc/find_stored_drink(list/drink_types, amount)
	if(!has_feature(ENTERPRISE_FEATURE_STORES))
		return null
	for(var/datum/enterprise_room/room as anything in rooms)
		var/datum/enterprise_keg_store/store = room.stock?.kegs
		if(!store)
			continue
		for(var/drink_type in drink_types)
			var/datum/reagent/drink = store.get_drink(drink_type)
			if(drink && drink.volume >= amount && store.get_draw_cost(drink_type, amount) <= book_balance)
				return list(store, drink_type)
	return null

/datum/enterprise/proc/note_ready(list/ready, datum/reagents/holder)
	for(var/datum/reagent/drink as anything in holder?.reagent_list)
		if(drink.volume >= ENTERPRISE_ORDER_DRINK_PORTION)
			ready[drink.type] = TRUE

/datum/enterprise/proc/get_ready_types()
	var/list/ready = list()
	for(var/datum/enterprise_room/room as anything in rooms)
		for(var/obj/structure/fermentation_keg/keg as anything in room.get_interior(/obj/structure/fermentation_keg))
			if(!keg.brewing)
				note_ready(ready, keg.reagents)
		if(has_feature(ENTERPRISE_FEATURE_STORES))
			note_ready(ready, room.stock?.kegs?.drinks)
	for(var/turf/spot as anything in get_pass_turfs() | get_bar_turfs())
		for(var/obj/item/reagent_containers/thing in spot)
			if(istype(thing, /obj/item/reagent_containers/food))
				ready[thing.type] = TRUE
			else
				note_ready(ready, thing.reagents)
	return ready

/datum/enterprise/proc/is_item_ready(list/item, list/ready)
	var/item_type = menu_types[item["id"]]
	if(item["department"] == ENTERPRISE_MENU_KITCHEN)
		return ready[item_type]
	for(var/drink_type in order_drink_families[item_type] || list(item_type))
		if(ready[drink_type])
			return TRUE
	return FALSE

/datum/enterprise/proc/has_drink(list/drink_types, amount)
	return !isnull(find_house_keg(drink_types, amount) || find_stored_drink(drink_types, amount))

/datum/enterprise/proc/pour_drink(list/drink_types, amount, atom/place)
	var/list/source = find_house_keg(drink_types, amount)
	var/obj/structure/fermentation_keg/keg = source ? source[1] : null
	if(!keg)
		source = find_stored_drink(drink_types, amount)
	if(!source)
		return null
	var/drink_type = source[2]
	if(keg)
		keg.reagents.remove_reagent(drink_type, amount)
	else
		var/datum/enterprise_keg_store/store = source[1]
		spend_from_book(store.get_draw_cost(drink_type, amount))
		store.drinks.remove_reagent(drink_type, amount)
		funds_changed()
	var/obj/item/reagent_containers/glass/cup/wooden/cup = new(place)
	cup.reagents.add_reagent(drink_type, amount)
	mark_house_drink(cup)
	mark_houseware(cup)
	return cup

/datum/enterprise/proc/mark_houseware(obj/item/thing)
	ADD_TRAIT(thing, TRAIT_ENTERPRISE_HOUSEWARE, "house")
	ADD_TRAIT(thing, TRAIT_ENTERPRISE_START_STOCK, "house")

/datum/enterprise/proc/get_pass_turfs()
	var/list/turf/spots = list()
	for(var/datum/enterprise_room/room as anything in rooms)
		if(room.get_purpose() != ENTERPRISE_PURPOSE_KITCHEN)
			continue
		for(var/obj/structure/table/table as anything in room.get_interior(/obj/structure/table))
			spots |= get_turf(table)
	return length(spots) ? spots : get_bar_turfs()

/datum/enterprise/proc/get_pass_turf()
	var/turf/best
	var/least = INFINITY
	for(var/turf/spot as anything in get_pass_turfs())
		var/count = 0
		for(var/obj/item/thing in spot)
			count++
		if(count < least)
			best = spot
			least = count
	return best

/datum/enterprise/proc/find_ready_dish(dish_type)
	for(var/turf/spot as anything in get_pass_turfs())
		for(var/obj/item/dish in spot)
			if(dish.type == dish_type && !HAS_TRAIT(dish, TRAIT_ENTERPRISE_RESERVED))
				return dish
	return null

/datum/enterprise/proc/is_spent(obj/item/thing)
	if(!HAS_TRAIT(thing, TRAIT_ENTERPRISE_HOUSEWARE) || istype(thing, /obj/item/reagent_containers/food) || thing.reagents?.total_volume)
		return FALSE
	for(var/mob/living/simple_animal/enterprise_patron/patron as anything in patrons)
		if(patron.meal_order && patron.z == thing.z && get_dist(patron, thing) <= 1)
			return FALSE
	return TRUE

/datum/enterprise
	var/alist/hopeless_spots = alist()

/datum/enterprise/proc/find_dirt(turf/place)
	var/static/list/kept = typecacheof(list(
		/obj/effect/decal/cleanable/roguerune,
		/obj/effect/decal/cleanable/sigil,
		/obj/effect/decal/cleanable/meatvine_acid,
		/obj/effect/decal/cleanable/meatvine_slow,
		/obj/effect/decal/cleanable/dirt/dust,
		/obj/effect/decal/cleanable/dirt/cobweb,
	))
	for(var/obj/effect/decal/cleanable/dirt in place)
		if(!is_type_in_typecache(dirt, kept))
			return dirt
	return null

/datum/enterprise/proc/find_mess(list/purposes)
	for(var/datum/enterprise_room/room as anything in rooms)
		if(!(room.get_purpose() in purposes))
			continue
		for(var/turf/member as anything in room.turfs)
			if(hopeless_spots[member] > world.time)
				continue
			var/obj/effect/decal/cleanable/mess = find_dirt(member)
			if(mess)
				return mess
			for(var/obj/item/thing in member)
				if(is_spent(thing))
					return thing
	return null

/datum/enterprise/proc/is_free_floor(turf/spot)
	if(!isopenturf(spot) || isopenspace(spot) || !contains(spot) || spot.is_blocked_turf(TRUE))
		return FALSE
	return !(locate(/obj/structure/chair) in spot) && !(locate(/obj/structure/table) in spot) && !(locate(/obj/structure/door) in spot)

/datum/enterprise/proc/find_hall_spot(turf/anchor, wanted, mob/living/simple_animal/enterprise_folk/walker)
	if(!anchor)
		return null
	var/alist/ways = get_door_ways(walker)
	var/shortest = INFINITY
	for(var/turf/beside as anything in RANGE_TURFS(1, anchor))
		if(!isnull(ways[beside]))
			shortest = min(shortest, ways[beside])
	var/turf/best
	var/best_rank = INFINITY
	for(var/datum/enterprise_room/room as anything in rooms)
		if(!room.template?.seats_patrons || room.terrace)
			continue
		for(var/turf/member as anything in room.turfs)
			if(member.z != anchor.z || !is_free_floor(member))
				continue
			var/rank = abs(get_dist(member, anchor) - wanted) + rand() / 2
			if(ways[member] > shortest + wanted + ENTERPRISE_HALL_DETOUR)
				rank += 2
			if(rank < best_rank)
				best = member
				best_rank = rank
	return best

/datum/enterprise_cooking
	var/uid
	var/dish_type
	var/datum/weakref/order_ref
	var/datum/weakref/customer_ref
	var/datum/weakref/cook_ref
	var/stocked = FALSE
	var/paid = 0

/datum/enterprise_cooking/New()
	var/static/made = 0
	uid = ++made

/datum/enterprise_cooking/proc/is_needed()
	if(stocked || !order_ref)
		return TRUE
	var/datum/enterprise_order/order = order_ref.resolve()
	return order?.state == ENTERPRISE_ORDER_STATE_WAIT && !order.find_served(FALSE)

/datum/enterprise
	var/list/datum/enterprise_cooking/cook_queue = list()

/datum/enterprise/proc/queue_dish(dish_type, count = 1, mob/customer, paid = 0)
	for(var/number in 1 to count)
		if(length(cook_queue) >= ENTERPRISE_COOK_QUEUE_MAX)
			break
		var/datum/enterprise_cooking/cooking = new
		cooking.dish_type = dish_type
		cooking.customer_ref = customer ? WEAKREF(customer) : null
		cooking.paid = paid
		cook_queue += cooking
		. = TRUE
	guests_changed()

/datum/enterprise/proc/return_advances()
	drop_deliveries()
	if(!length(cook_queue) || count_on_duty("cook"))
		return
	for(var/datum/enterprise_cooking/cooking as anything in cook_queue.Copy())
		var/mob/living/carbon/human/customer = cooking.customer_ref?.resolve()
		if(!cooking.paid || (customer && !return_payment(customer, cooking.paid)))
			continue
		cook_queue -= cooking
		if(!customer)
			continue
		to_chat(customer, span_warning(get_preferred_ui_language(customer) == "ru" ? "В таверне некому готовить, [cooking.paid] вернули." : "The tavern has nobody to cook, the [cooking.paid] came back to me."))

/datum/enterprise/proc/get_next_cooking(datum/enterprise_hand/cook)
	for(var/datum/enterprise_cooking/cooking as anything in cook_queue.Copy())
		if(!cooking.is_needed())
			cook_queue -= cooking
			continue
		var/datum/enterprise_hand/other = cooking.cook_ref?.resolve()
		if(!other || other == cook || !other.on_duty)
			return cooking
	var/list/datum/enterprise_order/hungry = list()
	for(var/datum/enterprise_order/order as anything in get_waiting_orders(ENTERPRISE_PATRON_GOAL_BAR) + get_waiting_orders(ENTERPRISE_PATRON_GOAL_ORDER))
		if(order.dish_type && !order.find_served(FALSE) && !order.is_on_the_way())
			hungry += order
	var/alist/ready = count_ready_dishes()
	while(length(hungry))
		var/datum/enterprise_order/next = get_most_urgent(hungry)
		hungry -= next
		var/spare = ready[next.dish_type]
		if(spare > 0)
			ready[next.dish_type] = spare - 1
			continue
		if(world.time < next.retry_at || is_being_cooked(next))
			continue
		var/datum/enterprise_cooking/cooking = new
		cooking.dish_type = next.dish_type
		cooking.order_ref = WEAKREF(next)
		cook_queue += cooking
		return cooking
	return null

/datum/enterprise_order/proc/is_on_the_way()
	var/datum/enterprise_hand/carrier = hand_ref?.resolve()
	var/datum/enterprise_chore/carry/chore = carrier?.body?.chore
	return istype(chore) && chore.order == src && length(chore.gathered)

/datum/enterprise/proc/count_ready_dishes()
	var/alist/ready = alist()
	for(var/turf/spot as anything in get_pass_turfs())
		for(var/obj/item/reagent_containers/food/dish in spot)
			if(!HAS_TRAIT(dish, TRAIT_ENTERPRISE_RESERVED))
				ready[dish.type] = (ready[dish.type] || 0) + 1
	return ready

/datum/enterprise/proc/is_being_cooked(datum/enterprise_order/order)
	for(var/datum/enterprise_cooking/cooking as anything in cook_queue)
		if(cooking.order_ref?.resolve() == order)
			return TRUE
	return FALSE

/datum/enterprise/proc/get_cooking_data()
	var/list/queue = list()
	for(var/datum/enterprise_cooking/cooking as anything in cook_queue)
		var/mob/customer = cooking.customer_ref?.resolve()
		queue += list(list(
			"id" = cooking.uid,
			"name" = enterprise_name_of(cooking.dish_type),
			"name_ru" = enterprise_name_of(cooking.dish_type, TRUE),
			"guest" = !!cooking.order_ref,
			"customer" = customer?.name,
			"started" = !!cooking.cook_ref,
		))
	return queue

/datum/enterprise/proc/cook_act(action, list/params, mob/user)
	switch(action)
		if("cook_add")
			var/id = params["id"]
			var/count = params["count"]
			var/list/item = get_known_item(id)
			if(!is_manager(user) || !item || !isnum(count) || item["department"] != ENTERPRISE_MENU_KITCHEN || !press(user, "[action] [id]"))
				return FALSE
			return queue_dish(menu_types[id], clamp(round(count), 1, ENTERPRISE_COOK_QUEUE_MAX))
		if("cook_clear")
			if(!is_manager(user) || !press(user, action))
				return FALSE
			for(var/datum/enterprise_cooking/cooking as anything in cook_queue.Copy())
				if(!cooking.cook_ref && !cooking.customer_ref)
					cook_queue -= cooking
			return TRUE
	return null
