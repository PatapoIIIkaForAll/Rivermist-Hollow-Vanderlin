/datum/enterprise_check/goods
	name = "Buying posts and the store"
	name_ru = "Места закупки и склад"

/datum/enterprise_check/goods/proc/find_goods(datum/enterprise_stock/stock, wanted)
	var/list/found = list()
	for(var/family in stock.goods)
		for(var/obj/item/goods_type as anything in typesof(family))
			if(length(found) >= wanted)
				return found
			if(initial(goods_type.sellprice) <= 0)
				continue
			var/obj/item/sample = new goods_type(null)
			if(!QDELETED(sample) && stock.get_price(sample) > 0)
				found += goods_type
			qdel(sample)
	return found

/datum/enterprise_check/goods/conduct()
	var/mob/living/carbon/human/owner = stage.hire_owner()
	var/mob/living/carbon/human/seller = stage.hire(null, owner)
	var/datum/enterprise_room/room = get_room(ENTERPRISE_PURPOSE_STORAGE)
	var/datum/enterprise_stock/stock = room?.stock
	CHECK_NEEDED(stock?.post, "The storage has no buying post")
	var/obj/structure/fake_machine/enterprise_stock/post = stock.post
	var/list/goods = find_goods(stock, 5)
	CHECK_NEEDED(length(goods), "The house buys nothing")
	for(var/level in ENTERPRISE_LEVEL_WOOD to ENTERPRISE_MAX_LEVEL)
		room.set_level(level)
		CHECK_SAME(stock.get_cap(), enterprise.get_level_value(enterprise.stock_caps, level), "The room for goods on the level [level]")
	room.set_level(ENTERPRISE_LEVEL_WOOD)
	for(var/goods_type in goods)
		check_kind(post, owner, seller, goods_type)
	var/obj/item/useless = new /obj/item/kitchen/fork(get_turf(seller))
	CHECK_SAME(post.item_interaction(seller, useless), ITEM_INTERACT_BLOCKING, "The answer to goods nobody buys")
	CHECK_THAT(!QDELETED(useless), "The post took what it does not buy")

/datum/enterprise_check/goods/proc/check_kind(obj/structure/fake_machine/enterprise_stock/post, mob/living/carbon/human/owner, mob/living/carbon/human/seller, goods_type)
	var/datum/enterprise_stock/stock = post.stock
	var/cap = stock.get_cap()
	var/price = 0
	for(var/index in 1 to cap)
		var/obj/item/offered = new goods_type(get_turf(seller))
		price = stock.get_price(offered)
		set_bank(seller, 0)
		post.item_interaction(seller, offered)
		CHECK_THAT(QDELETED(offered), "[goods_type] was not bought")
		CHECK_SAME(get_bank(seller), price, "The pay for [goods_type]")
	var/obj/item/extra = new goods_type(get_turf(seller))
	post.item_interaction(seller, extra)
	CHECK_THAT(!QDELETED(extra), "[goods_type] was bought above the limit")
	var/datum/enterprise_stock_entry/entry = stock.entries[goods_type]
	CHECK_NEEDED(entry, "[goods_type] is not in the store")
	CHECK_SAME(entry.amount, cap, "The amount of [goods_type]")
	ADD_TRAIT(extra, TRAIT_ENTERPRISE_START_STOCK, CHECK_TRAIT_SOURCE)
	entry.amount--
	post.item_interaction(seller, extra)
	CHECK_THAT(!QDELETED(extra), "The house bought its own goods")
	var/obj/item/reagent_containers/food/snacks/food = extra
	if(istype(food))
		REMOVE_TRAIT(food, TRAIT_ENTERPRISE_START_STOCK, CHECK_TRAIT_SOURCE)
		food.bitecount = 1
		post.item_interaction(seller, food)
		CHECK_THAT(!QDELETED(food), "The house bought bitten food")
	qdel(extra)

	var/cost = stock.get_buyout_price(entry)
	CHECK_THAT(cost <= entry.price, "[goods_type] is sold dearer than it was bought")
	enterprise.book_balance = cost
	set_bank(owner, 0)
	use(post, seller, "buy", list("id" = "[goods_type]"))
	CHECK_SAME(entry.amount, cap - 1, "The amount of [goods_type] after a stranger asked for it")
	use(post, owner, "buy", list("id" = "[goods_type]"))
	CHECK_SAME(entry.amount, cap - 2, "The amount of [goods_type] after the owner bought it out")
	CHECK_SAME(enterprise.book_balance, 0, "The book after buying out [goods_type]")
	var/obj/item/bought = locate(goods_type) in owner.held_items
	if(!bought)
		bought = locate(goods_type) in get_turf(owner)
	CHECK_THAT(bought && HAS_TRAIT(bought, TRAIT_ENTERPRISE_START_STOCK), "[goods_type] was not handed over as the house's own")
	if(bought)
		post.item_interaction(owner, bought)
		CHECK_THAT(!QDELETED(bought), "The same [goods_type] was sold twice")
		qdel(bought)
	use(post, owner, "buy", list("id" = "[goods_type]"))
	CHECK_SAME(entry.amount, cap - 2, "The amount of [goods_type] after buying it without money")

