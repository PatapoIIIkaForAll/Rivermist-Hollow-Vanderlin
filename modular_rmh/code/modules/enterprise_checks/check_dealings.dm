/datum/enterprise_check/commissions
	name = "Commissions of the town and of the neighbours"
	name_ru = "Поручения города и соседей"
	needs = list("guest_kinds")

/datum/enterprise_check/commissions/conduct()
	var/mob/living/carbon/human/owner = stage.hire_owner()
	var/mob/living/carbon/human/cook = stage.hire(/datum/job/cook, owner)
	for(var/datum/enterprise_commission/commission as anything in enterprise.commissions.Copy())
		qdel(commission)
	enterprise.commissions_day = -1
	enterprise.refresh_commissions()
	CHECK_SAME(enterprise.count_commissions(TRUE), ENTERPRISE_COMMISSIONS_DAILY, "The requests of the town")
	for(var/datum/enterprise_commission/commission as anything in enterprise.commissions)
		CHECK_THAT(commission.amount > 0 && commission.reward >= ENTERPRISE_COMMISSION_PAY_MIN, "The town pays [commission.reward] for [commission.amount]")
		CHECK_THAT(length(commission.customer) && is_russian(commission.customer_ru), "The customer [commission.customer] has no russian name")
	enterprise.refresh_commissions()
	CHECK_SAME(enterprise.count_commissions(TRUE), ENTERPRISE_COMMISSIONS_DAILY, "The requests of the town asked for twice a day")
	for(var/datum/enterprise_commission/commission as anything in enterprise.commissions.Copy())
		qdel(commission)
	check_town(cook, ENTERPRISE_MENU_KITCHEN)
	check_town(cook, ENTERPRISE_MENU_BAR)
	check_request(owner, cook)
	check_tips(owner, cook)
	check_late(owner, cook)

/datum/enterprise_check/commissions/proc/find_item(department)
	for(var/list/item as anything in enterprise.get_known_items())
		if(item["department"] == department && item["price"] >= 4)
			return item
	return null

/datum/enterprise_check/proc/make_goods(datum/enterprise_commission/commission, atom/where)
	RETURN_TYPE(/obj/item)
	if(!commission.is_drink())
		var/asked_type = commission.item_type
		return new asked_type(where)
	var/obj/item/reagent_containers/glass/bottle/bottle = new(where)
	bottle.reagents.clear_reagents()
	bottle.reagents.add_reagent(commission.item_type, ENTERPRISE_ORDER_DRINK_PORTION)
	return bottle

/datum/enterprise_check/commissions/proc/check_town(mob/living/carbon/human/cook, department)
	var/list/item = find_item(department)
	CHECK_NEEDED(item, "There is nothing for the town to ask for in [department]")
	var/datum/enterprise_commission/commission = enterprise.add_town_commission(item)
	var/reward = commission.reward
	var/steps = commission.is_drink() ? commission.amount / ENTERPRISE_ORDER_DRINK_PORTION : commission.amount
	set_bank(cook, 0)
	enterprise.book_balance = 0
	if(!commission.is_drink())
		var/obj/item/reagent_containers/food/snacks/bitten = make_goods(commission, get_turf(cook))
		bitten.bitecount = 1
		cook.put_in_hands(bitten)
		CHECK_THAT(!commission.hand_in(cook), "The town takes bitten food")
		cook.dropItemToGround(bitten, TRUE)
		qdel(bitten)
	for(var/index in 1 to steps)
		CHECK_NEEDED(!QDELETED(commission), "The [department] commission ended after [index - 1] of [steps]")
		var/obj/item/goods = make_goods(commission, get_turf(cook))
		cook.put_in_hands(goods)
		CHECK_THAT(commission.hand_in(cook), "The town does not take [item["name"]]")
		if(!QDELETED(goods))
			cook.dropItemToGround(goods, TRUE)
			qdel(goods)
	CHECK_THAT(QDELETED(commission), "The [department] commission is not over")
	CHECK_SAME(enterprise.player_money, 0, "The money from townsfolk after the [department] commission of the town")
	CHECK_SAME(enterprise.book_balance, round(reward * (100 - ENTERPRISE_COMMISSION_SHARE) / 100), "The till after the [department] commission for [reward]")
	CHECK_THAT(get_bank(cook) > 0 && get_bank(cook) <= round(reward * ENTERPRISE_COMMISSION_SHARE / 100), "The one who handed it in got [get_bank(cook)] of [reward]")
	var/obj/item/storage/sack/bag = locate() in cook.held_items
	bag ||= locate(/obj/item/storage/sack) in get_turf(cook)
	CHECK_THAT(bag && length(bag.contents), "There is no sack of products for the [department] commission")
	CHECK_THAT(has_chronicle("commission_done") && length(enterprise.exports), "The [department] commission is not written down")
	for(var/obj/item/left in cook.held_items)
		cook.dropItemToGround(left, TRUE)
		qdel(left)
	if(!QDELETED(bag))
		qdel(bag)

