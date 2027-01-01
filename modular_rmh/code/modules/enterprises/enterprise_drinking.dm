/datum/enterprise_order
	var/datum/weakref/drinking
	var/turf/cup_spot
	var/thirst = 0
	var/sips_left = 0
	var/sip_time = 0
	var/next_sip = 0
	var/cup_missed_at = 0
	var/cup_lost = FALSE
	var/list/swallowed = list()

/datum/enterprise_order/proc/drains(obj/item/cup)
	return is_cup(cup)

/datum/enterprise_order/proc/start_drinking(obj/item/reagent_containers/cup)
	drunk = TRUE
	drinking = WEAKREF(cup)
	cup_spot = get_turf(cup)
	cup_missed_at = 0
	thirst = drains(cup) ? INFINITY : get_portion()
	sips_left = ENTERPRISE_DRINK_SIPS
	sip_time = max(meal_until - world.time, 0) / ENTERPRISE_DRINK_SIPS
	ADD_TRAIT(cup, TRAIT_ENTERPRISE_RESERVED, "drinking")
	patron.last_cup = WEAKREF(cup)
	patron.manual_emote("drinks from [cup].")
	sip(cup)

/datum/enterprise_order/proc/is_cup_there(obj/item/cup)
	if(QDELETED(cup) || cup.throwing)
		return FALSE
	var/atom/place = cup.loc
	while(is_platter(place))
		place = place.loc
	return isturf(place) && place.z == cup_spot.z && get_dist(place, cup_spot) <= 1

/datum/enterprise_order/proc/keep_drinking()
	if(!drinking)
		return
	var/obj/item/reagent_containers/cup = drinking.resolve()
	if(is_cup_there(cup))
		cup_missed_at = 0
		if(world.time >= next_sip)
			sip(cup)
		return
	if(!cup_missed_at)
		cup_missed_at = world.time
	else if(world.time - cup_missed_at >= ENTERPRISE_CUP_GRACE)
		lose_cup()

/datum/enterprise_order/proc/sip(obj/item/reagent_containers/cup)
	var/list/drinkable = get_drinkable(cup)
	var/held = 0
	for(var/drink in drinkable)
		held += drinkable[drink]
	if(held <= 0)
		lose_cup()
		return
	var/left = min(held, thirst) / sips_left
	thirst -= left
	sips_left--
	next_sip = world.time + sip_time
	for(var/drink in drinkable)
		var/amount = min(left, drinkable[drink])
		cup.reagents.remove_reagent(drink, amount)
		swallowed[drink] += amount
		left -= amount
		if(left <= 0)
			break
	cup.update_appearance()
	if(sips_left)
		return
	if(!cup.reagents.total_volume)
		patron.manual_emote("drains [cup] to the last drop.")
	stop_drinking()

/datum/enterprise_order/proc/swallow_rest()
	if(!drinking)
		return
	var/obj/item/reagent_containers/cup = drinking.resolve()
	if(!is_cup_there(cup))
		lose_cup()
		return
	sips_left = 1
	sip(cup)

/datum/enterprise_order/proc/stop_drinking()
	release_cup()
	var/ordered_price = enterprise.get_order_drink_price(drink_type)
	for(var/drink in swallowed)
		var/worth = (ordered_price && (drink in drink_types)) ? enterprise.get_order_drink_price(drink) / ordered_price : 1
		bill += drink_price * round(swallowed[drink], 0.1) / ENTERPRISE_ORDER_DRINK_PORTION * max(worth, 1)
		patron.get_drunk(drink)
	swallowed.Cut()

/datum/enterprise_order/proc/release_cup()
	var/obj/item/cup = drinking?.resolve()
	if(cup)
		REMOVE_TRAIT(cup, TRAIT_ENTERPRISE_RESERVED, "drinking")
	drinking = null
	cup_spot = null

/datum/enterprise_order/proc/lose_cup()
	stop_drinking()
	cup_lost = TRUE
	if(!dish_type)
		meal_until = world.time
	patron.miss_cup(drink_name)

/mob/living/simple_animal/enterprise_patron/proc/miss_cup(drink_name)
	remark(ENTERPRISE_PATRON_LINE_SNATCHED, drink_name)
	manual_emote("bangs a fist in fury.")
	enterprise.note_chronicle("guest_snatched", list("guest" = guest_kind))
	change_mood(min(ENTERPRISE_MOOD_AGGRESSIVE - guest_mood, -1), ENTERPRISE_MOOD_CAUSE_SNATCHED)
