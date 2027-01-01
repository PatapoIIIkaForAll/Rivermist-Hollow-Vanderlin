/datum/enterprise_check/tenants
	owner_level = 2
	name = "Tenants, keys and eviction"
	name_ru = "Жильцы, ключи и выселение"
	needs_purposes = list(ENTERPRISE_PURPOSE_GUEST_ROOM)

/datum/enterprise_check/tenants/proc/take_key(datum/enterprise_room/room)
	for(var/obj/structure/fake_machine/vendor/vendor as anything in enterprise.get_key_vendors())
		for(var/obj/item/key/key in vendor.held_items)
			if(room.lock_id in key.get_access())
				vendor.held_items -= key
				return key
	return null

/datum/enterprise_check/tenants/conduct()
	var/datum/enterprise_room/room = get_room(ENTERPRISE_PURPOSE_GUEST_ROOM)
	var/mob/living/carbon/human/guest = stage.hire(null, stage.get_free_turf(room))
	var/mob/living/carbon/human/worker = stage.hire(stage.get_staff_job(), guest)
	check_vacancy(room, guest, worker)
	var/obj/item/key/key = take_key(room)
	CHECK_NEEDED(key, "There is no key to [room.name]")
	key.forceMove(get_turf(guest))
	guest.put_in_hands(key)
	CHECK_SAME(room.tenant_name, guest.real_name, "The tenant of a room whose key was taken")
	CHECK_SAME(room.get_occupant_name(), guest.real_name, "The name on the map")
	var/list/tenant = room.get_tenant_data()
	CHECK_THAT(tenant && !tenant["patron"], "The room does not show its tenant")
	var/mob/living/simple_animal/enterprise_patron/intruder = invite()
	CHECK_THAT(!intruder.take_room(room), "A guest has moved in with the tenant")
	intruder.leave()
	guest.dropItemToGround(key, TRUE)
	worker.put_in_hands(key)
	CHECK_THAT(isnull(room.tenant_name), "The staff took the key and the room is still let")
	worker.dropItemToGround(key, TRUE)
	guest.put_in_hands(key)
	CHECK_SAME(room.tenant_name, guest.real_name, "The tenant who came back")
	check_away_rent(room, guest)
	check_eviction(room, guest, key)
	check_unpaid(room, guest)
	check_roadside(room, guest)

/datum/enterprise_check/tenants/proc/check_vacancy(datum/enterprise_room/room, mob/living/carbon/human/guest, mob/living/carbon/human/worker)
	var/turf/inside = get_turf(guest)
	var/turf/hallway = room.get_door_step()
	var/mob/living/simple_animal/enterprise_patron/walker = invite()
	for(var/mob/living/carbon/human/person as anything in list(guest, worker))
		guest.forceMove(hallway)
		worker.forceMove(hallway)
		person.forceMove(inside)
		CHECK_THAT(!walker.take_room(room), "A guest has taken a room with [person == worker ? "one of the staff" : "a visitor"] inside")
	guest.forceMove(hallway)
	worker.forceMove(hallway)
	var/obj/item/key/key = take_key(room)
	CHECK_NEEDED(key, "There is no key to [room.name] on sale")
	worker.put_in_hands(key)
	CHECK_THAT(isnull(room.tenant_name), "One of the staff became a tenant")
	CHECK_THAT(!walker.take_room(room), "A guest has taken a room while the staff keep its key")
	var/obj/structure/fake_machine/vendor/vendor = enterprise.get_key_desk()
	worker.dropItemToGround(key, TRUE)
	key.forceMove(vendor)
	enterprise.hang_key(room, vendor, key)
	CHECK_THAT(walker.take_room(room), "A guest has not taken an empty room with its key on sale")
	walker.leave()
	CHECK_THAT(enterprise.find_stock_key(room), "The key is not on sale after the guest left")
	guest.forceMove(inside)
	worker.forceMove(inside)