/datum/enterprise_check/commissions/proc/check_request(mob/living/carbon/human/owner, mob/living/carbon/human/cook)
	var/list/item = find_item(ENTERPRISE_MENU_KITCHEN)
	var/mob/living/carbon/human/customer = stage.hire(null, owner)
	set_bank(customer, item["price"] * 2 - 1)
	enterprise.pressed -= customer.ckey
	CHECK_THAT(!enterprise.post_request(customer, item["id"], 2, 0), "An order was taken without money")
	set_bank(customer, 1000)
	enterprise.pressed -= customer.ckey
	CHECK_THAT(enterprise.post_request(customer, item["id"], 2, 0), "A neighbour cannot order")
	CHECK_SAME(get_bank(customer), 1000 - item["price"] * 2, "The account after the least a customer may pay")
	enterprise.pressed -= customer.ckey
	CHECK_THAT(!enterprise.post_request(customer, item["id"], 1, 500), "A neighbour may order twice")
	var/datum/enterprise_commission/commission = enterprise.commissions[length(enterprise.commissions)]
	enterprise.pressed -= customer.ckey
	CHECK_THAT(enterprise.cancel_request(customer, commission), "The order cannot be taken back")
	CHECK_SAME(get_bank(customer), 1000, "The account after the order was taken back")
	enterprise.pressed -= customer.ckey
	enterprise.post_request(customer, item["id"], 2, 200)
	commission = enterprise.commissions[length(enterprise.commissions)]
	enterprise.book_balance = 0
	set_bank(cook, 0)
	var/asked_type = commission.item_type
	for(var/index in 1 to 2)
		var/obj/item/cooked = new asked_type(get_turf(cook))
		cook.put_in_hands(cooked)
		commission.hand_in(cook)
	CHECK_NEEDED(!QDELETED(commission) && commission.ready, "The order of a neighbour is not ready")
	CHECK_SAME(enterprise.book_balance, 120, "The till after an order for 200")
	CHECK_SAME(enterprise.player_money, 120, "The money from townsfolk after an order for 200")
	CHECK_THAT(!commission.collect(cook), "Anyone may collect the order")
	CHECK_THAT(commission.collect(customer) && QDELETED(commission), "The customer cannot collect the order")
	var/found = 0
	var/turf/here = get_turf(customer)
	for(var/obj/item/reagent_containers/food/snacks/dish in customer.held_items)
		found++
	for(var/obj/item/reagent_containers/food/snacks/dish in here)
		found++
	CHECK_SAME(found, 2, "The dishes the customer got")

/datum/enterprise_check/commissions/proc/order_dishes(mob/living/carbon/human/customer, list/item, list/mob/living/carbon/human/cooks)
	RETURN_TYPE(/datum/enterprise_commission)
	set_bank(customer, 5000)
	enterprise.pressed -= customer.ckey
	if(!enterprise.post_request(customer, item["id"], length(cooks), 0))
		return null
	var/datum/enterprise_commission/commission = enterprise.commissions[length(enterprise.commissions)]
	set_bank(customer, 5000)
	for(var/mob/living/carbon/human/cook as anything in cooks)
		cook.drop_all_held_items()
		cook.put_in_hands(make_goods(commission, get_turf(cook)))
		commission.hand_in(cook)
	return commission

