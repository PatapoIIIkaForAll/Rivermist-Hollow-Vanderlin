/datum/enterprise_check/proc/open_shift(id, mob/living/carbon/human/worker)
	RETURN_TYPE(/datum/enterprise_shift)
	var/datum/enterprise_shift/shift = enterprise.get_shift(id)
	shift.worked_day = -1
	if(!use(enterprise, worker, "shift_start", list("shift" = id)))
		return null
	shift.next_guest = INFINITY
	return shift

/datum/enterprise_check/proc/end_shift(datum/enterprise_shift/shift)
	shift.close()
	clear_guests()
	shift.tick()

/datum/enterprise_check/proc/bring_seated_guest(datum/enterprise_shift/shift)
	RETURN_TYPE(/mob/living/simple_animal/enterprise_patron)
	var/mob/living/simple_animal/enterprise_patron/guest = bring_guest(shift)
	if(!guest || !seat_to_wait(guest))
		return null
	guest.guest_mood = ENTERPRISE_MOOD_NEUTRAL
	return guest

/datum/enterprise_check/proc/stand_by(mob/living/carbon/human/worker, atom/thing)
	worker.forceMove(stage.get_spot_by(thing))

/datum/enterprise_check/pranks
	name = "Every prank of drunk and rowdy guests"
	name_ru = "Каждая выходка пьяных и буйных гостей"
	needs = list("guest_kinds")

/datum/enterprise_check/pranks/conduct()
	fill_menu()
	var/mob/living/carbon/human/worker = stage.hire(stage.get_staff_job(), stage.get_spot_by(enterprise.ledgers[1]))
	for(var/id in enterprise.get_shifts())
		var/datum/enterprise_shift/shift = open_shift(id, worker)
		CHECK_NEEDED(shift, "The [id] shift did not start")
		for(var/datum/enterprise_prank/prank as anything in enterprise.get_pranks())
			if(istype(prank, /datum/enterprise_prank/brawl) || istype(prank, /datum/enterprise_prank/advance) || (length(prank.roles) && !(id in prank.roles)))
				continue
			check_prank(prank, shift, worker)
		end_shift(shift)
	check_drinking()
	check_temper()

/datum/enterprise_check/pranks/proc/check_prank(datum/enterprise_prank/prank, datum/enterprise_shift/shift, mob/living/carbon/human/worker)
	var/what = "The prank [prank.id] on the [shift.id] shift"
	clear_guests()
	var/mob/living/simple_animal/enterprise_patron/guest = bring_seated_guest(shift)
	CHECK_NEEDED(guest, "[what]: the guest has not sat down")
	CHECK_THAT(!prank.suits(guest), "[what]: a sober and honest guest is ready for it")
	prepare(guest, worker)
	CHECK_NEEDED(prank.suits(guest), "[what]: a troublesome guest is not ready for it")
	var/annoyed = null
	if(prank.annoying)
		var/mob/living/simple_animal/enterprise_patron/neighbour = invite()
		neighbour.ai_controller.set_ai_status(AI_STATUS_OFF)
		neighbour.forceMove(get_turf(guest))
		neighbour.guest_mood = ENTERPRISE_MOOD_NEUTRAL
		annoyed = neighbour
	CHECK_THAT(prank.play(guest), "[what] came to nothing")
	if(annoyed)
		var/mob/living/simple_animal/enterprise_patron/neighbour = annoyed
		CHECK_SAME(neighbour.guest_mood, ENTERPRISE_MOOD_NEUTRAL - 1, "[what]: the mood of a neighbour")
		CHECK_SAME(guest.get_trouble(), "rowdy", "[what]: the trouble shown in the book")
	if(guest.held_worker)
		CHECK_THAT(!(worker.mobility_flags & MOBILITY_MOVE), "[what]: the worker walks away from a guest who holds them")
		guest.get_manhandled(worker, FALSE)
		CHECK_THAT((worker.mobility_flags & MOBILITY_MOVE) && isnull(guest.held_worker), "[what]: a shove does not free the worker")
	if(istype(prank, /datum/enterprise_prank/theft/purse) && length(guest.swag))
		var/obj/item/coin/stolen = guest.swag[1]
		CHECK_SAME(stolen.get_real_price(), ENTERPRISE_PURSE_LOOT_MAX, "[what]: the worth of the loot")
		CHECK_SAME(count_coins(list(worker)), 200 - ENTERPRISE_PURSE_LOOT_MAX, "[what]: the coins left to the worker")
	if(guest.flight_until)
		check_thief(guest, worker, what)
	worker.SetKnockdown(0)
	worker.SetImmobilized(0)
	worker.set_resting(FALSE, TRUE)
	tidy(get_turf(worker))

