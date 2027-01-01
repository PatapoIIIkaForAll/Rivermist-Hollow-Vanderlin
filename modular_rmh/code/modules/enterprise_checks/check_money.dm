/datum/enterprise_check/proc/count_purse(mob/living/carbon/human/who)
	. = count_coins(list(who))
	for(var/obj/item/coin/coin in get_turf(who))
		. += coin.get_real_price()

/datum/enterprise_check/proc/give_coins(mob/living/carbon/human/who, amount)
	drop_coins(who)
	who.put_in_hands(new /obj/item/coin/copper(get_turf(who), amount))

/datum/enterprise_check/deposits
	name = "Coins put into the till and the limit on money from townsfolk"
	name_ru = "Монеты в кассу и предел для денег от жителей"
	house_types = list(/datum/enterprise/tavern)
	owner_level = 0

/datum/enterprise_check/deposits/conduct()
	var/mob/living/carbon/human/owner = stage.hire_owner()
	var/mob/living/carbon/human/worker = stage.hire(stage.get_staff_job(), owner)
	var/mob/living/carbon/human/stranger = stage.hire(null, owner)
	check_limits(owner)
	check_totals(owner)
	check_clicks(owner, worker, stranger)
	check_button(worker, stranger)
	check_ceiling(worker)
	check_return(owner)
	check_payments(worker, stranger)

/datum/enterprise_check/deposits/proc/clear_till(level = 0)
	enterprise.set_owner_level(level)
	enterprise.book_balance = 0
	enterprise.earned_round = 0
	enterprise.earned_today = 0
	enterprise.player_money = 0
	enterprise.coins_out = 0
	enterprise.chronicle = list()

/datum/enterprise_check/deposits/proc/check_till(book, round, players, what)
	CHECK_SAME(enterprise.book_balance, book, "The till [what]")
	CHECK_SAME(enterprise.earned_round, round, "The takings of the round [what]")
	CHECK_SAME(enterprise.player_money, players, "The money from townsfolk [what]")

/datum/enterprise_check/deposits/proc/check_limits(mob/living/carbon/human/viewer)
	var/list/limits = list(750, 4500, 6000, 9000, null)
	for(var/level in 0 to length(enterprise.prestige_thresholds))
		clear_till(level)
		enterprise.player_money = 12345
		enterprise.note_totals()
		var/limit = limits[level + 1]
		var/list/house = read_window(enterprise, viewer)["house"]
		CHECK_SAME(enterprise.get_player_limit(), limit, "The limit on money from townsfolk on the level [level]")
		CHECK_SAME(house["players_limit"], limit, "The limit in the book on the level [level]")
		CHECK_SAME(house["players"], limit || 12345, "The money from townsfolk in the book on the level [level]")
		var/list/perks = enterprise.get_level_perks()
		CHECK_SAME(perks[level + 1]["player_limit"], limit, "The limit in the table of levels on the level [level]")

/datum/enterprise_check/deposits/proc/check_shown(mob/living/carbon/human/viewer, round, players, what)
	var/list/shown = read_window(enterprise, viewer)
	CHECK_SAME(shown["earned_round"], round, "The takings in the book [what]")
	CHECK_SAME(shown["house"]["players"], players, "The money from townsfolk in the book [what]")

/datum/enterprise_check/deposits/proc/check_totals(mob/living/carbon/human/owner)
	clear_till()
	enterprise.open = TRUE
	enterprise.note_totals()
	enterprise.earn(100)
	enterprise.earn_from_players(20)
	check_shown(owner, 0, 0, "before the half hour is over")
	enterprise.sum_up()
	check_shown(owner, 120, 20, "after the half hour")
	enterprise.earn_from_players(30)
	check_shown(owner, 120, 20, "before the house is closed")
	CHECK_THAT(use(enterprise, owner, "set_open", list("open" = FALSE)), "The house cannot be closed")
	check_shown(owner, 150, 50, "after the house was closed")
	enterprise.earn(10)
	check_shown(owner, 160, 50, "after the last guests of a closed house paid")
	CHECK_THAT(use(enterprise, owner, "set_open", list("open" = TRUE)), "The house cannot be opened again")

