/datum/enterprise_check
	abstract_type = /datum/enterprise_check
	var/name = "Check"
	var/name_ru = "Проверка"
	var/place = CHECK_ON_POLYGON
	var/owner_level = 4
	var/slow = FALSE
	var/list/needs = list()
	var/list/needs_purposes = list()
	var/list/house_types = list()
	var/datum/enterprise_stage/stage
	var/datum/enterprise/enterprise
	var/asserted = 0
	var/list/failures = list()
	var/skip_reason

/datum/enterprise_check/Destroy()
	stage = null
	enterprise = null
	return ..()

/datum/enterprise_check/proc/attach(datum/enterprise_stage/stage)
	src.stage = stage
	enterprise = stage.enterprise
	GLOB.forced_ui_language = null
	enterprise.set_owner_level(owner_level)

/datum/enterprise_check/proc/find_lack()
	if(length(house_types) && !is_type_in_list(enterprise, house_types))
		return "The check is written for another house."
	for(var/wanted in needs)
		if(!length(enterprise.vars[wanted]))
			return "The house has no [wanted]."
	for(var/purpose in needs_purposes)
		if(!get_room(purpose))
			return "The house has no room for the purpose [purpose]."
	return null

/datum/enterprise_check/proc/get_extras()
	return list()

/datum/enterprise_check/proc/conduct()
	return

/datum/enterprise_check/proc/note(passed, message, file, line)
	asserted++
	if(passed)
		return TRUE
	if(length(failures) < CHECK_FAILURES_MAX)
		failures += "[message] ([file]:[line])"
	return FALSE

/datum/enterprise_check/proc/compare(actual, expected, what, file, line)
	return note(actual == expected, "[what]: expected [show_value(expected)], got [show_value(actual)]", file, line)

/datum/enterprise_check/proc/show_value(value)
	if(isnull(value))
		return "null"
	return islist(value) ? json_encode(value) : "[value]"

/datum/enterprise_check/proc/wait_until(datum/callback/ready, limit = 15 SECONDS)
	var/deadline = world.time + limit
	while(world.time < deadline)
		if(ready.Invoke())
			return TRUE
		stoplag(world.tick_lag * 2)
	return ready.Invoke()

/datum/enterprise_check/proc/start_slowly(datum/callback/action)
	var/limit = Master.current_ticklimit
	Master.current_ticklimit = 0
	action.InvokeAsync()
	Master.current_ticklimit = limit

/datum/enterprise_check/proc/do_at_once(datum/callback/action)
	var/limit = Master.current_ticklimit
	Master.current_ticklimit = INFINITY
	. = action.Invoke()
	Master.current_ticklimit = limit

/datum/enterprise_check/proc/is_planner_awake()
	return SSai_controllers.state != SS_SLEEPING

/datum/enterprise_check/proc/use(datum/target, mob/user, action, list/params)
	enterprise.pressed -= user.ckey
	return use_at_once(target, user, action, params)

/datum/enterprise_check/proc/use_at_once(datum/target, mob/user, action, list/params)
	var/datum/tgui/window = new(user, target, "EnterpriseCheck")
	window.status = UI_INTERACTIVE
	. = target.ui_act(action, params || list(), window, window.state)
	qdel(window)

/datum/enterprise_check/proc/get_broken_number()
	return json_decode("\[NaN]")[1]

/datum/enterprise_check/proc/read_window(datum/target, mob/user)
	var/encoded = json_encode(target.ui_data(user))
	return json_decode(encoded)

/datum/enterprise_check/proc/is_russian(text)
	for(var/position in 1 to length_char(text))
		var/code = text2ascii_char(text, position)
		if(code >= 1024 && code <= 1279)
			return TRUE
	return FALSE

/datum/enterprise_check/proc/check_texts(english, russian, what)
	CHECK_THAT(istext(english) && length(english) && !is_russian(english), "[what]: no English text")
	CHECK_THAT(istext(russian) && length(russian) && is_russian(russian), "[what]: no Russian text")

/datum/enterprise_check/proc/get_rooms(purpose)
	var/list/datum/enterprise_room/found = list()
	for(var/datum/enterprise_room/room as anything in enterprise.rooms)
		if(room.get_purpose() == purpose)
			found += room
	return found

/datum/enterprise_check/proc/get_bed_room()
	RETURN_TYPE(/datum/enterprise_room)
	return get_room(ENTERPRISE_PURPOSE_GUEST_ROOM) || get_room(ENTERPRISE_PURPOSE_STAFF_QUARTERS)

/datum/enterprise_check/proc/get_room(purpose)
	RETURN_TYPE(/datum/enterprise_room)
	for(var/datum/enterprise_room/room as anything in get_rooms(purpose))
		return room.get_leader()
	return null

/datum/enterprise_check/proc/has_chronicle(kind)
	for(var/list/entry as anything in enterprise.chronicle)
		if(entry["kind"] == kind)
			return TRUE
	return FALSE

