/datum/enterprise_check/keys
	owner_level = 2
	name = "Keys of the guest rooms"
	name_ru = "Ключи гостевых комнат"
	needs_purposes = list(ENTERPRISE_PURPOSE_GUEST_ROOM)
	var/obj/structure/fake_machine/vendor/vendor
	var/mob/living/carbon/human/guest
	var/mob/living/carbon/human/worker

/datum/enterprise_check/keys/Destroy()
	vendor = null
	guest = null
	worker = null
	return ..()

/datum/enterprise_check/keys/conduct()
	var/list/datum/enterprise_room/rooms = get_rooms(ENTERPRISE_PURPOSE_GUEST_ROOM)
	CHECK_NEEDED(length(rooms) > 1, "There are fewer than two guest rooms")
	var/datum/enterprise_room/room = rooms[1]
	vendor = enterprise.get_key_desk()
	CHECK_NEEDED(vendor && enterprise.find_stock_key(room) && enterprise.find_stock_key(rooms[2]), "There is no machine with keys")
	guest = stage.hire(null, stage.get_spot_by(vendor))
	worker = stage.hire(stage.get_staff_job(), stage.get_spot_by(vendor))
	check_prices(room)
	check_purchase(room)
	check_second_room(rooms[2])
	check_copies(room)
	check_holders(room)
	check_leaving(room)
	check_sale(room)
	check_desk_page(room)

/datum/enterprise_check/keys/proc/get_price(datum/enterprise_room/room)
	var/obj/item/key/key = enterprise.find_stock_key(room)
	return key ? vendor.held_items[key]["PRICE"] : null

/datum/enterprise_check/keys/proc/rent(datum/enterprise_room/room, mob/living/carbon/human/who = guest)
	return enterprise.use_key_desk(who, room, vendor, "rent")

/datum/enterprise_check/keys/proc/copy(datum/enterprise_room/room)
	return enterprise.use_key_desk(guest, room, vendor, "copy")

/datum/enterprise_check/keys/proc/pass_night(datum/enterprise_room/room)
	room.note_visit(guest)
	enterprise.new_day()

/datum/enterprise_check/keys/proc/check_prices(datum/enterprise_room/room)
	var/last = 0
	for(var/level in ENTERPRISE_LEVEL_BARE to ENTERPRISE_MAX_LEVEL)
		room.set_level(level)
		var/price = get_price(room)
		CHECK_SAME(price, enterprise.get_key_price(level), "The price of the key to a room of the level [level]")
		CHECK_THAT(level <= ENTERPRISE_LEVEL_WOOD ? price > 0 : price > last, "The key to a room of the level [level] costs [show_value(price)] after [last]")
		last = price
	room.set_level(ENTERPRISE_LEVEL_SILVER)

/datum/enterprise_check/keys/proc/check_purchase(datum/enterprise_room/room)
	var/datum/enterprise_audience/bots/audience = stage.audience
	var/price = get_price(room)
	var/obj/item/key/stock = enterprise.find_stock_key(room)
	vendor.Topic("buy=[REF(stock)]", list("buy" = REF(stock)))
	CHECK_THAT(stock.loc == vendor && (stock in vendor.held_items), "The key to a room was sold past the rules")
	vendor.budget = price - 1
	CHECK_THAT(!rent(room) && !audience.asked, "A key was sold for less than its price")
	vendor.budget = price * 3
	set_bank(guest, 321)
	audience.answer = FALSE
	CHECK_THAT(!rent(room), "A key was sold to a guest who changed their mind")
	CHECK_SAME(audience.asked, 1, "The times the rules were shown")
	CHECK_SAME(vendor.budget, price * 3, "The coins of a guest who changed their mind")
	CHECK_THAT(isnull(room.tenant_name), "The room is let to a guest who changed their mind")
	var/rules = jointext(audience.told, " ")
	for(var/wanted in list("take [enterprise.get_rest_price(room)] a night", "holds 321", "while you are in the game", "add [enterprise.get_empty_night_fee(room)] to your debt", "[ENTERPRISE_TENANT_SKIP_NIGHTS] empty nights", "AFK", "[enterprise.get_eviction_time() / (1 HOURS)] hours", "crumble"))
		CHECK_THAT(findtext(rules, wanted), "The rules do not mention [wanted]: [rules]")
	for(var/line in enterprise.get_room_rules(room, guest, TRUE))
		CHECK_THAT(is_russian(line), "A rule is not in Russian: [line]")
	audience.answer = TRUE
	var/gain = vendor.wgain
	CHECK_NEEDED(rent(room), "The key was not sold")
	CHECK_SAME(vendor.budget, price * 2, "The coins left in the machine")
	CHECK_SAME(vendor.wgain, gain + price, "The takings of the machine")
	CHECK_SAME(room.tenant_name, guest.real_name, "The tenant who bought the key")
	CHECK_SAME(length(room.get_keys()), 1, "The keys after the purchase")
	CHECK_THAT(room.get_keys()[1] in guest.held_items, "The key is not in the hands of the tenant")
	CHECK_THAT(!enterprise.find_stock_key(room), "The key to a let room is still on sale")

