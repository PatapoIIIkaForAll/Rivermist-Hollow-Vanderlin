/obj/effect/mob_spawn/enterprise_guest/gambler
	outfit = /datum/outfit/adventurer_rogue/swashbuckler
	gender = MALE
	mob_species = /datum/species/human/halfelf

/obj/effect/mob_spawn/enterprise_guest/gambler/female
	gender = FEMALE
	mob_species = /datum/species/tieberian

/obj/effect/mob_spawn/enterprise_guest/cutpurse
	outfit = /datum/outfit/adventurer_rogue/thief
	gender = MALE
	mob_species = /datum/species/human/northern

/obj/effect/mob_spawn/enterprise_guest/cutpurse/female
	gender = FEMALE
	mob_species = /datum/species/rakshari

/obj/effect/mob_spawn/enterprise_guest/smith
	outfit = /datum/outfit/blacksmith
	gender = MALE
	mob_species = /datum/species/dwarf/mountain

/obj/effect/mob_spawn/enterprise_guest/carpenter
	outfit = /datum/outfit/carpenter
	gender = MALE
	mob_species = /datum/species/human/northern

/obj/effect/mob_spawn/enterprise_guest/mason
	outfit = /datum/outfit/mason
	gender = MALE
	mob_species = /datum/species/halforc

/obj/effect/mob_spawn/enterprise_guest/mason/female
	gender = FEMALE
	mob_species = /datum/species/human/northern

/datum/outfit/enterprise_warrior
	name = "Enterprise Warrior"
	neck = /obj/item/clothing/neck/chaincoif/iron
	armor = /obj/item/clothing/armor/cuirass/iron
	shirt = /obj/item/clothing/armor/gambeson
	wrists = /obj/item/clothing/wrists/bracers/leather
	gloves = /obj/item/clothing/gloves/leather
	pants = /obj/item/clothing/pants/trou/leather
	shoes = /obj/item/clothing/shoes/boots
	belt = /obj/item/storage/belt/leather

/obj/effect/mob_spawn/enterprise_guest/warrior
	outfit = /datum/outfit/enterprise_warrior
	gender = MALE
	mob_species = /datum/species/human/northern

/obj/effect/mob_spawn/enterprise_guest/warrior/female
	gender = FEMALE
	mob_species = /datum/species/human/halfelf

/obj/effect/mob_spawn/enterprise_guest/tracker
	outfit = /datum/outfit/adventurer_ranger/ranger_hunter
	gender = MALE
	mob_species = /datum/species/elf/wood

/obj/effect/mob_spawn/enterprise_guest/caravaneer
	outfit = /datum/outfit/enterprise_bouncer
	gender = MALE
	mob_species = /datum/species/human/northern

/obj/effect/mob_spawn/enterprise_guest/caravaneer/female
	gender = FEMALE
	mob_species = /datum/species/halforc

/obj/effect/mob_spawn/enterprise_guest/guard
	outfit = /datum/outfit/watch_guard/sentinel
	gender = MALE
	mob_species = /datum/species/human/northern

/obj/effect/mob_spawn/enterprise_guest/guard/female
	gender = FEMALE
	mob_species = /datum/species/human/northern

/obj/effect/mob_spawn/enterprise_guest/banker
	outfit = /datum/outfit/waterdeep_banker
	gender = MALE
	mob_species = /datum/species/human/northern

/obj/effect/mob_spawn/enterprise_guest/banker/female
	gender = FEMALE
	mob_species = /datum/species/human/halfelf

/obj/effect/mob_spawn/enterprise_guest/priest
	outfit = /datum/outfit/acolyte/selune
	gender = MALE
	mob_species = /datum/species/human/halfelf

/obj/effect/mob_spawn/enterprise_guest/priest/female
	gender = FEMALE
	mob_species = /datum/species/elf/snow

/obj/effect/mob_spawn/enterprise_guest/veteran
	outfit = /datum/outfit/watch_veteran/champion
	gender = MALE
	mob_species = /datum/species/human/northern

/obj/effect/mob_spawn/enterprise_guest/veteran/female
	gender = FEMALE
	mob_species = /datum/species/dwarf/mountain

/obj/effect/mob_spawn/enterprise_guest/knight
	outfit = /datum/outfit/adventurer_paladin/crown
	gender = MALE
	mob_species = /datum/species/human/northern

/obj/effect/mob_spawn/enterprise_guest/knight/female
	gender = FEMALE
	mob_species = /datum/species/human/northern

/datum/outfit/adventurers_guildmaster/ranger/enterprise
	name = "Enterprise Guildmaster"
	ring = null

