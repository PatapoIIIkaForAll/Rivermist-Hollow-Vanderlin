/datum/enterprise_check/vessels
	name = "What guests drink from and how much is left"
	name_ru = "Из чего пьют гости и сколько остаётся"
	needs = list("guest_kinds")

/datum/enterprise_check/vessels/proc/seat(patron_type, drink_type)
	RETURN_TYPE(/mob/living/simple_animal/enterprise_patron)
	fill_menu()
	var/mob/living/simple_animal/enterprise_patron/guest = invite(patron_type, list(ENTERPRISE_PATRON_GOAL_BAR))
	if(!seat_to_wait(guest))
		guest.leave()
		return null
	guest.meal_order.set_drink(drink_type)
	guest.guest_mood = ENTERPRISE_MOOD_NEUTRAL
	guest.drunkenness = 0
	return guest

/datum/enterprise_check/vessels/proc/fill(obj/item/reagent_containers/vessel, drink_type, amount)
	vessel.reagents.clear_reagents()
	vessel.reagents.add_reagent(drink_type, amount)
	return vessel

/datum/enterprise_check/vessels/conduct()
	var/beer = /datum/reagent/consumable/ethanol/beer
	var/ale = /datum/reagent/consumable/ethanol/ale
	check_cup(beer)
	check_bottle(beer)
	check_last_served(beer)
	check_late_drink(beer)
	check_tastes(beer, ale)

/datum/enterprise_check/vessels/proc/check_cup(drink_type)
	var/mob/living/simple_animal/enterprise_patron/guest = seat(/mob/living/simple_animal/enterprise_patron, drink_type)
	CHECK_NEEDED(guest, "The guest at the bar asks for nothing")
	var/datum/enterprise_order/order = guest.meal_order
	var/price = order.drink_price
	var/obj/item/reagent_containers/glass/cup/wooden/cup = fill(new /obj/item/reagent_containers/glass/cup/wooden(order.get_nearest_spot()), drink_type, 25)
	var/full = cup.reagents.total_volume
	CHECK_THAT(order.check_served(), "The guest does not see the cup")
	CHECK_SAME(cup.reagents.total_volume, 0, "What is left in a cup")
	CHECK_THAT(abs(order.bill - price * full / ENTERPRISE_ORDER_DRINK_PORTION) < 0.1, "A cup of [full] costs [order.bill] at [price] a portion")
	qdel(cup)
	guest.leave()

/datum/enterprise_check/vessels/proc/check_bottle(drink_type)
	var/mob/living/simple_animal/enterprise_patron/guest = seat(/mob/living/simple_animal/enterprise_patron, drink_type)
	CHECK_NEEDED(guest, "The guest at the bar asks for nothing")
	var/datum/enterprise_order/order = guest.meal_order
	var/price = order.drink_price
	var/obj/item/reagent_containers/glass/bottle/bottle = fill(new /obj/item/reagent_containers/glass/bottle(order.get_nearest_spot()), drink_type, 50)
	var/full = bottle.reagents.total_volume
	CHECK_THAT(order.check_served(), "The guest does not see the bottle")
	CHECK_SAME(round(bottle.reagents.total_volume, 0.1), round(full - ENTERPRISE_ORDER_DRINK_PORTION, 0.1), "What is left in a bottle")
	CHECK_THAT(abs(order.bill - price) < 0.1, "A portion from a bottle costs [order.bill] instead of [price]")
	qdel(bottle)
	guest.leave()

