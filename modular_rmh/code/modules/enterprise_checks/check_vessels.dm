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
	check_sips(beer)
	check_snatched(beer)
	check_tray(beer)
	check_held_tray(beer)
	check_faults(beer, ale)
	check_cellarman(beer)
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
	order.swallow_rest()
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
	order.swallow_rest()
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
	order.swallow_rest()
	CHECK_SAME(round(bottle.reagents.total_volume, 0.1), round(full - ENTERPRISE_ORDER_DRINK_PORTION, 0.1), "The bottle that was handed over")
	CHECK_SAME(stray.reagents.total_volume, 20, "The cup that stood there before")
	qdel(stray)
	qdel(bottle)
	guest.leave()

/datum/enterprise_check/vessels/proc/check_sips(drink_type)
	var/mob/living/simple_animal/enterprise_patron/guest = seat(/mob/living/simple_animal/enterprise_patron, drink_type)
	CHECK_NEEDED(guest, "The guest at the bar asks for nothing")
	var/datum/enterprise_order/order = guest.meal_order
	var/obj/item/cup = make_cup(order.get_nearest_spot(), drink_type)
	var/left = cup.reagents.total_volume
	CHECK_THAT(order.check_served(), "The guest does not see the cup")
	for(var/number in 2 to ENTERPRISE_DRINK_SIPS)
		CHECK_THAT(cup.reagents.total_volume > 0 && cup.reagents.total_volume < left, "After the sip [number - 1] the cup holds [cup.reagents.total_volume] of [left]")
		CHECK_THAT(HAS_TRAIT(cup, TRAIT_ENTERPRISE_RESERVED), "Others may take the cup the guest drinks from")
		left = cup.reagents.total_volume
		guest.tend_order()
		CHECK_SAME(cup.reagents.total_volume, left, "The cup before the sip [number]")
		order.next_sip = world.time
		guest.tend_order()
	CHECK_SAME(cup.reagents.total_volume, 0, "What is left after the last sip")
	CHECK_THAT(!order.drinking && !HAS_TRAIT(cup, TRAIT_ENTERPRISE_RESERVED), "The guest holds on to an empty cup")
	cup.forceMove(get_turf(stage.hire_owner()))
	guest.tend_order()
	CHECK_THAT(!order.cup_lost, "The guest is furious about an empty cup")
	qdel(cup)
	guest.leave()

/datum/enterprise_check/vessels/proc/check_snatched(drink_type)
	var/mob/living/simple_animal/enterprise_patron/guest = seat(/mob/living/simple_animal/enterprise_patron, drink_type)
	CHECK_NEEDED(guest, "The guest at the bar asks for nothing")
	var/datum/enterprise_order/order = guest.meal_order
	var/turf/spot = order.get_nearest_spot()
	var/mob/living/carbon/human/server = stage.hire(stage.get_staff_job(), stage.get_spot_by(guest))
	var/obj/item/cup = make_cup(spot, drink_type)
	var/full = cup.reagents.total_volume
	CHECK_THAT(order.check_served(), "The guest does not see the cup")
	guest.guest_mood = ENTERPRISE_MOOD_GREAT
	guest.remarks.Cut()
	server.put_in_hands(cup)
	guest.tend_order()
	CHECK_THAT(order.cup_missed_at && !order.cup_lost, "The guest gives no time to put the cup back")
	server.transferItemToLoc(cup, spot, TRUE)
	guest.tend_order()
	CHECK_THAT(!order.cup_missed_at && order.drinking, "The guest does not go on with the cup that was put back")
	server.put_in_hands(cup)
	guest.tend_order()
	order.cup_missed_at = world.time - ENTERPRISE_CUP_GRACE
	guest.tend_order()
	CHECK_THAT(order.cup_lost && length(guest.remarks), "The guest says nothing about the cup that was taken")
	CHECK_SAME(guest.guest_mood, ENTERPRISE_MOOD_AGGRESSIVE, "The mood without the cup")
	CHECK_SAME(guest.grudge, ENTERPRISE_MOOD_CAUSE_SNATCHED, "What the guest grumbles about")
	CHECK_THAT(has_chronicle("guest_snatched"), "The cup that was taken is not in the chronicle")
	CHECK_THAT(!HAS_TRAIT(cup, TRAIT_ENTERPRISE_RESERVED), "The cup that was taken is still kept for the guest")
	CHECK_THAT(order.bill > 0 && order.bill < order.drink_price * full / ENTERPRISE_ORDER_DRINK_PORTION, "The guest pays [order.bill] for a few sips")
	CHECK_THAT(world.time >= order.meal_until, "The guest sits on without the cup")
	qdel(cup)
	guest.leave()

/datum/enterprise_check/vessels/proc/load(obj/item/tray/tray, obj/item/thing)
	SEND_SIGNAL(tray, COMSIG_TRY_STORAGE_INSERT, thing, null, TRUE, FALSE)
	return thing.loc == tray

