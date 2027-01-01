/datum/attribute_holder/sheet/job/tapster
	raw_attribute_list = list(
		STAT_STRENGTH = 1,
		STAT_ENDURANCE = 1,
		STAT_PERCEPTION = 1,
		/datum/attribute/skill/combat/wrestling = 20,
		/datum/attribute/skill/combat/unarmed = 20,
		/datum/attribute/skill/misc/athletics = 20,
		/datum/attribute/skill/misc/reading = 10,
		/datum/attribute/skill/craft/cooking = 10,
		/datum/attribute/skill/craft/cooking/brewing = 30,
		/datum/attribute/skill/labor/mathematics = 10
	)

/datum/job/tapster
	title = "Tapster"
	alt_titles = list("Barkeep", "Waiter")
	tutorial = "You stand behind the bar of the Drunken Dwarf and keep the mugs full. \
	You tap the kegs, carry the trays when the hall is busy, and hear every rumour before it reaches the square. \
	You answer to the Innkeep."
	department_flag = TAVERN
	faction = FACTION_TOWN
	total_positions = 2
	spawn_positions = 2
	job_flags = (JOB_ANNOUNCE_ARRIVAL | JOB_SHOW_IN_CREDITS | JOB_EQUIP_RANK | JOB_NEW_PLAYER_JOINABLE)
	display_order = JDO_COOK + 0.2

	allowed_races = ALL_RACES_LIST
	allowed_ages = list(AGE_ADULT, AGE_MIDDLEAGED, AGE_OLD, AGE_IMMORTAL)

	selection_color = JCOLOR_TAVERN

	outfit = /datum/outfit/tapster

	give_bank_account = 20

	attribute_sheet = /datum/attribute_holder/sheet/job/tapster

	traits = list(
		TRAIT_BOOZE_SLIDER,
		TRAIT_CELLARMAN,
		TRAIT_EXTEROCEPTION
	)

/datum/job/tapster/get_default_roundstart_spawn_point()
	. = ..()
	if(.)
		return
	for(var/obj/effect/landmark/start/spawn_point as anything in GLOB.start_landmarks_list)
		if(spawn_point.name == /datum/job/cook::title)
			return spawn_point

/obj/effect/landmark/start/tapster
	name = "Tapster"
	icon_state = "arrow"

/datum/outfit/tapster
	name = "Tapster"
	cloak = /obj/item/clothing/cloak/apron/waist
	shirt = /obj/item/clothing/shirt/shortshirt/colored/random
	pants = /obj/item/clothing/pants/tights/colored/random
	shoes = /obj/item/clothing/shoes/simpleshoes
	neck = /obj/item/storage/belt/pouch/cloth/coins/poor
	belt = /obj/item/storage/belt/leather/rope
	beltl = /obj/item/key/tavern
	backpack_contents = list(/obj/item/bottle_kit)