/datum/enterprise_check/keys/proc/check_second_room(datum/enterprise_room/other)
	var/asked = stage.audience.asked
	CHECK_THAT(!rent(other) && stage.audience.asked == asked, "A tenant was offered a second room")
	CHECK_THAT(!rent(other, worker), "A guest room was let to one of the staff")
	var/obj/item/key/key = enterprise.make_room_key(other, get_turf(guest))
	guest.dropItemToGround(guest.get_active_held_item(), TRUE)
	guest.put_in_hands(key)
	CHECK_THAT(isnull(other.tenant_name), "A tenant has taken a second room by its key")
	qdel(key)

/datum/enterprise_check/keys/proc/check_copies(datum/enterprise_room/room)
	var/limit = room.get_key_limit()
	CHECK_SAME(limit, room.beds + 1, "The keys a room may have")
	for(var/number in 2 to limit)
		CHECK_THAT(copy(room), "The copy [number] was not given")
	CHECK_SAME(length(room.get_keys()), limit, "The keys after all the copies")
	var/asked = stage.audience.asked
	for(var/obj/item/key/key as anything in room.get_keys())
		key.forceMove(guest)
	CHECK_THAT(!copy(room) && stage.audience.asked == asked, "One more copy was given though all the keys are on the tenant")
	var/obj/item/key/lost = room.get_keys()[1]
	lost.forceMove(get_turf(vendor))
	CHECK_THAT(copy(room), "A lost key was not replaced")
	CHECK_SAME(stage.audience.asked, asked + 1, "The questions about a lost key")
	CHECK_THAT(QDELETED(lost), "The lost key still opens the door")
	CHECK_SAME(length(room.get_keys()), limit, "The keys after a replacement")
	qdel(room.get_keys()[1])
	CHECK_THAT(!copy(room), "A second key was replaced on the same day")
	pass_night(room)
	asked = stage.audience.asked
	CHECK_THAT(copy(room), "A destroyed key was not replaced the next day")
	CHECK_SAME(stage.audience.asked, asked, "The questions about a destroyed key")
	for(var/obj/item/key/key as anything in room.get_keys())
		qdel(key)
	CHECK_SAME(room.tenant_name, guest.real_name, "The tenant who has lost all the keys")
	pass_night(room)
	CHECK_THAT(copy(room) && length(room.get_keys()) == 1, "A tenant without keys got no key")

/datum/enterprise_check/keys/proc/check_holders(datum/enterprise_room/room)
	var/mob/living/carbon/human/friend = stage.hire(null, stage.get_spot_by(vendor))
	var/obj/item/key/first = room.get_keys()[1]
	guest.dropItemToGround(first, TRUE)
	friend.put_in_hands(first)
	CHECK_SAME(room.tenant_name, guest.real_name, "The tenant whose friend holds the key")
	friend.dropItemToGround(first, TRUE)
	pass_night(room)
	CHECK_THAT(copy(room), "The tenant got no second key")
	var/turf/counter = get_turf(guest)
	guest.forceMove(stage.get_free_turf(room))
	CHECK_THAT(get_dist(guest, worker) > ENTERPRISE_KEY_HAND_RANGE, "The room is too near to the machine for the check")
	worker.put_in_hands(first)
	CHECK_SAME(length(room.get_keys()), 2, "The keys after the staff found a lost one")
	worker.dropItemToGround(first, TRUE)
	guest.forceMove(counter)
	worker.put_in_hands(first)
	CHECK_SAME(room.tenant_name, guest.real_name, "The tenant who gave back one key of two")
	CHECK_SAME(length(room.get_keys()), 1, "The keys after one was given back")
	enterprise.survey()
	room = enterprise.guest_rooms[room.lock_id] || enterprise.get_rented_room(guest)
	CHECK_NEEDED(room && room.is_tenant(guest), "The tenant is lost after a new survey")
	CHECK_SAME(length(room.get_keys()), 1, "The keys after a new survey")
	qdel(first)

