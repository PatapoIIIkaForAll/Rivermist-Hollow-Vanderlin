/datum/enterprise_check/advances
	name = "Advances: only with a neighbour, only by consent"
	name_ru = "Заигрывания: только с соседним заведением и только по согласию"
	needs = list("guest_kinds", "shift_types", "annex_types")

/datum/enterprise_check/advances/proc/allow(mob/living/carbon/human/worker, flags)
	worker.mind.set_cached_erp_preferences(list(/datum/erp_preference/bitflag/tavern_advances = flags), worker.mind.cached_erp_preferences_revision + 1)

/datum/enterprise_check/advances/conduct()
	fill_menu()
	var/mob/living/carbon/human/worker = stage.hire(stage.get_staff_job(), stage.get_spot_by(enterprise.ledgers[1]))
	var/datum/erp_preference/bitflag/tavern_advances/preference = new
	CHECK_THAT(!preference.get_default_value(), "The preference is on from the start")
	qdel(preference)
	CHECK_THAT(enterprise.has_annex(ENTERPRISE_ANNEX_PLEASURE), "The house does not notice its neighbour")
	for(var/id in enterprise.get_shifts())
		var/datum/enterprise_shift/shift = open_shift(id, worker)
		CHECK_NEEDED(shift, "The [id] shift did not start")
		for(var/datum/enterprise_prank/advance/advance in enterprise.get_pranks())
			if(id in advance.roles)
				check_advance(advance, shift, worker)
		end_shift(shift)
	check_without_neighbour(worker)

/datum/enterprise_check/advances/proc/bring_admirer(datum/enterprise_shift/shift, mob/living/carbon/human/worker, datum/enterprise_prank/advance/advance)
	RETURN_TYPE(/mob/living/simple_animal/enterprise_patron)
	clear_guests()
	var/mob/living/simple_animal/enterprise_patron/guest = bring_seated_guest(shift)
	if(!guest)
		return null
	guest.rowdy = TRUE
	stand_by(worker, guest)
	if(istype(advance, /datum/enterprise_prank/advance/special_drink))
		serve(guest.meal_order)
	if(istype(advance, /datum/enterprise_prank/advance/undress) && !worker.wear_shirt)
		worker.equip_to_slot_or_del(new /obj/item/clothing/shirt/undershirt(get_turf(worker)), ITEM_SLOT_SHIRT)
	return guest

/datum/enterprise_check/advances/proc/check_advance(datum/enterprise_prank/advance/advance, datum/enterprise_shift/shift, mob/living/carbon/human/worker)
	var/what = "The advance [advance.id] on the [shift.id] shift"
	var/mob/living/simple_animal/enterprise_patron/guest = bring_admirer(shift, worker, advance)
	CHECK_NEEDED(guest, "[what]: the guest has not sat down")
	var/own = guest.gender == MALE ? HORNY_MOBS_TAG_MALES : HORNY_MOBS_TAG_FEMALES
	var/other = guest.gender == MALE ? HORNY_MOBS_TAG_FEMALES : HORNY_MOBS_TAG_MALES
	allow(worker, NONE)
	CHECK_THAT(!advance.suits(guest), "[what] does not ask for the preference")
	allow(worker, other)
	CHECK_THAT(!advance.suits(guest), "[what] does not mind whom the worker allowed")
	allow(worker, own)
	CHECK_NEEDED(advance.suits(guest), "[what] does not happen to a worker who allowed it")
	if(!advance.offer_ru)
		CHECK_THAT(advance.play(guest), "[what] came to nothing")
		CHECK_THAT(isnull(guest.proposal), "[what] waits for an answer it did not ask for")
		return
	CHECK_NEEDED(advance.play(guest) && guest.proposal, "[what] asks nothing")
	CHECK_THAT(!advance.suits(guest), "[what] asks twice at once")
	guest.rowdy = FALSE
	guest.drunkenness = 0
	var/mood = guest.guest_mood
	CHECK_THAT(guest.proposal.answer(worker, FALSE), "[what]: a refusal is not heard")
	CHECK_SAME(guest.guest_mood, mood, "[what]: the mood of a quiet guest after a refusal")
	CHECK_THAT(isnull(guest.proposal), "[what]: the question stays after the answer")
	guest.rowdy = TRUE
	if(istype(advance, /datum/enterprise_prank/advance/special_drink))
		check_special_drink(advance, guest, worker, what)
		return
	advance.play(guest)
	var/datum/enterprise_proposal/proposal = guest.proposal
	var/mob/living/carbon/human/stranger = stage.hire(null, worker)
	CHECK_THAT(!proposal.answer(stranger, TRUE), "[what]: anyone may answer for the worker")
	stage.dismiss(stranger)
	guest.guest_mood = ENTERPRISE_MOOD_NEUTRAL
	guest.purse = CHECK_PURSE
	var/tips = shift.tips
	var/pause = advance.pause
	advance.pause = 1 SECONDS
	CHECK_THAT(proposal.answer(worker, TRUE), "[what]: an agreement is not heard")
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(is_paid), guest), 10 SECONDS), "[what]: the guest has not paid")
	advance.pause = pause
	CHECK_SAME(CHECK_PURSE - guest.purse, guest.get_favour_fee(advance.fee_share), "[what]: the payment")
	CHECK_THAT(shift.tips > tips, "[what]: the payment is not among the tips of the shift")
	CHECK_THAT(guest.guest_mood > ENTERPRISE_MOOD_NEUTRAL, "[what]: the guest is not any happier")