/datum/enterprise_check/deposits/proc/check_clicks(mob/living/carbon/human/owner, mob/living/carbon/human/worker, mob/living/carbon/human/stranger)
	clear_till()
	var/obj/structure/fake_machine/enterprise_ledger/ledger = enterprise.ledgers[1]
	var/obj/item/coin/silver/purse = new(get_turf(owner), 3)
	CHECK_SAME(ledger.item_interaction(stranger, purse), ITEM_INTERACT_BLOCKING, "The answer of the ledger to the coins of a stranger")
	CHECK_THAT(!QDELETED(purse), "The till has swallowed the coins of a stranger")
	check_till(0, 0, 0, "after a stranger came with coins")
	CHECK_SAME(ledger.item_interaction(worker, purse), ITEM_INTERACT_SUCCESS, "The answer of the ledger to the coins of a worker")
	CHECK_THAT(QDELETED(purse), "The coins put into the till are still there")
	check_till(30, 30, 30, "after a click with 30")
	ledger.item_interaction(worker, new /obj/item/coin/copper(get_turf(worker), 12))
	check_till(42, 42, 42, "after a click with 12 more")
	CHECK_SAME(length(enterprise.chronicle), 1, "The lines about two payments of one person")
	CHECK_SAME(enterprise.chronicle[1]["paid"], 42, "The sum in the chronicle")
	ledger.item_interaction(owner, new /obj/item/coin/copper(get_turf(owner), 5))
	CHECK_SAME(length(enterprise.chronicle), 2, "The lines about payments of two people")
	CHECK_SAME(enterprise.chronicle[1]["who"], owner.real_name, "The name of the one who paid last")
	var/obj/item/coin/inqcoin/token = new(get_turf(worker))
	CHECK_SAME(ledger.item_interaction(worker, token), NONE, "The answer of the ledger to a coin of the inquisition")
	CHECK_THAT(!QDELETED(token), "The till has swallowed a coin of the inquisition")
	qdel(token)

/datum/enterprise_check/deposits/proc/check_button(mob/living/carbon/human/worker, mob/living/carbon/human/stranger)
	clear_till()
	give_coins(stranger, 50)
	CHECK_THAT(!use(enterprise, stranger, "deposit", list("amount" = 50)), "A stranger puts coins into the till")
	CHECK_SAME(count_purse(stranger), 50, "The purse of a stranger")
	drop_coins(stranger)
	drop_coins(worker)
	CHECK_THAT(!use(enterprise, worker, "deposit", list("amount" = 10)), "An empty purse fills the till")
	worker.put_in_hands(new /obj/item/coin/gold(get_turf(worker), 1))
	CHECK_THAT(use(enterprise, worker, "deposit", list("amount" = 25)), "The button does not put coins into the till")
	CHECK_THAT(!use_at_once(enterprise, worker, "deposit", list("amount" = 25)), "The coins go into the till twice within two seconds")
	check_till(25, 25, 25, "after the button with 25")
	CHECK_SAME(count_purse(worker), 75, "The change from a gold coin")
	for(var/amount in list(-5, 0, null, "50", list(1), get_broken_number()))
		CHECK_THAT(!use(enterprise, worker, "deposit", list("amount" = amount)), "The till takes an odd sum: [show_value(amount)]")
	use(enterprise, worker, "deposit", list("amount" = 1.9))
	check_till(26, 26, 26, "after the button with 1.9")
	use(enterprise, worker, "deposit", list("amount" = 100000))
	check_till(100, 100, 100, "after the button with more than there is in the purse")
	CHECK_SAME(count_purse(worker), 0, "The purse after everything was put into the till")

/datum/enterprise_check/deposits/proc/check_ceiling(mob/living/carbon/human/worker)
	for(var/level in 0 to length(enterprise.prestige_thresholds))
		clear_till(level)
		var/limit = enterprise.get_player_limit()
		var/what = "on the level [level]"
		enterprise.player_money = limit ? limit - 10 : 20000
		enterprise.earned_round = enterprise.player_money
		enterprise.book_balance = enterprise.player_money
		var/before = enterprise.player_money
		var/taken = limit ? 10 : 30
		give_coins(worker, 30)
		CHECK_THAT(use(enterprise, worker, "deposit", list("amount" = 30)), "The till takes nothing [what]")
		check_till(before + taken, before + taken, before + taken, "[what] after 30 more")
		CHECK_SAME(count_purse(worker), 30 - taken, "The coins the till gave back [what]")
		give_coins(worker, 30)
		CHECK_SAME(!!use(enterprise, worker, "deposit", list("amount" = 30)), isnull(limit), "The till takes coins above the limit [what]")
		CHECK_SAME(count_purse(worker), limit ? 30 : 0, "The coins above the limit [what]")
	clear_till(1)
	enterprise.earn_from_players(100)
	enterprise.set_owner_level(2)
	CHECK_SAME(enterprise.player_money, 0, "The money from townsfolk on a new level")