/datum/enterprise_check/tenants/proc/check_away_rent(datum/enterprise_room/room, mob/living/carbon/human/guest)
	room.set_level(ENTERPRISE_LEVEL_GOLD)
	set_bank(guest, 1000)
	enterprise.collect_rent()
	CHECK_SAME(get_bank(guest), 1000, "The account of a tenant who is here")
	stage.audience.present -= guest
	guest.last_client_interact = world.time - ENTERPRISE_TENANT_AWAY_TIME * 2
	enterprise.collect_rent()
	CHECK_SAME(get_bank(guest), 1000, "The account of a tenant who is away on the free first night")
	room.free_until = -1
	var/due = round(enterprise.get_rest_price(room) * ENTERPRISE_TENANT_AWAY_SHARE / 100)
	var/book = enterprise.book_balance
	var/players = enterprise.player_money
	enterprise.collect_rent()
	CHECK_SAME(get_bank(guest), 1000 - due, "The account of a tenant who is away")
	CHECK_SAME(enterprise.book_balance, book + due, "The book after the rent of a tenant who is away")
	CHECK_SAME(enterprise.player_money, players + due, "The money from townsfolk after the rent of a tenant who is away")
	CHECK_THAT(has_chronicle("rent"), "The rent is not in the chronicle")
	stage.audience.present += guest
	stage.audience.idle[guest] = ENTERPRISE_TENANT_AWAY_TIME - 1
	enterprise.collect_rent()
	CHECK_SAME(get_bank(guest), 1000 - due, "The account of a tenant who stepped away from the keyboard")
	stage.audience.idle[guest] = ENTERPRISE_TENANT_AWAY_TIME
	enterprise.collect_rent()
	CHECK_SAME(get_bank(guest), 1000 - due * 2, "The account of a tenant who has long been AFK")
	stage.audience.idle -= guest
	stage.audience.present -= guest

/datum/enterprise_check/tenants/proc/check_eviction(datum/enterprise_room/room, mob/living/carbon/human/guest, obj/item/key/key)
	var/turf/spot = stage.get_free_turf(room)
	var/obj/structure/closet/closet = room.get_interior(/obj/structure/closet)[1]
	var/list/blankets = list(new /obj/item/bedsheet/wool(spot), new /obj/item/bedsheet/pelt(closet))
	enterprise.mark_start_stock(room.turfs)
	var/obj/item/bedsheet/wool/left_behind = new(spot)
	var/obj/item/candle/hidden = new(closet)
	enterprise.check_tenants()
	CHECK_SAME(room.tenant_name, guest.real_name, "The tenant before the time is up")
	room.tenant_seen = world.time - enterprise.get_eviction_time() - 1 SECONDS
	guest.last_client_interact = room.tenant_seen
	stage.audience.present += guest
	enterprise.check_tenants()
	CHECK_SAME(room.tenant_name, guest.real_name, "The tenant who is here but has not slept in the room for long")
	stage.audience.present -= guest
	enterprise.check_tenants()
	CHECK_THAT(isnull(room.tenant_name), "A tenant who was away too long is still there")
	CHECK_THAT(QDELETED(key), "The evicted tenant keeps the key")
	CHECK_THAT(enterprise.find_stock_key(room), "There is no key on sale after the eviction")
	CHECK_THAT(enterprise.get_room(guest) != room, "The evicted tenant still sleeps in the room")
	for(var/obj/item/thing as anything in list(left_behind, hidden))
		CHECK_THAT(!QDELETED(thing) && isnull(thing.loc), "[thing] of the evicted tenant is not at the bank")
	CHECK_THAT(get_rune_insurance_record(guest.mind).has_vaulted_items(), "The bank knows nothing of the things of the evicted tenant")
	CHECK_SAME(guest.invisibility, INVISIBILITY_MAXIMUM, "The sight of an evicted tenant who is away")
	SEND_SIGNAL(guest, COMSIG_MOB_LOGIN)
	CHECK_SAME(guest.invisibility, 0, "The sight of an evicted tenant who came back")
	qdel(left_behind)
	qdel(hidden)
	for(var/obj/item/blanket as anything in blankets)
		CHECK_THAT(!QDELETED(blanket) && enterprise.get_room(blanket) == room, "The eviction carried out a blanket of the house")
	enterprise.check_rooms(room.get_members())
	CHECK_THAT(room.is_in_order(), "The eviction took the furniture as well: [room.describe_damage()]")

/datum/enterprise_check/tenants/proc/move_in(datum/enterprise_room/room, mob/living/carbon/human/guest)
	var/obj/item/key/key = take_key(room)
	CHECK_NEEDED(key, "There is no key to [room.name] after an eviction")
	guest.forceMove(stage.get_free_turf(room))
	guest.put_in_hands(key)
	CHECK_SAME(room.tenant_name, guest.real_name, "The tenant who moved in again")

/datum/enterprise_check/tenants/proc/is_locked(datum/enterprise_room/room)
	for(var/datum/weakref/door_ref as anything in room.doors)
		var/obj/structure/door/door = door_ref.resolve()
		if(door?.locked())
			return TRUE
	return FALSE