/datum/enterprise_check/vessels/proc/check_last_served(drink_type)
	var/mob/living/simple_animal/enterprise_patron/guest = seat(/mob/living/simple_animal/enterprise_patron, drink_type)
	CHECK_NEEDED(guest, "The guest at the bar asks for nothing")
	var/datum/enterprise_order/order = guest.meal_order
	var/turf/spot = order.get_nearest_spot()
	var/mob/living/carbon/human/server = stage.hire(stage.get_staff_job(), stage.get_spot_by(guest))
	order.unwatch()
	var/obj/item/reagent_containers/glass/cup/wooden/stray = fill(new /obj/item/reagent_containers/glass/cup/wooden(spot), drink_type, 20)
	order.watch()
	var/obj/item/reagent_containers/glass/bottle/bottle = fill(new /obj/item/reagent_containers/glass/bottle(get_turf(server)), drink_type, 50)
	var/full = bottle.reagents.total_volume
	server.put_in_hands(bottle)
	CHECK_SAME(guest.item_interaction(server, bottle), ITEM_INTERACT_SUCCESS, "The answer to a bottle of the right drink")
	if(order.state != ENTERPRISE_ORDER_STATE_MEAL)
		order.check_served()
	CHECK_SAME(round(bottle.reagents.total_volume, 0.1), round(full - ENTERPRISE_ORDER_DRINK_PORTION, 0.1), "The bottle that was handed over")
	CHECK_SAME(stray.reagents.total_volume, 20, "The cup that stood there before")
	qdel(stray)
	qdel(bottle)
	guest.leave()

/datum/enterprise_check/vessels/proc/check_late_drink(drink_type)
	var/mob/living/simple_animal/enterprise_patron/guest = invite(/mob/living/simple_animal/enterprise_patron/noble, list(ENTERPRISE_PATRON_GOAL_ORDER))
	CHECK_NEEDED(seat_to_wait(guest), "The noble at the table asks for nothing")
	var/datum/enterprise_order/order = guest.meal_order
	order.set_drink(drink_type)
	order.wish = TRUE
	var/turf/spot = order.get_nearest_spot()
	new order.dish_type(spot)
	CHECK_NEEDED(order.check_served() && !order.drunk, "The noble does not start the meal without the drink")
	guest.guest_mood = ENTERPRISE_MOOD_GREAT
	guest.praise = null
	guest.grudge = null
	var/obj/item/reagent_containers/glass/bottle/bottle = fill(new /obj/item/reagent_containers/glass/bottle(spot), drink_type, 50)
	CHECK_THAT(order.check_served() && order.drunk, "The noble does not take the drink during the meal")
	CHECK_THAT(guest.guest_mood < ENTERPRISE_MOOD_GREAT, "The noble is happy with a poor drink from a bottle")
	CHECK_SAME(guest.grudge, ENTERPRISE_MOOD_CAUSE_ORDER_BAD, "What the noble grumbles about")
	CHECK_THAT(isnull(guest.praise), "The noble praises a poor drink from a bottle")
	qdel(bottle)
	guest.leave()

/datum/enterprise_check/vessels/proc/check_tastes(drink_type, other_type)
	var/list/kinds = list(
		/mob/living/simple_animal/enterprise_patron/vagrant = list(TRUE, 0),
		/mob/living/simple_animal/enterprise_patron = list(FALSE, 0),
		/mob/living/simple_animal/enterprise_patron/citizen = list(FALSE, -1),
		/mob/living/simple_animal/enterprise_patron/noble = list(FALSE, -1),
	)
	for(var/patron_type in kinds)
		var/mob/living/simple_animal/enterprise_patron/guest = seat(patron_type, drink_type)
		CHECK_NEEDED(guest, "[patron_type] asks for nothing")
		var/datum/enterprise_order/order = guest.meal_order
		var/list/expected = kinds[patron_type]
		var/obj/item/reagent_containers/glass/bottle/wrong = fill(new /obj/item/reagent_containers/glass/bottle(get_turf(guest)), other_type, 50)
		CHECK_SAME(!!order.holds_drink(wrong), expected[1], "[patron_type] takes another drink")
		var/obj/item/reagent_containers/glass/cup/wooden/cup = fill(new /obj/item/reagent_containers/glass/cup/wooden(get_turf(guest)), drink_type, 20)
		var/obj/item/reagent_containers/glass/bottle/bottle = fill(new /obj/item/reagent_containers/glass/bottle(get_turf(guest)), drink_type, 50)
		CHECK_SAME(order.judge_drink(bottle) - order.judge_drink(cup), expected[2], "[patron_type]: a bottle against a cup")
		for(var/russian in list(FALSE, TRUE))
			CHECK_SAME(!!length(order.get_vessel_note(russian)), (expected[1] || expected[2]) ? TRUE : FALSE, "[patron_type]: the note about the vessel")
		for(var/obj/item/left as anything in list(wrong, cup, bottle))
			qdel(left)
		guest.leave()