/datum/enterprise_check/advances/proc/is_paid(mob/living/simple_animal/enterprise_patron/guest)
	return QDELETED(guest) || guest.purse < CHECK_PURSE

/datum/enterprise_check/advances/proc/check_special_drink(datum/enterprise_prank/advance/advance, mob/living/simple_animal/enterprise_patron/guest, mob/living/carbon/human/worker, what)
	CHECK_NEEDED(advance.play(guest) && guest.proposal, "[what] asks nothing the second time")
	guest.proposal.answer(worker, TRUE)
	CHECK_THAT(guest.special_wish, "[what]: the guest has forgotten the wish")
	finish_meal(guest)
	var/datum/enterprise_order/special_drink/order = guest.meal_order
	CHECK_NEEDED(istype(order), "[what]: the guest does not wait for the special drink")
	guest.tend_order()
	var/turf/spot = order.get_nearest_spot()
	CHECK_NEEDED(spot, "[what]: there is nowhere to put the special drink")
	var/obj/item/reagent_containers/glass/cup/wrong = make_cup(spot, /datum/reagent/water)
	CHECK_THAT(!order.check_served(), "[what]: the guest is content with water")
	qdel(wrong)
	var/fluid_type
	for(var/datum/reagent/reagent_type as anything in subtypesof(/datum/reagent))
		var/datum/reagent/sample = GLOB.chemical_reagents_list[reagent_type]
		if(sample?.is_body_fluid())
			fluid_type = reagent_type
			break
	CHECK_NEEDED(fluid_type, "[what]: no drink would do")
	make_cup(spot, fluid_type, ENTERPRISE_SPECIAL_PORTION)
	CHECK_THAT(order.check_served(), "[what]: the guest does not see the special drink")
	guest.purse = CHECK_PURSE
	var/money = enterprise.book_balance
	var/tips = guest.shift.tips
	var/fee = guest.get_favour_fee(100)
	finish_meal(guest)
	CHECK_SAME(CHECK_PURSE - guest.purse, fee, "[what]: the payment")
	CHECK_SAME(enterprise.book_balance, money, "[what]: the till after the special drink")
	CHECK_SAME(guest.shift.tips - tips, fee, "[what]: the tips of the shift")

/datum/enterprise_check/advances/proc/check_without_neighbour(mob/living/carbon/human/worker)
	allow(worker, HORNY_MOBS_TAG_MALES | HORNY_MOBS_TAG_FEMALES)
	for(var/datum/enterprise_room/room as anything in get_rooms(ENTERPRISE_PURPOSE_HORNY_ROOM))
		room.template = null
	CHECK_THAT(!enterprise.has_annex(ENTERPRISE_ANNEX_PLEASURE), "The neighbour is still there without its room")
	var/datum/enterprise_shift/shift = open_shift("waitress", worker)
	CHECK_NEEDED(shift, "The last shift did not start")
	for(var/datum/enterprise_prank/advance/advance in enterprise.get_pranks())
		if(!("waitress" in advance.roles))
			continue
		var/mob/living/simple_animal/enterprise_patron/guest = bring_admirer(shift, worker, advance)
		CHECK_NEEDED(guest, "The last guest has not sat down")
		CHECK_THAT(!advance.suits(guest), "The advance [advance.id] happens in a house without the neighbour")
	end_shift(shift)
