/datum/enterprise_check/unlocks
	name = "What opens with the owner level"
	name_ru = "Что открывается с уровнем владельца"
	house_types = list(/datum/enterprise/tavern)
	place = CHECK_ON_POLYGON | CHECK_ON_PREMISES
	var/list/words = list(
		ENTERPRISE_FEATURE_KITCHEN = list("kitchen", "cook", "dish", "кухн", "повар", "блюд"),
		ENTERPRISE_FEATURE_COMMISSIONS = list("commission", "поручени"),
		ENTERPRISE_FEATURE_GRADES = list("upgrad", "улучш"),
		ENTERPRISE_FEATURE_STORES = list("storeroom", "cellar", "склад", "погреб"),
		ENTERPRISE_FEATURE_MOOD = list("mood", "review", "настроени", "отзыв"),
		ENTERPRISE_FEATURE_TROUBLE = list("bouncer", "rowdy", "brawl", "вышибал", "буйн", "буян", "потасов"),
		ENTERPRISE_FEATURE_GOLD = list("splendid", "splendour", "великолеп"),
	)

/datum/enterprise_check/unlocks/conduct()
	var/mob/living/carbon/human/owner = stage.hire_owner()
	for(var/level in list(0, 1, 2, 3, 4, 2, 0, 4))
		enterprise.set_owner_level(level)
		CHECK_SAME(enterprise.owner_level, level, "The owner level")
		check_level(level, owner)
		CHECK_TICK
		check_book(level)
		CHECK_TICK

/datum/enterprise_check/unlocks/proc/list_ids(list/rows, key = "id")
	. = list()
	for(var/list/row as anything in rows)
		. += row[key]

/datum/enterprise_check/unlocks/proc/check_level(level, mob/living/carbon/human/owner)
	var/what = "The owner of the level [level]"
	var/kitchen = level >= 1
	var/stores = level >= 2
	var/mood = level >= 2
	var/trouble = level >= 3
	var/gold = level >= 4
	var/list/still = json_decode(json_encode(enterprise.ui_static_data(owner)))
	var/list/shown = read_window(enterprise, owner)
	CHECK_SAME(("commissions" in shown["pages"]), kitchen, "[what] sees the page of commissions")
	CHECK_SAME(!isnull(shown["commissions"]), kitchen, "[what] gets the commissions")
	CHECK_SAME(("kitchen" in shown["menu"]["departments"]), kitchen, "[what] sees the kitchen menu")
	CHECK_THAT(("bar" in shown["menu"]["departments"]), "[what] does not see the bar menu")
	CHECK_SAME(!isnull(shown["menu"]["markups"]), mood, "[what] may set markups")
	CHECK_SAME(("cook" in list_ids(shown["shifts"])), kitchen, "[what] sees the cook shift")
	CHECK_SAME(("cook" in list_ids(still["shift_rules"])), kitchen, "[what] sees the rules of the cook shift")
	CHECK_SAME(("cook" in list_ids(still["hand_rules"])), kitchen, "[what] may write in a cook")
	CHECK_SAME(("bouncer" in list_ids(still["hand_rules"])), trouble, "[what] may write in a bouncer")
	var/list/roles = list_ids(shown["hands"], "role")
	CHECK_SAME(("cook" in roles), kitchen, "[what] sees a cook looking for work")
	CHECK_SAME(("bouncer" in roles), trouble, "[what] sees a bouncer looking for work")
	CHECK_THAT(("barman" in roles) && ("waitress" in roles) && ("bard" in roles), "[what] sees nobody to hire: [json_encode(roles)]")
	CHECK_SAME(length(still["perks"]), level + 1, "[what]: the columns of the table of levels")
	var/top = enterprise.get_order_max_tier()
	for(var/list/item as anything in still["menu_items"])
		CHECK_THAT(item["tier"] <= top, "[what] sees [item["name"]] of the tier [item["tier"]]")
		CHECK_THAT(kitchen || item["department"] != "kitchen", "[what] sees the dish [item["name"]]")
	var/list/purposes = list_ids(still["rooms"], "purpose")
	CHECK_SAME((ENTERPRISE_PURPOSE_KITCHEN in purposes), kitchen, "[what] sees the kitchen among the rooms")
	for(var/purpose in list(ENTERPRISE_PURPOSE_STORAGE, ENTERPRISE_PURPOSE_DRINK_STORAGE))
		if(get_room(purpose))
			CHECK_SAME((purpose in purposes), stores, "[what] sees [purpose] among the rooms")
			CHECK_SAME(!!get_room(purpose).stock?.post, stores, "[what] has a post at [purpose]")
	for(var/datum/enterprise_room/room as anything in enterprise.rooms)
		if(room.template && !enterprise.has_feature(room.template.feature))
			CHECK_THAT(isnull(room.ui_data(owner)["effect"]), "[what] reads what [room.name] would give")
	var/list/places = list(1, 2, 3, 5, 5)
	var/list/whims = list(30, 22, 14, 6, 0)
	var/list/perk = still["perks"][level + 1]
	CHECK_SAME(shown["menu"]["places"], places[level + 1], "[what]: the places on the menu")
	CHECK_SAME(perk["menu_places"], places[level + 1], "[what]: the places on the menu in the table of levels")
	CHECK_SAME(enterprise.get_whim_chance(), whims[level + 1], "[what]: the chance of an order past the menu")
	CHECK_SAME(perk["whim_chance"], whims[level + 1], "[what]: the chance of an order past the menu in the table of levels")
	CHECK_SAME(enterprise.can_upgrade_to(4), gold, "[what] may raise rooms to the fourth level")
	CHECK_THAT(enterprise.can_upgrade_to(3), "[what] may not raise rooms to the third level")
	for(var/grade in 2 to 4)
		var/allowed = level >= 1 && grade <= level + 1 && (grade < 4 || gold)
		CHECK_SAME(enterprise.can_carry_grade(grade), allowed, "[what] may carry over an upgrade to [grade]")
	var/list/grades = list_ids(shown["prestige"]["grades"])
	for(var/grade in grades)
		CHECK_THAT(enterprise.can_carry_grade(grade), "[what] sees the upgrade to [grade]")
	for(var/list/kind as anything in shown["guests"]["kinds"])
		CHECK_THAT(kind["weight"] > 0, "[what] sees [kind["id"]] who never comes")
	check_guest(level, mood, trouble)
	check_meal(level, kitchen)