/datum/enterprise_check/deposits/proc/check_return(mob/living/carbon/human/owner)
	clear_till()
	drop_coins(owner)
	enterprise.earn(300)
	check_till(300, 300, 0, "after guests paid 300")
	use(enterprise, owner, "withdraw", list("amount" = 120))
	CHECK_SAME(count_purse(owner), 120, "The coins taken out of the till")
	use(enterprise, owner, "deposit", list("amount" = 100))
	check_till(280, 300, 0, "after 100 of the 120 came back")
	give_coins(owner, 70)
	use(enterprise, owner, "deposit", list("amount" = 70))
	check_till(350, 350, 50, "after the last 20 came back with 50 of a townsperson")
	enterprise.player_money = enterprise.get_player_limit()
	use(enterprise, owner, "withdraw", list("amount" = 100))
	give_coins(owner, 130)
	use(enterprise, owner, "deposit", list("amount" = 130))
	check_till(350, 350, 750, "after 100 came back to a till at the limit")
	CHECK_SAME(count_purse(owner), 30, "The coins a till at the limit did not take")
	drop_coins(owner)

/datum/enterprise_check/deposits/proc/check_payments(mob/living/carbon/human/worker, mob/living/carbon/human/stranger)
	clear_till()
	set_bank(stranger, 0)
	enterprise.take_payment(stranger, 700)
	check_till(700, 700, 700, "after a townsperson paid 700")
	enterprise.take_payment(stranger, 100)
	check_till(800, 750, 800, "after a townsperson paid above the limit")
	CHECK_SAME(enterprise.earned_today, 800, "The takings of the day above the limit")
	enterprise.return_payment(stranger, 100)
	check_till(700, 700, 700, "after 100 went back to a townsperson")
	CHECK_SAME(get_bank(stranger), 100, "The account of a townsperson who got the money back")
	enterprise.take_payment(worker, 40)
	check_till(740, 700, 700, "after a worker paid")
	enterprise.earn(1000)
	check_till(1740, 1700, 700, "after guests paid 1000")

/datum/enterprise_check/payday
	name = "Pay for the shifts in the evening"
	name_ru = "Плата за смены вечером"
	needs = list("shift_types")

/datum/enterprise_check/payday/conduct()
	fill_menu()
	var/mob/living/carbon/human/owner = stage.hire_owner()
	var/mob/living/carbon/human/worker = stage.hire(stage.get_staff_job(), owner)
	var/mob/living/carbon/human/helper = stage.hire(stage.get_staff_job(), owner)
	var/usual = GLOB.tod
	GLOB.tod = "day"
	check_sums(owner, worker, helper)
	check_share(owner, worker)
	check_verdicts(worker)
	check_leaving(owner, worker, helper)
	check_presence(worker)
	check_debts(worker)
	check_night(owner, worker)
	GLOB.tod = usual

/datum/enterprise_check/payday/proc/start_day(book = 10000)
	enterprise.new_day()
	enterprise.book_balance = book
	enterprise.chronicle = list()
	for(var/mind_ref in enterprise.employees)
		var/datum/enterprise_employee/record = enterprise.employees[mind_ref]
		record.wage = 30
		record.owed_wage = 0
		record.owed_share = 0
		record.owed_tips = 0
		set_bank(record.get_mob(), 0)
		take_notices(record.get_mob())

/datum/enterprise_check/payday/proc/take_notices(mob/living/carbon/human/worker)
	. = SStreasury.pending_payroll_notifications[worker.mind] || list()
	SStreasury.pending_payroll_notifications -= worker.mind