/datum/enterprise_check/drinks
	name = "Kegs and the drinks store"
	name_ru = "Бочки и хранилище напитков"
	needs_purposes = list(ENTERPRISE_PURPOSE_DRINK_STORAGE)

/datum/enterprise_check/drinks/conduct()
	var/mob/living/carbon/human/owner = stage.hire_owner()
	var/datum/enterprise_room/room = get_room(ENTERPRISE_PURPOSE_DRINK_STORAGE)
	var/datum/enterprise_keg_store/store = room?.stock?.kegs
	CHECK_NEEDED(store && store.stock.post, "The cellar has no store of drinks")
	owner.forceMove(get_turf(store.stock.post))
	for(var/level in ENTERPRISE_LEVEL_BARE to ENTERPRISE_MAX_LEVEL)
		room.set_level(level)
		CHECK_SAME(store.get_drink_cap(), enterprise.drink_caps[level + 1], "The room for drinks on the level [level]")
		CHECK_SAME(store.get_slot_cap(), enterprise.drink_slot_caps[level + 1], "The room for other drinks on the level [level]")
	check_every_drink(store, owner)
	check_house_drink(store, owner)
	check_water(store, owner)
	check_kegs(store, owner, room)

/datum/enterprise_check/drinks/proc/empty(datum/enterprise_keg_store/store)
	store.drinks.clear_reagents()
	store.water.clear_reagents()

/datum/enterprise_check/drinks/proc/check_every_drink(datum/enterprise_keg_store/store, mob/living/carbon/human/owner)
	for(var/list/item as anything in enterprise.get_menu_items())
		if(item["department"] != ENTERPRISE_MENU_BAR)
			continue
		var/drink_type = enterprise.menu_types[item["id"]]
		empty(store)
		set_bank(owner, 0)
		var/obj/item/reagent_containers/glass/cup/cup = make_cup(get_turf(owner), drink_type)
		var/price = round(25 * store.get_unit_price(drink_type))
		store.stock.post.item_interaction(owner, cup)
		CHECK_SAME(cup.reagents.total_volume, 0, "What is left in the cup of [item["name"]]")
		CHECK_SAME(get_bank(owner), price, "The pay for a cup of [item["name"]]")
		var/datum/reagent/stored = store.get_drink(drink_type)
		CHECK_SAME(stored?.volume, 25, "The amount of [item["name"]] in the store")
		qdel(cup)
		CHECK_TICK
	empty(store)

/datum/enterprise_check/drinks/proc/check_house_drink(datum/enterprise_keg_store/store, mob/living/carbon/human/owner)
	var/obj/item/reagent_containers/glass/cup/cup = make_cup(get_turf(owner), /datum/reagent/consumable/ethanol/beer)
	enterprise.mark_house_drink(cup)
	set_bank(owner, 0)
	store.stock.post.item_interaction(owner, cup)
	CHECK_SAME(cup.reagents.total_volume, 25, "The house's own beer left in the cup")
	CHECK_SAME(get_bank(owner), 0, "The pay for the house's own beer")
	qdel(cup)

/datum/enterprise_check/drinks/proc/check_water(datum/enterprise_keg_store/store, mob/living/carbon/human/owner)
	var/obj/item/reagent_containers/glass/cup/cup = make_cup(get_turf(owner), /datum/reagent/water)
	store.stock.post.item_interaction(owner, cup)
	CHECK_SAME(store.water.total_volume, 25, "The water in the store")
	CHECK_SAME(get_bank(owner), 0, "The pay for water")
	qdel(cup)

/datum/enterprise_check/drinks/proc/bring_keg(mob/living/carbon/human/owner)
	RETURN_TYPE(/obj/structure/fermentation_keg)
	var/obj/structure/fermentation_keg/keg = new(get_turf(owner))
	owner.start_pulling(keg)
	return keg