/datum/enterprise_check/proc/get_bank(mob/who)
	return enterprise.get_bank_balance(who)

/datum/enterprise_check/proc/set_bank(mob/who, amount)
	SStreasury.bank_accounts[who] = amount

/datum/enterprise_check/proc/count_coins(list/places)
	. = 0
	for(var/atom/place as anything in places)
		for(var/obj/item/coin/coin in place.get_all_contents())
			. += coin.get_real_price()

/datum/enterprise_check/proc/fill_menu(amount = enterprise.get_menu_places())
	for(var/department in enterprise.menu)
		var/list/listing = enterprise.menu[department]
		listing.Cut()
		for(var/list/item as anything in enterprise.get_department_items(department))
			if(length(listing) >= amount)
				break
			listing += item["id"]

/datum/enterprise_check/proc/has_asked(mob/living/simple_animal/enterprise_patron/guest, line_id)
	var/datum/enterprise_order/order = guest.meal_order
	var/what = (order.dish_name && order.drink_name) ? "[order.dish_name] and the [order.drink_name]" : order.get_title()
	for(var/section in list(line_id, "[line_id]/[guest.get_line_key()]"))
		for(var/line in GLOB.enterprise_folk_lines[section])
			for(var/said in guest.remarks)
				if(findtext(said, replacetext(line, "%WHAT", what)))
					return TRUE
	return FALSE

/datum/enterprise_check/proc/invite(patron_type = /mob/living/simple_animal/enterprise_patron, list/goals)
	RETURN_TYPE(/mob/living/simple_animal/enterprise_patron)
	var/mob/living/simple_animal/enterprise_patron/guest = enterprise.summon_patron(patron_type, enterprise.get_entrance_turf())
	if(!guest)
		return null
	guest.purse = CHECK_PURSE
	guest.next_prank = INFINITY
	guest.next_look = INFINITY
	guest.set_pace(CHECK_PACE)
	if(goals)
		guest.goals = goals.Copy()
	return guest

/datum/enterprise_check/proc/settle(mob/living/simple_animal/enterprise_patron/guest)
	wait_until(CALLBACK(src, PROC_REF(is_planner_awake)))
	for(var/attempt in 1 to 3)
		if(QDELETED(guest) || guest.leaving)
			return FALSE
		guest.goal_stage = ENTERPRISE_PATRON_STAGE_SEEK
		guest.stop_walking()
		var/datum/ai_planning_subtree/enterprise_patron/plan = get_plan(guest)
		var/turf/target = plan ? do_at_once(CALLBACK(plan, TYPE_PROC_REF(/datum/ai_planning_subtree/enterprise_patron, find_target), guest)) : null
		if(!target)
			return FALSE
		guest.forceMove(target)
		if(guest.meal_order?.state == ENTERPRISE_ORDER_STATE_NOTE)
			guest.meal_order.post_note()
			continue
		guest.goal_stage = ENTERPRISE_PATRON_STAGE_WALK
		guest.arrive()
		return !QDELETED(guest) && guest.goal_stage == ENTERPRISE_PATRON_STAGE_STAY
	return FALSE

/datum/enterprise_check/proc/get_plan(mob/living/simple_animal/enterprise_patron/guest)
	for(var/datum/ai_planning_subtree/enterprise_patron/plan in guest.ai_controller?.planning_subtrees)
		if(plan.goal == guest.get_goal())
			return plan
	return null

/datum/enterprise_check/proc/seat_to_wait(mob/living/simple_animal/enterprise_patron/guest)
	if(!settle(guest))
		return FALSE
	guest.tend_order()
	return guest.meal_order?.state == ENTERPRISE_ORDER_STATE_WAIT && guest.meal_order.deadline > 0

/datum/enterprise_check/proc/make_cup(atom/where, drink_type, amount = 25)
	RETURN_TYPE(/obj/item/reagent_containers/glass/cup)
	var/obj/item/reagent_containers/glass/cup/wooden/cup = new(where)
	cup.reagents.add_reagent(drink_type, amount)
	return cup

/datum/enterprise_check/proc/serve(datum/enterprise_order/order, on_plate = FALSE)
	var/turf/spot = order.get_nearest_spot()
	if(!spot)
		return FALSE
	if(order.needs_cutlery)
		new /obj/item/kitchen/fork(spot)
	if(order.dish_type)
		var/dish_type = order.dish_type
		if(on_plate)
			var/obj/item/plate/plate = new(spot)
			plate.AddToPlate(new dish_type(plate))
		else
			new dish_type(spot)
	if(order.drink_type)
		make_cup(spot, order.drink_type)
	return order.check_served()

/datum/enterprise_check/proc/finish_meal(mob/living/simple_animal/enterprise_patron/guest)
	guest.meal_order.meal_until = world.time
	guest.tend_order()
