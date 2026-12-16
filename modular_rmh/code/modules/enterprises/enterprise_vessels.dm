/datum/enterprise_order
	var/datum/weakref/handed

/mob/living/simple_animal/enterprise_patron/proc/drinks_anything(datum/reagent/drink)
	return guest_status == ENTERPRISE_STATUS_RABBLE && istype(drink, /datum/reagent/consumable/ethanol)

/mob/living/simple_animal/enterprise_patron/proc/minds_vessel()
	return guest_status >= ENTERPRISE_STATUS_RESPECTED

/datum/enterprise_order/proc/is_cup(obj/item/thing)
	return istype(thing, /obj/item/reagent_containers/glass/cup)

/datum/enterprise_order/proc/get_drinkable(obj/item/thing)
	var/list/found = list()
	if(!istype(thing, /obj/item/reagent_containers) || istype(thing, /obj/item/reagent_containers/food) || !thing.reagents)
		return found
	for(var/datum/reagent/held as anything in thing.reagents.reagent_list)
		if((held.type in drink_types) || patron.drinks_anything(held))
			found[held.type] = held.volume
	return found

/datum/enterprise_order/proc/holds_drink(obj/item/thing)
	var/amount = 0
	var/list/drinkable = get_drinkable(thing)
	for(var/drink in drinkable)
		amount += drinkable[drink]
	return amount >= ENTERPRISE_ORDER_DRINK_PORTION

/datum/enterprise_order/proc/find_in(obj/item/thing, drink)
	if(QDELETED(thing) || thing.throwing)
		return null
	if(drink ? holds_drink(thing) : is_dish(thing))
		return thing
	if(istype(thing, /obj/item/plate))
		for(var/obj/item/held in thing)
			if(drink ? holds_drink(held) : is_dish(held))
				return held
	return null

/datum/enterprise_order/proc/find_served(drink)
	var/obj/item/latest = handed?.resolve()
	if(istype(latest) && (latest.loc in watched))
		. = find_in(latest, drink)
		if(.)
			return
	for(var/turf/spot as anything in watched)
		for(var/obj/item/thing in spot)
			. = find_in(thing, drink)
			if(.)
				return
	return null

/datum/enterprise_order/proc/drink_from(obj/item/reagent_containers/cup)
	var/list/drinkable = get_drinkable(cup)
	var/left = is_cup(cup) ? cup.reagents.total_volume : ENTERPRISE_ORDER_DRINK_PORTION
	var/ordered_price = enterprise.get_order_drink_price(drink_type)
	for(var/drink in drinkable)
		var/amount = min(left, drinkable[drink])
		if(amount <= 0)
			continue
		cup.reagents.remove_reagent(drink, amount)
		var/worth = (ordered_price && (drink in drink_types)) ? enterprise.get_order_drink_price(drink) / ordered_price : 1
		bill += drink_price * amount / ENTERPRISE_ORDER_DRINK_PORTION * max(worth, 1)
		patron.get_drunk(drink)
		left -= amount
		if(left <= 0)
			break
	cup.update_appearance()
	patron.manual_emote(cup.reagents.total_volume ? "drinks from [cup]." : "drains [cup] to the last drop.")
	drunk = TRUE

/datum/enterprise_order/proc/judge_drink(obj/item/reagent_containers/cup)
	var/tier = 0
	for(var/drink in get_drinkable(cup))
		tier = max(tier, enterprise.get_order_drink_tier(drink))
	. = patron.get_taste(tier)
	if(patron.minds_vessel() && !is_cup(cup))
		.--

/datum/enterprise_order/proc/get_vessel_note(russian)
	if(patron.guest_status == ENTERPRISE_STATUS_RABBLE)
		return russian ? ", сойдёт и другая выпивка" : ", or any other drink"
	if(patron.minds_vessel())
		return russian ? ", в кружке или кубке" : ", in a cup"
	return ""
