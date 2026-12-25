/datum/enterprise_check/proc/hire_hand(hand_type, grade = 3, mob/living/carbon/human/owner)
	RETURN_TYPE(/datum/enterprise_hand)
	var/datum/enterprise_hand/hand = enterprise.make_hand(hand_type, grade)
	enterprise.book_balance = max(enterprise.book_balance, 5000)
	if(!hand.start_work(owner))
		qdel(hand)
		return null
	hand.body.set_pace(CHECK_PACE)
	return hand

/datum/enterprise_check/proc/is_at_home(datum/enterprise_hand/hand)
	var/turf/home = hand.get_home()
	if(!hand.body || !home || hand.body.z != home.z)
		return FALSE
	return get_turf(hand.body) == home || (hand.body.is_crowded(home) && get_dist(hand.body, home) <= 1)

/datum/enterprise_check/hands
	name = "Hired workers: who comes, what they cost and how they leave"
	name_ru = "Наёмные работники: кто приходит, сколько стоят и как уходят"
	needs = list("hand_types")

/datum/enterprise_check/hands/conduct()
	var/mob/living/carbon/human/owner = stage.hire_owner()
	enterprise.book_balance = 10000
	enterprise.applicants_day = -1
	enterprise.refresh_applicants()
	CHECK_SAME(length(enterprise.hands), length(enterprise.hand_types), "The applicants of the day")
	for(var/datum/enterprise_hand/hand as anything in enterprise.hands)
		CHECK_THAT(hand.applicant && length(hand.name) > 2 && hand.look_type, "An applicant has no name or no look")
	check_names()
	var/datum/enterprise_hand/first = enterprise.hands[1]
	CHECK_THAT(!first.start_work(owner), "An applicant works without being hired")
	use(enterprise, owner, "hand_take", list("id" = first.uid))
	CHECK_THAT(!first.applicant, "The applicant cannot be hired")
	enterprise.day_count++
	enterprise.refresh_applicants()
	CHECK_THAT(!QDELETED(first), "The hired one is gone with the applicants of yesterday")
	for(var/datum/enterprise_hand/hand as anything in enterprise.hands.Copy())
		qdel(hand)
	check_wages(owner)
	check_written(owner)
	for(var/hand_type in enterprise.hand_types)
		check_post(hand_type, owner)
	check_rest(owner)
	check_home(owner)
	check_blow(owner)

/datum/enterprise_check/hands/proc/check_names()
	var/namesakes = 0
	for(var/day in 1 to CHECK_NAME_DAYS)
		enterprise.applicants_day = -1
		enterprise.refresh_applicants()
		var/list/names = list()
		for(var/datum/enterprise_hand/hand as anything in enterprise.hands)
			names |= hand.name
		namesakes += length(enterprise.hands) - length(names)
	CHECK_SAME(namesakes, 0, "The namesakes among the applicants of [CHECK_NAME_DAYS] days")

/datum/enterprise_check/hands/proc/check_wages(mob/living/carbon/human/owner)
	for(var/hand_type in enterprise.hand_types)
		for(var/grade in 1 to 3)
			var/datum/enterprise_hand/hand = enterprise.make_hand(hand_type, grade)
			var/wage = round(initial(hand.wage) * enterprise.grade_wages[grade] / 100, 1)
			CHECK_SAME(hand.get_wage(), wage, "The wage of [hand.role] of the grade [grade]")
			qdel(hand)
	var/datum/enterprise_hand/hand = enterprise.make_hand(/datum/enterprise_hand/bard, 2)
	enterprise.book_balance = hand.get_wage() - 1
	CHECK_THAT(!hand.start_work(owner) && !hand.body, "A worker comes without being paid")
	enterprise.book_balance = hand.get_wage()
	CHECK_NEEDED(hand.start_work(owner) && hand.body, "A paid worker does not come")
	CHECK_SAME(enterprise.book_balance, 0, "The till after the first pay")
	for(var/day in 1 to ENTERPRISE_HAND_PATIENCE)
		CHECK_THAT(!QDELETED(hand) && hand.on_duty, "The worker left after [day - 1] days without pay")
		enterprise.day_count++
		enterprise.pay_hands()
	CHECK_THAT(QDELETED(hand), "The worker stays after [ENTERPRISE_HAND_PATIENCE] days without pay")
	CHECK_THAT(has_chronicle("hand_quit"), "The worker who left is not in the chronicle")