/datum/enterprise_check/tenants/proc/check_unpaid(datum/enterprise_room/room, mob/living/carbon/human/guest)
	var/fee = enterprise.get_empty_night_fee(room)
	enterprise.new_day()
	stage.audience.present |= guest
	guest.last_client_interact = world.time
	move_in(room, guest)
	room.free_until = -1
	set_bank(guest, 0)
	var/turf/spot = get_turf(guest)
	var/mob/living/carbon/human/friend = stage.hire(null, spot)
	for(var/night in 1 to ENTERPRISE_TENANT_SKIP_NIGHTS + 1)
		enterprise.collect_rent()
		enterprise.new_day()
		CHECK_SAME(room.tenant_name, guest.real_name, "The tenant without money after the night [night] in the room")
		CHECK_SAME(enterprise.get_debt(guest), fee * night, "The debt of a tenant without money after the night [night] in the room")
	CHECK_THAT(get_turf(guest) == spot && get_turf(friend) == spot, "A tenant without money or their friend was moved")
	check_unpaid_absence(room, guest, friend)

/datum/enterprise_check/tenants/proc/check_unpaid_absence(datum/enterprise_room/room, mob/living/carbon/human/guest, mob/living/carbon/human/friend)
	var/turf/spot = get_turf(friend)
	var/obj/structure/closet/closet = room.get_interior(/obj/structure/closet)[1]
	var/obj/item/candle/left_behind = new(spot)
	guest.forceMove(closet)
	room.set_doors_locked(TRUE)
	stage.audience.idle[guest] = ENTERPRISE_TENANT_AWAY_TIME - 1
	enterprise.collect_rent()
	CHECK_SAME(room.tenant_name, guest.real_name, "The tenant without money who stepped away from the keyboard")
	stage.audience.idle[guest] = ENTERPRISE_TENANT_AWAY_TIME
	enterprise.collect_rent()
	CHECK_THAT(isnull(room.tenant_name), "A tenant without money who has long been AFK is still there")
	CHECK_THAT(enterprise.find_stock_key(room), "There is no key on sale after an unpaid night")
	CHECK_THAT(isturf(guest.loc) && enterprise.get_room(guest) != room, "A tenant who has long been AFK was not taken out of the room")
	CHECK_SAME(guest.invisibility, INVISIBILITY_MAXIMUM, "The sight of an evicted tenant who has long been AFK")
	CHECK_THAT(get_turf(friend) == spot, "A friend who is in the game was moved")
	CHECK_THAT(!is_locked(room), "A friend who is in the game was locked in")
	CHECK_THAT(!QDELETED(left_behind) && isnull(left_behind.loc), "The things from the unpaid room are not at the bank")
	qdel(left_behind)
	stage.audience.idle -= guest
	SEND_SIGNAL(guest, COMSIG_MOB_CLICKON, spot, list())
	CHECK_SAME(guest.invisibility, 0, "The sight of an evicted tenant who is back at the keyboard")
	friend.forceMove(room.get_door_step())

/datum/enterprise_check/tenants/proc/check_roadside(datum/enterprise_room/room, mob/living/carbon/human/guest)
	var/turf/spot = stage.get_free_turf(room)
	var/list/mapped = GLOB.enterprise_carriages
	GLOB.enterprise_carriages = list()
	var/obj/structure/train/carriage/not_train/carriage = new(locate(spot.x, spot.y + ENTERPRISE_CARRIAGE_STEPS, spot.z))
	check_hiding(guest, carriage, spot)
	qdel(carriage)
	GLOB.enterprise_carriages = mapped

/datum/enterprise_check/tenants/proc/check_hiding(mob/living/carbon/human/guest, obj/structure/train/carriage/not_train/carriage, turf/spot)
	stage.audience.present -= guest
	CHECK_THAT(enterprise.drive_off(guest), "The evicted tenant was not taken to the carriage")
	CHECK_SAME(get_turf(guest), spot, "The place by the carriage")
	CHECK_SAME(guest.invisibility, INVISIBILITY_MAXIMUM, "The sight of an evicted tenant who is out of the game")
	var/datum/status_effect/enterprise_absent/absence = guest.has_status_effect(/datum/status_effect/enterprise_absent)
	CHECK_NEEDED(absence, "Nobody looks after an evicted tenant")
	absence.on_sign_of_life(guest)
	CHECK_SAME(guest.invisibility, INVISIBILITY_MAXIMUM, "The sight of a body that speaks without its player")
	stage.audience.present += guest
	SEND_SIGNAL(guest, COMSIG_MOB_LOGIN)
	stage.audience.idle[guest] = ENTERPRISE_TENANT_AWAY_TIME - 1
	absence.look()
	CHECK_SAME(guest.invisibility, 0, "The sight of an evicted tenant who came back")
	stage.audience.idle[guest] = ENTERPRISE_TENANT_AWAY_TIME
	absence.look()
	CHECK_SAME(guest.invisibility, INVISIBILITY_MAXIMUM, "The sight of an evicted tenant who has long been AFK by the carriage")
	stage.audience.idle -= guest
	SEND_SIGNAL(guest, COMSIG_MOB_CLICKON, spot, list())
	CHECK_SAME(guest.invisibility, 0, "The sight of an evicted tenant who acts again")
	stage.audience.present -= guest
	SEND_SIGNAL(guest, COMSIG_MOB_LOGOUT)
	CHECK_SAME(guest.invisibility, 0, "The sight of an evicted tenant who has just left the game")
	absence.look()
	CHECK_SAME(guest.invisibility, INVISIBILITY_MAXIMUM, "The sight of an evicted tenant who left the game by the carriage")
	SEND_SIGNAL(guest, COMSIG_MOB_LOGIN)
	CHECK_SAME(guest.invisibility, 0, "The sight of an evicted tenant who came back again")
	carriage.forceMove(locate(spot.x > world.maxx / 2 ? 1 : world.maxx, spot.y, spot.z))
	absence.look()
	CHECK_THAT(QDELETED(absence), "An evicted tenant who went away is still looked after")
	CHECK_SAME(guest.invisibility, 0, "The sight of an evicted tenant who went away")

