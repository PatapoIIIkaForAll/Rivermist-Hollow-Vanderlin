#define ENTERPRISE_BOOK_PICTURE_SIZE 64

/datum/enterprise_book_line
	var/text
	var/chapter
	var/since
	var/until = INFINITY

/datum/enterprise_book_line/New(line, chapter)
	src.chapter = chapter
	since = chapter
	text = line
	if(copytext(line, 1, 2) != "\[")
		return
	var/close = findtext(line, "\]")
	var/list/span = splittext(copytext(line, 2, close), "-")
	since = max(chapter, text2num(span[1]))
	if(length(span) > 1)
		until = text2num(span[2])
	else if(!findtext(span[1], "+"))
		until = text2num(span[1])
	text = copytext(line, close + 2)

/datum/enterprise_book_line/proc/is_known(level)
	return level >= since && level <= until

/proc/enterprise_book_lines(russian)
	var/static/list/books = list()
	var/language = russian ? "ru" : "en"
	if(!books[language])
		var/list/datum/enterprise_book_line/lines = list()
		var/chapter = -1
		for(var/line in enterprise_read_lines("strings/enterprises/handbook_[language].txt"))
			if(copytext(line, 1, 3) == "# ")
				chapter++
			lines += new /datum/enterprise_book_line(line, chapter)
		books[language] = lines
	return books[language]

/proc/enterprise_book_picture_keys(line)
	switch(copytext(line, 1, 3))
		if("! ")
			return list(splittext(copytext(line, 3), " | ")[1])
		if("= ")
			return splittext(copytext(line, 3), ", ")
	return list()

/proc/enterprise_book_picture_name(key)
	return "handbook.[ckey(key)].png"

/proc/enterprise_book_look(key)
	var/list/words = splittext(key, " ")
	var/family_type = text2path("/datum/enterprise_furnishing/[words[1]]")
	if(family_type)
		var/datum/enterprise_furnishing/family = new family_type
		var/level = text2num(words[2])
		return family.get_look(family.get_tier(level), level)
	words = splittext(key, "#")
	. = enterprise_look_of(text2path(words[1]))
	if(length(words) > 1)
		.["icon_state"] = words[2]

/proc/enterprise_book_picture(key)
	var/list/look = enterprise_book_look(key)
	var/icon/picture = icon(look["icon"], look["icon_state"], SOUTH, 1)
	if(key == "bed [ENTERPRISE_LEVEL_GOLD]")
		picture.Blend(icon(ENTERPRISE_DRAPES_ICON, "[ENTERPRISE_DRAPES_STATE]-open"), ICON_OVERLAY)
	picture.Scale(ENTERPRISE_BOOK_PICTURE_SIZE, ENTERPRISE_BOOK_PICTURE_SIZE)
	return picture

/datum/asset/simple/enterprise_handbook

/datum/asset/simple/enterprise_handbook/register()
	for(var/datum/enterprise_book_line/line as anything in enterprise_book_lines(FALSE))
		for(var/key in enterprise_book_picture_keys(line.text))
			var/name = enterprise_book_picture_name(key)
			if(!assets[name])
				assets[name] = enterprise_book_picture(key)
	return ..()

/datum/enterprise/proc/get_book_numbers()
	. = list()
	for(var/room_level in ENTERPRISE_LEVEL_WOOD to ENTERPRISE_MAX_LEVEL)
		.["night[room_level]"] = get_night_price(room_level)

/datum/enterprise_book
	var/russian
	var/list/sheets = list()
	var/list/chapters = list()
	var/list/numbers
	var/group
	var/gap = FALSE
	var/written = FALSE

/datum/enterprise_book/New(datum/enterprise/enterprise, russian, stranger = FALSE)
	src.russian = russian
	numbers = enterprise.get_book_numbers()
	var/known_level = stranger ? 0 : enterprise.owner_level
	for(var/datum/enterprise_book_line/line as anything in enterprise_book_lines(russian))
		if(line.is_known(known_level))
			read_line(line.text)
	set_group(null)
	sheets.Insert(1, get_contents(!stranger && known_level < length(enterprise.prestige_thresholds)))

/datum/enterprise_book/proc/read_line(line)
	if(!length(line))
		set_group(null)
		gap = written
		return
	for(var/word in numbers)
		line = replacetext(line, "{[word]}", "[numbers[word]]")
	if(copytext(line, 1, 4) == "## ")
		start_sheet(copytext(line, 4))
		return
	var/rest = copytext(line, 3)
	switch(copytext(line, 1, 3))
		if("# ")
			start_chapter(rest)
		if("- ")
			write("<li>[rest]</li>", "ul")
		if("! ")
			write("<tr><td>[get_picture(line)]</td><td>[splittext(rest, " | ")[2]]</td></tr>", "table")
		if("= ")
			write("<center>[get_picture(line)]</center>")
		else
			write("<p>[line]</p>")

