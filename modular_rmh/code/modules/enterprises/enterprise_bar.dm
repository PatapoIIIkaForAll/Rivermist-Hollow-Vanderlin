/proc/enterprise_dish_sample(obj/item/dish_type)
	var/static/alist/samples = alist()
	var/mutable_appearance/sample = samples[dish_type]
	if(!sample)
		sample = mutable_appearance(initial(dish_type.icon), initial(dish_type.icon_state))
		samples[dish_type] = sample
	return sample

/proc/enterprise_drink_sample(drink_type)
	var/static/alist/samples = alist()
	var/mutable_appearance/sample = samples[drink_type]
	if(!sample)
		var/obj/item/reagent_containers/glass/cup/glassware/glass = new
		glass.reagents.add_reagent(drink_type, glass.reagents.maximum_volume)
		sample = new(glass)
		samples[drink_type] = sample
		qdel(glass)
	return sample

/datum/enterprise_order/proc/remind()
	if(world.time < next_reminder)
		return
	next_reminder = world.time + ENTERPRISE_ORDER_REMIND_TIME
	if(!look_over() && world.time >= next_wish)
		show_wish()

/datum/enterprise_order/proc/announce()
	if(!request_line)
		return
	var/what = (dish_name && drink_name) ? "[dish_name] and the [drink_name]" : get_title()
	var/line = is_off_menu() ? ENTERPRISE_PATRON_LINE_ASK_WHIM : request_line
	if(!patron.had_usual && asks_for(patron.regular?.favourite))
		line = ENTERPRISE_PATRON_LINE_USUAL
	patron.remark(line, what, urgent ? ENTERPRISE_PATRON_LINE_HURRY : null)
	log_game("[enterprise.name]: [patron.name] asked for [what].")

/datum/enterprise_order/proc/get_wants()
	. = list()
	if(dish_type && !find_served(FALSE))
		. += enterprise_dish_sample(dish_type)
	if(drink_type && !find_served(TRUE))
		. += enterprise_drink_sample(drink_type)
	if(needs_cutlery && !has_cutlery())
		. += enterprise_dish_sample(/obj/item/kitchen/fork)

/datum/enterprise_order/proc/show_wish()
	var/list/wants = get_wants()
	if(!length(wants))
		return
	patron.create_point_bubble(wants[wish_step++ % length(wants) + 1])
	if(wish_step >= length(wants))
		next_wish = world.time + (urgent ? ENTERPRISE_WISH_HURRY_TIME : ENTERPRISE_WISH_TIME)

/datum/enterprise_order/proc/get_wish_text(mob/reader)
	if(state != ENTERPRISE_ORDER_STATE_WAIT)
		return null
	var/russian = get_preferred_ui_language(reader) == "ru"
	var/list/parts = list()
	if(dish_type)
		parts += enterprise_shown_name(dish_type, reader)
	if(drink_type)
		parts += "[get_shown_drink(reader)], [russian ? "от [get_portion()] ед." : "at least [get_portion()] ligulae"][get_vessel_note(russian)]"
	if(needs_cutlery)
		parts += russian ? "вилка или ложка" : "a fork or a spoon"
	var/what = jointext(parts, "; ")
	var/seconds = (urgent && deadline) ? CEILING(max(deadline - world.time, 0) / (1 SECONDS), 1) : null
	if(isnull(seconds))
		return russian ? "Ждёт: [what]." : "Waiting for: [what]."
	return russian ? "Срочно ждёт: [what]. Осталось [seconds] с." : "In a hurry for: [what]. [seconds] s left."

/datum/enterprise_order/proc/get_shown_drink(mob/reader)
	return enterprise_shown_name(drink_type, reader)

/datum/enterprise_order/proc/is_cutlery(obj/item/thing)
	return istype(thing, /obj/item/kitchen/fork) || istype(thing, /obj/item/kitchen/spoon)

/datum/enterprise_order/proc/is_wanted(obj/item/thing)
	if(is_dish(thing) || holds_drink(thing) || (dish_type && is_cutlery(thing)))
		return TRUE
	if(is_platter(thing))
		for(var/obj/item/held in thing)
			if(is_wanted(held))
				return TRUE
	return FALSE

/datum/enterprise_order/proc/get_nearest_spot()
	var/turf/best
	for(var/turf/spot as anything in watched)
		if(!best || get_dist(spot, patron) < get_dist(best, patron))
			best = spot
	return best