/datum/enterprise_check/payday/proc/take_shift(list/mob/living/carbon/human/workers)
	RETURN_TYPE(/datum/enterprise_shift)
	var/list/shifts = enterprise.get_shifts()
	var/datum/enterprise_shift/shift = shifts[shifts[1]]
	shift.worked_day = -1
	for(var/mob/living/carbon/human/worker as anything in workers)
		CHECK_THAT(use(enterprise, worker, shift.active ? "shift_join" : "shift_start", list("shift" = shift.id)), "[worker.real_name] cannot work a shift")
	shift.next_guest = INFINITY
	return shift

/datum/enterprise_check/payday/proc/settle_shift(datum/enterprise_shift/shift, earned = 0, served = 4, missed = 0)
	shift.served = served
	shift.missed = missed
	shift.earned = earned
	shift.finish()

/datum/enterprise_check/payday/proc/play(list/mob/living/carbon/human/workers, earned = 0, served = 4, missed = 0, stay = 1)
	var/datum/enterprise_shift/shift = take_shift(workers)
	for(var/mob/living/carbon/human/worker as anything in workers)
		shift.time_present[WEAKREF(worker)] = ENTERPRISE_SHIFT_LENGTH * stay
	settle_shift(shift, earned, served, missed)

/datum/enterprise_check/payday/proc/check_sums(mob/living/carbon/human/owner, mob/living/carbon/human/worker, mob/living/carbon/human/helper)
	var/datum/enterprise_employee/record = enterprise.get_employee(worker)
	var/datum/enterprise_employee/helper_record = enterprise.get_employee(helper)
	var/datum/enterprise_employee/owner_record = enterprise.get_employee(owner)
	start_day()
	owner_record.wage = 0
	play(list(worker), 400)
	CHECK_SAME(record.shifts, 1, "The shifts counted to the worker")
	CHECK_SAME(record.get_owed(), 30 + 40, "The debt to the worker after a shift that took 400")
	CHECK_SAME(get_bank(worker), 0, "The account of the worker before the evening")
	CHECK_SAME(enterprise.book_balance, 10000, "The till before the evening")
	play(list(worker, helper, owner), 300)
	CHECK_SAME(record.get_owed(), 60 + 70, "The debt to the worker after two shifts")
	CHECK_SAME(helper_record.get_owed(), 30 + 30, "The debt to the helper after one shift")
	CHECK_SAME(owner_record.get_owed(), 30, "The debt to the owner after one shift")
	for(var/list/row as anything in read_window(enterprise, helper)["staff"]["people"])
		CHECK_SAME(row["owed"], row["id"] == helper_record.uid ? 60 : null, "The debt the helper sees next to [row["name"]]")
	for(var/list/row as anything in read_window(enterprise, owner)["staff"]["people"])
		CHECK_THAT(!isnull(row["owed"]), "The owner does not see the debt to [row["name"]]")
	var/treasury = SStreasury.treasury_value
	record.russian = TRUE
	enterprise.pay_day()
	CHECK_SAME(get_bank(worker), 130, "The account of the worker after the evening")
	CHECK_SAME(get_bank(helper), 60, "The account of the helper after the evening")
	CHECK_SAME(get_bank(owner), 30, "The account of the owner after the evening")
	CHECK_SAME(enterprise.book_balance, 10000 - 90, "The till after the evening")
	CHECK_SAME(SStreasury.treasury_value, treasury + 90 - 130, "The town treasury after the evening")
	CHECK_SAME(record.get_owed() + helper_record.get_owed() + owner_record.get_owed(), 0, "The debts after the evening")
	CHECK_SAME(enterprise.chronicle[1]["kind"], "wages", "The last line of the chronicle")
	CHECK_SAME(enterprise.chronicle[1]["paid"], 90, "The wages in the chronicle")
	CHECK_SAME(enterprise.chronicle[1]["count"], 2, "The people paid from the till in the chronicle")
	var/list/notices = take_notices(worker)
	CHECK_SAME(length(notices), 1, "The notices the worker got")
	CHECK_THAT(length(notices) && is_russian(notices[1]) && findtext(notices[1], "130") && findtext(notices[1], "60") && findtext(notices[1], "70"), "The notice of the worker says: [json_encode(notices)]")
	notices = take_notices(helper)
	CHECK_THAT(length(notices) == 1 && !is_russian(notices[1]) && findtext(notices[1], "60"), "The notice of the helper says: [json_encode(notices)]")
	enterprise.pay_day()
	CHECK_SAME(get_bank(worker), 130, "The account of the worker after a second evening without shifts")
	CHECK_SAME(length(take_notices(worker)), 0, "The notices after an evening without shifts")