/datum/enterprise_check/hands/proc/check_written(mob/living/carbon/human/owner)
	var/datum/enterprise_hand/sample = enterprise.make_hand(/datum/enterprise_hand/waitress, 1)
	var/obj/effect/mob_spawn/enterprise_guest/hand/look = sample.get_looks()[1]
	qdel(sample)
	CHECK_THAT(use(enterprise, owner, "hand_create", list("role" = "waitress", "grade" = 2, "name" = "Molly <b>Brown</b>", "temper" = "gruff", "look" = initial(look.name), "about" = "Quick & kind", "portrait" = "https://example.com/x.png")), "A worker cannot be written in")
	var/datum/enterprise_hand/written = enterprise.hands[length(enterprise.hands)]
	CHECK_THAT(!findtext(written.name, "<") && findtext(written.name, "Molly"), "The written name is [written.name]")
	CHECK_SAME(written.temper, "gruff", "The written temper")
	CHECK_SAME(written.portrait, "", "The portrait from an unknown site")
	for(var/index in 1 to ENTERPRISE_HANDS_MAX + 2)
		use(enterprise, owner, "hand_create", list("role" = "bard", "grade" = 1, "name" = "Bard [index]"))
	CHECK_SAME(enterprise.count_hired(), ENTERPRISE_HANDS_MAX, "The most workers the book holds")
	CHECK_THAT(!use(enterprise, owner, "hand_create", list("role" = "king", "grade" = 1)), "A worker of an unknown role was written in")
	for(var/datum/enterprise_hand/hand as anything in enterprise.hands.Copy())
		qdel(hand)

/datum/enterprise_check/hands/proc/check_post(hand_type, mob/living/carbon/human/owner)
	var/datum/enterprise_hand/hand = hire_hand(hand_type, 3, owner)
	CHECK_NEEDED(hand, "[hand_type] has not come to work")
	CHECK_THAT(hand.get_home(), "[hand.role] has no place to work")
	CHECK_THAT(enterprise.contains(hand.get_home()), "[hand.role] works outside the house")
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(has_settled), hand), 40 SECONDS), "[hand.role] has not reached the place of work: at [AREACOORD(hand.body)], wanted [AREACOORD(hand.get_home())], doing [hand.get_state()]")
	CHECK_SAME(hand.body.name, hand.name, "The name of the body of [hand.role]")
	var/list/shown = hand.get_data()
	CHECK_THAT(shown["on_duty"] && shown["energy"] > 0, "[hand.role] is shown wrong in the book")
	var/datum/enterprise_hand/second = enterprise.make_hand(hand_type, 1)
	CHECK_SAME(!!second.start_work(owner), hand.limit > 1, "A second [hand.role] may work at the same time")
	qdel(second)
	hand.stop_work()
	CHECK_THAT(!hand.on_duty, "[hand.role] cannot be sent home")
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(is_bodiless), hand), 70 SECONDS), "[hand.role] has not left the house")
	qdel(hand)

/datum/enterprise_check/hands/proc/has_settled(datum/enterprise_hand/hand)
	return is_at_home(hand) || hand.body?.chore?.started

/datum/enterprise_check/hands/proc/is_bodiless(datum/enterprise_hand/hand)
	return QDELETED(hand) || !hand.body

/datum/enterprise_check/hands/proc/check_rest(mob/living/carbon/human/owner)
	var/datum/enterprise_hand/hand = hire_hand(/datum/enterprise_hand/waitress, 3, owner)
	CHECK_NEEDED(hand, "The waitress has not come")
	hand.energy = ENTERPRISE_HAND_WEARY - 1
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(is_resting), hand), 60 SECONDS), "A tired waitress does not go to bed: [hand.get_state()], at [AREACOORD(hand.body)], bed [AREACOORD(hand.get_bed())]")
	hand.energy_at -= 15 MINUTES
	hand.settle_energy()
	CHECK_THAT(hand.energy >= ENTERPRISE_HAND_ENERGY - 10 && !hand.resting, "The waitress has not slept enough: [hand.energy]")
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(is_up), hand), 30 SECONDS), "The waitress does not get up")
	qdel(hand)

/datum/enterprise_check/hands/proc/is_resting(datum/enterprise_hand/hand)
	return hand.resting && hand.body?.chore?.id == "rest" && hand.body.chore.started