/datum/enterprise_order/proc/take_from(mob/living/user, obj/item/tool)
	var/turf/spot = is_tended() ? get_nearest_spot() : null
	if(!spot || (!istype(tool, /obj/item/reagent_containers) && !is_platter(tool) && !is_cutlery(tool)))
		return NONE
	if(istype(tool, /obj/item/tray))
		return serve_from_tray(user, tool, spot)
	var/russian = get_preferred_ui_language(user) == "ru"
	if(!is_wanted(tool))
		to_chat(user, span_warning("[russian ? "Гость просил другое." : "The guest asked for something else."] [get_wish_text(user)]"))
		return ITEM_INTERACT_BLOCKING
	if(!user.transferItemToLoc(tool, spot))
		return ITEM_INTERACT_BLOCKING
	server = WEAKREF(user)
	user.visible_message(span_notice("[user] serves [tool] to [patron]."), span_notice(russian ? "Я подаю гостю [tool]." : "I serve [tool] to [patron]."))
	return ITEM_INTERACT_SUCCESS

/mob/living/simple_animal/enterprise_patron/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(meal_order && !user.cmode)
		. = meal_order.take_from(user, tool)
		if(.)
			return
	if(enterprise && !user.cmode && istype(tool, /obj/item/tray))
		to_chat(user, span_warning(get_preferred_ui_language(user) == "ru" ? "Гость сейчас ничего не ждёт." : "The guest is not waiting for anything now."))
		return ITEM_INTERACT_BLOCKING
	return ..()

/datum/enterprise_order/bar_drink
	goal = ENTERPRISE_PATRON_GOAL_BAR
	state = ENTERPRISE_ORDER_STATE_WAIT
	meal_time = ENTERPRISE_BAR_DRINK_TIME
	meal_emote = "drinks."
	meal_sounds = list(
		'sound/items/drink_cup (1).ogg',
		'sound/items/drink_cup (2).ogg',
		'sound/items/drink_cup (3).ogg',
	)
	thanks_line = ENTERPRISE_PATRON_LINE_BAR_THANKS
	late_line = ENTERPRISE_PATRON_LINE_BAR_LATE
	request_line = ENTERPRISE_PATRON_LINE_ASK_BAR

/datum/enterprise_order/bar_drink/get_wait()
	return wait_time || enterprise.get_bar_wait()

/datum/enterprise_order/bar_drink/get_stay_chance()
	return 100

/datum/enterprise_order/bar_drink/wants_another()
	return patron.wants_round()

/datum/enterprise_order/bar_drink/order_again()
	return patron.shift ? patron.shift.make_next_order(patron) : enterprise.make_bar_order(patron)

/datum/enterprise_order/bar_drink/can_repeat()
	return patron.shift && !patron.shift.closing

/datum/enterprise_order/proc/get_counter_turfs()
	var/list/turf/pieces = enterprise.get_bar_turfs()
	var/turf/front = get_step(patron, patron.dir)
	if(front in pieces)
		return list(front)
	var/list/turf/spots = list()
	for(var/turf/piece as anything in pieces)
		if(piece.z == patron.z && get_dist(piece, patron) <= 1)
			spots += piece
	return spots

/datum/enterprise/proc/get_bar_wait(level = owner_level)
	return get_order_wait(level) * ENTERPRISE_BAR_WAIT_SHARE

/datum/enterprise/proc/make_bar_order(mob/living/simple_animal/enterprise_patron/patron)
	var/list/drinks = get_offer(ENTERPRISE_MENU_BAR)
	var/budget = patron.purse
	if(ENTERPRISE_PATRON_GOAL_ORDER in patron.goals)
		budget -= get_cheapest_price(drinks) + get_cheapest_price(get_offer(ENTERPRISE_MENU_KITCHEN))
	var/drink = pick_order(ENTERPRISE_MENU_BAR, patron, budget)
	if(!drink)
		return null
	patron.rounds_had++
	var/datum/enterprise_order/bar_drink/order = new(patron, src)
	order.set_drink(drink)
	patron.meal_order = order
	return order

/datum/ai_planning_subtree/enterprise_patron/find_bar/SelectBehaviors(datum/ai_controller/controller, seconds_per_tick)
	var/mob/living/simple_animal/enterprise_patron/patron = controller.pawn
	if(!istype(patron) || !patron.enterprise || !patron.meal_order || patron.get_goal() != goal || patron.goal_stage != ENTERPRISE_PATRON_STAGE_STAY)
		return ..()
	patron.tend_order()
	return SUBTREE_RETURN_FINISH_PLANNING