/datum/enterprise_check/commissions/proc/check_tips(mob/living/carbon/human/owner, mob/living/carbon/human/cook)
	var/usual = GLOB.tod
	GLOB.tod = "day"
	var/list/item = find_item(ENTERPRISE_MENU_KITCHEN)
	var/mob/living/carbon/human/helper = stage.hire(/datum/job/cook, owner)
	var/mob/living/carbon/human/customer = stage.hire(null, owner)
	var/datum/enterprise_employee/cook_record = enterprise.get_employee(cook)
	var/datum/enterprise_employee/helper_record = enterprise.get_employee(helper)
	var/datum/enterprise_commission/commission = order_dishes(customer, item, list(cook, cook, helper))
	CHECK_NEEDED(commission?.ready, "The order for three dishes is not ready")
	var/most = item["price"] * 3 * 2
	CHECK_SAME(commission.get_data(customer)["tip_max"], most, "The highest tip for three dishes for [item["price"]] each")
	CHECK_SAME(commission.get_data(cook)["tip_max"], 0, "The highest tip shown to the cook")
	set_bank(customer, most - 1)
	CHECK_THAT(!commission.collect(customer, most) && !QDELETED(commission), "The order was picked up with a tip there was no money for")
	CHECK_SAME(get_bank(customer), most - 1, "The account after a tip there was no money for")
	set_bank(customer, 5000)
	set_bank(cook, 0)
	set_bank(helper, 0)
	CHECK_THAT(commission.collect(customer, most * 10) && QDELETED(commission), "The order cannot be picked up with a tip")
	CHECK_SAME(get_bank(customer), 5000 - most, "The account after a tip above the highest one")
	CHECK_THAT(has_chronicle("tipped"), "The tip is not in the chronicle")
	CHECK_SAME(cook_record.owed_tips, round(most * 2 / 3, 1), "The tip of the cook who made two dishes of three")
	CHECK_SAME(cook_record.owed_tips + helper_record.owed_tips, most, "The tips of both cooks")
	CHECK_SAME(get_bank(cook) + get_bank(helper), 0, "The accounts of the cooks before the evening")
	enterprise.pay_day()
	CHECK_SAME(get_bank(cook) + get_bank(helper), most, "The accounts of the cooks after the evening")
	CHECK_SAME(cook_record.owed_tips + helper_record.owed_tips, 0, "The tips owed after the evening")
	for(var/odd in list(null, 0, -3, "5", list(1)))
		commission = order_dishes(customer, item, list(cook))
		CHECK_THAT(commission?.collect(customer, odd), "The order cannot be picked up with an odd tip: [show_value(odd)]")
		CHECK_SAME(get_bank(customer), 5000, "The account after an odd tip: [show_value(odd)]")
	GLOB.tod = "night"
	commission = order_dishes(customer, item, list(cook))
	set_bank(cook, 0)
	commission.collect(customer, 3)
	CHECK_SAME(get_bank(cook), 3, "The account of the cook right after a tip at night")
	GLOB.tod = usual
	commission = order_dishes(helper, item, list(helper))
	CHECK_SAME(commission?.get_data(helper)["tip_max"], 0, "The highest tip for an own dish")
	set_bank(helper, 5000)
	CHECK_THAT(commission?.collect(helper, 5) && get_bank(helper) == 5000, "A cook leaves a tip for the own dish")

/datum/enterprise_check/commissions/proc/check_late(mob/living/carbon/human/owner, mob/living/carbon/human/cook)
	var/list/item = find_item(ENTERPRISE_MENU_KITCHEN)
	var/mob/living/carbon/human/customer = stage.hire(null, owner)
	set_bank(customer, 1000)
	enterprise.post_request(customer, item["id"], 1, 300)
	var/datum/enterprise_commission/commission = enterprise.commissions[length(enterprise.commissions)]
	commission.expires_at = world.time
	enterprise.check_commissions()
	CHECK_THAT(QDELETED(commission), "A late order stays on the board")
	CHECK_SAME(get_bank(customer), 1000, "The account after the order was not filled")
	CHECK_THAT(has_chronicle("commission_failed"), "The late order is not in the chronicle")

/datum/enterprise_check/own_money
	name = "The staff cannot grow the owner level with the house's own money"
	name_ru = "Персонал не поднимает уровень владельца деньгами самой таверны"
	needs = list("hand_types")

