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
	if(!check_served())
		show_wish()

/datum/enterprise_order/proc/show_wish()
	showing_drink = !dish_type || !showing_drink
	patron.create_point_bubble(showing_drink ? enterprise_drink_sample(drink_type) : enterprise_dish_sample(dish_type))

/datum/enterprise_order/proc/get_wish_text(russian)
	if(state != ENTERPRISE_ORDER_STATE_WAIT)
		return null
	var/portion = russian ? "от [ENTERPRISE_ORDER_DRINK_PORTION] ед." : "at least [ENTERPRISE_ORDER_DRINK_PORTION] units"
	var/what = "[dish_name ? "[dish_name]; " : ""][drink_name], [portion]"
	return russian ? "Ждёт: [what]" : "Waiting for: [what]"

/datum/enterprise_order/proc/is_wanted(obj/item/thing)
	if(is_dish(thing) || holds_drink(thing))
		return TRUE
	if(istype(thing, /obj/item/plate))
		for(var/obj/item/held in thing)
			if(is_dish(held) || holds_drink(held))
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
	if(!spot || (!istype(tool, /obj/item/reagent_containers) && !istype(tool, /obj/item/plate)))
		return NONE
	var/russian = get_preferred_ui_language(user) == "ru"
	if(!is_wanted(tool))
		to_chat(user, span_warning(russian ? "Гость просил другое. [get_wish_text(TRUE)]" : "The guest asked for something else. [get_wish_text(FALSE)]"))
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
	var/static/list/requests = list(
		"%DRINK, keeper, if you please.",
		"Pour me some %DRINK, keeper.",
		"I will have the %DRINK.",
	)

/datum/enterprise_order/bar_drink/get_wait()
	return enterprise.get_bar_wait()

/datum/enterprise_order/bar_drink/get_title()
	return drink_name

/datum/enterprise_order/bar_drink/get_stay_chance()
	return 100

/datum/enterprise_order/bar_drink/wants_another()
	return patron.drinks_had < ENTERPRISE_BAR_ROUNDS && prob(enterprise.get_mood_entry(enterprise.another_chances, patron.guest_mood))

/datum/enterprise_order/bar_drink/get_served_turfs()
	var/list/turf/pieces = enterprise.get_bar_turfs()
	var/turf/front = get_step(patron, patron.dir)
	if(front in pieces)
		return list(front)
	var/list/turf/spots = list()
	for(var/turf/piece as anything in pieces)
		if(piece.z == patron.z && get_dist(piece, patron) <= 1)
			spots += piece
	return spots

/datum/enterprise_order/bar_drink/check_served()
	if(!is_tended() || state != ENTERPRISE_ORDER_STATE_WAIT)
		return FALSE
	var/obj/item/reagent_containers/cup = find_served(TRUE)
	if(!cup)
		return FALSE
	start_meal(null, cup)
	return TRUE

/datum/enterprise/proc/get_bar_wait(level = owner_level)
	return get_order_wait(level) * ENTERPRISE_BAR_WAIT_SHARE

/datum/enterprise/proc/make_bar_order(mob/living/simple_animal/enterprise_patron/patron)
	var/list/drinks = get_offer(ENTERPRISE_MENU_BAR)
	var/budget = patron.purse
	if(ENTERPRISE_PATRON_GOAL_ORDER in patron.goals)
		budget -= get_cheapest_price(drinks) + get_cheapest_price(get_offer(ENTERPRISE_MENU_KITCHEN))
	var/drink = pick_from_offer(drinks, patron, budget)
	if(!drink)
		return null
	patron.drinks_had++
	var/datum/enterprise_order/bar_drink/order = new(patron, src)
	order.set_drink(drink)
	patron.meal_order = order
	patron.remarks += replacetext(pick(order.requests), "%DRINK", order.drink_name)
	log_game("[name]: [patron.name] asked for [order.drink_name] at the bar.")
	return order

/datum/ai_planning_subtree/enterprise_patron/find_bar/SelectBehaviors(datum/ai_controller/controller, seconds_per_tick)
	var/mob/living/simple_animal/enterprise_patron/patron = controller.pawn
	if(!istype(patron) || !patron.enterprise || !patron.meal_order || patron.get_goal() != goal || patron.goal_stage != ENTERPRISE_PATRON_STAGE_STAY)
		return ..()
	patron.tend_order()
	return SUBTREE_RETURN_FINISH_PLANNING