/datum/enterprise_check/pranks/proc/tidy(turf/centre)
	for(var/obj/thing in range(3, centre))
		if(isturf(thing.loc) && !enterprise.is_bound(thing) && (isitem(thing) || istype(thing, /obj/structure/chair)))
			qdel(thing)

/datum/enterprise_check/pranks/proc/prepare(mob/living/simple_animal/enterprise_patron/guest, mob/living/carbon/human/worker)
	guest.drunkenness = ENTERPRISE_DRUNK
	guest.light_fingered = TRUE
	stand_by(worker, guest)
	for(var/obj/item/coin/coin in worker.get_all_gear())
		qdel(coin)
	worker.put_in_hands(new /obj/item/coin/silver(get_turf(worker), 20))
	for(var/turf/open/near in orange(1, guest))
		if(!near.is_blocked_turf())
			new /obj/structure/chair/wood/alt(near)
			break
	var/obj/item/reagent_containers/glass/cup/wooden/cup = new(get_turf(guest))
	guest.last_cup = WEAKREF(cup)
	new /obj/item/plate(guest.meal_order.get_nearest_spot())

/datum/enterprise_check/pranks/proc/check_thief(mob/living/simple_animal/enterprise_patron/guest, mob/living/carbon/human/worker, what)
	CHECK_SAME(length(guest.swag), 1, "[what]: the loot")
	CHECK_THAT(guest.leaving && guest.get_trouble() == "flight", "[what]: the thief does not run")
	CHECK_THAT(has_chronicle("theft"), "[what] is not in the chronicle")
	var/obj/item/loot = guest.swag[1]
	for(var/attempt in 1 to 60)
		if(guest.floored_until)
			break
		guest.get_manhandled(worker)
	CHECK_THAT(guest.floored_until, "[what]: the thief cannot be knocked down")
	CHECK_THAT(!QDELETED(guest), "[what]: the thief who was knocked down is gone")
	CHECK_THAT(!QDELETED(loot) && isturf(loot.loc), "[what]: the thief has not dropped the loot")
	CHECK_THAT(has_chronicle("theft_stopped"), "[what]: the capture is not in the chronicle")
	guest.get_back_up()
	CHECK_THAT(!QDELETED(guest) && !guest.floored_until, "[what]: the thief does not get up")

/datum/enterprise_check/pranks/proc/check_drinking()
	var/mob/living/simple_animal/enterprise_patron/guest = invite()
	guest.drunkenness = 0
	guest.get_drunk(/datum/reagent/water)
	CHECK_SAME(guest.drunkenness, 0, "The drunkenness after water")
	for(var/drink_type in enterprise.menu_types)
		if(!ispath(drink_type, /datum/reagent/consumable/ethanol))
			continue
		var/datum/reagent/consumable/ethanol/drink = drink_type
		guest.drunkenness = 0
		guest.get_drunk(drink_type)
		CHECK_THAT(guest.drunkenness >= 0 && guest.drunkenness <= ENTERPRISE_DRUNK_MAX, "[initial(drink.name)] makes [guest.drunkenness]")
	for(var/index in 1 to 50)
		guest.get_drunk(/datum/reagent/consumable/ethanol/beer)
	CHECK_THAT(guest.drunkenness <= ENTERPRISE_DRUNK_MAX, "The drunkenness has no limit")
	guest.drunkenness = ENTERPRISE_TIPSY
	CHECK_THAT(guest.get_drunk_step() == 1 && !guest.is_unruly(), "A merry guest counts as a drunk one")
	check_texts(guest.get_temper_text(FALSE), guest.get_temper_text(TRUE), "The look of a merry guest")
	guest.drunkenness = ENTERPRISE_DRUNK
	CHECK_THAT(guest.get_drunk_step() == 2 && guest.is_unruly(), "A drunk guest counts as a quiet one")
	check_texts(guest.get_temper_text(FALSE), guest.get_temper_text(TRUE), "The look of a drunk guest")
	guest.leave()

