/datum/enterprise_order/proc/is_platter(atom/movable/thing)
	return istype(thing, /obj/item/plate) || istype(thing, /obj/item/tray)

/datum/enterprise_order/proc/get_tray_turfs()
	var/list/turf/spots = list()
	if(goal != ENTERPRISE_PATRON_GOAL_BAR)
		return spots
	for(var/turf/piece as anything in enterprise.get_bar_turfs())
		if(piece.z == patron.z && get_dist(piece, patron) <= 1 && !(piece in watched))
			spots += piece
	return spots

/datum/enterprise_order/proc/watch_trays()
	for(var/turf/spot as anything in get_tray_turfs())
		if(spot in tray_spots)
			continue
		tray_spots += spot
		RegisterSignal(spot, COMSIG_ATOM_ENTERED, PROC_REF(on_tray_set))
		for(var/obj/item/tray/tray in spot)
			watch_plate(tray)

/datum/enterprise_order/proc/on_tray_set(turf/source, atom/movable/arrived)
	SIGNAL_HANDLER
	if(!istype(arrived, /obj/item/tray))
		return
	watch_plate(arrived)
	queue_check(arrived.throwing ? 5 : 1)

/datum/enterprise_order/proc/take_off_tray(obj/item/thing, turf/spot)
	var/obj/item/tray/tray = thing.loc
	if(!istype(tray))
		return FALSE
	return SEND_SIGNAL(tray, COMSIG_TRY_STORAGE_TAKE, thing, spot, TRUE)

/datum/enterprise_order/proc/find_cutlery(atom/place)
	for(var/obj/item/thing in place)
		if(is_cutlery(thing))
			return thing
		if(istype(thing, /obj/item/tray))
			var/obj/item/held = find_cutlery(thing)
			if(held)
				return held
	return null

/datum/enterprise_order/proc/pick_from_tray(obj/item/tray/tray)
	var/list/obj/item/picked = list()
	if(dish_type && !find_served(FALSE))
		picked += find_in(tray, FALSE)
	if(drink_type && !find_served(TRUE))
		picked += find_in(tray, TRUE)
	if(needs_cutlery && !has_cutlery())
		picked += find_cutlery(tray)
	var/list/obj/item/given = list()
	for(var/obj/item/thing in picked)
		given |= (thing.loc == tray) ? thing : thing.loc
	return given

/datum/enterprise_order/proc/serve_from_tray(mob/living/user, obj/item/tray/tray, turf/spot)
	var/russian = get_preferred_ui_language(user) == "ru"
	var/served = 0
	for(var/obj/item/thing as anything in pick_from_tray(tray))
		if(take_off_tray(thing, spot))
			served++
	if(!served)
		to_chat(user, span_warning("[russian ? "На подносе нет того, что просил гость." : "There is nothing on the tray that the guest asked for."] [get_wish_text(user)]"))
		return ITEM_INTERACT_BLOCKING
	server = WEAKREF(user)
	user.visible_message(span_notice("[user] serves [patron] from [tray]."), span_notice(russian ? "Я подаю гостю с подноса." : "I serve [patron] from [tray]."))
	return ITEM_INTERACT_SUCCESS

/datum/enterprise_order/proc/get_fault(obj/item/thing)
	if(istype(thing, /obj/item/reagent_containers/food/snacks))
		return is_dish(thing) ? null : ENTERPRISE_PATRON_LINE_WRONG_ORDER
	if(is_cup(thing))
		if(!thing.reagents?.total_volume || holds_drink(thing))
			return null
		return length(get_drinkable(thing)) ? ENTERPRISE_PATRON_LINE_TOO_LITTLE : ENTERPRISE_PATRON_LINE_WRONG_ORDER
	if(is_platter(thing))
		for(var/obj/item/held in thing)
			var/fault = get_fault(held)
			if(fault == ENTERPRISE_PATRON_LINE_TOO_LITTLE)
				return fault
			. ||= fault

/datum/enterprise_order/proc/get_missing_name()
	return (dish_name && !find_served(FALSE)) ? dish_name : (drink_name || dish_name)

/datum/enterprise_order/proc/look_over()
	return check_served() || point_out_fault()

/datum/enterprise_order/proc/point_out_fault()
	if(!is_tended() || state != ENTERPRISE_ORDER_STATE_WAIT)
		return FALSE
	var/obj/item/latest = handed?.resolve()
	if(handed == looked_over || !istype(latest) || latest.throwing || !(latest.loc in watched))
		return FALSE
	var/fault = is_wanted(latest) ? null : get_fault(latest)
	if(!fault)
		return FALSE
	looked_over = handed
	patron.remark(fault, get_missing_name())
	return FALSE

/datum/enterprise_order/special_drink/get_fault(obj/item/thing)
	return null
