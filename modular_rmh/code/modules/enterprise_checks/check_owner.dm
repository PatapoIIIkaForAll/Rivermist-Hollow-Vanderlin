/datum/enterprise_check/money
	name = "Book, account and coins"
	name_ru = "Книга, счёт и монеты"

/datum/enterprise_check/money/conduct()
	var/mob/living/carbon/human/owner = stage.hire_owner()
	var/mob/living/carbon/human/stranger = stage.hire(null, owner)
	CHECK_THAT(enterprise.earn(100), "The house cannot earn")
	CHECK_THAT(!enterprise.earn(0) && !enterprise.earn(-5), "The house earns nothing or less")
	CHECK_SAME(enterprise.book_balance, 100, "The book")
	CHECK_SAME(enterprise.earned_today, 100, "The takings of the day")
	CHECK_SAME(enterprise.earned_round, 100, "The takings of the round")
	set_bank(owner, 50)
	CHECK_THAT(!enterprise.pay(owner, 151, "a check"), "The house pays more than it has")
	CHECK_THAT(enterprise.pay(owner, 120, "a check"), "The house cannot pay from the book and the account")
	CHECK_SAME(enterprise.book_balance, 0, "The book after the payment")
	CHECK_SAME(get_bank(owner), 30, "The account after the payment")
	var/obj/structure/fake_machine/enterprise_ledger/ledger = enterprise.ledgers[1]
	var/obj/item/coin/silver/purse = new(get_turf(owner), 3)
	for(var/mob/living/carbon/human/payer as anything in list(stranger, owner))
		ledger.item_interaction(payer, purse)
		CHECK_THAT(!QDELETED(purse) && enterprise.book_balance == 0, "Coins can be put into the till")
	qdel(purse)
	enterprise.book_balance = 50
	for(var/amount in list(1, 9, 10, 57, 100, 1234))
		var/list/coins = enterprise_make_coins(amount, get_turf(owner))
		CHECK_SAME(count_coins(coins), amount, "The worth of the coins made for [amount]")
		QDEL_LIST(coins)
	var/tax = round(enterprise.earned_today * enterprise.get_tax_percent() / 100, 1)
	enterprise.new_day()
	CHECK_SAME(enterprise.earned_today, 0, "The takings after a new day")
	CHECK_SAME(enterprise.book_balance, 50 - tax, "The book after a new day")

/datum/enterprise_check/owner_levels
	name = "Owner level, gifts and savings between rounds"
	name_ru = "Уровень владельца, дары и сохранение между раундами"
	needs_purposes = list(ENTERPRISE_PURPOSE_GUEST_ROOM)
	var/owner_key = "enterprisecheckowner"

/datum/enterprise_check/owner_levels/conduct()
	forget_owner()
	enterprise.journal_age = 0
	var/mob/living/carbon/human/owner = stage.hire_owner()
	for(var/level in 0 to length(enterprise.prestige_thresholds))
		var/earned = level ? enterprise.prestige_thresholds[level] : 0
		for(var/datum/enterprise_room/room as anything in enterprise.rooms)
			room.set_level(ENTERPRISE_LEVEL_BARE)
		enterprise.welcomed = list()
		enterprise.owner_ckey = null
		enterprise.earned_round = 0
		CHECK_THAT(enterprise.save_prestige(owner_key, earned, list()), "The progress of the owner cannot be saved")
		CHECK_THAT(enterprise.welcome_owner(owner, owner_key), "The owner is not welcomed")
		CHECK_SAME(enterprise.owner_level, level, "The owner level for [earned] earned")
		check_gift(level)
	check_grades(owner)
	check_savings(owner)
	check_growth(owner)
	forget_owner()

/datum/enterprise_check/owner_levels/proc/check_gift(level)
	var/lowest = INFINITY
	var/highest = 0
	for(var/datum/enterprise_room/room as anything in enterprise.rooms)
		lowest = min(lowest, room.level)
		highest = max(highest, room.level)
	if(!level)
		CHECK_SAME(highest, ENTERPRISE_LEVEL_BARE, "The best room of a new owner")
		return
	CHECK_SAME(lowest, level >= 3 ? ENTERPRISE_LEVEL_IRON : ENTERPRISE_LEVEL_WOOD, "The plainest room of an owner of the level [level]")
	if(level >= 2)
		CHECK_THAT(highest > lowest, "An owner of the level [level] got no better rooms")
	var/datum/enterprise_room/cellar = get_room(ENTERPRISE_PURPOSE_DRINK_STORAGE)
	var/datum/enterprise_keg_store/kegs = cellar?.stock?.kegs
	if(kegs && level >= ENTERPRISE_HOUSE_WATER_LEVEL)
		CHECK_SAME(kegs.water.total_volume, kegs.water.maximum_volume, "The water of an owner of the level [level]")

