/datum/enterprise_check/till
	name = "The till, taxes, opening hours and parts of the house"
	name_ru = "Касса, налог, часы работы и части таверны"
	needs = list("guest_kinds")

/datum/enterprise_check/till/conduct()
	var/mob/living/carbon/human/owner = stage.hire_owner()
	var/mob/living/carbon/human/worker = stage.hire(stage.get_staff_job(), owner)
	check_withdrawal(owner, worker)
	check_tax()
	check_zones(owner, worker)
	check_closing(owner)

/datum/enterprise_check/till/proc/check_withdrawal(mob/living/carbon/human/owner, mob/living/carbon/human/worker)
	enterprise.book_balance = 0
	enterprise.earned_round = 0
	enterprise.earned_today = 0
	enterprise.earn(300)
	CHECK_THAT(!use(enterprise, worker, "withdraw", list("amount" = 50)), "A worker can take money out of the till")
	CHECK_SAME(enterprise.book_balance, 300, "The till after a worker asked for money")
	CHECK_THAT(use(enterprise, owner, "withdraw", list("amount" = 120)), "The owner cannot take money out of the till")
	CHECK_SAME(enterprise.book_balance, 180, "The till after the owner took money")
	var/list/coins = list()
	for(var/obj/item/coin/coin in owner.held_items)
		coins += coin
	for(var/obj/item/coin/coin in get_turf(owner))
		coins += coin
	CHECK_SAME(count_coins(list(owner)) + count_coins(list(get_turf(owner))) - count_coins(list(owner)), count_coins(list(get_turf(owner))), "The coins on the floor")
	var/taken = 0
	for(var/obj/item/coin/coin as anything in coins)
		taken += coin.get_real_price()
	CHECK_SAME(taken, 120, "The coins the owner got")
	for(var/obj/item/coin/coin as anything in coins)
		enterprise.ledgers[1].item_interaction(owner, coin)
		CHECK_THAT(!QDELETED(coin), "The till has swallowed the coins of the owner")
	CHECK_SAME(enterprise.book_balance, 180, "The till after the owner tried to put the coins back")
	CHECK_SAME(enterprise.earned_round, 300, "What goes into the save after the owner took money")
	for(var/amount in list(-5, 0, null, "50", 1.4))
		use(enterprise, owner, "withdraw", list("amount" = amount))
	CHECK_SAME(enterprise.book_balance, 179, "The till after odd requests")
	for(var/obj/item/coin/coin in owner.get_all_gear())
		qdel(coin)

/datum/enterprise_check/till/proc/check_tax()
	for(var/level in 0 to ENTERPRISE_MAX_LEVEL)
		for(var/datum/enterprise_room/room as anything in enterprise.rooms)
			room.set_level(level)
		CHECK_SAME(enterprise.get_tax_percent(), enterprise.tax_percents[level + 1], "The tax of a house of the level [level]")
	enterprise.book_balance = 1000
	enterprise.earned_today = 500
	var/treasury = SStreasury.treasury_value
	enterprise.settle_day()
	CHECK_SAME(enterprise.book_balance, 900, "The till after a tax of 20% of 500")
	CHECK_THAT(SStreasury.treasury_value > treasury, "The town has not got the tax")
	enterprise.book_balance = 30
	enterprise.settle_day()
	CHECK_SAME(enterprise.book_balance, 0, "The till that could not cover the tax")

/datum/enterprise_check/till/proc/check_zones(mob/living/carbon/human/owner, mob/living/carbon/human/worker)
	fill_menu()
	CHECK_THAT(!use(enterprise, worker, "set_zone", list("zone" = ENTERPRISE_ZONE_BAR, "open" = FALSE)), "A worker may close the bar")
	var/mob/living/simple_animal/enterprise_patron/sitting = invite(goals = list(ENTERPRISE_PATRON_GOAL_BAR, ENTERPRISE_PATRON_GOAL_TABLE))
	CHECK_NEEDED(settle(sitting), "The guest has not sat down at the bar")
	var/mob/living/simple_animal/enterprise_patron/walking = invite(goals = list(ENTERPRISE_PATRON_GOAL_BAR, ENTERPRISE_PATRON_GOAL_TABLE))
	CHECK_THAT(use(enterprise, owner, "set_zone", list("zone" = ENTERPRISE_ZONE_BAR, "open" = FALSE)), "The owner cannot close the bar")
	CHECK_SAME(sitting.get_goal(), ENTERPRISE_PATRON_GOAL_BAR, "The goal of a guest who already sits at the bar")
	CHECK_SAME(walking.get_goal(), ENTERPRISE_PATRON_GOAL_TABLE, "The goal of a guest on the way to a closed bar")
	var/datum/enterprise_shift/shift = enterprise.get_shift("bar")
	shift.worked_day = -1
	CHECK_SAME(shift.get_block(), "zone", "The bar shift with a closed bar")
	var/mob/living/simple_animal/enterprise_patron/late = enterprise.summon_patron(/mob/living/simple_animal/enterprise_patron/vagrant, enterprise.get_entrance_turf())
	CHECK_THAT(!(ENTERPRISE_PATRON_GOAL_BAR in late.goals), "A new guest heads for a closed bar")
	for(var/zone in enterprise.zones)
		use(enterprise, owner, "set_zone", list("zone" = zone, "open" = FALSE))
		CHECK_THAT(!enterprise.is_zone_open(zone), "The part [zone] cannot be closed")
	for(var/zone in enterprise.zones)
		use(enterprise, owner, "set_zone", list("zone" = zone, "open" = TRUE))
		CHECK_THAT(enterprise.is_zone_open(zone), "The part [zone] cannot be opened")
	use(enterprise, owner, "set_zone", list("zone" = "nonsense", "open" = FALSE))
	CHECK_SAME(length(enterprise.closed_zones), 0, "The closed parts after an odd request")
	clear_guests()