/datum/enterprise_check/keys/proc/check_leaving(datum/enterprise_room/room)
	room = enterprise.get_rented_room(guest)
	CHECK_NEEDED(room, "There is no tenant to leave")
	var/obj/item/key/key = room.get_keys()[1]
	var/obj/item/candle/left_behind = new(stage.get_free_turf(room))
	CHECK_THAT(enterprise.use_key_desk(guest, room, vendor, "leave"), "The tenant cannot give up the room")
	CHECK_THAT(isnull(room.tenant_name) && QDELETED(key), "The room was given up and its key still works")
	CHECK_THAT(!QDELETED(left_behind) && enterprise.get_room(left_behind) != room, "The things of the tenant who left are still in the room")
	CHECK_THAT(enterprise.find_stock_key(room)?.loc == vendor, "The machine got no new key to the free room")
	qdel(left_behind)

/datum/enterprise_check/keys/proc/check_sale(datum/enterprise_room/room)
	room = enterprise.guest_rooms[enterprise.guest_rooms[1]]
	var/obj/item/key/key = enterprise.find_stock_key(room)
	CHECK_NEEDED(key?.loc == vendor, "The key to [room.name] is not on sale")
	enterprise.new_day()
	vendor.held_items[key]["PRICE"] = 77
	vendor.held_items -= key
	key.forceMove(get_turf(worker))
	CHECK_THAT(!enterprise.use_key_desk(worker, room, vendor, "hang"), "A key was hung in a locked machine")
	vendor.unlock()
	CHECK_THAT(!enterprise.use_key_desk(guest, room, vendor, "hang"), "A stranger has hung a key")
	CHECK_THAT(enterprise.use_key_desk(worker, room, vendor, "hang"), "The staff cannot put a room on sale")
	CHECK_SAME(get_price(room), 77, "The price of a key put on sale again")
	vendor.add_merchandise(key, worker)
	CHECK_THAT(key.loc != vendor, "The machine took a second key to the same room")
	var/obj/item/key/hung = enterprise.find_stock_key(room)
	vendor.held_items -= hung
	qdel(hung)
	CHECK_THAT(!enterprise.use_key_desk(worker, room, vendor, "hang"), "Two keys to one room were made in a day")
	guest.put_in_hands(key)
	CHECK_SAME(room.tenant_name, guest.real_name, "The tenant who was given a key by hand")
	guest.dropItemToGround(key, TRUE)
	vendor.add_merchandise(key, worker)
	CHECK_SAME(get_price(room), 77, "The price of a key put in by hand")
	room.set_level(room.level == ENTERPRISE_MAX_LEVEL ? ENTERPRISE_LEVEL_WOOD : ENTERPRISE_MAX_LEVEL)
	CHECK_SAME(get_price(room), enterprise.get_key_price(room.level), "The price of the key after the room has changed")
	CHECK_THAT(isnull(room.tenant_name), "The only key is on sale and the room is still let")
	vendor.lock()

/datum/enterprise_check/keys/proc/check_desk_page(datum/enterprise_room/room)
	room = enterprise.guest_rooms[enterprise.guest_rooms[1]]
	for(var/russian in list(FALSE, TRUE))
		GLOB.forced_ui_language = russian ? "ru" : "en"
		var/grade = room.describe_grade(russian)
		var/page = enterprise.get_key_desk_page(guest, vendor)
		CHECK_THAT(findtext(page, "[room.name]: [grade]") && findtext(page, "keys=rent"), "The machine does not offer the free room: [page]")
		CHECK_THAT(!findtext(enterprise.get_key_desk_page(worker, vendor), "keys=rent"), "The machine offers a room to the staff")
		vendor.unlock()
		page = enterprise.get_key_desk_page(worker, vendor)
		CHECK_THAT(findtext(page, "[room.name]: [grade]") && findtext(page, "setprice="), "The open machine does not show the room: [page]")
		vendor.lock()
	GLOB.forced_ui_language = null

/datum/enterprise_check/stands
	owner_level = 2
	name = "Mannequins stay in their room"
	name_ru = "Манекены остаются в комнате"
	needs_purposes = list(ENTERPRISE_PURPOSE_GUEST_ROOM)