/datum/enterprise_check/vessels/proc/check_tray(drink_type)
	for(var/beside in list(FALSE, TRUE))
		var/mob/living/simple_animal/enterprise_patron/guest = seat(/mob/living/simple_animal/enterprise_patron, drink_type)
		CHECK_NEEDED(guest, "The guest at the bar asks for nothing")
		var/datum/enterprise_order/order = guest.meal_order
		var/turf/spot = beside ? (length(order.tray_spots) ? order.tray_spots[1] : null) : order.get_nearest_spot()
		if(!spot)
			guest.leave()
			continue
		var/obj/item/tray/tray = new(spot)
		var/obj/item/reagent_containers/glass/cup/wooden/cup = make_cup(spot, drink_type)
		CHECK_THAT(load(tray, cup), "The cup does not go on the tray")
		CHECK_THAT(order.check_served() || order.state == ENTERPRISE_ORDER_STATE_MEAL, "The guest does not see the cup on the tray [beside ? "beside" : "in front"]")
		order.swallow_rest()
		CHECK_SAME(cup.reagents.total_volume, 0, "What is left in the cup on the tray")
		CHECK_SAME(cup.loc, tray, "Where the empty cup is")
		qdel(tray)
		guest.leave()

/datum/enterprise_check/vessels/proc/check_held_tray(drink_type)
	var/mob/living/simple_animal/enterprise_patron/guest = seat(/mob/living/simple_animal/enterprise_patron, drink_type)
	CHECK_NEEDED(guest, "The guest at the bar asks for nothing")
	var/datum/enterprise_order/order = guest.meal_order
	var/turf/spot = order.get_nearest_spot()
	var/mob/living/carbon/human/server = stage.hire(stage.get_staff_job(), stage.get_spot_by(guest))
	var/obj/item/tray/tray = new(get_turf(server))
	server.put_in_hands(tray)
	CHECK_SAME(guest.item_interaction(server, tray), ITEM_INTERACT_BLOCKING, "The answer to an empty tray")
	var/obj/item/first = make_cup(get_turf(server), drink_type)
	var/obj/item/second = make_cup(get_turf(server), drink_type)
	CHECK_THAT(load(tray, first) && load(tray, second), "Two cups do not go on the tray")
	CHECK_SAME(guest.item_interaction(server, tray), ITEM_INTERACT_SUCCESS, "The answer to a tray with the right drink")
	CHECK_THAT(first.loc == spot && second.loc == tray, "The guest takes more from the tray than asked for")
	CHECK_THAT(tray.loc == server, "The tray has left the hands of the server")
	CHECK_THAT(order.check_served() || order.state == ENTERPRISE_ORDER_STATE_MEAL, "The guest does not drink what came off the tray")
	qdel(first)
	qdel(tray)
	guest.leave()

/datum/enterprise_check/vessels/proc/check_faults(drink_type, other_type)
	var/mob/living/simple_animal/enterprise_patron/guest = seat(/mob/living/simple_animal/enterprise_patron, drink_type)
	CHECK_NEEDED(guest, "The guest at the bar asks for nothing")
	var/datum/enterprise_order/order = guest.meal_order
	var/turf/spot = order.get_nearest_spot()
	var/list/cases = list(
		list(drink_type, 6, ENTERPRISE_PATRON_LINE_TOO_LITTLE),
		list(other_type, 20, ENTERPRISE_PATRON_LINE_WRONG_ORDER),
		list(drink_type, 0, null),
	)
	for(var/list/example as anything in cases)
		var/obj/item/reagent_containers/glass/cup/wooden/cup = make_cup(spot, example[1], example[2])
		CHECK_SAME(order.get_fault(cup), example[3], "What is wrong with [example[2]] of [example[1]]")
		order.handed = WEAKREF(cup)
		guest.remarks.Cut()
		order.look_over()
		CHECK_SAME(!!length(guest.remarks), !!example[3], "The remark about [example[2]] of [example[1]]")
		guest.remarks.Cut()
		order.look_over()
		CHECK_THAT(!length(guest.remarks), "The guest grumbles twice about one cup")
		qdel(cup)
	guest.leave()

/datum/enterprise_check/vessels/proc/check_cellarman(drink_type)
	for(var/job_type in list(/datum/job/innkeep, /datum/job/tapster, /datum/job/cook))
		var/datum/job/role = SSjob.GetJobType(job_type)
		CHECK_THAT(role && (TRAIT_CELLARMAN in role.traits), "[job_type] cannot tell what a barrel holds")
	var/mob/living/carbon/human/looker = stage.hire_owner()
	var/obj/structure/fermentation_keg/keg = new(get_turf(looker))
	keg.reagents.add_reagent(drink_type, 50)
	var/drink_name = enterprise_name_of(drink_type)
	CHECK_THAT(!findtext(jointext(keg.examine(looker), " "), drink_name), "Anybody can tell what a barrel holds")
	ADD_TRAIT(looker, TRAIT_CELLARMAN, CHECK_TRAIT_SOURCE)
	CHECK_THAT(findtext(jointext(keg.examine(looker), " "), drink_name), "The cellarman cannot tell what a barrel holds")
	qdel(keg)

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
