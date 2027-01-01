/// Every real vagina comes with exactly one hidden womb, on every spawn path, and never two.

/datum/unit_test/womb_pairs_with_vagina_on_every_species/Run()
	var/checked = 0
	for(var/species_type in subtypesof(/datum/species))
		var/datum/species/species = new species_type
		var/has_vagina_customizer = FALSE
		for(var/customizer_type in species.customizers)
			if(ispath(customizer_type, /datum/customizer/organ/genitals/vagina))
				has_vagina_customizer = TRUE
				break
		qdel(species)
		if(!has_vagina_customizer)
			continue
		var/mob/living/carbon/human/body = allocate(/mob/living/carbon/human)
		body.set_species(species_type)
		// Some species build genitals on gain; whatever arrived, wombs and vaginas must match one to one.
		TEST_ASSERT_EQUAL(length(body.getorganslotlist(ORGAN_SLOT_WOMB)), length(body.getorganslotlist(ORGAN_SLOT_VAGINA)), "[species_type]: a womb must exist exactly when a vagina does.")
		body.gender = FEMALE
		body.give_genitals()
		TEST_ASSERT_EQUAL(length(body.getorganslotlist(ORGAN_SLOT_VAGINA)), 1, "[species_type]: give_genitals should give one vagina.")
		TEST_ASSERT_EQUAL(length(body.getorganslotlist(ORGAN_SLOT_WOMB)), 1, "[species_type]: the vagina should bring exactly one womb.")
		var/obj/item/organ/genitals/filling_organ/womb/womb = body.get_womb()
		TEST_ASSERT(!womb.visible_organ && isnull(womb.get_render_key_state()), "[species_type]: the womb must stay hidden and out of the render key.")
		checked += 1
	TEST_ASSERT(checked >= 30, "Expected to check most species, checked only [checked].")

/datum/unit_test/womb_regenerates_from_dna/Run()
	var/mob/living/carbon/human/body = allocate(/mob/living/carbon/human)
	body.gender = FEMALE
	var/datum/organ_dna/vagina/vagina_dna = new
	vagina_dna.organ_type = /obj/item/organ/genitals/filling_organ/vagina
	body.dna.organ_dna[ORGAN_SLOT_VAGINA] = vagina_dna
	var/datum/organ_dna/womb/womb_dna = new
	womb_dna.organ_type = /obj/item/organ/genitals/filling_organ/womb
	womb_dna.fertility = FALSE
	body.dna.organ_dna[ORGAN_SLOT_WOMB] = womb_dna
	body.dna.species.regenerate_organs(body, null, TRUE, null, null)
	TEST_ASSERT_EQUAL(length(body.getorganslotlist(ORGAN_SLOT_VAGINA)), 1, "DNA should yield one vagina.")
	TEST_ASSERT_EQUAL(length(body.getorganslotlist(ORGAN_SLOT_WOMB)), 1, "DNA should yield one womb, with no extra from the pairing hook.")
	var/obj/item/organ/genitals/filling_organ/womb/womb = body.get_womb()
	TEST_ASSERT(!womb.fertility, "The womb should take fertility from its DNA.")
	TEST_ASSERT(!body.is_fertile(), "The body's fertility is read from the womb.")

	// A heal regenerates without prefs and must keep the womb it finds, contents and all.
	body.dna.species.regenerate_organs(body, null, TRUE, null, null)
	TEST_ASSERT_EQUAL(length(body.getorganslotlist(ORGAN_SLOT_WOMB)), 1, "A heal should leave exactly one womb.")
	TEST_ASSERT_EQUAL(body.get_womb(), womb, "A heal should keep the same womb.")
	TEST_ASSERT(!womb.fertility, "A kept womb keeps its fertility.")