/datum/enterprise_check/own_money/conduct()
	var/mob/living/carbon/human/owner = stage.hire_owner()
	fill_menu()
	var/datum/enterprise_hand/barman = hire_hand(/datum/enterprise_hand/barman, 3, owner)
	CHECK_NEEDED(barman, "The barman has not come")
	barman.body.ai_controller.set_ai_status(AI_STATUS_OFF)
	barman.body.forceMove(barman.get_home())
	owner.forceMove(stage.get_spot_by(barman.body))
	enterprise.earned_round = 0
	var/list/drink = null
	for(var/list/candidate as anything in barman.get_goods())
		if(candidate["department"] == ENTERPRISE_MENU_BAR)
			drink = candidate
			break
	stock_up(enterprise.menu_types[drink["id"]])
	set_bank(owner, 1000)
	var/money = enterprise.book_balance
	CHECK_THAT(use(barman, owner, "order", list("id" = drink["id"])), "The owner cannot buy a drink from the own barman")
	CHECK_SAME(enterprise.book_balance, money + drink["price"], "The till after the owner's purchase")
	CHECK_SAME(enterprise.earned_round, 0, "The takings after the owner bought a drink from the own barman")
	enterprise.earned_round = 0
	var/list/dish = null
	for(var/list/candidate as anything in enterprise.get_known_items())
		if(candidate["department"] == ENTERPRISE_MENU_KITCHEN)
			dish = candidate
			break
	enterprise.pressed -= owner.ckey
	set_bank(owner, 1000)
	owner.drop_all_held_items()
	if(enterprise.post_request(owner, dish["id"], 1, 1000))
		var/datum/enterprise_commission/commission = enterprise.commissions[length(enterprise.commissions)]
		var/asked_type = commission.item_type
		var/obj/item/cooked = new asked_type(get_turf(owner))
		owner.put_in_hands(cooked)
		commission.hand_in(owner)
	CHECK_SAME(enterprise.earned_round, 0, "The takings after the owner ordered a dish from themselves")
	CHECK_SAME(enterprise.player_money, 0, "The money from townsfolk after the owner bought from the own house")
	enterprise.earned_round = 0
	var/mob/living/carbon/human/buyer = stage.hire(null, barman.body)
	set_bank(buyer, 1000)
	var/datum/enterprise_hand/cook = hire_hand(/datum/enterprise_hand/cook, 3, owner)
	CHECK_NEEDED(cook, "The cook has not come")
	var/listed = enterprise.menu[ENTERPRISE_MENU_KITCHEN][1]
	CHECK_THAT(use(barman, buyer, "order", list("id" = listed)), "A dish cannot be ordered from the cook")
	qdel(cook)
	enterprise.return_advances()
	CHECK_SAME(get_bank(buyer), 1000, "The account after the money came back")
	CHECK_SAME(enterprise.earned_round, 0, "The takings after the money for a dish was returned")
	qdel(barman)

/datum/enterprise_check/proc/drop_coins(mob/living/carbon/human/who)
	var/turf/here = get_turf(who)
	for(var/obj/item/coin/coin in who.get_all_gear())
		qdel(coin)
	for(var/obj/item/coin/coin in here)
		qdel(coin)

/datum/enterprise_check/thieves
	name = "Pickpockets and forgers"
	name_ru = "Карманники и подделка книги"
	needs = list("guest_kinds")

/datum/enterprise_check/thieves/conduct()
	var/mob/living/carbon/human/owner = stage.hire_owner()
	var/mob/living/carbon/human/thief = stage.hire(null, owner)
	var/picked = 0
	var/caught = 0
	for(var/attempt in 1 to 12)
		var/mob/living/simple_animal/enterprise_patron/guest = invite()
		guest.ai_controller.set_ai_status(AI_STATUS_OFF)
		guest.forceMove(stage.get_spot_by(thief))
		guest.purse = 100
		thief.drop_all_held_items()
		if(guest.get_picked(thief))
			picked++
			CHECK_THAT(guest.purse >= 40 && guest.purse <= 70, "The thief left [guest.purse] of 100")
			CHECK_THAT(guest.robbed, "The robbed guest does not know it")
		else
			caught++
			CHECK_SAME(guest.purse, 100, "The purse of a guest who caught the thief")
			CHECK_THAT(WEAKREF(thief) in enterprise.unwelcome, "The caught thief is still welcome")
		CHECK_THAT(!guest.get_picked(thief), "The same pocket can be picked at once")
		guest.leave()
	log_world("ENTERPRISE CHECK: pockets picked [picked], caught [caught] by a thief without the skill")
	GLOB.outlawed_players -= thief.real_name
	GLOB.enterprise_wanted -= thief.real_name
	drop_coins(thief)
	check_forgery(owner, thief)