/datum/enterprise_check/hands/proc/is_up(datum/enterprise_hand/hand)
	return !hand.body?.buckled && hand.body?.chore?.id != "rest"

/datum/enterprise_check/hands/proc/check_home(mob/living/carbon/human/owner)
	var/datum/enterprise_hand/hand = hire_hand(/datum/enterprise_hand/barman, 1, owner)
	CHECK_NEEDED(hand, "The barman has not come for a day at home")
	hand.energy = 10
	hand.stop_work()
	hand.energy_at -= 3 MINUTES
	CHECK_SAME(hand.settle_energy(), 10 + 3 * ENTERPRISE_HAND_REST, "The energy after three minutes at home")
	qdel(hand)

/datum/enterprise_check/hands/proc/check_blow(mob/living/carbon/human/owner)
	var/datum/enterprise_hand/hand = hire_hand(/datum/enterprise_hand/barman, 1, owner)
	CHECK_NEEDED(hand, "The barman has not come")
	var/mob/living/carbon/human/brute = stage.hire(null, hand.body)
	hand.body.adjustBruteLoss(500)
	CHECK_THAT(hand.body && hand.body.stat == CONSCIOUS, "A worker can be killed")
	hand.body.set_last_attacker(brute)
	CHECK_THAT(hand.body.floored_until > world.time, "A struck worker does not fall")
	CHECK_THAT(brute in enterprise.get_offenders(), "Nobody is after the one who strikes workers")
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(has_risen), hand), 15 SECONDS), "The struck worker does not get up")
	qdel(hand)

/datum/enterprise_check/hands/proc/has_risen(datum/enterprise_hand/hand)
	return hand.body && !hand.body.floored_until

/datum/enterprise_check/hand_work
	name = "Hired workers at work, from the order to the clean table"
	name_ru = "Наёмные за работой: от заказа до чистого стола"
	needs = list("hand_types", "guest_kinds")
	slow = TRUE
	var/planning = FALSE
	var/atom/planned

/datum/enterprise_check/hand_work/conduct()
	var/mob/living/carbon/human/owner = stage.hire_owner()
	enterprise.book_balance = 10000
	fill_menu()
	check_barman(owner)
	check_kitchen(owner)
	check_same_dish(owner)
	check_bard(owner)
	check_bouncer(owner)
	check_call(owner)
	check_delivery(owner)
	check_called_away(owner)

/datum/enterprise_check/proc/stock_up(drink_type, amount = 300)
	RETURN_TYPE(/obj/structure/fermentation_keg)
	var/obj/structure/fermentation_keg/first
	for(var/datum/enterprise_room/room as anything in enterprise.rooms)
		for(var/obj/structure/fermentation_keg/keg as anything in room.get_interior(/obj/structure/fermentation_keg))
			keg.reagents.clear_reagents()
			keg.brewing = FALSE
			if(!first)
				first = keg
				keg.reagents.add_reagent(drink_type, amount)
	return first

/datum/enterprise_check/hand_work/proc/is_served(mob/living/simple_animal/enterprise_patron/guest)
	return QDELETED(guest) || guest.meal_order?.state == ENTERPRISE_ORDER_STATE_MEAL

/datum/enterprise_check/hand_work/proc/is_cleaned(obj/item/cup)
	return QDELETED(cup)

/datum/enterprise_check/hand_work/proc/check_barman(mob/living/carbon/human/owner)
	var/datum/enterprise_hand/barman = hire_hand(/datum/enterprise_hand/barman, 3, owner)
	CHECK_NEEDED(barman, "The barman has not come")
	CHECK_THAT(wait_until(CALLBACK(src, TYPE_PROC_REF(/datum/enterprise_check, is_at_home), barman), 40 SECONDS), "The barman has not reached the bar")
	var/mob/living/simple_animal/enterprise_patron/guest = invite(goals = list(ENTERPRISE_PATRON_GOAL_BAR))
	CHECK_NEEDED(seat_to_wait(guest), "The guest at the bar asks for nothing")
	var/datum/enterprise_order/order = guest.meal_order
	order.deadline = world.time + 10 MINUTES
	var/obj/structure/fermentation_keg/keg = stock_up(order.drink_type)
	CHECK_NEEDED(keg, "The house has no kegs")
	var/money = enterprise.book_balance
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(is_served), guest), 60 SECONDS), "The barman has not served the guest: [barman.get_state()] at [AREACOORD(barman.body)]")
	CHECK_SAME(enterprise.book_balance, money, "The till after drink from the house's own keg")
	CHECK_SAME(round(keg.reagents.total_volume), 300 - ENTERPRISE_ORDER_DRINK_PORTION, "The keg after one portion")
	guest.rounds_had = ENTERPRISE_BAR_ROUNDS
	var/obj/item/cup = guest.last_cup?.resolve()
	if(guest.meal_order)
		finish_meal(guest)
	guest.leave()
	CHECK_THAT(enterprise.book_balance > money, "The guest has not paid for the drink the barman served")
	barman.next_cleaning = 0
	CHECK_THAT(cup && wait_until(CALLBACK(src, PROC_REF(is_cleaned), cup), 60 SECONDS), "The barman leaves the empty cup on the bar")
	qdel(barman)