/datum/enterprise_check/payday/proc/check_share(mob/living/carbon/human/owner, mob/living/carbon/human/worker)
	var/datum/enterprise_employee/record = enterprise.get_employee(worker)
	start_day()
	record.wage = 0
	play(list(worker), 5)
	CHECK_SAME(record.owed_share, 10, "The share of a shift that took 5")
	play(list(worker), 5)
	CHECK_SAME(record.owed_share, 10, "The share of two shifts that took 5 each")
	play(list(worker), 190)
	CHECK_SAME(record.owed_share, 20, "The share of 200 taken in a day")
	enterprise.pay_day()
	play(list(worker), 5000)
	CHECK_SAME(record.owed_share, 80, "The share after 20 of the highest 100 were already paid")
	enterprise.pay_day()
	CHECK_SAME(get_bank(worker), 100, "The account after a day with takings of 5200")
	start_day()
	record.wage = 0
	play(list(worker), 300)
	CHECK_SAME(record.owed_share, 30, "The share on the next day")
	use(enterprise, owner, "dismiss", list("id" = record.uid))
	enterprise.pay_day()
	CHECK_SAME(get_bank(worker), 30, "The account of a dismissed worker in the evening")
	use(enterprise, owner, "recall", list("id" = record.uid))

/datum/enterprise_check/payday/proc/check_verdicts(mob/living/carbon/human/worker)
	var/datum/enterprise_employee/record = enterprise.get_employee(worker)
	var/list/cases = list(
		"a whole shift" = list(1, 4, 0, TRUE),
		"half of a shift" = list(0.5, 4, 0, TRUE),
		"less than half of a shift" = list(0.49, 4, 0, FALSE),
		"a shift with half of the orders" = list(1, 2, 2, TRUE),
		"a shift with a third of the orders" = list(1, 1, 2, FALSE),
		"a shift without orders" = list(1, 0, 0, FALSE),
	)
	for(var/what in cases)
		var/list/rules = cases[what]
		start_day()
		var/shifts = record.shifts
		play(list(worker), 100, rules[2], rules[3], rules[1])
		CHECK_SAME(record.shifts - shifts, rules[4] ? 1 : 0, "The shifts counted for [what]")
		CHECK_SAME(record.get_owed(), rules[4] ? 40 : 0, "The debt for [what]")

/datum/enterprise_check/payday/proc/check_leaving(mob/living/carbon/human/owner, mob/living/carbon/human/worker, mob/living/carbon/human/helper)
	var/datum/enterprise_employee/record = enterprise.get_employee(worker)
	var/datum/enterprise_employee/helper_record = enterprise.get_employee(helper)
	var/datum/weakref/who = WEAKREF(worker)
	start_day()
	var/datum/enterprise_shift/shift = take_shift(list(worker, helper))
	CHECK_THAT(shift.is_short(worker) && shift.is_short(owner), "A new shift is already worked off")
	shift.time_present[who] = ENTERPRISE_SHIFT_LENGTH / 3
	use(enterprise, worker, "shift_quit", list("shift" = shift.id))
	use(enterprise, worker, "shift_join", list("shift" = shift.id))
	CHECK_SAME(shift.time_present[who], ENTERPRISE_SHIFT_LENGTH / 3, "The time of a worker who came back to the shift")
	use(enterprise, worker, "shift_quit", list("shift" = shift.id))
	shift.time_present[WEAKREF(helper)] = ENTERPRISE_SHIFT_LENGTH
	CHECK_THAT(!shift.is_short(helper) && !shift.is_short(owner), "A worked off shift is still short")
	settle_shift(shift, 100)
	CHECK_SAME(record.get_owed(), 0, "The debt to a worker who left early")
	CHECK_SAME(helper_record.get_owed(), 40, "The debt to a helper who stayed")
	start_day()
	shift = take_shift(list(worker, helper))
	shift.time_present[who] = ENTERPRISE_SHIFT_LENGTH / 2
	use(enterprise, worker, "shift_quit", list("shift" = shift.id))
	settle_shift(shift, 100)
	CHECK_SAME(record.get_owed(), 40, "The debt to a worker who left after half of the shift")
	CHECK_SAME(helper_record.get_owed(), 0, "The debt to a helper who has just come")