/datum/enterprise_check/pranks/proc/check_temper()
	var/mob/living/carbon/human/worker = stage.hire(stage.get_staff_job(), stage.get_spot_by(enterprise.ledgers[1]))
	var/mob/living/simple_animal/enterprise_patron/guest = invite(goals = list(ENTERPRISE_PATRON_GOAL_TABLE))
	CHECK_NEEDED(settle(guest), "The guest has not sat down")
	guest.guest_mood = ENTERPRISE_MOOD_GREAT
	guest.get_manhandled(worker)
	CHECK_SAME(guest.guest_mood, ENTERPRISE_MOOD_GREAT - 2, "The mood of a peaceful guest who was struck")
	CHECK_THAT(enterprise.show_out(guest, worker) && guest.leaving, "A peaceful guest does not leave when shown the door")
	guest.leave()
	var/left = 0
	var/refused = 0
	for(var/attempt in 1 to 30)
		var/mob/living/simple_animal/enterprise_patron/brute = invite()
		brute.rowdy = TRUE
		enterprise.pressed -= worker.ckey
		if(enterprise.show_out(brute, worker))
			left++
		else
			refused++
		brute.leave()
		CHECK_TICK
	CHECK_THAT(left && refused, "Of 30 rowdy guests [left] left and [refused] refused")
	var/mob/living/carbon/human/stranger = stage.hire(null, worker)
	var/mob/living/simple_animal/enterprise_patron/other = invite()
	CHECK_THAT(!enterprise.show_out(other, stranger), "A stranger can show guests the door")
	other.leave()

/datum/enterprise_check/brawl
	name = "A brawl from the first mug to the last guest"
	name_ru = "Потасовка: от первой кружки до последнего гостя"
	needs = list("guest_kinds", "shift_types")

/datum/enterprise_check/brawl/conduct()
	fill_menu()
	var/mob/living/carbon/human/worker = stage.hire(stage.get_staff_job(), stage.get_spot_by(enterprise.ledgers[1]))
	var/datum/enterprise_shift/shift = open_shift("bar", worker)
	CHECK_NEEDED(shift, "The shift did not start")
	var/list/mob/living/simple_animal/enterprise_patron/guests = list()
	for(var/index in 1 to ENTERPRISE_BRAWL_SIZE)
		var/mob/living/simple_animal/enterprise_patron/guest = bring_seated_guest(shift)
		CHECK_NEEDED(guest, "The guest [index] has not sat down")
		guest.rowdy = TRUE
		guests += guest
	var/mob/living/simple_animal/enterprise_patron/first = guests[1]
	var/datum/enterprise_prank/brawl/prank = locate() in enterprise.get_pranks()
	CHECK_THAT(!prank.suits(first), "Guests in a good mood are ready to fight")
	for(var/mob/living/simple_animal/enterprise_patron/guest as anything in guests)
		guest.guest_mood = ENTERPRISE_MOOD_AGGRESSIVE
	CHECK_NEEDED(prank.suits(first), "Angry and rowdy guests are not ready to fight")
	CHECK_NEEDED(prank.play(first), "The brawl has not started")
	var/datum/enterprise_brawl/fight = enterprise.brawl
	CHECK_SAME(length(fight?.members), ENTERPRISE_BRAWL_SIZE, "The fighters")
	CHECK_THAT(has_chronicle("brawl"), "The brawl is not in the chronicle")
	for(var/mob/living/simple_animal/enterprise_patron/guest as anything in guests)
		CHECK_THAT(!QDELETED(guest) && !guest.buckled && isnull(guest.meal_order) && guest.get_trouble() == "brawl", "A fighter sits and waits for a drink")
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(has_bruises), guests), 20 SECONDS), "Nobody has hit anybody")
	var/mob/living/simple_animal/enterprise_patron/beaten = guests[1]
	if(!QDELETED(beaten))
		beaten.adjustBruteLoss(beaten.health - ENTERPRISE_BRAWL_KNOCKOUT + 1)
		CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(is_out), beaten), 15 SECONDS), "A beaten guest is not carried out: health [beaten.health]")
	if(!QDELETED(fight))
		fight.ends_at = world.time
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(is_over)), 15 SECONDS), "The brawl never ends")
	for(var/mob/living/simple_animal/enterprise_patron/guest as anything in guests)
		CHECK_THAT(QDELETED(guest) || guest.leaving, "A fighter stays after the brawl")
	end_shift(shift)

/datum/enterprise_check/brawl/proc/has_bruises(list/guests)
	for(var/mob/living/simple_animal/enterprise_patron/guest as anything in guests)
		if(QDELETED(guest) || guest.health < guest.maxHealth)
			return TRUE
	return FALSE

/datum/enterprise_check/brawl/proc/is_out(mob/living/simple_animal/enterprise_patron/guest)
	return QDELETED(guest)

/datum/enterprise_check/brawl/proc/is_over()
	return isnull(enterprise.brawl)