/datum/enterprise_check/nights
	owner_level = 2
	name = "Empty nights, debts and missing tenants"
	name_ru = "Пустые ночи, долги и пропавшие жильцы"
	needs_purposes = list(ENTERPRISE_PURPOSE_GUEST_ROOM)
	var/datum/enterprise_room/room
	var/mob/living/carbon/human/guest
	var/turf/street
	var/price = 0
	var/fee = 0

/datum/enterprise_check/nights/Destroy()
	room = null
	guest = null
	street = null
	return ..()

/datum/enterprise_check/nights/conduct()
	var/usual = GLOB.tod
	room = get_room(ENTERPRISE_PURPOSE_GUEST_ROOM)
	room.set_level(ENTERPRISE_LEVEL_GOLD)
	price = enterprise.get_rest_price(room)
	fee = enterprise.get_empty_night_fee(room)
	street = room.get_door_step()
	guest = stage.hire(null, street)
	CHECK_SAME(fee, price * ENTERPRISE_TENANT_SKIP_SHARE / 100, "The debt for an empty night")
	check_debt()
	check_missing()
	check_best_house()
	check_new_key()
	check_away()
	check_notes()
	GLOB.tod = usual

/datum/enterprise_check/nights/proc/move_in(part = "day")
	var/obj/item/key/key = enterprise.make_room_key(room, street)
	GLOB.tod = part
	room.let_to(guest, key)
	return key

/datum/enterprise_check/nights/proc/sleep_in()
	guest.forceMove(stage.get_free_turf(room))
	enterprise.handle_rest(guest)
	guest.forceMove(street)

/datum/enterprise_check/nights/proc/is_clean()
	return !enterprise.get_debt(guest) && !room.nights_missed

/datum/enterprise_check/nights/proc/has_read_note()
	return !enterprise.eviction_notes[WEAKREF(guest)]

/datum/enterprise_check/nights/proc/check_debt()
	set_bank(guest, 1000)
	move_in()
	enterprise.new_day()
	CHECK_THAT(is_clean(), "The free first night counts as an empty one")
	enterprise.new_day()
	CHECK_SAME(enterprise.get_debt(guest), fee, "The debt after an empty night")
	CHECK_SAME(room.nights_missed, 1, "The empty nights after the first one")
	CHECK_SAME(get_bank(guest), 1000, "The account after an empty night")
	var/list/tenant = room.get_tenant_data()
	CHECK_THAT(tenant["debt"] == fee && tenant["missed"] == 1, "The window of the room does not show the debt: [json_encode(tenant)]")
	var/book = enterprise.book_balance
	sleep_in()
	CHECK_SAME(get_bank(guest), 1000 - price - fee, "The account after a night in the room")
	CHECK_SAME(enterprise.book_balance, book + price + fee, "The book after a night in the room")
	CHECK_THAT(is_clean(), "The debt is still there after a night in the room")
	enterprise.new_day()
	CHECK_THAT(is_clean(), "A night in the room counts as an empty one")
	enterprise.new_day()
	var/bank = get_bank(guest)
	guest.forceMove(stage.get_free_turf(room))
	enterprise.handle_night(guest)
	guest.forceMove(street)
	CHECK_SAME(get_bank(guest), bank - fee, "The account of a tenant who slept in the room without being tired")
	CHECK_THAT(is_clean(), "The debt is still there after the sleep of a tenant who was not tired")
	enterprise.new_day()