/obj/effect/mob_spawn/enterprise_guest/guildmaster
	outfit = /datum/outfit/adventurers_guildmaster/ranger/enterprise
	gender = MALE
	mob_species = /datum/species/dwarf/mountain

/obj/effect/mob_spawn/enterprise_guest/guildmaster/female
	gender = FEMALE
	mob_species = /datum/species/human/northern

/obj/effect/mob_spawn/enterprise_guest/seer
	outfit = /datum/outfit/adventurer_wizard/hedge_wizard
	gender = FEMALE
	mob_species = /datum/species/tieberian

/obj/effect/mob_spawn/enterprise_guest/seer/old
	gender = FEMALE
	greying = TRUE
	mob_species = /datum/species/human/northern

/mob/living/simple_animal/enterprise_patron/labourer
	name = "labourer"
	desc = "A local worker come in after a hard day."
	guest_kind = "labourer"
	might = 12
	pastimes = list("wrestling")
	goals = list(
		ENTERPRISE_PATRON_GOAL_BAR,
		ENTERPRISE_PATRON_GOAL_TABLE,
	)
	looks = list(
		/obj/effect/mob_spawn/enterprise_guest/miner,
		/obj/effect/mob_spawn/enterprise_guest/lumberjack,
		/obj/effect/mob_spawn/enterprise_guest/farmhand,
		/obj/effect/mob_spawn/enterprise_guest/farmhand/female,
		/obj/effect/mob_spawn/enterprise_guest/fisher,
		/obj/effect/mob_spawn/enterprise_guest/fisher/female,
	)

/mob/living/simple_animal/enterprise_patron/merchant
	name = "travelling merchant"
	desc = "A merchant on the road, after a quiet table and a bed for the night."
	guest_kind = "merchant"
	pastimes = list("dice")
	guest_status = ENTERPRISE_STATUS_RESPECTED
	goals = list(
		ENTERPRISE_PATRON_GOAL_ORDER,
		ENTERPRISE_PATRON_GOAL_ROOM,
	)
	looks = list(
		/obj/effect/mob_spawn/enterprise_guest/merchant,
		/obj/effect/mob_spawn/enterprise_guest/merchant/female,
		/obj/effect/mob_spawn/enterprise_guest/tailor,
		/obj/effect/mob_spawn/enterprise_guest/tailor/female,
	)

/mob/living/simple_animal/enterprise_patron/sellsword
	name = "sellsword"
	desc = "A blade for hire, between contracts."
	guest_kind = "sellsword"
	might = 13
	pastimes = list("wrestling", "dice")
	goals = list(
		ENTERPRISE_PATRON_GOAL_BAR,
		ENTERPRISE_PATRON_GOAL_TABLE,
	)
	looks = list(
		/obj/effect/mob_spawn/enterprise_guest/sellsword,
		/obj/effect/mob_spawn/enterprise_guest/sellsword/female,
		/obj/effect/mob_spawn/enterprise_guest/sellsword/dwarf,
		/obj/effect/mob_spawn/enterprise_guest/hunter,
		/obj/effect/mob_spawn/enterprise_guest/hunter/female,
	)

/mob/living/simple_animal/enterprise_patron/minstrel
	name = "minstrel"
	desc = "A wandering player, after an audience and a drink."
	guest_kind = "minstrel"
	goals = list(
		ENTERPRISE_PATRON_GOAL_BAR,
		ENTERPRISE_PATRON_GOAL_TABLE,
	)
	looks = list(
		/obj/effect/mob_spawn/enterprise_guest/bard,
		/obj/effect/mob_spawn/enterprise_guest/bard/female,
		/obj/effect/mob_spawn/enterprise_guest/jester,
	)

/mob/living/simple_animal/enterprise_patron/noble
	name = "noble guest"
	desc = "Someone of good family, who expects the best table and the best room."
	guest_kind = "noble"
	guest_status = ENTERPRISE_STATUS_NOBLE
	goals = list(
		ENTERPRISE_PATRON_GOAL_ORDER,
		ENTERPRISE_PATRON_GOAL_ROOM,
	)
	looks = list(
		/obj/effect/mob_spawn/enterprise_guest/patrician,
		/obj/effect/mob_spawn/enterprise_guest/patrician/female,
	)

/mob/living/simple_animal/enterprise_patron/vagrant
	name = "wanderer"
	desc = "Someone with nowhere else to be."
	guest_kind = "vagrant"
	guest_status = ENTERPRISE_STATUS_RABBLE
	goals = list(
		ENTERPRISE_PATRON_GOAL_BAR,
	)
	looks = list(
		/obj/effect/mob_spawn/enterprise_guest/vagrant,
		/obj/effect/mob_spawn/enterprise_guest/vagrant/female,
		/obj/effect/mob_spawn/enterprise_guest/commoner/half_orc,
	)