/datum/enterprise_check/hand_work/proc/check_kitchen(mob/living/carbon/human/owner)
	var/datum/enterprise_hand/cook = hire_hand(/datum/enterprise_hand/cook, 3, owner)
	var/datum/enterprise_hand/waitress = hire_hand(/datum/enterprise_hand/waitress, 3, owner)
	CHECK_NEEDED(cook && waitress, "The cook or the waitress has not come")
	var/mob/living/simple_animal/enterprise_patron/guest = invite(goals = list(ENTERPRISE_PATRON_GOAL_ORDER))
	CHECK_NEEDED(seat_to_wait(guest), "The guest at the table asks for nothing")
	var/datum/enterprise_order/order = guest.meal_order
	order.deadline = world.time + 10 MINUTES
	stock_up(order.drink_type)
	var/money = enterprise.book_balance
	var/dish_type = order.dish_type
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(is_served), guest), 180 SECONDS), "The cook and the waitress have not served the guest: the cook [cook.get_state()], the waitress [waitress.get_state()] at [AREACOORD(waitress.body)], the dish is [enterprise.find_ready_dish(dish_type) ? "ready" : "not ready"]")
	CHECK_THAT(enterprise.book_balance < money, "The cook has not paid for the products")
	if(guest.meal_order)
		finish_meal(guest)
	guest.leave()
	var/first_id = enterprise.menu[ENTERPRISE_MENU_KITCHEN][1]
	use(enterprise, owner, "cook_add", list("id" = first_id, "count" = 1))
	dish_type = enterprise.menu_types[first_id]
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(is_cooked), dish_type), 120 SECONDS), "The cook has not made a dish for the stock: [cook.get_state()]")
	var/mob/living/carbon/human/buyer = stage.hire(null, waitress.body)
	check_sale(waitress, buyer, dish_type)
	qdel(cook)
	qdel(waitress)

/datum/enterprise_check/hand_work/proc/check_same_dish(mob/living/carbon/human/owner)
	var/datum/enterprise_hand/cook = hire_hand(/datum/enterprise_hand/cook, 3, owner)
	var/datum/enterprise_hand/other = hire_hand(/datum/enterprise_hand/bard, 3, owner)
	CHECK_NEEDED(cook && other, "The cook has not come for the second time")
	cook.body.ai_controller.set_ai_status(AI_STATUS_OFF)
	enterprise.cook_queue = list()
	var/dish_type = enterprise.menu_types[enterprise.menu[ENTERPRISE_MENU_KITCHEN][1]]
	for(var/turf/spot as anything in enterprise.get_pass_turfs())
		for(var/obj/item/reagent_containers/food/old in spot)
			qdel(old)
	var/list/datum/enterprise_order/orders = list()
	for(var/number in 1 to 3)
		var/mob/living/simple_animal/enterprise_patron/guest = invite(goals = list(ENTERPRISE_PATRON_GOAL_ORDER))
		CHECK_NEEDED(seat_to_wait(guest), "The guest [number] has not sat down to wait")
		guest.meal_order.set_dish(dish_type)
		guest.meal_order.deadline = world.time + (4 + number) MINUTES
		orders += guest.meal_order
	var/obj/item/dish = new dish_type(enterprise.get_pass_turf())
	for(var/number in 2 to 3)
		var/datum/enterprise_cooking/cooking = enterprise.get_next_cooking(cook)
		CHECK_NEEDED(cooking, "The cook thinks that one dish is enough for three guests")
		CHECK_THAT(cooking.order_ref?.resolve() == orders[number], "The cook has taken the wrong order instead of the number [number]")
		cooking.cook_ref = WEAKREF(other)
	CHECK_THAT(isnull(enterprise.get_next_cooking(cook)), "The cook makes more dishes than there are guests")
	check_served_meanwhile(cook, orders[2])
	enterprise.cook_queue = list()
	qdel(dish)
	clear_guests()
	qdel(cook)
	qdel(other)