/datum/enterprise_check/unlocks/proc/check_guest(level, mood, trouble)
	var/mob/living/simple_animal/enterprise_patron/guest = invite()
	CHECK_NEEDED(guest, "Nobody came on the level [level]")
	CHECK_SAME(!!guest.change_mood(1, ENTERPRISE_MOOD_CAUSE_MUSIC), mood, "The mood moves on the level [level]")
	CHECK_SAME(guest.get_guest_data()["mood"], mood ? 1 : null, "The mood in the book on the level [level]")
	guest.guest_mood = ENTERPRISE_MOOD_GREAT
	var/tips = 0
	var/rowdy = 0
	for(var/attempt in 1 to 60)
		tips += enterprise.roll_tip(guest, 100)
		guest.rowdy = FALSE
		guest.light_fingered = FALSE
		guest.roll_temper()
		rowdy += guest.rowdy + guest.light_fingered
	CHECK_SAME(tips > 0, mood, "Tips come on the level [level]")
	if(!trouble)
		CHECK_SAME(rowdy, 0, "The troublemakers on the level [level]")
	guest.drunkenness = ENTERPRISE_DRUNK_MAX
	guest.rowdy = FALSE
	CHECK_SAME(!!guest.is_unruly(), trouble, "A drunk guest makes trouble on the level [level]")
	for(var/russian in list(FALSE, TRUE))
		var/standing = guest.get_standing_text(russian)
		CHECK_SAME(!!findtext(standing, russian ? "Настроение" : "Mood"), mood, "The examine text tells the mood on the level [level]")
	guest.leave()

/datum/enterprise_check/unlocks/proc/check_meal(level, kitchen)
	for(var/department in enterprise.menu)
		var/list/listing = enterprise.menu[department]
		listing.Cut()
	var/mob/living/simple_animal/enterprise_patron/guest = invite(goals = list(ENTERPRISE_PATRON_GOAL_ORDER))
	CHECK_NEEDED(seat_to_wait(guest), "The guest has not sat down to wait on the level [level]")
	CHECK_SAME(!!guest.meal_order.dish_type, kitchen, "The guest asks for a dish on the level [level]")
	CHECK_THAT(guest.meal_order.drink_type, "The guest asks for no drink on the level [level]")
	GLOB.forced_ui_language = "ru"
	var/note = guest.meal_order.get_note_text(guest)
	GLOB.forced_ui_language = null
	CHECK_SAME(!!findtext(note, "Блюдо"), kitchen, "The note speaks of a dish on the level [level]")
	CHECK_THAT(serve(guest.meal_order), "The guest is not served on the level [level]")
	guest.leave()

/datum/enterprise_check/unlocks/proc/count_in(text, part)
	return length(splittext(text, part)) - 1