/datum/unit_test/womb_survives_gender_potion_round_trip/Run()
	var/mob/living/carbon/human/body = allocate(/mob/living/carbon/human)
	body.gender = FEMALE
	body.give_genitals()
	var/obj/item/organ/genitals/filling_organ/womb/womb = body.get_womb()
	TEST_ASSERT_NOTNULL(womb, "A female NPC body should start with a womb.")

	body.gender = MALE
	TEST_ASSERT(body.apply_gender_potion_genital_change(FEMALE), "The potion should swap to the masculine set.")
	TEST_ASSERT_NULL(body.getorganslot(ORGAN_SLOT_VAGINA), "The masculine set should drop the vagina.")
	TEST_ASSERT_NULL(body.getorganslot(ORGAN_SLOT_WOMB), "The womb should leave with the vagina.")

	body.gender = FEMALE
	TEST_ASSERT(body.apply_gender_potion_genital_change(MALE), "The potion should restore the feminine set.")
	TEST_ASSERT_EQUAL(length(body.getorganslotlist(ORGAN_SLOT_VAGINA)), 1, "The restore should bring back one vagina.")
	TEST_ASSERT_EQUAL(length(body.getorganslotlist(ORGAN_SLOT_WOMB)), 1, "The restore should bring back exactly one womb.")
	TEST_ASSERT_EQUAL(body.get_womb(), womb, "The stored womb should come back, not a new one.")

/// Seed must reach a womb that already holds eggs or an embryo, or nothing in it could ever be fertilized.
/datum/unit_test/womb_seed
	abstract_type = /datum/unit_test/womb_seed

/datum/unit_test/womb_seed/proc/make_body(gender)
	var/mob/living/carbon/human/body = allocate(/mob/living/carbon/human)
	body.gender = gender
	body.give_genitals()
	return body

/datum/unit_test/womb_seed/proc/add_egg(mob/living/carbon/human/mother, egg_type)
	var/obj/item/oviposition_egg/egg = new
	egg.set_egg_type(egg_type)
	egg.set_oviposition_mother(mother)
	SEND_SIGNAL(mother.get_womb(), COMSIG_BODYSTORAGE_TRY_INSERT, egg, STORAGE_LAYER_DEEP, FALSE, TRUE)
	return egg

/// Puts [amount] units of the father's seed in the vagina, then runs [steps] intake intervals.
/datum/unit_test/womb_seed/proc/inseminate(mob/living/carbon/human/father, mob/living/carbon/human/mother, amount = 7, steps = 5)
	var/obj/item/organ/genitals/filling_organ/testicles/testicles = father.getorganslot(ORGAN_SLOT_TESTICLES)
	var/obj/item/organ/genitals/filling_organ/vagina/vagina = mother.getorganslot(ORGAN_SLOT_VAGINA)
	var/obj/item/organ/genitals/filling_organ/womb/womb = mother.get_womb()
	testicles.reagents.trans_to(vagina, amount, transfered_by = father, method = INGEST)
	for(var/step in 1 to steps)
		COOLDOWN_RESET(vagina, womb_intake_cooldown)
		COOLDOWN_RESET(vagina, liquidcd)
		COOLDOWN_RESET(womb, liquidcd)
		vagina.process_fluids(20)
		womb.process_fluids(20)

/datum/unit_test/womb_seed/fertilizes_stored_eggs/Run()
	for(var/egg_count in list(1, 6))
		var/mob/living/carbon/human/mother = make_body(FEMALE)
		var/mob/living/carbon/human/father = make_body(MALE)
		var/obj/item/organ/genitals/filling_organ/womb/womb = mother.get_womb()
		for(var/i in 1 to egg_count)
			add_egg(mother, OVI_EGG_NORMAL)
		TEST_ASSERT_EQUAL(length(womb.get_oviposition_eggs(FALSE)), egg_count, "The womb should hold every egg.")
		inseminate(father, mother)
		TEST_ASSERT(womb.get_virile_seed_units() >= CONCEPTION_MIN_SEED, "Seed should reach a womb holding [egg_count] eggs, found [womb.get_virile_seed_units()] units.")
		// A quickened carrier conceives for sure, so the roll cannot fail by chance.
		mother.reagents.add_reagent(/datum/reagent/medicine/pregplus, 5)
		TEST_ASSERT(womb.roll_conception(), "Seed in a womb holding [egg_count] eggs should fertilize one.")
		TEST_ASSERT_EQUAL(length(womb.get_oviposition_eggs(TRUE)), 1, "Exactly one of [egg_count] eggs should start growing.")