/datum/enterprise_check/hand_work/proc/check_served_meanwhile(datum/enterprise_hand/cook, datum/enterprise_order/order)
	var/datum/enterprise_cooking/cooking = enterprise.cook_queue[1]
	CHECK_NEEDED(cooking.order_ref?.resolve() == order, "The first dish in the queue is for another guest")
	cooking.cook_ref = null
	CHECK_SAME(enterprise.get_next_cooking(cook), cooking, "The dish that the cook was called away from")
	order.state = ENTERPRISE_ORDER_STATE_MEAL
	CHECK_THAT(isnull(enterprise.get_next_cooking(cook)), "The cook buys products for a guest who is already eating")
	CHECK_THAT(!(cooking in enterprise.cook_queue), "The dish nobody waits for is still in the queue")
	cooking.stocked = TRUE
	enterprise.cook_queue += cooking
	CHECK_SAME(enterprise.get_next_cooking(cook), cooking, "The dish whose products are already bought")

/datum/enterprise_check/hand_work/proc/is_cooked(dish_type)
	return !!enterprise.find_ready_dish(dish_type)

/datum/enterprise_check/hand_work/proc/check_sale(datum/enterprise_hand/seller, mob/living/carbon/human/buyer, dish_type)
	var/list/item
	for(var/list/candidate as anything in seller.get_goods())
		if(enterprise.menu_types[candidate["id"]] == dish_type)
			item = candidate
	CHECK_NEEDED(item, "The waitress does not sell what is on the menu")
	var/price = item["price"]
	set_bank(buyer, price - 1)
	var/money = enterprise.book_balance
	var/earned = enterprise.earned_round
	var/players = enterprise.player_money
	buyer.forceMove(stage.get_spot_by(seller.body))
	CHECK_THAT(!use(seller, buyer, "order", list("id" = item["id"])), "A dish was sold for less than it costs")
	CHECK_SAME(get_bank(buyer), price - 1, "The account after a sale that failed")
	set_bank(buyer, price)
	CHECK_THAT(use(seller, buyer, "order", list("id" = item["id"])), "The waitress does not sell a ready dish")
	CHECK_SAME(get_bank(buyer), 0, "The account after the purchase")
	CHECK_SAME(enterprise.book_balance, money + price, "The till after the sale")
	CHECK_SAME(enterprise.earned_round, earned + price, "The takings after the sale")
	CHECK_SAME(enterprise.player_money, players + price, "The money from townsfolk after the sale")
	CHECK_THAT(locate(dish_type) in buyer.held_items, "The buyer has not got the dish")
	set_bank(buyer, price * 3)
	CHECK_THAT(use(seller, buyer, "order", list("id" = item["id"])), "A dish cannot be ordered from the cook")
	CHECK_THAT(length(enterprise.cook_queue), "The dish that was paid for is not in the queue")
	CHECK_SAME(get_bank(buyer), price * 2, "The account after an order to the cook")
	for(var/datum/enterprise_hand/cook/cook in enterprise.hands.Copy())
		qdel(cook)
	enterprise.return_advances()
	CHECK_SAME(get_bank(buyer), price * 3, "The account after the cook was gone and the money came back")
	CHECK_SAME(length(enterprise.cook_queue), 0, "The queue without a cook")

