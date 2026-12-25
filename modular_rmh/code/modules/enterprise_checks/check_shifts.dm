/datum/enterprise_check/shifts
	name = "Every shift from the first guest to the stars"
	name_ru = "Каждая смена: от первого гостя до звёзд"
	needs = list("shift_types")

/datum/enterprise_check/shifts/conduct()
	fill_menu()
	var/list/usual = enterprise.whim_chances
	enterprise.whim_chances = list(50)
	var/mob/living/carbon/human/worker = stage.hire(stage.get_staff_job(), stage.get_spot_by(enterprise.ledgers[1]))
	var/list/known = enterprise.get_shifts()
	for(var/id in known)
		var/datum/enterprise_shift/shift = known[id]
		check_blocks(shift, worker)
		check_shift(shift, worker)
		check_crew(shift, worker)
		clear_guests()
	enterprise.whim_chances = usual
	check_absence(known[known[1]], worker)

/datum/enterprise_check/shifts/proc/check_blocks(datum/enterprise_shift/shift, mob/living/carbon/human/worker)
	var/what = "The [shift.id] shift"
	for(var/department in shift.departments)
		var/list/listing = enterprise.menu[department]
		var/list/saved = listing.Copy()
		listing.Cut()
		CHECK_SAME(shift.get_block(), "menu", "[what] without the [department] menu")
		listing += saved
	lock_ways(TRUE)
	CHECK_SAME(shift.get_block(), "locked", "[what] behind locked doors")
	lock_ways(FALSE)
	shift.worked_day = enterprise.day_count
	CHECK_SAME(shift.get_block(), "rest", "[what] for the second time in a day")
	CHECK_THAT(shift.get_data(worker)["rest_left"] > 0, "[what] does not tell how long it is until dawn")
	enterprise.day_count++
	CHECK_THAT(isnull(shift.get_block()), "[what] is not open on the next day")
	shift.worked_day = -1
	CHECK_THAT(isnull(shift.get_block()), "[what] is blocked by [shift.get_block()]")
	var/mob/living/carbon/human/stranger = stage.hire(null, worker)
	use(enterprise, stranger, "shift_start", list("shift" = shift.id))
	CHECK_THAT(!shift.active, "[what] was started by a stranger")
	stage.dismiss(stranger)

/datum/enterprise_check/proc/bring_guest(datum/enterprise_shift/shift)
	RETURN_TYPE(/mob/living/simple_animal/enterprise_patron)
	var/before = length(shift.guests)
	if(shift.count_guests() < shift.crowd && enterprise.has_free_place(shift.goal == ENTERPRISE_PATRON_GOAL_BAR))
		shift.let_guest_in()
	if(length(shift.guests) <= before)
		return null
	var/mob/living/simple_animal/enterprise_patron/guest = shift.guests[length(shift.guests)]
	guest.purse = CHECK_PURSE
	guest.rowdy = FALSE
	guest.light_fingered = FALSE
	guest.drunkenness = 0
	guest.next_prank = INFINITY
	guest.next_look = INFINITY
	guest.set_pace(CHECK_PACE)
	return guest

