/datum/enterprise_check/money
	name = "Book, account and coins"
	name_ru = "Книга, счёт и монеты"

/datum/enterprise_check/money/conduct()
	var/mob/living/carbon/human/owner = stage.hire_owner()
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
	enterprise.book_balance = 50
	for(var/amount in list(1, 9, 10, 57, 100, 1234))
		var/list/coins = enterprise_make_coins(amount, get_turf(owner))
		CHECK_SAME(count_coins(coins), amount, "The worth of the coins made for [amount]")
		QDEL_LIST(coins)
	var/tax = round(enterprise.earned_today * enterprise.get_tax_percent() / 100, 1)
	enterprise.new_day()
	CHECK_SAME(enterprise.earned_today, 0, "The takings after a new day")
	CHECK_SAME(enterprise.book_balance, 50 - tax, "The book after a new day")

/datum/enterprise_check/owner_keys
	name = "The innkeeper starts with every key"
	name_ru = "Кабатчик начинает со всеми ключами"

/datum/enterprise_check/owner_keys/conduct()
	var/mob/living/carbon/human/owner = stage.hire_owner()
	var/datum/job/role = owner.mind.assigned_role
	enterprise.watch_owner(owner)
	owner.equipOutfit(role.outfit)
	check_keys(owner, "after dressing")
	var/obj/item/ring = owner.beltl
	CHECK_THAT(istype(ring, enterprise.owner_keyring), "The ring of keys is not on the belt")
	var/datum/preferences/prefs = new /datum/preferences()
	var/datum/outfit/character_creator_kit/kit = new()
	var/obj/item/storage/belt/leather/exoticsilkbelt/own_belt = new(get_turf(owner))
	prefs.character_creator_place(owner, own_belt, "belt", kit)
	check_keys(owner, "after a belt of their own")
	CHECK_SAME(owner.beltl, ring, "What hangs on the left hip after a belt of their own")
	CHECK_THAT(owner.beltr, "The right hip is empty after a belt of their own")
	CHECK_THAT(!enterprise.restore_owner_keys(owner), "The innkeeper with all keys gets more of them")
	owner.dropItemToGround(ring, TRUE)
	CHECK_THAT(enterprise.restore_owner_keys(owner), "The ring on the floor is not given back")
	CHECK_THAT(ring in owner.get_all_gear(), "A new ring is made while the old one lies on the floor")
	qdel(ring)
	CHECK_THAT(enterprise.restore_owner_keys(owner), "The lost ring is not replaced")
	check_keys(owner, "after the ring was lost")
	qdel(own_belt)
	qdel(kit)
	qdel(prefs)

/datum/enterprise_check/owner_keys/proc/check_keys(mob/living/carbon/human/owner, moment)
	var/list/missing = enterprise.get_missing_lock_ids(owner)
	CHECK_THAT(!length(missing), "The innkeeper has no keys for [missing.Join(", ")] [moment]")

/datum/enterprise_check/upgrade_view
	name = "What the upgrade window promises comes true"
	name_ru = "Окно улучшения обещает то, что будет"

/datum/enterprise_check/upgrade_view/conduct()
	var/list/dressings = list()
	for(var/datum/enterprise_room/room as anything in enterprise.rooms)
		room.set_level(ENTERPRISE_LEVEL_BARE)
	for(var/level in ENTERPRISE_LEVEL_WOOD to ENTERPRISE_MAX_LEVEL)
		for(var/datum/enterprise_room/room as anything in enterprise.rooms)
			if(room.get_leader() == room)
				check_step(room, level, dressings)
	for(var/id in list("floor", "drapes"))
		CHECK_THAT(dressings[id], "No room of the house shows a change of the [id]")
	for(var/datum/enterprise_room/room as anything in enterprise.rooms)
		CHECK_SAME(length(room.get_upgrades_data()), 0, "The changes promised by [room.name] on the last level")