/datum/enterprise_check/owner_levels/proc/check_grades(mob/living/carbon/human/owner)
	var/datum/enterprise_room/room = get_room(ENTERPRISE_PURPOSE_GUEST_ROOM)
	for(var/datum/enterprise_room/other as anything in enterprise.rooms)
		other.set_level(ENTERPRISE_LEVEL_WOOD)
	enterprise.owner_grades = list()
	enterprise.spent_grades = list()
	enterprise.book_balance = 0
	set_bank(owner, 0)
	use(room, owner, "upgrade")
	CHECK_SAME(room.level, ENTERPRISE_LEVEL_WOOD, "The level of a room nobody paid for")
	var/cost = enterprise.get_upgrade_cost(room)
	CHECK_THAT(cost > 0, "The second level is free")
	enterprise.book_balance = cost - 10
	set_bank(owner, 25)
	var/obj/structure/bed/bed = room.get_interior(/obj/structure/bed)[1]
	var/turf/bed_spot = get_turf(bed)
	bed.forceMove(enterprise.get_entrance_turf())
	use(room, owner, "upgrade")
	CHECK_SAME(room.level, ENTERPRISE_LEVEL_WOOD, "The level of a room with a lost bed")
	bed.forceMove(bed_spot)
	stage.audience.answer = FALSE
	use(room, owner, "upgrade")
	CHECK_SAME(room.level, ENTERPRISE_LEVEL_WOOD, "The level after the owner changed their mind")
	stage.audience.answer = TRUE
	use(room, owner, "upgrade")
	CHECK_SAME(room.level, ENTERPRISE_LEVEL_IRON, "The level of a room that was paid for")
	CHECK_SAME(enterprise.book_balance, 0, "The book after the upgrade")
	CHECK_SAME(get_bank(owner), 15, "The account after the upgrade")
	CHECK_THAT(has_chronicle("upgrade"), "The upgrade is not in the chronicle")
	CHECK_THAT(ENTERPRISE_LEVEL_IRON in enterprise.owner_grades, "The upgrade is not saved for the next rounds")
	CHECK_THAT(!enterprise.can_spend_grade(ENTERPRISE_LEVEL_IRON), "An upgrade bought in this round can be used again")
	enterprise.spent_grades = list()
	var/datum/enterprise_room/second = get_rooms(ENTERPRISE_PURPOSE_GUEST_ROOM)[2]
	use(second, owner, "prestige_grade")
	CHECK_SAME(second.level, ENTERPRISE_LEVEL_IRON, "The level of a room raised with a saved upgrade")
	var/datum/enterprise_room/third = get_rooms(ENTERPRISE_PURPOSE_GUEST_ROOM)[3]
	use(third, owner, "prestige_grade")
	CHECK_SAME(third.level, ENTERPRISE_LEVEL_WOOD, "The level of a room raised with a spent upgrade")

/datum/enterprise_check/owner_levels/proc/check_savings(mob/living/carbon/human/owner)
	enterprise.welcomed = list()
	enterprise.owner_ckey = null
	enterprise.earned_round = 0
	enterprise.save_prestige(owner_key, 1000, list(2))
	enterprise.welcome_owner(owner, owner_key)
	enterprise.earn(500)
	CHECK_THAT(fexists(enterprise.get_journal_path()), "The takings are not written down in case of a crash")
	enterprise.owner_ckey = null
	CHECK_THAT(enterprise.recover_journal(), "The takings cannot be read back after a crash")
	var/list/saved = enterprise.load_prestige(owner_key)
	CHECK_SAME(saved["earned"], 1500, "The progress after a crash")
	CHECK_THAT(2 in saved["grades"], "The saved upgrade is lost after a crash")
	CHECK_THAT(!fexists(enterprise.get_journal_path()), "The takings would be read twice")
	enterprise.earned_round = 0
	enterprise.welcome_owner(owner, owner_key)
	enterprise.earn(250)
	CHECK_THAT(enterprise.bank_experience(), "The takings are not saved at the end of the round")
	saved = enterprise.load_prestige(owner_key)
	CHECK_SAME(saved["earned"], 1750, "The progress after the end of the round")
	CHECK_THAT(!enterprise.bank_experience(), "The same takings are saved twice")

/datum/enterprise_check/owner_levels/proc/check_growth(mob/living/carbon/human/owner)
	var/first = enterprise.prestige_thresholds[1]
	for(var/datum/enterprise_room/room as anything in enterprise.rooms)
		room.set_level(ENTERPRISE_LEVEL_BARE)
	enterprise.welcomed = list()
	enterprise.owner_ckey = null
	enterprise.earned_round = 0
	enterprise.save_prestige(owner_key, first - 100, list())
	enterprise.welcome_owner(owner, owner_key)
	CHECK_SAME(enterprise.owner_level, 0, "The owner level one step below the first one")
	enterprise.journal_age = world.time + 1 HOURS
	enterprise.earn(60)
	enterprise.earn(40)
	CHECK_SAME(enterprise.owner_level, 0, "The owner level while the round is too young to count")
	enterprise.journal_age = 0
	enterprise.earn(1)
	CHECK_SAME(enterprise.owner_level, 1, "The owner level right after the first step")
	check_gift(1)
	CHECK_THAT(has_chronicle("level_up"), "The new level is not in the chronicle")
	CHECK_SAME(enterprise.get_prestige_data()["earned"], first + 1, "The savings shown after the first step")
	enterprise.earned_round = 0
	enterprise.write_journal()
	CHECK_SAME(enterprise.owner_level, 1, "The owner level after the money was returned")
	enterprise.earned_round = 101
	CHECK_THAT(enterprise.bank_experience(), "The takings are not saved after the first step")
	CHECK_SAME(enterprise.get_live_earned(), first + 1, "The savings after the end of the round")
	enterprise.grows_at_once = FALSE
	enterprise.earn(enterprise.prestige_thresholds[2])
	CHECK_SAME(enterprise.owner_level, 1, "The owner level of a house that grows only between rounds")
	enterprise.grows_at_once = TRUE

/datum/enterprise_check/owner_levels/proc/forget_owner()
	forget_saves(owner_key)