/datum/enterprise_book/proc/set_group(tag)
	if(group == tag)
		return
	if(group)
		sheets[length(sheets)] += "</[group]>"
	group = tag
	if(group)
		sheets[length(sheets)] += "<[group]>"

/datum/enterprise_book/proc/write(html, tag)
	if(gap)
		sheets[length(sheets)] += "<br>"
		gap = FALSE
	set_group(tag)
	sheets[length(sheets)] += html
	written = TRUE

/datum/enterprise_book/proc/start_sheet(title)
	if(length(sheets))
		set_group(null)
	sheets += "<h2>[title]</h2>"
	gap = FALSE
	written = FALSE

/datum/enterprise_book/proc/start_chapter(title)
	start_sheet("[russian ? "Глава" : "Chapter"] [length(chapters)]. [title]")
	chapters += title

/datum/enterprise_book/proc/get_picture(line)
	var/datum/asset/simple/enterprise_handbook/pictures = get_asset_datum(/datum/asset/simple/enterprise_handbook)
	. = ""
	for(var/key in enterprise_book_picture_keys(line))
		var/name = enterprise_book_picture_name(key)
		. += "<img src=\"[SSassets.transport.get_asset_url(name, pictures.assets[name])]\" width=\"[ENTERPRISE_BOOK_PICTURE_SIZE]\" height=\"[ENTERPRISE_BOOK_PICTURE_SIZE]\" align=\"top\">"

/datum/enterprise_book/proc/get_contents(growing)
	var/text = russian \
		? "Глава на каждый уровень владельца: что на нём нового и как с этим работать." \
		: "A chapter for every owner level: what is new on it and how to work with it."
	if(growing)
		text += russian ? " Новый уровень прибавит главу." : " A new level adds a chapter."
	var/list/html = list(
		"<h2>[russian ? "Главы" : "Chapters"]</h2>",
		"<p>[text]</p><br>",
		"<table>",
	)
	for(var/index in 1 to length(chapters))
		html += "<tr><td><b>[index - 1].</b></td><td>[chapters[index]]</td></tr>"
	html += "</table>"
	return html.Join()

/proc/enterprise_book_sheets(datum/enterprise/enterprise, russian, stranger = FALSE)
	var/static/list/books = list()
	var/key = "[enterprise.type] [!!russian] [stranger ? "stranger" : enterprise.owner_level]"
	if(!books[key])
		var/datum/enterprise_book/book = new(enterprise, russian, stranger)
		books[key] = book.sheets
	return books[key]

/datum/enterprise
	var/handbook_day = -1

/datum/enterprise/proc/stash_handbook(mob/living/worker)
	return FALSE

/datum/enterprise/tavern/stash_handbook(mob/living/worker)
	if(!worker.mind)
		return FALSE
	worker.mind.special_items["Innkeeper's Handbook"] = /obj/item/book/enterprise_handbook
	return TRUE

/datum/enterprise/proc/can_copy_handbook(mob/user)
	return FALSE

/datum/enterprise/tavern/can_copy_handbook(mob/user)
	return is_manager(user)

/datum/enterprise/proc/copy_handbook(mob/living/user)
	if(!can_copy_handbook(user) || handbook_day == day_count || !press(user, "handbook"))
		return FALSE
	handbook_day = day_count
	var/obj/item/book/enterprise_handbook/copy = new(get_turf(user))
	user.put_in_hands(copy)
	playsound(user, 'sound/items/write.ogg', 60, TRUE)
	to_chat(user, span_notice(get_preferred_ui_language(user) == "ru" ? "Копия книги трактирщика готова." : "The copy of the innkeeper's handbook is ready."))
	log_game("[key_name(user)] copied the handbook of the [name].")
	return TRUE

/obj/item/book/enterprise_handbook
	name = "innkeeper's handbook"
	desc = "Plain words on running a tavern, by someone who ran one for forty years."
	icon_state = "book4_0"
	base_icon_state = "book4"
	w_class = WEIGHT_CLASS_SMALL
	title = "The Innkeeper's Handbook"
	author = "Barnaby Crock"
	override_find_book = TRUE
	pages = list("handbook")

/obj/item/book/enterprise_handbook/ui_assets(mob/user)
	return ..() + get_asset_datum(/datum/asset/simple/enterprise_handbook)

/obj/item/book/enterprise_handbook/ui_data(mob/user)
	. = ..()
	var/russian = .["language"] == "ru"
	var/datum/enterprise/house = SSenterprises.get_enterprise(/datum/enterprise/tavern)
	var/list/sheets = list()
	for(var/html in enterprise_book_sheets(house, russian, !house.is_staff(user)))
		sheets += list(list("html" = html, "kind" = "sheet", "writable" = FALSE))
	.["title"] = russian ? "Книга трактирщика" : title
	.["author"] = russian ? "Барнаби Крок" : author
	.["pages"] = sheets
	.["legacy_html"] = null

#undef ENTERPRISE_BOOK_PICTURE_SIZE