/mob/living/simple_animal/enterprise_patron/drunkard
	name = "drunkard"
	desc = "Someone who has been thirsty since the morning."
	guest_kind = "drunkard"
	guest_status = ENTERPRISE_STATUS_RABBLE
	tipsy_share = 4
	rowdy_share = 1.5
	goals = list(
		ENTERPRISE_PATRON_GOAL_BAR,
	)
	looks = list(
		/obj/effect/mob_spawn/enterprise_guest/commoner,
		/obj/effect/mob_spawn/enterprise_guest/vagrant,
		/obj/effect/mob_spawn/enterprise_guest/miner,
	)

/mob/living/simple_animal/enterprise_patron/gambler
	name = "gambler"
	desc = "A dice cup in one hand, somebody else's luck in the other."
	guest_kind = "gambler"
	guest_status = ENTERPRISE_STATUS_RABBLE
	thief_share = 1.5
	pastimes = list("dice")
	goals = list(
		ENTERPRISE_PATRON_GOAL_BAR,
		ENTERPRISE_PATRON_GOAL_TABLE,
	)
	looks = list(
		/obj/effect/mob_spawn/enterprise_guest/gambler,
		/obj/effect/mob_spawn/enterprise_guest/gambler/female,
		/obj/effect/mob_spawn/enterprise_guest/passenger,
	)

/mob/living/simple_animal/enterprise_patron/cutpurse
	name = "shifty stranger"
	desc = "Someone whose eyes never stay on their own table."
	guest_kind = "cutpurse"
	guest_status = ENTERPRISE_STATUS_RABBLE
	thief_share = 5
	rowdy_share = 0.5
	wits = 14
	goals = list(
		ENTERPRISE_PATRON_GOAL_BAR,
		ENTERPRISE_PATRON_GOAL_TABLE,
	)
	looks = list(
		/obj/effect/mob_spawn/enterprise_guest/cutpurse,
		/obj/effect/mob_spawn/enterprise_guest/cutpurse/female,
		/obj/effect/mob_spawn/enterprise_guest/commoner/female,
	)

/mob/living/simple_animal/enterprise_patron/townsman
	name = "townsman"
	desc = "A townsman out for the evening."
	guest_kind = "townsman"
	guest_status = ENTERPRISE_STATUS_COMMON
	rowdy_share = 0.5
	goals = list(
		ENTERPRISE_PATRON_GOAL_BAR,
		ENTERPRISE_PATRON_GOAL_TABLE,
	)
	looks = list(
		/obj/effect/mob_spawn/enterprise_guest/burgess,
		/obj/effect/mob_spawn/enterprise_guest/burgess/female,
		/obj/effect/mob_spawn/enterprise_guest/tailor/female,
	)

/mob/living/simple_animal/enterprise_patron/artisan
	name = "artisan"
	desc = "A craftsman with work still under the nails."
	guest_kind = "artisan"
	guest_status = ENTERPRISE_STATUS_COMMON
	might = 13
	pastimes = list("wrestling")
	goals = list(
		ENTERPRISE_PATRON_GOAL_BAR,
		ENTERPRISE_PATRON_GOAL_ORDER,
	)
	looks = list(
		/obj/effect/mob_spawn/enterprise_guest/smith,
		/obj/effect/mob_spawn/enterprise_guest/carpenter,
		/obj/effect/mob_spawn/enterprise_guest/mason,
		/obj/effect/mob_spawn/enterprise_guest/mason/female,
	)

/mob/living/simple_animal/enterprise_patron/adventurer
	name = "adventurer"
	desc = "Somebody with more scars than coin."
	guest_kind = "adventurer"
	guest_status = ENTERPRISE_STATUS_COMMON
	might = 12
	wits = 12
	pastimes = list("wrestling", "dice")
	goals = list(
		ENTERPRISE_PATRON_GOAL_BAR,
		ENTERPRISE_PATRON_GOAL_ORDER,
		ENTERPRISE_PATRON_GOAL_ROOM,
	)
	looks = list(
		/obj/effect/mob_spawn/enterprise_guest/warrior,
		/obj/effect/mob_spawn/enterprise_guest/warrior/female,
		/obj/effect/mob_spawn/enterprise_guest/tracker,
	)

/mob/living/simple_animal/enterprise_patron/caravaneer
	name = "caravaneer"
	desc = "Someone who has not seen a proper table in a week."
	guest_kind = "caravaneer"
	guest_status = ENTERPRISE_STATUS_COMMON
	might = 12
	pastimes = list("dice")
	goals = list(
		ENTERPRISE_PATRON_GOAL_ORDER,
		ENTERPRISE_PATRON_GOAL_ROOM,
	)
	looks = list(
		/obj/effect/mob_spawn/enterprise_guest/caravaneer,
		/obj/effect/mob_spawn/enterprise_guest/caravaneer/female,
	)