/datum/enterprise_check/hand_work/proc/check_called_away(mob/living/carbon/human/owner)
	clear_guests()
	var/mob/living/simple_animal/enterprise_patron/guest = invite(goals = list(ENTERPRISE_PATRON_GOAL_ORDER))
	CHECK_NEEDED(seat_to_wait(guest), "The guest whose waitress is called away asks for nothing")
	guest.meal_order.deadline = world.time + 10 MINUTES
	stock_up(guest.meal_order.drink_type)
	var/dish_type = guest.meal_order.dish_type
	var/obj/item/dish = new dish_type(enterprise.get_pass_turf())
	var/errors = GLOB.total_runtimes
	var/datum/enterprise_hand/struck = start_planning(owner, /datum/enterprise_chore/carry)
	CHECK_NEEDED(struck, "No waitress has gone for the dish of a guest")
	struck.body.fall_down(1 MINUTES)
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(has_planned))), "The struck waitress is still thinking")
	CHECK_THAT(!planned && !struck.body.chore, "The struck waitress goes on with her work")
	qdel(struck)
	guest.leave()
	enterprise.order_delivery(dish, owner)
	var/datum/enterprise_hand/gone = start_planning(owner, /datum/enterprise_chore/deliver)
	CHECK_NEEDED(gone, "No waitress has gone for the dish of a buyer")
	qdel(gone.body)
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(has_planned))), "The waitress who is gone is still thinking")
	CHECK_SAME(GLOB.total_runtimes, errors, "The errors after the waitresses were called away")
	qdel(gone)
	qdel(dish)

/datum/enterprise_check/hand_work/proc/start_planning(mob/living/carbon/human/owner, chore_type)
	RETURN_TYPE(/datum/enterprise_hand)
	var/datum/enterprise_hand/waitress = hire_hand(/datum/enterprise_hand/waitress, 3, owner)
	if(!waitress)
		return null
	waitress.body.ai_controller.set_ai_status(AI_STATUS_OFF)
	start_slowly(CALLBACK(src, PROC_REF(plan_work), waitress.body))
	CHECK_THAT(planning, "The waitress finds the way at once, nothing can happen meanwhile")
	CHECK_THAT(istype(waitress.body.chore, chore_type), "The waitress is up to [waitress.body.chore?.type] instead of [chore_type]")
	return waitress

/datum/enterprise_check/hand_work/proc/plan_work(mob/living/simple_animal/enterprise_folk/worker/worker)
	planning = TRUE
	planned = worker.plan()
	planning = FALSE

/datum/enterprise_check/hand_work/proc/has_planned()
	return !planning

/datum/enterprise_check/hand_work/proc/check_delivery(mob/living/carbon/human/owner)
	var/datum/enterprise_hand/waitress = hire_hand(/datum/enterprise_hand/waitress, 3, owner)
	CHECK_NEEDED(waitress, "The waitress has not come to bring dishes")
	var/dish_type = enterprise.menu_types[enterprise.menu[ENTERPRISE_MENU_KITCHEN][1]]
	for(var/turf/spot as anything in enterprise.get_pass_turfs())
		for(var/obj/item/reagent_containers/food/old in spot)
			qdel(old)
	var/mob/living/carbon/human/buyer = stage.hire(null, stage.get_spot_by(enterprise.ledgers[1]))
	var/obj/item/dish = new dish_type(enterprise.get_pass_turf())
	enterprise.order_delivery(dish, buyer)
	CHECK_THAT(!enterprise.find_ready_dish(dish_type), "A dish that was paid for may be given to someone else")
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(is_handed), dish, buyer), 90 SECONDS), "The waitress has not brought the dish to its buyer: [waitress.get_state()] at [AREACOORD(waitress.body)], the dish is at [AREACOORD(dish)]")
	CHECK_SAME(length(enterprise.deliveries), 0, "The dishes to bring after one was handed over")
	CHECK_THAT(!HAS_TRAIT(dish, TRAIT_ENTERPRISE_RESERVED), "The dish is still kept after it was handed over")
	buyer.dropItemToGround(dish, TRUE)
	dish.forceMove(enterprise.get_pass_turf())
	var/datum/enterprise_delivery/delivery = enterprise.order_delivery(dish, buyer)
	delivery.tries = 1
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(is_on_counter), dish), 90 SECONDS), "The dish of a buyer who cannot be reached is not on the counter but at [AREACOORD(dish)]: [waitress.get_state()]")
	CHECK_THAT(HAS_TRAIT(dish, TRAIT_ENTERPRISE_RESERVED), "The dish on the counter is not kept for its buyer")
	dish.forceMove(enterprise.get_pass_turf())
	enterprise.order_delivery(dish, buyer)
	stage.dismiss(buyer)
	CHECK_THAT(!enterprise.get_next_delivery(waitress) && !length(enterprise.deliveries), "The dish waits for a buyer who is gone")
	CHECK_SAME(enterprise.find_ready_dish(dish_type), dish, "The dish of a buyer who is gone")
	qdel(waitress)

