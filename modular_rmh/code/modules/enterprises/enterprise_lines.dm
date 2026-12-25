GLOBAL_LIST_INIT(enterprise_folk_lines, enterprise_read_sections("strings/enterprises/guest_lines.txt"))
GLOBAL_LIST_INIT(enterprise_names_ru, enterprise_read_names("strings/enterprises/names_ru.txt"))

/proc/enterprise_read_lines(path)
	return splittext(replacetext(file2text(path) || "", ascii2text(13), ""), "\n")

/proc/enterprise_read_sections(path)
	var/list/sections = list()
	var/list/section
	for(var/line in enterprise_read_lines(path))
		if(!length(line))
			continue
		if(copytext(line, 1, 2) == "\[")
			section = list()
			sections[copytext(line, 2, -1)] = section
		else
			section?.Add(line)
	return sections

/proc/enterprise_read_names(path)
	var/list/names = list()
	for(var/line in enterprise_read_lines(path))
		var/mark = findtext(line, " = ")
		var/named_type = mark ? text2path(copytext(line, 1, mark)) : null
		if(named_type)
			names[named_type] = copytext(line, mark + 3)
	return names

/proc/enterprise_person_name(obj/effect/mob_spawn/enterprise_guest/look)
	var/static/list/datum/species/known = list()
	var/species_type = initial(look.mob_species)
	var/datum/species/species = known[species_type]
	if(!species)
		species = new species_type
		known[species_type] = species
	for(var/attempt in 1 to ENTERPRISE_NAME_TRIES)
		. = species.random_name(initial(look.gender), TRUE)
		if(!SSenterprises.knows_name(.))
			return

/datum/controller/subsystem/enterprises/proc/knows_name(name)
	for(var/enterprise_type in enterprises)
		var/datum/enterprise/enterprise = enterprises[enterprise_type]
		if(enterprise.knows_name(name))
			return TRUE
	return FALSE

/datum/enterprise/proc/knows_name(name)
	for(var/datum/enterprise_hand/hand as anything in hands)
		if(hand.name == name)
			return TRUE
	for(var/datum/enterprise_regular/regular as anything in regulars)
		if(regular.name == name)
			return TRUE
	return FALSE

/proc/enterprise_translates(mob/user)
	if(get_preferred_ui_language(user) == "ru")
		return TRUE
	var/client/reader = user?.client
	if(!reader)
		return FALSE
	var/target = isnull(reader.autotranslate_target) ? reader.read_autotranslate_target() : reader.autotranslate_target
	return target == AUTOTRANSLATE_LANG_RU

/proc/enterprise_window_data(mob/user)
	return list(
		"language" = get_preferred_ui_language(user),
		"translate" = enterprise_translates(user),
	)

/proc/enterprise_shown_name(named_type, mob/user)
	var/name = enterprise_name_of(named_type)
	var/translated = enterprise_translates(user) ? enterprise_name_of(named_type, TRUE) : null
	return (translated && translated != name) ? span_tooltip(translated, name) : name

/proc/enterprise_look_of(atom/shown_type)
	return list(
		"name" = initial(shown_type.name),
		"icon" = initial(shown_type.icon),
		"icon_state" = initial(shown_type.icon_state),
	)

/proc/enterprise_name_of(atom/named_type, russian)
	if(!named_type)
		return null
	var/name = initial(named_type.name)
	var/atom/ancestor = named_type
	while(russian && (ispath(ancestor, /atom) || ispath(ancestor, /datum/reagent)) && initial(ancestor.name) == name)
		if(GLOB.enterprise_names_ru[ancestor])
			return GLOB.enterprise_names_ru[ancestor]
		ancestor = type2parent(ancestor)
	return name