/datum/enterprise_check/unlocks/proc/check_book(level)
	var/list/english = enterprise_book_sheets(enterprise, FALSE)
	var/list/russian = enterprise_book_sheets(enterprise, TRUE)
	CHECK_SAME(length(russian), length(english), "The sheets of the two handbooks on the level [level]")
	for(var/list/sheets as anything in list(english, russian))
		var/in_russian = sheets == russian
		var/what = "The [in_russian ? "Russian" : "English"] handbook on the level [level]"
		var/text = sheets.Join()
		for(var/chapter in 0 to length(enterprise.prestige_thresholds))
			CHECK_SAME(count_in(text, "<h2>[in_russian ? "Глава" : "Chapter"] [chapter]. "), chapter <= level ? 1 : 0, "[what]: the opening of the chapter [chapter]")
			CHECK_SAME(count_in(text, "<b>[chapter].</b>"), chapter <= level ? 1 : 0, "[what]: the chapter [chapter] in the contents")
		for(var/feature in words)
			if(enterprise.has_feature(feature))
				continue
			for(var/word in words[feature])
				CHECK_THAT(!findtext(text, word), "[what] says \"[word]\" while [feature] is closed")
		for(var/index in 1 to length(sheets))
			var/sheet = sheets[index]
			CHECK_SAME(copytext(sheet, 1, 5), "<h2>", "[what]: the start of the sheet [index]")
			CHECK_SAME(is_russian(sheet), in_russian, "[what]: the language of the sheet [index]")
			for(var/leftover in list("{", "}", "\[", "\]", "%", " | ", "<br><br>", "<p></p>"))
				CHECK_THAT(!findtext(sheet, leftover), "[what]: the sheet [index] keeps [leftover]")
			for(var/tag in list("ul", "table", "p", "h2"))
				CHECK_SAME(count_in(sheet, "<[tag]>"), count_in(sheet, "</[tag]>"), "[what]: the closed tags [tag] on the sheet [index]")

/datum/enterprise_check/book_readers
	name = "The handbook of strangers and its daily copy"
	name_ru = "Книга трактирщика в чужих руках и её копия"
	house_types = list(/datum/enterprise/tavern)

/datum/enterprise_check/book_readers/proc/read_sheets(obj/item/book/enterprise_handbook/book, mob/reader)
	. = list()
	for(var/list/page as anything in book.ui_data(reader)["pages"])
		. += page["html"]

/datum/enterprise_check/book_readers/conduct()
	var/mob/living/carbon/human/owner = stage.hire_owner()
	var/mob/living/carbon/human/worker = stage.hire(stage.get_staff_job(), owner)
	var/mob/living/carbon/human/stranger = stage.hire(null, owner)
	var/obj/item/book/enterprise_handbook/book = new(get_turf(owner))
	for(var/language in list("en", "ru"))
		GLOB.forced_ui_language = language
		var/list/known = read_sheets(book, worker)
		var/list/seen = read_sheets(book, stranger)
		var/chapter = language == "ru" ? "<h2>Глава" : "<h2>Chapter"
		CHECK_THAT(length(seen) < length(known), "A stranger reads [length(seen)] sheets of [length(known)] in [language]")
		CHECK_THAT(findtext(seen.Join(), "[chapter] 0. "), "A stranger does not read the first chapter in [language]")
		CHECK_THAT(!findtext(seen.Join(), "[chapter] 1. "), "A stranger reads the second chapter in [language]")
	GLOB.forced_ui_language = null
	for(var/mob/living/carbon/human/other as anything in list(worker, stranger))
		CHECK_THAT(!use(enterprise, other, "copy_handbook"), "[other.job || "A stranger"] has copied the handbook")
	CHECK_THAT(use(enterprise, owner, "copy_handbook"), "The innkeeper cannot copy the handbook")
	CHECK_THAT(locate(/obj/item/book/enterprise_handbook) in owner.held_items, "The copy of the handbook is not in the hands of the innkeeper")
	CHECK_THAT(!use(enterprise, owner, "copy_handbook"), "The handbook was copied twice in a day")
	enterprise.new_day()
	CHECK_THAT(use(enterprise, owner, "copy_handbook"), "The handbook cannot be copied the next day")

/datum/enterprise_check/stash
	name = "The handbook in the stash of every tavern job"
	name_ru = "Книга кабатчика в тайнике каждой профессии"
	house_types = list(/datum/enterprise/tavern)

/datum/enterprise_check/stash/conduct()
	for(var/job_type in enterprise.owner_jobs | enterprise.manager_jobs | enterprise.staff_jobs)
		var/mob/living/carbon/human/worker = stage.hire(job_type, enterprise.ledgers[1])
		SSenterprises.on_job_spawn(null, worker.mind.assigned_role, worker, null)
		CHECK_SAME(worker.mind.special_items["Innkeeper's Handbook"], /obj/item/book/enterprise_handbook, "The stash of [job_type]")
	var/mob/living/carbon/human/stranger = stage.hire(null, enterprise.ledgers[1])
	SSenterprises.on_job_spawn(null, stranger.mind.assigned_role, stranger, null)
	CHECK_THAT(!stranger.mind.special_items["Innkeeper's Handbook"], "A stranger has the handbook in the stash")
	var/obj/item/book/enterprise_handbook/book = new(get_turf(stranger))
	for(var/language in list("en", "ru"))
		GLOB.forced_ui_language = language
		var/list/shown = book.ui_data(stranger)
		CHECK_THAT(length(shown["pages"]) > length(enterprise.prestige_thresholds) + 1, "The handbook is empty in [language]")
		CHECK_THAT(isnull(shown["legacy_html"]), "The handbook has a page besides its sheets in [language]")
		CHECK_SAME(is_russian(shown["title"]), language == "ru", "The title of the handbook in [language]")
		CHECK_SAME(is_russian(shown["pages"][1]["html"]), language == "ru", "The first sheet of the handbook in [language]")
	GLOB.forced_ui_language = null
	qdel(book)
