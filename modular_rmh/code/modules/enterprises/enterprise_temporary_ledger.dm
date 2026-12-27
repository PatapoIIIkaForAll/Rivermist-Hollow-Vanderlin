/datum/controller/subsystem/enterprises/Initialize()
	temporary_place_ledger("hsector_new.dmm", 2, 38, 151)
	return ..()

// (Временная) Удалить этот файл и его строку в _enterprises.dm, когда маппер поставит книгу на карту.
/datum/controller/subsystem/enterprises/proc/temporary_place_ledger(map_file, floor, x, y)
	var/list/levels = list()
	for(var/z in 1 to length(SSmapping.z_list))
		if(SSmapping.level_trait(z, ZTRAIT_MAP_FILE) == map_file)
			levels += z
	var/turf/spot = floor <= length(levels) ? locate(x, y, levels[floor]) : null
	if(!spot || (locate(/obj/structure/fake_machine/enterprise_ledger) in spot))
		return
	for(var/obj/structure/furniture in spot)
		qdel(furniture)
	new /obj/structure/fake_machine/enterprise_ledger/tavern(spot)