/datum/enterprise_check/till/proc/check_closing(mob/living/carbon/human/owner)
	var/mob/living/simple_animal/enterprise_patron/idle = invite(goals = list(ENTERPRISE_PATRON_GOAL_TABLE))
	settle(idle)
	var/mob/living/simple_animal/enterprise_patron/lodger = invite(goals = list(ENTERPRISE_PATRON_GOAL_ROOM))
	settle(lodger)
	CHECK_THAT(use(enterprise, owner, "set_open", list("open" = FALSE)), "The house cannot be closed")
	CHECK_THAT(!enterprise.open && has_chronicle("closed"), "The closing is not in the chronicle")
	idle.go_home()
	lodger.go_home()
	CHECK_THAT(idle.leaving, "An idle guest stays in a closed house")
	CHECK_THAT(!lodger.leaving, "A lodger is put out of a closed house")
	enterprise.guest_calls_left = 2
	use(enterprise, owner, "call_guest")
	CHECK_SAME(enterprise.guest_calls_left, 2, "The calls after calling a guest to a closed house")
	for(var/id in enterprise.get_shifts())
		enterprise.get_shift(id).worked_day = -1
		CHECK_SAME(enterprise.get_shift(id).get_block(), "closed", "The [id] shift of a closed house")
	CHECK_THAT(use(enterprise, owner, "set_open", list("open" = TRUE)) && enterprise.open, "The house cannot be opened again")
	clear_guests()

/datum/enterprise_check/crew
	name = "Hiring, wages and ranks of people"
	name_ru = "Приём, жалованье и ранги людей"

/datum/enterprise_check/crew/conduct()
	var/mob/living/carbon/human/owner = stage.hire_owner()
	var/mob/living/carbon/human/recruit = stage.hire(null, owner)
	var/mob/living/carbon/human/cook = stage.hire(stage.get_staff_job(), owner)
	CHECK_THAT(recruit in enterprise.get_recruits(owner), "The one who stands near is not offered for hire")
	CHECK_THAT(!(cook in enterprise.get_recruits(owner)), "One of the staff is offered for hire")
	stage.audience.answer = FALSE
	enterprise.ask_recruit(owner, recruit)
	CHECK_THAT(!enterprise.is_staff(recruit), "The one who refused was hired")
	stage.audience.answer = TRUE
	enterprise.ask_recruit(owner, recruit)
	CHECK_THAT(enterprise.is_staff(recruit) && !enterprise.is_manager(recruit), "The one who agreed was not hired")
	var/datum/enterprise_employee/record = enterprise.get_employee(recruit)
	use(enterprise, owner, "wage", list("id" = record.uid, "wage" = 90))
	CHECK_SAME(record.wage, 90, "The wage the owner set")
	use(enterprise, owner, "wage", list("id" = record.uid, "wage" = 100000))
	CHECK_SAME(record.wage, ENTERPRISE_WAGE_MAX, "The highest wage")
	use(enterprise, owner, "wage", list("id" = record.uid, "wage" = -5))
	CHECK_SAME(record.wage, 0, "The lowest wage")
	use(enterprise, recruit, "wage", list("id" = record.uid, "wage" = 50))
	CHECK_SAME(record.wage, 0, "The wage a worker set for themselves")
	record.wage = 100
	enterprise.book_balance = 1000
	set_bank(recruit, 0)
	CHECK_SAME(enterprise.pay_wage(recruit, 0.5), 50, "The pay for half a shift")
	CHECK_THAT(get_bank(recruit) > 0, "The wage has not reached the account")
	enterprise.book_balance = 30
	CHECK_SAME(enterprise.pay_wage(recruit, 1), 30, "The pay from a till that is nearly empty")
	CHECK_SAME(enterprise.book_balance, 0, "The till after the wage")
	CHECK_THAT(use(enterprise, owner, "partner", list("id" = record.uid, "partner" = TRUE)) && enterprise.is_owner(recruit), "The owner cannot name a co-owner")
	var/datum/enterprise_employee/cook_record = enterprise.get_employee(cook)
	CHECK_THAT(!use(enterprise, recruit, "partner", list("id" = cook_record.uid, "partner" = TRUE)), "A co-owner can name co-owners")
	var/datum/enterprise_employee/owner_record = enterprise.get_employee(owner)
	CHECK_THAT(!use(enterprise, recruit, "dismiss", list("id" = owner_record.uid)) && enterprise.is_owner(owner), "A co-owner can dismiss the owner")
	CHECK_THAT(use(enterprise, owner, "partner", list("id" = record.uid, "partner" = FALSE)) && !enterprise.is_owner(recruit), "A co-owner cannot be taken down")
	fill_menu()
	var/list/shifts = enterprise.get_shifts()
	var/datum/enterprise_shift/shift = length(shifts) ? shifts[shifts[1]] : null
	if(shift)
		shift.worked_day = -1
		use(enterprise, recruit, "shift_start", list("shift" = shift.id))
		CHECK_THAT(shift.active, "The hired one cannot start a shift")
	CHECK_THAT(use(enterprise, owner, "dismiss", list("id" = record.uid)) && !enterprise.is_staff(recruit), "The owner cannot dismiss a worker")
	if(shift)
		CHECK_THAT(shift.closing || !shift.active, "The shift of the dismissed worker goes on")
	CHECK_THAT(use(enterprise, owner, "recall", list("id" = record.uid)) && enterprise.is_staff(recruit), "The dismissed one cannot be taken back")
	if(shift)
		clear_guests()
		shift.tick()