/datum/enterprise_check/upgrade_view/proc/check_step(datum/enterprise_room/room, level, list/dressings)
	var/what = "[room.name] on the way to the level [level]"
	var/list/promised = room.get_upgrades_data()
	var/gain = length(promised) || json_encode(room.get_effect(level)) != json_encode(room.get_effect(room.level))
	if(enterprise.get_upgrade_cost(room))
		CHECK_THAT(gain, "[what]: the money buys nothing")
	else if(level > ENTERPRISE_LEVEL_WOOD && enterprise.can_upgrade_to(level) && enterprise.has_feature(room.template?.feature))
		CHECK_THAT(!gain, "[what]: the upgrade is not offered")
	for(var/list/line as anything in promised)
		CHECK_THAT(line["count"] > 0, "[what]: [line["id"]] changes nothing")
		check_look(line["to"], what)
		if(line["id"] != "drapes")
			check_look(line["from"], what)
			CHECK_THAT(json_encode(line["from"]) != json_encode(line["to"]), "[what]: [line["id"]] stays the same")
	for(var/datum/enterprise_room/member as anything in room.get_members())
		member.set_level(level)
	var/list/found = list()
	for(var/list/line as anything in room.get_contents_data())
		CHECK_THAT(enterprise.get_furnishing(text2path(line["id"])), "[what]: the room lists [line["name"]], which never improves")
		found[get_key(line)] += line["count"]
	for(var/list/line as anything in promised)
		switch(line["id"])
			if("floor")
				dressings["floor"] = TRUE
				CHECK_THAT(isnull(room.get_floor_change()), "[what]: the rough floor is still there")
			if("drapes")
				dressings["drapes"] = TRUE
				for(var/obj/structure/bed/bed in room.get_interior(/obj/structure/bed))
					CHECK_THAT(bed.enterprise_drapes, "[what]: a bed has no drapes")
			else
				var/list/look = line["to"]
				CHECK_THAT(found[get_key(look)] >= line["count"], "[what]: [look["name"]] was promised [line["count"]] times and came [found[get_key(look)] || 0] times")

/datum/enterprise_check/upgrade_view/proc/get_key(list/look)
	return "[look["name"]] [look["icon"]] [look["icon_state"]]"

/datum/enterprise_check/upgrade_view/proc/check_look(list/look, what)
	CHECK_THAT(length(look["name"]), "[what]: a thing without a name")
	CHECK_THAT(icon_exists(look["icon"], look["icon_state"]), "[what]: [look["name"]] has no picture [look["icon_state"]]")

/datum/enterprise_check/owner_levels
	name = "Owner level, gifts and savings between rounds"
	name_ru = "Уровень владельца, дары и сохранение между раундами"
	needs_purposes = list(ENTERPRISE_PURPOSE_GUEST_ROOM)
	var/owner_key = "enterprisecheckowner"
	var/heir_key = "enterprisecheckownerheir"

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
	check_players(owner)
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
	var/datum/enterprise_room/useless
	for(var/datum/enterprise_room/other as anything in enterprise.rooms)
		if(other.get_leader() == other && other.level == ENTERPRISE_LEVEL_WOOD && !enterprise.get_upgrade_cost(other))
			useless = other
			break
	if(!useless)
		return
	enterprise.book_balance = cost
	enterprise.spent_grades = list()
	for(var/action in list("upgrade", "prestige_grade"))
		use(useless, owner, action)
		CHECK_SAME(useless.level, ENTERPRISE_LEVEL_WOOD, "The level of a room that gains nothing from it")
	CHECK_SAME(enterprise.book_balance, cost, "The book after an upgrade that gives nothing")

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
	enterprise.welcomed = list()
	enterprise.welcome_owner(owner, owner_key)
	enterprise.earn(250)
	CHECK_THAT(enterprise.bank_experience(), "The takings are not saved at the end of the round")
	saved = enterprise.load_prestige(owner_key)
	CHECK_SAME(saved["earned"], 1750, "The progress after the end of the round")
	CHECK_THAT(!enterprise.bank_experience(), "The same takings are saved twice")

/datum/enterprise_check/owner_levels/proc/check_growth(mob/living/carbon/human/owner)
	var/first = enterprise.prestige_thresholds[1]
	enterprise.owner_ckey = null
	enterprise.earned_round = 0
	enterprise.save_prestige(owner_key, first - 100, list())
	enterprise.welcomed = list()
	enterprise.welcome_owner(owner, owner_key)
	CHECK_SAME(enterprise.owner_level, 0, "The owner level one step below the first one")
	CHECK_THAT(!enterprise.announce_level(), "A new level is promised before it is earned")
	enterprise.earn(100)
	CHECK_SAME(enterprise.owner_level, 0, "The owner level in the middle of the round")
	CHECK_SAME(enterprise.get_prestige_data()["earned"], first - 100, "The savings shown in the middle of the round")
	enterprise.welcome_owner(owner, owner_key)
	CHECK_SAME(enterprise.owner_level, 0, "The owner level after the owner came back in the same round")
	CHECK_THAT(enterprise.bank_experience(), "The takings are not saved at the end of the round")
	CHECK_SAME(enterprise.owner_level, 0, "The owner level right after the end of the round")
	CHECK_THAT(enterprise.announce_level(), "The owner is not told about the next level")
	enterprise.owner_ckey = null
	enterprise.welcomed = list()
	enterprise.welcome_owner(owner, owner_key)
	CHECK_SAME(enterprise.owner_level, 1, "The owner level in the next round")