/datum/enterprise_check/payday/proc/spend_time(datum/enterprise_shift/shift, mob/living/carbon/human/worker)
	var/datum/weakref/who = WEAKREF(worker)
	var/before = shift.time_present[who]
	shift.last_tick = world.time - 10 SECONDS
	shift.note_presence()
	return shift.time_present[who] - before

/datum/enterprise_check/payday/proc/check_presence(mob/living/carbon/human/worker)
	start_day()
	var/datum/enterprise_shift/shift = take_shift(list(worker))
	CHECK_SAME(spend_time(shift, worker), 10 SECONDS, "The time counted to a worker on the spot")
	stage.audience.present -= worker
	CHECK_SAME(spend_time(shift, worker), 0, "The time counted to a worker without a player")
	stage.audience.present += worker
	worker.stat = UNCONSCIOUS
	CHECK_SAME(spend_time(shift, worker), 0, "The time counted to a worker who fainted")
	worker.stat = CONSCIOUS
	var/turf/usual = get_turf(worker)
	var/datum/enterprise_stage/polygon/yard = stage
	for(var/turf/spot as anything in yard.get_all_turfs())
		if(!enterprise.contains(spot))
			worker.forceMove(spot)
			break
	CHECK_THAT(!enterprise.contains(worker), "There is nothing outside of the house")
	CHECK_SAME(spend_time(shift, worker), 0, "The time counted to a worker who went for a walk")
	worker.forceMove(usual)
	settle_shift(shift, 0, 0, 0)

/datum/enterprise_check/payday/proc/check_debts(mob/living/carbon/human/worker)
	var/datum/enterprise_employee/record = enterprise.get_employee(worker)
	start_day(20)
	play(list(worker), 400)
	enterprise.pay_day()
	CHECK_SAME(get_bank(worker), 20 + 40, "The account after an evening with 20 in the till")
	CHECK_SAME(enterprise.book_balance, 0, "The till that could not cover the wages")
	CHECK_SAME(record.owed_wage, 10, "The wage that is still owed")
	var/list/notices = take_notices(worker)
	CHECK_THAT(length(notices) == 1 && findtext(notices[1], "10"), "The notice about the debt says: [json_encode(notices)]")
	enterprise.new_day()
	enterprise.pay_day()
	CHECK_SAME(get_bank(worker), 60, "The account after an evening with an empty till")
	CHECK_SAME(length(take_notices(worker)), 1, "The notices about an evening with an empty till")
	enterprise.book_balance = 500
	enterprise.pay_day()
	CHECK_SAME(get_bank(worker), 70, "The account after the debt was paid")
	CHECK_SAME(enterprise.book_balance, 490, "The till after the debt was paid")
	start_day()
	play(list(worker), 400)
	var/treasury = SStreasury.treasury_value
	SStreasury.treasury_value = 0
	enterprise.pay_day()
	CHECK_SAME(get_bank(worker), 30, "The account after an evening with an empty town treasury")
	CHECK_SAME(record.owed_share, 40, "The share the town could not pay")
	SStreasury.treasury_value = treasury
	worker.stat = DEAD
	enterprise.pay_day()
	CHECK_SAME(get_bank(worker), 30, "The account of a dead worker")
	worker.stat = CONSCIOUS
	enterprise.pay_day()
	CHECK_SAME(get_bank(worker), 70, "The account after the town paid the share")

/datum/enterprise_check/payday/proc/check_night(mob/living/carbon/human/owner, mob/living/carbon/human/worker)
	start_day()
	play(list(worker), 400)
	SSenterprises.on_time_of_day(null, "dusk", "day")
	CHECK_SAME(get_bank(worker), 0, "The account at dusk")
	SSenterprises.on_time_of_day(null, "night", "dusk")
	CHECK_SAME(get_bank(worker), 70, "The account at nightfall")
	GLOB.tod = "night"
	play(list(worker), 100)
	CHECK_SAME(get_bank(worker), 70 + 30 + 10, "The account right after a night shift")
	CHECK_SAME(length(take_notices(worker)), 2, "The notices of the evening and of the night shift")
	GLOB.tod = "day"
