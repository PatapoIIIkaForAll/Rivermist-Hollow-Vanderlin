/datum/enterprise_check/windows
	name = "Windows: what they show and how they take nonsense"
	name_ru = "Окна: что показывают и как терпят чепуху"
	place = CHECK_ON_POLYGON | CHECK_ON_PREMISES
	var/list/book_actions = list(
		"shift_start",
		"shift_stop",
		"shift_join",
		"shift_quit",
		"open_floor",
		"close_floor",
		"pick_room",
		"open_room",
		"repair_room",
		"menu_markup",
		"set_open",
		"set_zone",
		"withdraw",
		"deposit",
		"offer_job",
		"dismiss",
		"recall",
		"partner",
		"wage",
		"hand_take",
		"hand_start",
		"hand_stop",
		"hand_dismiss",
		"hand_create",
		"hand_place",
		"cook_add",
		"cook_clear",
		"commission_give",
		"commission_take",
		"commission_ask",
		"commission_cancel",
		"survey_again",
		"call_guest",
		"menu_set",
		"menu_ready",
		"menu_clear",
		"refresh",
		"nonsense",
	)
	var/list/room_actions = list(
		"repair",
		"upgrade",
		"prestige_grade",
		"nonsense",
	)
	var/list/post_actions = list(
		"buy",
		"store_keg",
		"take_keg",
		"fill_keg",
		"nonsense",
	)

/datum/enterprise_check/windows/conduct()
	var/mob/living/carbon/human/owner = stage.hire_owner()
	var/mob/living/carbon/human/stranger = stage.hire(null, owner)
	stage.audience.answer = FALSE
	for(var/mob/living/carbon/human/viewer as anything in list(owner, stranger))
		check_book(viewer)
		for(var/datum/enterprise_room/room as anything in enterprise.rooms)
			check_room_window(room, viewer)
	var/before = describe_state()
	for(var/action in book_actions)
		press_nonsense(enterprise, stranger, action)
	for(var/datum/enterprise_room/room as anything in enterprise.rooms)
		for(var/action in room_actions)
			press_nonsense(room, stranger, action)
		if(room.stock?.post)
			for(var/action in post_actions)
				press_nonsense(room.stock.post, stranger, action)
	CHECK_SAME(describe_state(), before, "The house after a stranger pressed everything")
	if(place_is_live())
		return
	enterprise.book_balance = 0
	set_bank(owner, 0)
	for(var/action in book_actions)
		press_nonsense(enterprise, owner, action)
	for(var/datum/enterprise_room/room as anything in enterprise.rooms)
		for(var/action in room_actions)
			press_nonsense(room, owner, action)
	CHECK_SAME(enterprise.book_balance, 0, "The book after the owner pressed everything without money")
	var/list/shifts = enterprise.get_shifts()
	for(var/id in shifts)
		var/datum/enterprise_shift/shift = shifts[id]
		if(shift.active)
			shift.close()

/datum/enterprise_check/windows/proc/place_is_live()
	return istype(stage, /datum/enterprise_stage/premises)

/datum/enterprise_check/windows/proc/describe_state()
	return json_encode(list(
		enterprise.book_balance,
		enterprise.guest_calls_left,
		enterprise.menu,
		enterprise.owner_level,
		enterprise.get_rooms_data(),
		length(enterprise.patrons),
	))

/datum/enterprise_check/windows/proc/check_book(mob/living/carbon/human/viewer)
	var/list/shown = read_window(enterprise, viewer)
	for(var/key in list("pages", "can_manage", "is_staff", "house", "shifts", "book_balance", "guests", "menu", "annex", "chronicle"))
		CHECK_THAT(!isnull(shown[key]), "The book does not send [key]")
	CHECK_SAME(!!shown["can_manage"], enterprise.is_manager(viewer), "The right to manage in the book")
	CHECK_SAME(length(shown["shifts"]), length(enterprise.shift_types), "The shifts in the book")
	CHECK_SAME(length(shown["guests"]["present"]), length(enterprise.patrons), "The guests in the book")
	var/list/still = json_decode(json_encode(enterprise.ui_static_data(viewer)))
	CHECK_SAME(length(still["rooms"]), length(enterprise.rooms), "The rooms in the book")
	CHECK_THAT(length(still["floors"]) && length(still["menu_items"]), "The book knows no floors or no menu")

