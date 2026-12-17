/proc/enterprise_line_known(feature, list/known)
	if(!length(feature))
		return TRUE
	return copytext(feature, 1, 2) == "!" ? !(copytext(feature, 2) in known) : (feature in known)

/proc/enterprise_handbook_html(language, datum/enterprise/enterprise)
	var/static/list/books = list()
	var/static/list/amounts = list(
		"en" = list("one line", "two lines", "three lines", "four lines", "five lines"),
		"ru" = list("одна строка", "две строки", "три строки", "четыре строки", "пять строк"),
	)
	var/list/known = enterprise?.get_features_data() || list()
	var/minimum = enterprise?.get_menu_minimum() || 1
	var/key = "[language]|[minimum]|[jointext(known, ",")]"
	if(books[key])
		return books[key]
	var/static/list/numbers = list(
		"portion" = ENTERPRISE_ORDER_DRINK_PORTION,
		"low" = ENTERPRISE_MARKUP_MIN,
		"fair" = ENTERPRISE_MARKUP_FAIR,
		"dear" = ENTERPRISE_MARKUP_DEAR,
		"high" = ENTERPRISE_MARKUP_MAX,
		"shift" = ENTERPRISE_SHIFT_LENGTH / (1 MINUTES),
		"patience" = ENTERPRISE_HAND_PATIENCE,
	)
	var/list/html = list()
	var/list/items = list()
	var/skipped = FALSE
	for(var/line in enterprise_read_lines("strings/enterprises/handbook_[language].txt") + "")
		var/mark = findtext(line, " @")
		var/feature = mark ? copytext(line, mark + 2) : null
		if(mark)
			line = copytext(line, 1, mark)
		if(copytext(line, 1, 3) == "# ")
			skipped = !enterprise_line_known(feature, known)
		if(skipped || !enterprise_line_known(feature, known))
			continue
		if(copytext(line, 1, 3) == "- ")
			items += "<li>[copytext(line, 3)]</li>"
			continue
		if(length(items))
			html += "<ul>[items.Join()]</ul>"
			items = list()
		if(copytext(line, 1, 3) == "# ")
			html += "<h2>[copytext(line, 3)]</h2>"
		else if(length(line))
			html += "<p>[line]</p>"
		else if(length(html) && html[length(html)] != "<br>" && !findtext(html[length(html)], "</h2>"))
			html += "<br>"
	var/list/forms = amounts[language]
	var/text = replacetext(html.Join(), "{menu}", forms[min(minimum, length(forms))])
	for(var/word in numbers)
		text = replacetext(text, "{[word]}", "[numbers[word]]")
	books[key] = text
	return text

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

/obj/item/book/enterprise_handbook/ui_data(mob/user)
	. = ..()
	var/russian = .["language"] == "ru"
	.["title"] = russian ? "Книга трактирщика" : title
	.["author"] = russian ? "Барнаби Крок" : author
	.["legacy_html"] = enterprise_handbook_html(russian ? "ru" : "en", SSenterprises.enterprises[/datum/enterprise/tavern])