/datum/enterprise_check/owner_levels/proc/start_round(mob/living/carbon/human/owner, gathered = 0)
	enterprise.set_owner_level(0)
	enterprise.owner_ckey = null
	enterprise.welcomed = list()
	enterprise.takeover_debt = 0
	enterprise.earned_round = 0
	enterprise.player_money = 0
	enterprise.earn_from_players(gathered)
	enterprise.welcome_owner(owner, owner_key)

/datum/enterprise_check/owner_levels/proc/get_saved_players(key = owner_key)
	return enterprise.read_saved(key, "players")?["sum"]

/datum/enterprise_check/owner_levels/proc/check_players(mob/living/carbon/human/owner)
	enterprise.save_prestige(owner_key, 0, list())
	enterprise.save_player_money(owner_key, 0, 0)
	start_round(owner)
	enterprise.earn_from_players(700)
	CHECK_THAT(enterprise.bank_experience(), "The money from townsfolk is not saved at the end of the round")
	CHECK_SAME(get_saved_players(), 700, "The money from townsfolk in the save")
	start_round(owner)
	enterprise.earn_from_players(100)
	CHECK_SAME(enterprise.earned_round, 50, "The takings of the second round after 700 of 750 in the first one")
	enterprise.bank_experience()
	CHECK_SAME(get_saved_players(), 750, "The money from townsfolk in the save after two rounds")
	start_round(owner)
	enterprise.earn_from_players(100)
	CHECK_SAME(enterprise.earned_round, 0, "The takings of a round after the limit was reached")
	enterprise.earn(enterprise.prestige_thresholds[1])
	enterprise.bank_experience()
	start_round(owner)
	CHECK_SAME(enterprise.owner_level, 1, "The level of an owner whose guests paid for it")
	enterprise.earn_from_players(1000)
	CHECK_SAME(enterprise.earned_round, 1000, "The takings on a new level that knows nothing of the old limit")
	enterprise.save_prestige(owner_key, 0, list())
	enterprise.save_player_money(owner_key, 0, 700)
	start_round(owner, 600)
	CHECK_SAME(enterprise.earned_round, 50, "The takings gathered before the owner came")
	enterprise.coins_out = 40
	enterprise.earn(10)
	enterprise.welcome_owner(owner, owner_key)
	CHECK_SAME(enterprise.coins_out, 40, "The coins taken out of the till after the owner came back")
	CHECK_SAME(enterprise.earned_round, 60, "The takings after the owner came back")
	enterprise.welcome_owner(owner, heir_key)
	CHECK_SAME(get_saved_players(), 750, "The money from townsfolk in the save of an owner who gave way to another one")
	CHECK_SAME(enterprise.player_money + enterprise.coins_out + enterprise.earned_round, 0, "What the next owner inherits")
	enterprise.takeover_debt = 0
	enterprise.earn_from_players(100)
	CHECK_SAME(enterprise.earned_round, 100, "The takings of the next owner")
	check_journal(owner)

/datum/enterprise_check/owner_levels/proc/check_journal(mob/living/carbon/human/owner)
	var/mob/living/carbon/human/payer = stage.hire(null, owner)
	enterprise.save_prestige(owner_key, 0, list())
	enterprise.save_player_money(owner_key, 0, 0)
	start_round(owner)
	enterprise.take_payment(payer, 300)
	enterprise.owner_ckey = null
	CHECK_THAT(enterprise.recover_journal(), "The money from townsfolk cannot be read back after a crash")
	CHECK_SAME(get_saved_players(), 300, "The money from townsfolk in the save after a crash")
	start_round(owner)
	enterprise.take_payment(payer, 100)
	CHECK_THAT(fexists(enterprise.get_journal_path()), "The payment is not written down in case of a crash")
	enterprise.return_payment(payer, 100)
	CHECK_SAME(enterprise.earned_round, 0, "The takings after the only payment went back")
	CHECK_THAT(!fexists(enterprise.get_journal_path()), "A payment that went back would be counted after a crash")

/datum/enterprise_check/owner_levels/proc/forget_owner()
	forget_saves(owner_key)
	forget_saves(heir_key)
