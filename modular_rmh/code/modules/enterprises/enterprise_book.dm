#define ENTERPRISE_BOOK_PICTURE_SIZE 64

/proc/enterprise_book_path(russian)
	return "strings/enterprises/handbook_[russian ? "ru" : "en"].txt"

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
	for(var/line in enterprise_read_lines(enterprise_book_path(FALSE)))
		for(var/key in enterprise_book_picture_keys(line))
			var/name = enterprise_book_picture_name(key)
			if(!assets[name])
				assets[name] = enterprise_book_picture(key)
	return ..()

/datum/enterprise/proc/get_book_numbers(level, russian)
	var/static/list/places = list("one place", "two places", "three places", "four places", "five places")
	var/static/list/places_ru = list("одно место", "два места", "три места", "четыре места", "пять мест")
	. = list(
		"portion" = ENTERPRISE_ORDER_DRINK_PORTION,
		"low" = ENTERPRISE_MARKUP_MIN,
		"fair" = ENTERPRISE_MARKUP_FAIR,
		"dear" = ENTERPRISE_MARKUP_DEAR,
		"high" = ENTERPRISE_MARKUP_MAX,
		"shift" = ENTERPRISE_SHIFT_LENGTH / (1 MINUTES),
		"players" = get_player_limit(level),
		"share" = ENTERPRISE_STAFF_SHARE,
		"share_min" = ENTERPRISE_STAFF_SHARE_MIN,
		"share_max" = ENTERPRISE_STAFF_SHARE_MAX,
		"patience" = ENTERPRISE_HAND_PATIENCE,
		"buyout" = ENTERPRISE_BUYOUT_PERCENT,
		"water" = ENTERPRISE_WATER_CAP,
		"places" = get_level_value(russian ? places_ru : places, get_menu_places(level)),
		"whim" = get_whim_chance(level),
		"evict" = get_eviction_time(level) / (1 HOURS),
		"rent" = get_patron_rent_percent(level),
	)
	for(var/room_level in ENTERPRISE_LEVEL_BARE to ENTERPRISE_MAX_LEVEL)
		.["night[room_level]"] = get_night_price(room_level)
		.["cost[room_level]"] = get_level_value(upgrade_costs, room_level)
		.["rest[room_level]"] = get_level_value(russian ? rest_stats_ru : rest_stats, room_level)
		.["kitchen[room_level]"] = get_level_value(russian ? kitchen_stats_ru : kitchen_stats, room_level)
		.["stock[room_level]"] = get_level_value(stock_caps, room_level)
		.["drinks[room_level]"] = get_level_entry(drink_caps, room_level)

/datum/enterprise_book
	var/datum/enterprise/enterprise
	var/russian
	var/list/sheets = list()
	var/list/chapters = list()
	var/list/numbers = list()
	var/group
	var/gap = FALSE
	var/written = FALSE

/datum/enterprise_book/New(datum/enterprise/enterprise, russian)
	src.enterprise = enterprise
	src.russian = russian
	for(var/line in enterprise_read_lines(enterprise_book_path(russian)))
		read_line(line)
	set_group(null)
	sheets.Insert(1, get_contents())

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
	var/level = length(chapters)
	chapters += title
	numbers = enterprise.get_book_numbers(level, russian)
	start_sheet("[russian ? "Глава" : "Chapter"] [level]. [title]")
	var/news = russian ? "Есть с самого начала." : "Here from the start."
	if(level)
		var/sum = enterprise.prestige_thresholds[level]
		news = russian ? "Заработок от [sum]." : "Takings of [sum] or more."
	write("<p><i>[news]</i> <b>[get_state(level)]</b></p>")

/datum/enterprise_book/proc/get_state(level)
	if(enterprise.owner_level >= level)
		return russian ? "Открыто" : "Open"
	return russian ? "Закрыто" : "Closed"

/datum/enterprise_book/proc/get_picture(line)
	var/datum/asset/simple/enterprise_handbook/pictures = get_asset_datum(/datum/asset/simple/enterprise_handbook)
	. = ""
	for(var/key in enterprise_book_picture_keys(line))
		var/name = enterprise_book_picture_name(key)
		. += "<img src=\"[SSassets.transport.get_asset_url(name, pictures.assets[name])]\" width=\"[ENTERPRISE_BOOK_PICTURE_SIZE]\" height=\"[ENTERPRISE_BOOK_PICTURE_SIZE]\" align=\"top\">"

/datum/enterprise_book/proc/get_contents()
	var/list/html = list(
		"<h2>[russian ? "Главы" : "Chapters"]</h2>",
		"<p>[russian \
			? "Глава здесь то же, что уровень владельца: что на нём нового и как с этим работать. Справа то, сколько таверна должна заработать при вас за все раунды." \
			: "A chapter here is an owner level: what is new on it and how to work with it. On the right is what the tavern has to earn with you over all rounds."]</p><br>",
		"<table>",
	)
	for(var/index in 1 to length(chapters))
		var/level = index - 1
		var/sum = level ? enterprise.prestige_thresholds[level] : 0
		html += "<tr><td><b>[level].</b></td><td>[chapters[index]]</td><td align=\"right\">[sum]</td><td><i>[get_state(level)]</i></td></tr>"
	html += "</table>"
	return html.Join()

/proc/enterprise_book_sheets(datum/enterprise/enterprise, russian)
	var/static/list/books = list()
	var/key = "[enterprise.type] [enterprise.owner_level] [!!russian]"
	if(!books[key])
		var/datum/enterprise_book/book = new(enterprise, russian)
		books[key] = book.sheets
	return books[key]

/datum/enterprise/proc/stash_handbook(mob/living/worker)
	return FALSE

/datum/enterprise/tavern/stash_handbook(mob/living/worker)
	if(!worker.mind)
		return FALSE
	worker.mind.special_items["Innkeeper's Handbook"] = /obj/item/book/enterprise_handbook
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
	var/list/sheets = list()
	for(var/html in enterprise_book_sheets(SSenterprises.get_enterprise(/datum/enterprise/tavern), russian))
		sheets += list(list("html" = html, "kind" = "sheet", "writable" = FALSE))
	.["title"] = russian ? "Книга трактирщика" : title
	.["author"] = russian ? "Барнаби Крок" : author
	.["pages"] = sheets
	.["legacy_html"] = null

#undef ENTERPRISE_BOOK_PICTURE_SIZE