/datum/enterprise_check/thieves/proc/check_forgery(mob/living/carbon/human/owner, mob/living/carbon/human/thief)
	var/obj/ledger = enterprise.ledgers[1]
	thief.forceMove(stage.get_spot_by(ledger))
	enterprise.book_balance = 5000
	CHECK_THAT(!enterprise.get_forged(owner, ledger), "The owner can forge the own book")
	stage.audience.present -= owner
	CHECK_THAT(!enterprise.get_forged(thief, ledger), "The book can be forged while the owners are away")
	stage.audience.present += owner
	enterprise.note_chronicle("rent", list("paid" = 5))
	enterprise.note_chronicle("rent", list("paid" = 9))
	enterprise.forged_day = -1
	CHECK_THAT(enterprise.get_forged(thief, ledger), "The book cannot be forged")
	var/taken = 5000 - enterprise.book_balance
	CHECK_THAT(taken == 0 || taken == ENTERPRISE_FORGE_MAX, "The forger took [taken]")
	CHECK_THAT(taken == ENTERPRISE_FORGE_MAX || has_chronicle("forged"), "A clumsy forgery left no traces")
	CHECK_THAT(!enterprise.get_forged(thief, ledger), "The book can be forged twice a day")

/datum/enterprise_check/pastimes
	name = "Dice, arm wrestling and fortune telling"
	name_ru = "Кости, борьба на руках и гадание"
	needs = list("guest_kinds")

/datum/enterprise_audience/bots
	var/stake

/datum/enterprise_audience/bots/chooses(mob/user, question, title, list/options)
	if(!(user in present))
		return ..()
	for(var/option in options)
		if(options[option] == stake)
			return option
	return null

/datum/enterprise_check/pastimes/conduct()
	var/mob/living/carbon/human/player = stage.hire(null, enterprise.ledgers[1])
	for(var/id in list("dice", "wrestling"))
		var/datum/enterprise_pastime/pastime = enterprise.get_pastime(id)
		CHECK_NEEDED(pastime, "There is no game [id]")
		check_texts(pastime.offer_en, pastime.offer_ru, "The offer of [id]")
		check_texts(pastime.invite_en, pastime.invite_ru, "The invitation to [id]")
		check_fairness(pastime, player)
	check_stakes(player)
	check_fortune(player)

/datum/enterprise_check/pastimes/proc/check_fairness(datum/enterprise_pastime/pastime, mob/living/carbon/human/player)
	var/mob/living/simple_animal/enterprise_patron/guest = invite()
	guest.ai_controller.set_ai_status(AI_STATUS_OFF)
	var/won = 0
	var/lost = 0
	for(var/attempt in 1 to 400)
		switch(pastime.contest(guest, player))
			if(1)
				won++
			if(-1)
				lost++
	log_world("ENTERPRISE CHECK: [pastime.id]: of 400 games the player won [won], lost [lost]")
	CHECK_THAT(won > 100 && lost > 100, "The game [pastime.id] is one-sided: [won] won, [lost] lost")
	guest.leave()

/datum/enterprise_check/pastimes/proc/count_money(mob/living/carbon/human/player)
	return get_bank(player) + count_coins(list(get_turf(player)))

/datum/enterprise_check/pastimes/proc/check_stakes(mob/living/carbon/human/player)
	var/mob/living/simple_animal/enterprise_patron/guest = invite()
	guest.ai_controller.set_ai_status(AI_STATUS_OFF)
	guest.forceMove(stage.get_spot_by(player))
	guest.pastimes = list("dice")
	guest.purse = 60
	set_bank(player, 1000)
	var/datum/enterprise_pastime/dice = enterprise.get_pastime("dice")
	stage.audience.stake = 100
	dice.begin(guest, player)
	CHECK_SAME(guest.games_left, ENTERPRISE_GAMES_MAX, "The games left after a stake above the purse")
	stage.audience.stake = 50
	for(var/turn in 1 to ENTERPRISE_GAMES_MAX)
		guest.purse = 60
		var/before = count_money(player)
		dice.begin(guest, player)
		CHECK_SAME(guest.purse + count_money(player), 60 + before, "The money of both players after the game [turn]")
		CHECK_SAME(guest.games_left, ENTERPRISE_GAMES_MAX - turn, "The games left")
	enterprise.pressed -= player.ckey
	CHECK_THAT(!enterprise.start_game(guest, player, "dice"), "The guest plays without end")
	CHECK_THAT(guest.cheered, "The game has not cheered the guest up")
	guest.leave()
	drop_coins(player)