/datum/enterprise_check/drinks/proc/check_kegs(datum/enterprise_keg_store/store, mob/living/carbon/human/owner, datum/enterprise_room/room)
	room.set_level(ENTERPRISE_LEVEL_WOOD)
	var/obj/structure/fake_machine/enterprise_stock/post = store.stock.post
	var/obj/structure/fermentation_keg/keg = bring_keg(owner)
	CHECK_NEEDED(store.get_brought_keg(owner) == keg, "The post does not see the keg that was brought to it")
	keg.reagents.add_reagent(/datum/reagent/consumable/ethanol/beer, 100)
	set_bank(owner, 0)
	var/price = round(100 * store.get_unit_price(/datum/reagent/consumable/ethanol/beer))
	CHECK_THAT(store.store(keg, owner), "A keg of beer was not taken")
	CHECK_SAME(get_bank(owner), price, "The pay for a keg of beer")
	CHECK_THAT((keg in store.kegs) && isnull(keg.loc), "The empty keg was not put away")
	use(post, owner, "take_keg")
	CHECK_THAT(!length(store.kegs) && isturf(keg.loc), "The empty keg was not given back")
	owner.start_pulling(keg)
	var/cost = store.get_draw_cost(/datum/reagent/consumable/ethanol/beer, 50)
	CHECK_THAT(cost <= price, "Beer is sold dearer than it was bought")
	enterprise.book_balance = cost
	set_bank(owner, 0)
	CHECK_THAT(store.fill(owner, /datum/reagent/consumable/ethanol/beer, 50), "The keg was not filled")
	CHECK_SAME(keg.reagents.get_reagent_amount(/datum/reagent/consumable/ethanol/beer), 50, "The beer in the keg")
	CHECK_SAME(enterprise.book_balance, 0, "The book after the beer was bought out")
	CHECK_THAT(enterprise_is_house_reagent(store.get_reagent_in(keg.reagents, /datum/reagent/consumable/ethanol/beer)), "The beer bought out is not marked as the house's own")
	CHECK_THAT(!store.fill(owner, /datum/reagent/consumable/ethanol/beer, 50), "Beer was poured without money")
	var/mob/living/carbon/human/stranger = stage.hire(null, owner)
	set_bank(stranger, 1000)
	CHECK_THAT(!store.fill(stranger, /datum/reagent/consumable/ethanol/beer, 10), "A stranger has bought drink out")
	CHECK_SAME(get_bank(stranger), 1000, "The account of a stranger who was refused")
	for(var/list/params in list(list("id" = "nonsense", "amount" = 5), list("id" = "[/datum/reagent/consumable/ethanol/beer]", "amount" = -5), list("id" = null, "amount" = null)))
		use(post, owner, "fill_keg", params)
	CHECK_SAME(keg.reagents.total_volume, 50, "The keg after odd requests")

/datum/enterprise_check/theft_tracks
	name = "Tracks of those who carry things away"
	name_ru = "Следы тех, кто уносит вещи"
	needs_purposes = list(ENTERPRISE_PURPOSE_KITCHEN)

/datum/enterprise_check/theft_tracks/proc/find_track(mob/living/carbon/human/thief, turf/street)
	RETURN_TYPE(/obj/effect/skill_tracker/footprint/enterprise_theft)
	for(var/attempt in 1 to 40)
		thief.check_track_creation(street)
		for(var/obj/effect/skill_tracker/footprint/enterprise_theft/track in street)
			if(!QDELETED(track))
				return track
	return null

/datum/enterprise_check/theft_tracks/conduct()
	var/datum/enterprise_room/kitchen = get_room(ENTERPRISE_PURPOSE_KITCHEN)
	var/mob/living/carbon/human/thief = stage.hire(null, stage.get_free_turf(kitchen))
	var/list/knives = kitchen.get_interior(/obj/item/weapon/knife)
	CHECK_NEEDED(length(knives), "There is nothing to steal")
	var/obj/item/knife = knives[1]
	thief.put_in_hands(knife)
	CHECK_THAT(thief.enterprise_theft && length(thief.enterprise_theft.carried), "Nobody noticed that a thing of the house was taken")
	var/turf/street = enterprise.get_entrance_turf()
	thief.forceMove(street)
	var/obj/effect/skill_tracker/footprint/enterprise_theft/track = find_track(thief, street)
	CHECK_NEEDED(track, "The thief leaves no tracks in the street")
	CHECK_SAME(track.enterprise_type, enterprise.type, "The house in the track")
	CHECK_SAME(track.stolen_name, knife.name, "The thing in the track")
	CHECK_THAT(!track.after, "The track says that the thing was dropped")
	var/mob/living/carbon/human/worker = stage.hire(stage.get_staff_job(), street)
	var/mob/living/carbon/human/friend = stage.hire(null, street)
	track.add_knower(worker, 4)
	CHECK_THAT(length(track.knowledge_readout(worker)) > 0, "The staff cannot read the track")
	SEND_SIGNAL(worker, COMSIG_MOB_POINTED, street)
	CHECK_THAT(track.known_by[friend], "A track that was pointed at is not shown to those nearby")
	thief.dropItemToGround(knife, TRUE)
	qdel(track)
	track = find_track(thief, street)
	CHECK_THAT(track?.after, "The tracks do not go on after the thing was dropped")
	kitchen = get_room(ENTERPRISE_PURPOSE_KITCHEN)
	enterprise.check_rooms(kitchen.get_members())
	CHECK_THAT(!kitchen.is_in_order(), "The kitchen does not miss its knife")