/datum/enterprise_check/shifts/proc/check_shift(datum/enterprise_shift/shift, mob/living/carbon/human/worker)
	var/what = "The [shift.id] shift"
	CHECK_NEEDED(use(enterprise, worker, "shift_start", list("shift" = shift.id)), "[what] did not start")
	CHECK_THAT(shift.active && shift.is_worker(worker) && shift.is_present(worker), "[what] does not know its worker")
	var/money = enterprise.book_balance
	var/list/mob/living/simple_animal/enterprise_patron/guests = list()
	for(var/index in 1 to shift.crowd)
		var/mob/living/simple_animal/enterprise_patron/guest = bring_guest(shift)
		if(!guest)
			break
		guests += guest
		CHECK_SAME(guest.get_goal(), shift.goal, "[what]: the goal of a guest")
		CHECK_THAT(seat_to_wait(guest), "[what]: the guest [index] has not asked for anything")
		check_request(shift, guest)
	CHECK_THAT(length(guests) >= min(shift.crowd, 2), "[what] let in only [length(guests)] guests")
	if(length(guests) == shift.crowd)
		CHECK_THAT(isnull(bring_guest(shift)), "[what] let in more guests than it should")
	var/mob/living/simple_animal/enterprise_patron/unlucky = guests[length(guests)]
	guests -= unlucky
	for(var/mob/living/simple_animal/enterprise_patron/guest as anything in guests)
		guest.rounds_had = ENTERPRISE_BAR_ROUNDS
		CHECK_THAT(serve(guest.meal_order), "[what]: a guest does not see what was served")
		if(guest.meal_order)
			finish_meal(guest)
		CHECK_THAT(isnull(guest.meal_order), "[what]: a guest has not finished the meal")
	CHECK_SAME(shift.served, length(guests), "[what]: the orders served")
	unlucky.meal_order.deadline = world.time
	unlucky.tend_order()
	CHECK_SAME(shift.missed, 1, "[what]: the orders missed")
	CHECK_SAME(enterprise.book_balance, money + shift.earned, "[what]: the book after the meals")
	CHECK_THAT(shift.earned > 0, "[what] has earned nothing")
	var/list/shown = find_shown(shift, worker)
	CHECK_THAT(shown["active"] && shown["mine"] && shown["short"] && shown["served"] == shift.served, "[what] is shown wrong in the book")
	CHECK_THAT(use(enterprise, worker, "shift_stop", list("shift" = shift.id)), "[what] cannot be stopped")
	CHECK_THAT(shift.closing, "[what] does not close")
	clear_guests()
	shift.tick()
	CHECK_THAT(!shift.active && !length(shift.workers), "[what] is not over after the last guest")
	var/share = shift.served * 100 / (shift.served + shift.missed)
	var/stars = 0
	for(var/mark in list(50, 70, 90))
		if(share >= mark)
			stars++
	CHECK_SAME(shift.results?["stars"], stars, "[what]: the stars for [share]%")
	CHECK_THAT(has_chronicle("shift_done"), "[what] is not in the chronicle")
	var/best = shift.earned + shift.tips
	CHECK_SAME(enterprise.shift_records[shift.id], best, "[what]: the best takings")
	CHECK_SAME(shift.get_data(worker)["best"], best, "[what]: the best takings in the book")
	CHECK_THAT(!shift.results["record"], "[what]: the first evening is called the best one")
	CHECK_THAT(!enterprise.note_record(shift.id, best), "[what]: the same takings are a record")
	CHECK_THAT(enterprise.note_record(shift.id, best + 1), "[what]: better takings are not a record")
	CHECK_SAME(shift.get_block(), "rest", "[what] right after the end")
	shift.worked_day = -1

/datum/enterprise_check/shifts/proc/check_request(datum/enterprise_shift/shift, mob/living/simple_animal/enterprise_patron/guest)
	var/datum/enterprise_order/order = guest.meal_order
	var/what = "The [shift.id] shift"
	if(!order)
		return
	CHECK_THAT(order.dish_type || order.drink_type, "[what]: an order for nothing")
	if(order.dish_type)
		CHECK_THAT(ENTERPRISE_MENU_KITCHEN in shift.departments, "[what]: an order for a dish")
	if(order.drink_type)
		CHECK_THAT(ENTERPRISE_MENU_BAR in shift.departments, "[what]: an order for a drink")
	CHECK_SAME(order.get_wait(), (order.urgent ? shift.urgent_wait : shift.wait) * (order.is_off_menu() ? ENTERPRISE_WHIM_TIME : 1), "[what]: the wait of the guest")
	CHECK_THAT(length(guest.remarks), "[what]: the guest keeps silent about the order")
	var/usual = !!order.asks_for(guest.regular?.favourite)
	CHECK_SAME(has_asked(guest, ENTERPRISE_PATRON_LINE_USUAL), usual, "[what]: the words of a regular for the usual")
	CHECK_SAME(has_asked(guest, ENTERPRISE_PATRON_LINE_ASK_WHIM), !usual && !!order.is_off_menu(), "[what]: the words for an order past the menu")
	CHECK_THAT(length(order.get_wants()), "[what]: there is no picture of the order")
	order.update_bar()
	CHECK_SAME(!!order.bar, !!order.urgent, "[what]: the bar over a guest in a hurry")

/datum/enterprise_check/shifts/proc/find_shown(datum/enterprise_shift/shift, mob/user)
	for(var/list/shown as anything in enterprise.get_shifts_data(user))
		if(shown["id"] == shift.id)
			return shown
	return list()