/datum/enterprise_check/pastimes/proc/check_fortune(mob/living/carbon/human/player)
	var/mob/living/simple_animal/enterprise_patron/seer = invite(/mob/living/simple_animal/enterprise_patron/seer)
	seer.ai_controller.set_ai_status(AI_STATUS_OFF)
	seer.forceMove(stage.get_spot_by(player))
	CHECK_THAT(("fortune" in seer.pastimes), "The fortune teller does not tell fortunes")
	set_bank(player, 100)
	var/datum/enterprise_pastime/fortune = enterprise.get_pastime("fortune")
	fortune.begin(seer, player)
	CHECK_SAME(get_bank(player), 100 - ENTERPRISE_FORTUNE_FEE, "The account after a reading")
	CHECK_THAT(player.has_status_effect(/datum/status_effect/buff/enterprise_fortune) || player.has_status_effect(/datum/status_effect/debuff/enterprise_misfortune), "The reading has changed nothing")
	fortune.begin(seer, player)
	CHECK_SAME(get_bank(player), 100 - ENTERPRISE_FORTUNE_FEE, "The account after a second reading in a day")
	player.remove_status_effect(/datum/status_effect/buff/enterprise_fortune)
	player.remove_status_effect(/datum/status_effect/debuff/enterprise_misfortune)
	seer.leave()
	for(var/kind in list("fortune_good", "fortune_bad"))
		for(var/line in GLOB.enterprise_folk_lines[kind])
			var/list/halves = splittext(line, " = ")
			CHECK_THAT(length(halves) == 2 && is_russian(halves[2]) && !is_russian(halves[1]), "The prophecy «[line]» has no translation")

/datum/enterprise_check/mess
	name = "Blood and bodies put a room out of order"
	name_ru = "Кровь и тела выводят комнату из порядка"

/datum/enterprise_check/mess/conduct()
	var/mob/living/carbon/human/owner = stage.hire_owner()
	var/datum/enterprise_room/room = get_bed_room()
	enterprise.book_balance = 1000000
	room.set_level(ENTERPRISE_LEVEL_WOOD)
	var/turf/spot = stage.get_free_turf(room)
	check_state(room, TRUE, 0, 0, "nothing in it")
	var/obj/effect/decal/cleanable/blood/stain = new(spot)
	check_state(room, FALSE, 1, 0, "a stain of blood")
	use(room, owner, "upgrade")
	CHECK_SAME(room.level, ENTERPRISE_LEVEL_WOOD, "The level of a room with blood on the floor")
	CHECK_SAME(room.get_repair_cost(), 0, "The price of mending blood")
	use(room, owner, "repair")
	check_state(room, FALSE, 1, 0, "a stain after repairs")
	var/list/shown = read_window(room, owner)
	CHECK_SAME(shown["stains"], 1, "The stains in the window of the room")
	var/list/soiled = enterprise.get_soiled_data()
	CHECK_THAT(soiled["[room.uid]"], "The plan does not know about the blood")
	CHECK_THAT(is_russian(room.describe_damage(TRUE)) && length(room.describe_damage(FALSE)), "The blood has no description")
	qdel(stain)
	check_state(room, TRUE, 0, 0, "a washed floor")
	var/mob/living/carbon/human/corpse = stage.hire(null, spot)
	check_state(room, TRUE, 0, 0, "a living visitor")
	corpse.defeat_explicit_death()
	wipe(room)
	check_state(room, FALSE, 0, 1, "a dead body")
	corpse.forceMove(enterprise.get_entrance_turf())
	wipe(room)
	check_state(room, TRUE, 0, 0, "the body carried out")
	stage.dismiss(corpse)
	var/mob/living/simple_animal/enterprise_patron/guest = invite()
	guest.death()
	guest.forceMove(spot)
	wipe(room)
	check_state(room, FALSE, 0, 1, "a dead guest")
	qdel(guest)
	var/obj/item/bodypart/l_arm/arm = new(spot)
	wipe(room)
	check_state(room, FALSE, 0, 1, "a severed arm")
	qdel(arm)
	var/mob/living/simple_animal/hostile/retaliate/chicken/hen = new(spot)
	hen.death()
	wipe(room)
	check_state(room, TRUE, 0, 0, "a dead hen")
	qdel(hen)
	use(room, owner, "upgrade")
	CHECK_SAME(room.level, ENTERPRISE_LEVEL_IRON, "The level of a clean room after the upgrade")

/datum/enterprise_check/mess/proc/wipe(datum/enterprise_room/room)
	for(var/turf/member as anything in room.turfs)
		for(var/obj/effect/decal/cleanable/blood/drop in member)
			qdel(drop)

/datum/enterprise_check/mess/proc/check_state(datum/enterprise_room/room, fine, stains, bodies, what)
	enterprise.check_rooms(room.get_members())
	CHECK_SAME(!!room.is_in_order(), fine, "The order of a room with [what]")
	CHECK_SAME(room.stains, stains, "The stains in a room with [what]")
	CHECK_SAME(room.bodies, bodies, "The bodies in a room with [what]")