/datum/enterprise_check/nights/proc/check_missing()
	set_bank(guest, 1000)
	guest.forceMove(stage.get_free_turf(room))
	enterprise.new_day()
	CHECK_SAME(enterprise.get_debt(guest), fee, "The debt of a tenant who sat in the room all night")
	CHECK_SAME(room.nights_missed, 0, "The empty nights of a tenant who sat in the room all night")
	guest.forceMove(street)
	for(var/night in 1 to ENTERPRISE_TENANT_SKIP_NIGHTS - 1)
		enterprise.new_day()
		CHECK_SAME(room.tenant_name, guest.real_name, "The tenant after the empty night [night]")
	enterprise.new_day()
	CHECK_THAT(isnull(room.tenant_name), "A tenant who has gone missing keeps the room")
	CHECK_SAME(get_bank(guest), 1000 - fee * (ENTERPRISE_TENANT_SKIP_NIGHTS + 1), "The account of a tenant who has gone missing")
	CHECK_THAT(is_clean(), "The debt is still there though the account covered it")
	var/obj/item/key/key = move_in("night")
	enterprise.new_day()
	CHECK_THAT(is_clean(), "The night of moving in counts as an empty one")
	enterprise.evict(room)
	CHECK_THAT(QDELETED(key), "The key of an evicted tenant still opens the door")

/datum/enterprise_check/nights/proc/check_best_house()
	enterprise.set_owner_level(length(enterprise.prestige_thresholds))
	move_in()
	for(var/night in 0 to ENTERPRISE_TENANT_SKIP_NIGHTS)
		enterprise.new_day()
	CHECK_SAME(room.tenant_name, guest.real_name, "The tenant of the best innkeeper after many empty nights")
	CHECK_SAME(enterprise.get_debt(guest), fee * ENTERPRISE_TENANT_SKIP_NIGHTS, "The debt after many empty nights")
	enterprise.set_owner_level(owner_level)

/datum/enterprise_check/nights/proc/check_new_key()
	var/debt = enterprise.get_debt(guest)
	set_bank(guest, 0)
	enterprise.evict(room)
	CHECK_SAME(enterprise.get_debt(guest), debt, "The debt of a tenant with an empty account")
	var/obj/structure/fake_machine/vendor/vendor = enterprise.get_key_desk()
	CHECK_NEEDED(vendor && enterprise.find_stock_key(room)?.loc == vendor, "There is no machine with the key to [room.name]")
	guest.forceMove(stage.get_spot_by(vendor))
	vendor.budget = 1000
	var/asked = stage.audience.asked
	CHECK_THAT(!enterprise.use_key_desk(guest, room, vendor, "rent") && stage.audience.asked == asked, "A key was sold to a guest who owes more than they have")
	set_bank(guest, debt + 7)
	CHECK_THAT(enterprise.use_key_desk(guest, room, vendor, "rent"), "A key was not sold to a guest who can pay the debt")
	CHECK_SAME(get_bank(guest), 7, "The account after the old debt was paid")
	CHECK_THAT(is_clean(), "The debt is still there after a new key was bought")
	guest.forceMove(street)

/datum/enterprise_check/nights/proc/check_away()
	var/half = round(price * ENTERPRISE_TENANT_AWAY_SHARE / 100)
	set_bank(guest, 1000)
	room.free_until = -1
	stage.audience.present -= guest
	guest.last_client_interact = world.time - ENTERPRISE_TENANT_AWAY_TIME * 2
	enterprise.collect_rent()
	enterprise.new_day()
	CHECK_SAME(get_bank(guest), 1000 - half, "The account of a tenant who is away")
	CHECK_THAT(is_clean(), "A tenant who paid for being away owes for the same night")
	var/mob/living/carbon/human/shape = stage.hire(null, street)
	guest.forceMove(shape)
	CHECK_THAT(!enterprise.get_time_away(guest), "A tenant who has taken another shape counts as away")
	guest.forceMove(street)
	enterprise.collect_rent()
	stage.audience.present += guest
	sleep_in()
	CHECK_SAME(get_bank(guest), 1000 - half - price, "The account of a tenant who came back for the night")

/datum/enterprise_check/nights/proc/check_notes()
	stage.audience.present -= guest
	guest.last_client_interact = world.time
	enterprise.evict(room)
	CHECK_THAT(!has_read_note() && !enterprise.read_eviction_note(guest), "A tenant who is out of the game got no note about the eviction")
	stage.audience.present += guest
	SEND_SIGNAL(guest, COMSIG_MOB_LOGIN)
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(has_read_note))), "A tenant who came back was not told about the eviction")
	check_letter(list("visitor" = TRUE, "stays" = TRUE))
	for(var/yes in list(FALSE, TRUE))
		check_letter(list("visitor" = TRUE, "carted" = yes))
		for(var/banked in 0 to 1)
			for(var/left in 0 to 1)
				check_letter(list("unpaid" = yes, "banked" = banked, "left" = left))