/datum/enterprise_check/hand_work/proc/is_handed(obj/item/dish, mob/living/carbon/human/buyer)
	return QDELETED(dish) || (dish in buyer.held_items)

/datum/enterprise_check/hand_work/proc/is_on_counter(obj/item/dish)
	return QDELETED(dish) || (dish.loc in enterprise.get_bar_turfs())

/datum/enterprise_check/hand_work/proc/check_bard(mob/living/carbon/human/owner)
	var/datum/enterprise_hand/bard = hire_hand(/datum/enterprise_hand/bard, 3, owner)
	CHECK_NEEDED(bard, "The bard has not come")
	var/list/data = bard.get_data()
	CHECK_THAT(length(data["songs"]), "The bard knows no songs")
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(is_playing), bard), 60 SECONDS), "The bard does not play: [bard.get_state()]")
	var/mob/living/simple_animal/enterprise_patron/guest = invite()
	guest.ai_controller.set_ai_status(AI_STATUS_OFF)
	guest.forceMove(stage.get_spot_by(bard.body))
	guest.guest_mood = ENTERPRISE_MOOD_NEUTRAL
	enterprise.play_to_guests(bard.body)
	CHECK_SAME(guest.guest_mood, 1, "The mood of a guest who hears the bard")
	guest.leave()
	qdel(bard)

/datum/enterprise_check/hand_work/proc/is_playing(datum/enterprise_hand/bard)
	return bard.body?.chore?.id == "perform" && bard.body.chore.started

/datum/enterprise_check/hand_work/proc/check_bouncer(mob/living/carbon/human/owner)
	var/datum/enterprise_hand/bouncer = hire_hand(/datum/enterprise_hand/bouncer, 3, owner)
	CHECK_NEEDED(bouncer, "The bouncer has not come")
	var/mob/living/simple_animal/enterprise_patron/brute = invite(goals = list(ENTERPRISE_PATRON_GOAL_TABLE))
	CHECK_NEEDED(settle(brute), "The rowdy guest has not sat down")
	brute.stay_until = INFINITY
	make_rowdy(brute)
	CHECK_SAME(brute.get_trouble(), "rowdy", "The trouble of a rowdy guest")
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(is_put_out), brute), 120 SECONDS), "The bouncer has not put a rowdy guest out: [bouncer.get_state()], the trouble is [brute.get_trouble()]")
	if(!QDELETED(brute))
		brute.leave()
	var/mob/living/carbon/human/offender = stage.hire(null, bouncer.body)
	enterprise.raise_alarm(offender)
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(is_floored), offender), 30 SECONDS), "The bouncer has not knocked the offender down: [bouncer.get_state()]")
	qdel(bouncer)

/datum/enterprise_check/hand_work/proc/make_rowdy(mob/living/simple_animal/enterprise_patron/guest)
	guest.rowdy = TRUE
	guest.exposed = TRUE

/datum/enterprise_check/hand_work/proc/is_put_out(mob/living/simple_animal/enterprise_patron/guest)
	return QDELETED(guest) || guest.leaving

/datum/enterprise_check/hand_work/proc/is_floored(mob/living/carbon/human/offender)
	return offender.IsKnockdown()

/datum/enterprise_check/hand_work/proc/check_call(mob/living/carbon/human/owner)
	var/datum/enterprise_hand/waitress/waitress = hire_hand(/datum/enterprise_hand/waitress, 3, owner)
	CHECK_NEEDED(waitress, "The waitress has not come")
	waitress.name = "May Brown"
	waitress.body.ai_controller.set_ai_status(AI_STATUS_OFF)
	waitress.body.forceMove(waitress.get_home())
	var/mob/living/carbon/human/speaker = stage.hire(null, waitress.body)
	var/list/calls = list(
		"Waitress, over here!" = TRUE,
		"Официантка, сюда!" = TRUE,
		"May, come here please" = TRUE,
		"Hey may!" = TRUE,
		"Maybe we should go" = FALSE,
		"What a dismaying day" = FALSE,
		"Good evening" = FALSE,
	)
	for(var/line in calls)
		waitress.calls = list()
		waitress.on_hear(speaker, line)
		CHECK_SAME(length(waitress.calls) > 0, calls[line], "The waitress May comes to the words «[line]»")
	qdel(waitress)
