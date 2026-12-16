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