/datum/enterprise_check/nights/proc/check_letter(list/letter)
	letter["room"] = "the attic"
	check_texts(enterprise.describe_eviction(letter, FALSE), enterprise.describe_eviction(letter, TRUE), "The note about an eviction")

/datum/enterprise_check/lodgers
	name = "Guests who stay for the night"
	name_ru = "Гости, снявшие комнату"
	needs = list("guest_kinds")
	needs_purposes = list(ENTERPRISE_PURPOSE_GUEST_ROOM)

/datum/enterprise_check/lodgers/conduct()
	var/list/lodging = enterprise.get_lodging_data()
	CHECK_THAT(lodging["rooms"] > 1 && lodging["cap"] == round(lodging["rooms"] / 2), "The guests may take [lodging["cap"]] rooms of [lodging["rooms"]]")
	var/list/mob/living/simple_animal/enterprise_patron/guests = list()
	for(var/index in 1 to lodging["cap"])
		var/mob/living/simple_animal/enterprise_patron/guest = invite(goals = list(ENTERPRISE_PATRON_GOAL_ROOM))
		CHECK_THAT(settle(guest), "The lodger [index] has not settled in")
		CHECK_THAT(guest.lodging && istype(guest.buckled, /obj/structure/bed), "The lodger [index] has no bed")
		CHECK_THAT(guest.room_key?.loc == guest, "The lodger [index] took no key")
		for(var/datum/weakref/door_ref as anything in guest.lodging?.doors)
			var/obj/structure/door/door = door_ref.resolve()
			CHECK_THAT(door?.locked(), "The door of the lodger [index] is not locked")
			CHECK_THAT(guest.has_key_for(door), "The key of the lodger [index] does not fit")
		guests += guest
	var/mob/living/simple_animal/enterprise_patron/late = invite(goals = list(ENTERPRISE_PATRON_GOAL_ROOM))
	CHECK_THAT(!settle(late) && !late.lodging, "The guests have taken more than half of the rooms")
	late.leave()
	lodging = enterprise.get_lodging_data()
	CHECK_SAME(lodging["taken"], lodging["cap"], "The rooms taken by guests")
	var/due = 0
	for(var/mob/living/simple_animal/enterprise_patron/guest as anything in guests)
		due += enterprise.get_patron_rent(guest.lodging)
	var/book = enterprise.book_balance
	CHECK_THAT(due > 0, "The lodgers owe nothing")
	enterprise.collect_rent()
	CHECK_SAME(enterprise.book_balance, book + due, "The book after the evening rent")
	CHECK_SAME(enterprise.player_money, 0, "The money from townsfolk after the evening rent of guests")
	var/mob/living/simple_animal/enterprise_patron/first = guests[1]
	var/datum/enterprise_room/room = first.lodging
	var/obj/item/key/key = first.room_key
	first.leaves_at = world.time
	enterprise.check_patrons()
	CHECK_THAT(first.leaving, "A lodger whose time is up does not leave")
	first.leave()
	CHECK_THAT(!room.get_patron(), "The room still belongs to a lodger who left")
	var/returned = FALSE
	for(var/obj/structure/fake_machine/vendor/vendor as anything in enterprise.get_key_vendors())
		if(!QDELETED(key) && key.loc == vendor && (key in vendor.held_items))
			returned = TRUE
	CHECK_THAT(returned, "The key has not come back to the vendor")

/datum/enterprise_check/rest
	name = "Sleep of guests and staff"
	name_ru = "Сон гостей и персонала"
	needs_purposes = list(ENTERPRISE_PURPOSE_GUEST_ROOM)

/datum/enterprise_check/rest/proc/rest(mob/living/carbon/human/sleeper)
	sleeper.SetSleeping(30 SECONDS)
	sleeper.apply_status_effect(/datum/status_effect/debuff/sleepytime)
	sleeper.remove_status_effect(/datum/status_effect/debuff/sleepytime)
	sleeper.SetSleeping(0)

/datum/enterprise_check/rest/proc/take_buff(mob/living/carbon/human/sleeper)
	. = sleeper.has_status_effect(/datum/status_effect/buff/enterprise_rest)?.type
	sleeper.remove_status_effect(/datum/status_effect/buff/enterprise_rest)