/mob/living/simple_animal/enterprise_patron/guard
	name = "off-duty guard"
	desc = "A guard whose shift is over at last."
	guest_kind = "guard"
	guest_status = ENTERPRISE_STATUS_COMMON
	thief_share = 0
	might = 13
	wits = 14
	pastimes = list("wrestling")
	goals = list(
		ENTERPRISE_PATRON_GOAL_BAR,
		ENTERPRISE_PATRON_GOAL_TABLE,
	)
	looks = list(
		/obj/effect/mob_spawn/enterprise_guest/guard,
		/obj/effect/mob_spawn/enterprise_guest/guard/female,
	)

/mob/living/simple_animal/enterprise_patron/seer
	name = "fortune teller"
	desc = "Bangles, cards and a look that goes right through you."
	guest_kind = "seer"
	guest_status = ENTERPRISE_STATUS_COMMON
	rowdy_share = 0
	thief_share = 0.5
	wits = 14
	table_time = 10 MINUTES
	pastimes = list("fortune")
	goals = list(
		ENTERPRISE_PATRON_GOAL_TABLE,
	)
	looks = list(
		/obj/effect/mob_spawn/enterprise_guest/seer,
		/obj/effect/mob_spawn/enterprise_guest/seer/old,
	)

/mob/living/simple_animal/enterprise_patron/citizen
	name = "wealthy citizen"
	desc = "Good cloth, soft hands and opinions about the wine."
	guest_kind = "citizen"
	guest_status = ENTERPRISE_STATUS_RESPECTED
	goals = list(
		ENTERPRISE_PATRON_GOAL_ORDER,
	)
	looks = list(
		/obj/effect/mob_spawn/enterprise_guest/banker,
		/obj/effect/mob_spawn/enterprise_guest/banker/female,
		/obj/effect/mob_spawn/enterprise_guest/burgess/female,
	)

/mob/living/simple_animal/enterprise_patron/priest
	name = "priest"
	desc = "A servant of the gods on the road between temples."
	guest_kind = "priest"
	guest_status = ENTERPRISE_STATUS_RESPECTED
	rowdy_share = 0
	thief_share = 0
	tipsy_share = 0.5
	goals = list(
		ENTERPRISE_PATRON_GOAL_ORDER,
		ENTERPRISE_PATRON_GOAL_ROOM,
	)
	looks = list(
		/obj/effect/mob_spawn/enterprise_guest/priest,
		/obj/effect/mob_spawn/enterprise_guest/priest/female,
	)

/mob/living/simple_animal/enterprise_patron/veteran
	name = "seasoned adventurer"
	desc = "Old scars, good steel and a heavy purse."
	guest_kind = "veteran"
	guest_status = ENTERPRISE_STATUS_RESPECTED
	might = 14
	wits = 14
	pastimes = list("wrestling", "dice")
	goals = list(
		ENTERPRISE_PATRON_GOAL_BAR,
		ENTERPRISE_PATRON_GOAL_ORDER,
		ENTERPRISE_PATRON_GOAL_ROOM,
	)
	looks = list(
		/obj/effect/mob_spawn/enterprise_guest/veteran,
		/obj/effect/mob_spawn/enterprise_guest/veteran/female,
	)

/mob/living/simple_animal/enterprise_patron/knight
	name = "knight"
	desc = "Polished plate and an appetite to match."
	guest_kind = "knight"
	guest_status = ENTERPRISE_STATUS_NOBLE
	might = 15
	thief_share = 0
	pastimes = list("wrestling")
	goals = list(
		ENTERPRISE_PATRON_GOAL_ORDER,
		ENTERPRISE_PATRON_GOAL_ROOM,
	)
	looks = list(
		/obj/effect/mob_spawn/enterprise_guest/knight,
		/obj/effect/mob_spawn/enterprise_guest/knight/female,
	)

/mob/living/simple_animal/enterprise_patron/guildmaster
	name = "guildmaster"
	desc = "The head of a guild, used to the best seat in the house."
	guest_kind = "guildmaster"
	guest_status = ENTERPRISE_STATUS_NOBLE
	wits = 14
	pastimes = list("dice")
	goals = list(
		ENTERPRISE_PATRON_GOAL_ORDER,
	)
	looks = list(
		/obj/effect/mob_spawn/enterprise_guest/guildmaster,
		/obj/effect/mob_spawn/enterprise_guest/guildmaster/female,
	)