/datum/enterprise_check/shifts/proc/check_crew(datum/enterprise_shift/shift, mob/living/carbon/human/worker)
	var/what = "The [shift.id] shift"
	var/mob/living/carbon/human/helper = stage.hire(stage.get_staff_job(), worker)
	CHECK_NEEDED(use(enterprise, worker, "shift_start", list("shift" = shift.id)), "[what] did not start again")
	CHECK_THAT(!use(enterprise, helper, "shift_start", list("shift" = shift.id)), "[what] was started twice")
	CHECK_THAT(use(enterprise, helper, "shift_join", list("shift" = shift.id)), "[what] cannot be joined")
	CHECK_SAME(length(shift.workers), 2, "[what]: the workers")
	CHECK_THAT(use(enterprise, worker, "shift_quit", list("shift" = shift.id)), "[what] cannot be left")
	CHECK_THAT(shift.active && !shift.closing, "[what] closed with a worker on it")
	var/mob/living/simple_animal/enterprise_patron/guest = bring_guest(shift)
	CHECK_THAT(guest && seat_to_wait(guest), "[what]: nobody came to the helper")
	use(enterprise, helper, "shift_quit", list("shift" = shift.id))
	CHECK_THAT(shift.closing, "[what] goes on without workers")
	CHECK_THAT(guest?.meal_order?.deadline <= world.time + ENTERPRISE_SHIFT_CLOSING, "[what]: the last guest waits longer than the house is open")
	clear_guests()
	shift.tick()
	CHECK_THAT(!shift.active, "[what] is not over without guests")
	shift.worked_day = -1
	stage.dismiss(helper)

/datum/enterprise_check/shifts/proc/check_absence(datum/enterprise_shift/shift, mob/living/carbon/human/worker)
	CHECK_NEEDED(use(enterprise, worker, "shift_start", list("shift" = shift.id)), "The shift did not start for the last time")
	stage.audience.present -= worker
	CHECK_THAT(!shift.is_present(worker), "The shift does not notice that the worker is away")
	shift.next_guest = INFINITY
	shift.tick()
	CHECK_THAT(!shift.closing, "The shift closes as soon as the worker is away")
	shift.last_seen = world.time - ENTERPRISE_SHIFT_ABSENCE - 1 SECONDS
	shift.tick()
	CHECK_THAT(shift.closing, "The shift goes on without its worker")
	shift.tick()
	stage.audience.present += worker

/datum/enterprise_check/live_shift
	name = "A shift whose guests walk in by themselves"
	name_ru = "Смена, на которую гости приходят сами"
	needs = list("shift_types")
	var/limit = 40 SECONDS

/datum/enterprise_check/live_shift/conduct()
	fill_menu()
	var/mob/living/carbon/human/worker = stage.hire(stage.get_staff_job(), stage.get_spot_by(enterprise.ledgers[1]))
	var/datum/enterprise_shift/shift = enterprise.get_shift("waitress") || enterprise.get_shifts()[enterprise.get_shifts()[1]]
	CHECK_NEEDED(use(enterprise, worker, "shift_start", list("shift" = shift.id)), "The shift did not start")
	var/mob/living/simple_animal/enterprise_patron/guest = bring_guest(shift)
	CHECK_NEEDED(guest, "Nobody came")
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(is_waiting), guest), limit), "The guest has not walked to the table: [guest.get_goal()], [guest.goal_stage] at [AREACOORD(guest)]")
	CHECK_NEEDED(guest.meal_order, "The guest wants nothing")
	var/turf/spot = guest.meal_order.get_nearest_spot()
	if(guest.meal_order.dish_type)
		new guest.meal_order.dish_type(spot)
		var/obj/item/kitchen/fork/fork = new(get_turf(worker))
		fork.forceMove(spot)
	if(guest.meal_order.drink_type)
		var/obj/item/cup = make_cup(get_turf(worker), guest.meal_order.drink_type)
		cup.forceMove(spot)
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(is_eating), guest), 10 SECONDS), "The guest has not noticed what was put on the table")
	if(guest.meal_order)
		guest.rounds_had = ENTERPRISE_BAR_ROUNDS
		guest.meal_order.meal_until = world.time
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(has_gone), guest), limit), "The guest has not left after the meal")
	CHECK_SAME(shift.served, 1, "The orders served on the shift")

/datum/enterprise_check/live_shift/proc/is_waiting(mob/living/simple_animal/enterprise_patron/guest)
	return !QDELETED(guest) && guest.meal_order?.deadline

/datum/enterprise_check/live_shift/proc/is_eating(mob/living/simple_animal/enterprise_patron/guest)
	return QDELETED(guest) || guest.meal_order?.state == ENTERPRISE_ORDER_STATE_MEAL

/datum/enterprise_check/live_shift/proc/has_gone(mob/living/simple_animal/enterprise_patron/guest)
	return QDELETED(guest)