/datum/enterprise_check/rest/conduct()
	var/datum/enterprise_room/room = get_room(ENTERPRISE_PURPOSE_GUEST_ROOM)
	var/mob/living/carbon/human/guest = stage.hire(null, stage.get_free_turf(room))
	for(var/level in ENTERPRISE_LEVEL_BARE to ENTERPRISE_MAX_LEVEL)
		enterprise.new_day()
		room.set_level(level)
		set_bank(guest, 1000)
		var/price = enterprise.get_rest_price(room)
		var/book = enterprise.book_balance
		var/players = enterprise.player_money
		rest(guest)
		CHECK_SAME(get_bank(guest), 1000 - price, "The account after a night on the level [level]")
		CHECK_SAME(enterprise.book_balance, book + price, "The book after a night on the level [level]")
		CHECK_SAME(enterprise.player_money, players + price, "The money from townsfolk after a night on the level [level]")
		CHECK_SAME(take_buff(guest), enterprise.get_level_value(enterprise.rest_buffs, level), "The buff after a night on the level [level]")
		rest(guest)
		CHECK_SAME(get_bank(guest), 1000 - price, "The account after a second nap on the level [level]")
		if(level)
			CHECK_THAT(isnull(take_buff(guest)), "A second nap on the level [level] gives the buff again")
	enterprise.new_day()
	set_bank(guest, 0)
	rest(guest)
	CHECK_THAT(isnull(take_buff(guest)), "A guest without money rested like one who paid")
	CHECK_THAT(enterprise.get_room(guest) == room, "A guest without money was put out of a room they do not rent")
	room.let_to(guest, enterprise.make_room_key(room, get_turf(guest)))
	CHECK_SAME(room.tenant_name, guest.real_name, "The tenant who is about to sleep without money")
	rest(guest)
	CHECK_SAME(take_buff(guest), enterprise.get_level_value(enterprise.rest_buffs, room.level), "The buff of a tenant without money after the free first night")
	CHECK_SAME(room.tenant_name, guest.real_name, "The tenant without money after the free first night")
	enterprise.new_day()
	check_poor_sleep(room, guest)
	enterprise.new_day()
	set_bank(guest, 1000)
	var/obj/structure/bed/bed = room.get_interior(/obj/structure/bed)[1]
	qdel(bed)
	rest(guest)
	CHECK_THAT(isnull(take_buff(guest)), "A room without a bed gives the buff")
	enterprise.evict(room)
	check_staff()

/datum/enterprise_check/rest/proc/check_poor_sleep(datum/enterprise_room/room, mob/living/carbon/human/guest)
	var/fee = enterprise.get_empty_night_fee(room)
	for(var/nap in 1 to 2)
		rest(guest)
		CHECK_THAT(isnull(take_buff(guest)), "A tenant without money rested like one who paid")
		CHECK_THAT(room.is_tenant(guest) && enterprise.get_room(guest) == room, "A tenant who slept without money was put out")
		CHECK_SAME(enterprise.get_debt(guest), fee, "The debt after the nap [nap] without money")
	set_bank(guest, 1000)
	rest(guest)
	CHECK_SAME(get_bank(guest), 1000 - enterprise.get_rest_price(room), "The account of a tenant who found the money the same night")
	CHECK_THAT(!enterprise.get_debt(guest), "The debt is still there after the night was paid for")
	take_buff(guest)

/datum/enterprise_check/rest/proc/check_staff()
	var/datum/enterprise_room/quarters = get_room(ENTERPRISE_PURPOSE_STAFF_QUARTERS)
	CHECK_NEEDED(quarters, "There are no staff quarters")
	quarters.set_level(ENTERPRISE_LEVEL_SILVER)
	enterprise.new_day()
	enterprise.earned_today = 500
	var/mob/living/carbon/human/worker = stage.hire(stage.get_staff_job(), stage.get_free_turf(quarters))
	rest(worker)
	CHECK_SAME(get_bank(worker), 0, "The account of a worker who only slept")
	CHECK_SAME(take_buff(worker), enterprise.get_level_value(enterprise.rest_buffs, ENTERPRISE_LEVEL_SILVER), "The buff of a worker")
	var/mob/living/carbon/human/stranger = stage.hire(null, stage.get_free_turf(quarters))
	rest(stranger)
	CHECK_THAT(isnull(take_buff(stranger)) && !get_bank(stranger), "A stranger rested as one of the staff")

/datum/enterprise_check/meals
	name = "Meals at the table"
	name_ru = "Еда за столом"
	needs_purposes = list(ENTERPRISE_PURPOSE_KITCHEN, ENTERPRISE_PURPOSE_SERVICE_HALL)