/datum/enterprise_check/stands/conduct()
	var/datum/enterprise_room/room = get_room(ENTERPRISE_PURPOSE_GUEST_ROOM)
	var/turf/home = stage.get_free_turf(room)
	var/obj/structure/mannequin/male/stand = new(home)
	stand.density = FALSE
	var/datum/enterprise_fixture/item = new(stand)
	enterprise.fixtures += item
	enterprise.fixture_refs[item.thing] = item
	room.add_fixture(item)
	CHECK_THAT(stand.anchored, "The mannequin of a room is not fastened")
	var/mob/living/carbon/human/guest = stage.hire(null, home)
	var/turf/hallway = room.get_door_step()
	stand.set_anchored(FALSE)
	stand.forceMove(hallway)
	enterprise.check_rooms(room.get_members())
	CHECK_SAME(room.damaged, 1, "The damage of a room whose mannequin was carried off")
	room.repair()
	CHECK_THAT(!QDELETED(stand) && get_turf(stand) == home && stand.anchored, "The repair did not bring the mannequin back")
	CHECK_THAT(!(locate(/obj/structure/mannequin) in hallway), "The mannequin was doubled by the repair")
	CHECK_THAT(room.is_in_order(), "The room is not in order after the repair: [room.describe_damage()]")
	check_clothes(room, stand, guest)
	check_drag(guest)
	qdel(stand)
	room.repair()
	var/obj/structure/mannequin/fresh = locate() in home
	CHECK_NEEDED(fresh, "A lost mannequin was not replaced")
	CHECK_THAT(fresh.anchored && !fresh.density, "A new mannequin is loose or stands in the way")

/datum/enterprise_check/stands/proc/find_lane()
	for(var/datum/enterprise_room/room as anything in enterprise.rooms)
		for(var/turf/spot as anything in room.turfs)
			var/turf/before = get_step(spot, WEST)
			var/turf/after = get_step(spot, EAST)
			if(before && after && stage.is_free(spot) && stage.is_free(before) && stage.is_free(after))
				return spot
	return null

/datum/enterprise_check/stands/proc/drag(mob/living/carbon/human/guest, obj/structure/mannequin/stand, turf/beside, turf/away)
	guest.forceMove(beside)
	guest.start_pulling(stand, suppress_message = TRUE)
	guest.Move(away, get_dir(beside, away))
	guest.stop_pulling()

/datum/enterprise_check/stands/proc/check_drag(mob/living/carbon/human/guest)
	var/turf/spot = find_lane()
	CHECK_NEEDED(spot, "The house has no three free tiles in a row")
	var/turf/before = get_step(spot, WEST)
	var/obj/structure/mannequin/male/stand = new(before)
	var/datum/enterprise_fixture/item = new(stand)
	drag(guest, stand, spot, get_step(spot, EAST))
	CHECK_THAT(get_turf(stand) == before, "A mannequin of the house was dragged away with bare hands")
	stand.set_anchored(FALSE)
	drag(guest, stand, spot, get_step(spot, EAST))
	CHECK_THAT(get_turf(stand) == spot, "A loose mannequin cannot be dragged, so the check proves nothing")
	qdel(item)
	qdel(stand)

/datum/enterprise_check/stands/proc/check_clothes(datum/enterprise_room/room, obj/structure/mannequin/stand, mob/living/carbon/human/guest)
	var/obj/item/clothing/shirt/dress/dress = new(get_turf(guest))
	var/obj/item/clothing/shirt/dress/house_dress = new(stage.get_free_turf(room))
	enterprise.mark_stock(house_dress)
	var/slot = stand.MannequinSlotHelper(dress.slot_flags)
	CHECK_NEEDED(slot, "The dress does not fit the mannequin")
	stand.MannequinEquip(dress, slot)
	room.let_to(guest, enterprise.make_room_key(room, get_turf(guest)))
	stage.audience.present -= guest
	enterprise.evict(room)
	stage.audience.present += guest
	SEND_SIGNAL(guest, COMSIG_MOB_LOGIN)
	CHECK_THAT(enterprise.get_room(stand) == room, "The eviction carried the mannequin out")
	CHECK_THAT(dress.loc == guest || isnull(dress.loc), "The dress of the tenant is neither on them nor at the bank")
	CHECK_THAT(enterprise.get_room(guest) != room, "The tenant was not put out of the room")
	CHECK_THAT(isnull(stand.clothing[slot]), "The mannequin still counts a dress that was taken off")
	CHECK_THAT(enterprise.get_room(house_dress) == room, "The eviction carried out a thing of the house")
	qdel(dress)
	qdel(house_dress)