/datum/unit_test/womb_seed/stays_when_an_egg_forms/Run()
	var/mob/living/carbon/human/mother = make_body(FEMALE)
	var/mob/living/carbon/human/father = make_body(MALE)
	var/obj/item/organ/genitals/filling_organ/womb/womb = mother.get_womb()
	inseminate(father, mother)
	var/before = womb.get_virile_seed_units()
	TEST_ASSERT(before >= CONCEPTION_MIN_SEED, "Seed should reach an empty womb, found [before] units.")
	add_egg(mother, OVI_EGG_NORMAL)
	womb.process_fluids(2)
	TEST_ASSERT(womb.get_virile_seed_units() >= CONCEPTION_MIN_SEED, "A new egg should not push all the seed back out.")

/datum/unit_test/womb_seed/reaches_past_an_embryo/Run()
	var/mob/living/carbon/human/mother = make_body(FEMALE)
	var/mob/living/carbon/human/father = make_body(MALE)
	var/obj/item/organ/genitals/filling_organ/womb/womb = mother.get_womb()
	var/obj/item/oviposition_egg/embryo = add_egg(mother, OVI_EGG_EMBRYO)
	womb.start_oviposition_egg_growth(embryo, father, /mob/living/carbon/human, TRUE)
	TEST_ASSERT(womb.has_oviposition_pregnancy(), "The embryo should be growing.")
	inseminate(father, mother)
	TEST_ASSERT(womb.get_virile_seed_units() >= CONCEPTION_MIN_SEED, "Seed should reach a womb with an embryo, found [womb.get_virile_seed_units()] units.")

/// Gives a clientless body the mind of a player who logged out.
/datum/unit_test/womb_seed/proc/make_player_body(gender, key)
	var/mob/living/carbon/human/body = make_body(gender)
	var/datum/mind/player_mind = allocate(/datum/mind, key)
	player_mind.current = body
	body.mind = player_mind
	return body

/datum/unit_test/womb_seed/proc/drop_mind(mob/living/body)
	if(!body.mind)
		return
	body.mind.current = null
	body.mind = null

/// The mother has "Allow mob breeding" off, so only seed from a player may be recorded.
/datum/unit_test/womb_seed/proc/seed_counts_from(mob/living/carbon/human/father)
	var/mob/living/carbon/human/mother = make_player_body(FEMALE, "womb-seed-mother")
	inseminate(father, mother)
	var/obj/item/organ/genitals/filling_organ/womb/womb = mother.get_womb()
	. = womb.get_virile_seed_units() >= CONCEPTION_MIN_SEED ? LAZYLEN(womb.seed_ledger) : null
	drop_mind(mother)

/datum/unit_test/womb_seed/counts_logged_out_players/Run()
	var/mob/living/carbon/human/logged_out = make_player_body(MALE, "womb-seed-father")
	var/counts = seed_counts_from(logged_out)
	drop_mind(logged_out)
	TEST_ASSERT_EQUAL(counts, 1, "A logged-out player should still father.")

	// A transformation or a new body takes the mind along and leaves only the cached preferences.
	var/mob/living/carbon/human/moved_on = make_body(MALE)
	moved_on.set_cached_erp_preferences(list(/datum/erp_preference/boolean/allow_mob_breeding = FALSE))
	TEST_ASSERT_EQUAL(seed_counts_from(moved_on), 1, "A body its player has left should still father.")

/datum/unit_test/womb_seed/still_asks_before_mobs_breed/Run()
	TEST_ASSERT_EQUAL(seed_counts_from(make_body(MALE)), 0, "An NPC should not father while mob breeding is off.")

	var/mob/living/carbon/human/risen = make_player_body(MALE, "womb-seed-risen")
	risen.ai_controller = new /datum/ai_controller/zombie(risen)
	var/counts = seed_counts_from(risen)
	QDEL_NULL(risen.ai_controller)
	drop_mind(risen)
	TEST_ASSERT_EQUAL(counts, 0, "A player's body that an AI runs should not father while mob breeding is off.")