/datum/enterprise_check/meals/proc/eat(mob/living/carbon/human/eater, bites = 1)
	enterprise.get_menu_items()
	var/dish_type
	for(var/menu_type in enterprise.menu_types)
		if(ispath(menu_type, /obj/item/reagent_containers/food/snacks))
			dish_type = menu_type
			break
	var/obj/item/reagent_containers/food/snacks/dish = new dish_type(get_turf(eater))
	dish.bitecount = bites
	dish.on_consume(eater)
	if(!QDELETED(dish))
		qdel(dish)

/datum/enterprise_check/meals/proc/take_mood(mob/living/carbon/human/eater)
	for(var/datum/stress_event/enterprise_meal/mood in eater.stressors)
		. = mood.type
		eater.remove_stress(mood.type)

/datum/enterprise_check/meals/proc/take_buff(mob/living/carbon/human/eater)
	. = eater.has_status_effect(/datum/status_effect/buff/enterprise_kitchen)?.type
	eater.remove_status_effect(/datum/status_effect/buff/enterprise_kitchen)

/datum/enterprise_check/meals/conduct()
	var/datum/enterprise_room/hall = get_room(ENTERPRISE_PURPOSE_SERVICE_HALL)
	var/datum/enterprise_room/kitchen = get_room(ENTERPRISE_PURPOSE_KITCHEN)
	CHECK_NEEDED(hall && kitchen, "There is no hall or no kitchen")
	var/datum/enterprise_seating/seating = enterprise.find_seating(FALSE, list())
	CHECK_NEEDED(seating, "There is no free table")
	var/obj/structure/chair/seat = seating.get_free_chair(list())
	var/mob/living/carbon/human/eater = stage.hire(null, seat)
	eat(eater)
	CHECK_THAT(isnull(take_mood(eater)) && isnull(take_buff(eater)), "A meal on foot counts as a meal at the table")
	CHECK_NEEDED(seat.buckle_mob(eater, TRUE), "Nobody can sit on [seat]")
	for(var/level in ENTERPRISE_LEVEL_BARE to ENTERPRISE_MAX_LEVEL)
		hall.set_level(ENTERPRISE_LEVEL_BARE)
		kitchen.set_level(level)
		seat = eater.buckled || seating.get_free_chair(list())
		if(!eater.buckled)
			seat.buckle_mob(eater, TRUE)
		eat(eater)
		CHECK_SAME(take_buff(eater), enterprise.get_level_value(enterprise.kitchen_buffs, level), "The buff of a kitchen of the level [level]")
		CHECK_THAT(isnull(take_mood(eater)), "A bare hall lifts the mood")
	for(var/level in ENTERPRISE_LEVEL_WOOD to ENTERPRISE_MAX_LEVEL)
		eater.buckled?.unbuckle_mob(eater, TRUE)
		hall.set_level(level)
		seat = seating.get_free_chair(list())
		eater.forceMove(get_turf(seat))
		seat.buckle_mob(eater, TRUE)
		eat(eater, 2)
		CHECK_THAT(isnull(take_mood(eater)), "The second bite lifts the mood again")
		eat(eater)
		CHECK_SAME(take_mood(eater), enterprise.get_level_value(enterprise.meal_moods, level), "The mood after a meal in a hall of the level [level]")
		take_buff(eater)
	eater.buckled?.unbuckle_mob(eater, TRUE)
	check_taken_table(eater)

/datum/enterprise_check/meals/proc/check_taken_table(mob/living/carbon/human/eater)
	var/mob/living/simple_animal/enterprise_patron/guest = invite(goals = list(ENTERPRISE_PATRON_GOAL_TABLE))
	var/datum/enterprise_seating/seating
	for(var/datum/enterprise_room/room as anything in enterprise.rooms)
		if(!room.template?.seats_patrons)
			continue
		for(var/datum/enterprise_seating/candidate as anything in room.seatings)
			if(length(candidate.chairs) >= 2 && !candidate.is_bar() && candidate.welcomes(FALSE) && candidate.is_free())
				seating = candidate
	CHECK_NEEDED(seating, "There is no table for two")
	eater.forceMove(stage.get_free_turf(seating.room))
	guest.take_seat(seating)
	CHECK_NEEDED(settle(guest), "The guest has not sat down")
	var/obj/structure/chair/seat = seating.get_free_chair(list(guest.buckled))
	CHECK_NEEDED(seat, "There is no second chair at the table")
	eater.forceMove(get_turf(seat))
	seat.buckle_mob(eater, TRUE)
	eat(eater)
	CHECK_THAT(guest.leaving && guest.guest_mood == ENTERPRISE_MOOD_AGGRESSIVE, "The guest does not mind a stranger eating at the same table")
	CHECK_THAT(has_chronicle("guest_offended"), "The offence is not in the chronicle")
	eater.buckled?.unbuckle_mob(eater, TRUE)