/datum/enterprise_check/windows/proc/check_room_window(datum/enterprise_room/room, mob/living/carbon/human/viewer)
	var/datum/enterprise_room/head = room.get_leader()
	var/list/shown = read_window(head, viewer)
	CHECK_THAT(shown["tiles"] > 0 && length(shown["floors"]), "The window of [head.name] shows no size")
	CHECK_SAME(shown["level"], head.level, "The level in the window of [head.name]")
	if(head.template)
		CHECK_THAT(length(shown["effect"]), "The window of [head.name] shows no effect")
	CHECK_THAT(length(head.get_title(FALSE)) && length(head.get_title(TRUE)), "The room [head.name] has no title")
	if(head.stock?.post)
		var/list/goods = read_window(head.stock.post, viewer)
		CHECK_THAT(goods["cap"] > 0, "The window of the post shows no limit")
		CHECK_SAME(!!goods["kegs"], !!head.stock.kegs, "The kegs in the window of the post")

/datum/enterprise_check/windows/proc/press_nonsense(datum/target, mob/living/carbon/human/user, action)
	var/static/list/oddities = list(
		null,
		0,
		-1,
		1.5,
		1000000,
		"nonsense",
		"/obj/item/coin",
		"<b>x</b>",
		list(1, 2, 3),
	)
	var/static/list/names = list(
		"amount",
		"department",
		"count",
		"floor",
		"id",
		"listed",
		"open",
		"partner",
		"place",
		"ref",
		"reward",
		"seen",
		"value",
		"wage",
		"zone",
		"page",
		"room",
		"shift",
		"tip",
		"z",
	)
	for(var/oddity in oddities + get_broken_number())
		var/list/params = list()
		for(var/name in names)
			params[name] = oddity
		use(target, user, action, params)
	use(target, user, action)
	CHECK_THAT(!QDELETED(target), "Pressing [action] has deleted [target.type]")

/datum/enterprise_check/debug_page
	name = "Buttons of the debug page"
	name_ru = "Кнопки страницы отладки"

/datum/enterprise_check/debug_page/conduct()
	var/mob/living/carbon/human/owner = stage.hire_owner()
#ifdef TAVERN_TEST
	var/list/shown = read_window(enterprise, owner)
	CHECK_THAT(("debug" in shown["pages"]) && shown["debug"], "The book has no debug page in a test build")
	var/static/list/fields = list(
		"book" = "book_balance",
		"earned_round" = "earned_round",
		"earned_today" = "earned_today",
		"owner_level" = "owner_level",
		"players" = "player_money",
		"debt" = "takeover_debt",
	)
	for(var/field in fields)
		use(enterprise, owner, "debug_set", list("field" = field, "value" = 3))
		CHECK_SAME(enterprise.vars[fields[field]], 3, "The field [field] set on the debug page")
	use(enterprise, owner, "debug_set", list("field" = "bank", "value" = 77))
	CHECK_SAME(get_bank(owner), 77, "The account set on the debug page")
	use(enterprise, owner, "debug_room_level", list("level" = ENTERPRISE_LEVEL_SILVER))
	for(var/datum/enterprise_room/room as anything in enterprise.rooms)
		CHECK_SAME(room.level, ENTERPRISE_LEVEL_SILVER, "The level of [room.name] set on the debug page")
	var/kinds = length(typesof(/mob/living/simple_animal/enterprise_patron))
	for(var/kind in 1 to kinds)
		CHECK_THAT(use(enterprise, owner, "debug_patron", list("kind" = kind)), "The guest [kind] cannot be called from the debug page")
	CHECK_SAME(length(enterprise.patrons), kinds, "The guests called from the debug page")
	for(var/kind in list(0, -1, 1.5, "1", null, 1000))
		CHECK_THAT(!use(enterprise, owner, "debug_patron", list("kind" = kind)), "The debug page called the guest [kind]")
	CHECK_THAT(use(enterprise, owner, "debug_mood", list("amount" = 1)), "The moods cannot be changed from the debug page")
	for(var/kind in list("drunk", "rowdy", "thief"))
		CHECK_THAT(use(enterprise, owner, "debug_trouble", list("kind" = kind)), "The trouble [kind] cannot be made from the debug page")
	CHECK_THAT(!use(enterprise, owner, "debug_trouble", list("kind" = "nonsense")), "The debug page makes trouble of an unknown kind")
	CHECK_THAT(use(enterprise, owner, "debug_trouble", list("kind" = "brawl")) && enterprise.brawl, "The brawl cannot be started from the debug page")
	use(enterprise, owner, "debug_clear_patrons")
	CHECK_SAME(length(enterprise.patrons), 0, "The guests after the debug page sent them away")
	CHECK_THAT(isnull(enterprise.brawl), "The brawl goes on without guests")
	for(var/action in list("debug_new_day", "debug_evening", "debug_night", "debug_orders", "debug_tired", "debug_grant", "debug_shift_rest", "debug_sell"))
		use(enterprise, owner, action)
#else
	CHECK_THAT(!("debug" in read_window(enterprise, owner)["pages"]), "The debug page is in a build for players")
#endif
