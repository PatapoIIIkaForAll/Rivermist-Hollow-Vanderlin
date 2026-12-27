/// Egg production: what an egg costs its carrier, and the draught that stops it.
/datum/unit_test/egg_laying
	abstract_type = /datum/unit_test/egg_laying

/datum/unit_test/egg_laying/proc/make_harpy()
	var/mob/living/carbon/human/harpy = allocate(/mob/living/carbon/human)
	harpy.set_species(/datum/species/harpy)
	harpy.gender = FEMALE
	harpy.give_genitals()
	harpy.set_nutrition(NUTRITION_LEVEL_WELL_FED)
	harpy.set_hydration(HYDRATION_LEVEL_HYDRATED)
	return harpy

/// Runs the womb's egg clock out and lets it form an egg if it would.
/datum/unit_test/egg_laying/proc/let_egg_form(obj/item/organ/genitals/filling_organ/womb/womb)
	womb.next_oviposition_egg_generation = max(world.time - 1, 1)
	return womb.try_generate_oviposition_egg()

/// An egg costs a harpy a sliver of food and no water, however many her nest holds, and nothing at all by default.
/datum/unit_test/egg_laying/costs_little

/datum/unit_test/egg_laying/costs_little/Run()
	var/mob/living/carbon/human/harpy = make_harpy()
	var/obj/item/organ/genitals/filling_organ/womb/womb = harpy.get_womb()
	TEST_ASSERT(womb && HAS_TRAIT(harpy, TRAIT_EGG_LAYER), "Test setup: the harpy should have an egg-laying womb.")

	TEST_ASSERT(let_egg_form(womb), "A fed harpy should form an egg.")
	TEST_ASSERT_EQUAL(harpy.nutrition, NUTRITION_LEVEL_WELL_FED, "An egg should cost nothing without the resource-dependent yield.")

	womb.resource_dependent_yield = TRUE
	for(var/nest_size in list(2, 12, OVI_EGG_MAX_CLUTCH))
		womb.oviposition_egg_production_limit = nest_size
		for(var/obj/item/oviposition_egg/egg as anything in womb.get_oviposition_eggs())
			qdel(egg)
		harpy.set_nutrition(NUTRITION_LEVEL_WELL_FED)
		TEST_ASSERT(let_egg_form(womb), "A fed harpy with room for [nest_size] eggs should form one.")
		var/cost = NUTRITION_LEVEL_WELL_FED - harpy.nutrition
		TEST_ASSERT(cost > 0 && cost <= 10, "With room for [nest_size] eggs one cost [cost] nutrition; it should cost a little, at most 10.")
	TEST_ASSERT_EQUAL(harpy.hydration, HYDRATION_LEVEL_HYDRATED, "Forming eggs should never cost water.")

/// The Quiet Nest Draught stops new eggs for an hour and keeps the ones inside; a Brimming Draught ends it sooner.
/datum/unit_test/egg_laying/draught_stops_womb

/datum/unit_test/egg_laying/draught_stops_womb/Run()
	var/mob/living/carbon/human/harpy = make_harpy()
	var/obj/item/organ/genitals/filling_organ/womb/womb = harpy.get_womb()
	TEST_ASSERT(let_egg_form(womb), "Test setup: the harpy should form an egg.")

	// Neither draught may depend on the fluid potion preference for this.
	harpy.set_cached_erp_preferences(list(/datum/erp_preference/boolean/allow_fluid_potions = FALSE))
	harpy.reagents.add_reagent(/datum/reagent/fluid_potion/quiet_nest, 10)
	var/datum/reagent/draught = harpy.reagents.has_reagent(/datum/reagent/fluid_potion/quiet_nest)
	draught.on_mob_life(harpy, 1)
	TEST_ASSERT(HAS_TRAIT(harpy, TRAIT_STILLED_NEST), "A sip should still the nest.")
	var/datum/status_effect/buff/quiet_nest/stilled = harpy.has_status_effect(/datum/status_effect/buff/quiet_nest)
	TEST_ASSERT_EQUAL(stilled?.duration - world.time, 1 HOURS, "The nest should stay still for an hour.")
	stilled.duration = world.time + 1 MINUTES
	harpy.reagents.add_reagent(/datum/reagent/fluid_potion/quiet_nest, 10)
	draught = harpy.reagents.has_reagent(/datum/reagent/fluid_potion/quiet_nest)
	draught.on_mob_life(harpy, 1)
	TEST_ASSERT_EQUAL(stilled.duration - world.time, 1 HOURS, "Another sip should start the hour over.")
	TEST_ASSERT(!let_egg_form(womb), "A stilled nest should form no egg.")
	TEST_ASSERT_EQUAL(length(womb.get_oviposition_eggs()), 1, "The egg already inside should stay.")

	var/datum/reagent/fluid_potion/surge/brimming = new
	brimming.try_take_effect(harpy)
	TEST_ASSERT(!HAS_TRAIT(harpy, TRAIT_STILLED_NEST), "A Brimming Draught should wake the nest.")
	TEST_ASSERT(!womb.try_generate_oviposition_egg(), "A woken nest should start its next egg from scratch.")
	TEST_ASSERT(let_egg_form(womb), "A woken nest should form eggs again.")
	qdel(brimming)

/// An ovipositor stops growing eggs too, and the draught does nothing to a body that forms none.
/datum/unit_test/egg_laying/draught_stops_ovipositor

/datum/unit_test/egg_laying/draught_stops_ovipositor/proc/pass_time(datum/component/ovipositor/ovipositor)
	for(var/tick in 1 to 6)
		COOLDOWN_RESET(ovipositor, egg_timer)
		ovipositor.handle_life(2)

/datum/unit_test/egg_laying/draught_stops_ovipositor/Run()
	var/mob/living/carbon/human/body = allocate(/mob/living/carbon/human)
	var/datum/reagent/fluid_potion/quiet_nest/draught = new
	draught.try_take_effect(body)
	TEST_ASSERT(!body.has_status_effect(/datum/status_effect/buff/quiet_nest), "A body that forms no eggs should get no effect.")

	ensure_typed_ovipositor(body, OVI_EGG_NORMAL, 1, 4, 0)
	var/datum/component/ovipositor/ovipositor = get_working_ovipositor(body)
	pass_time(ovipositor)
	var/grown = ovipositor.eggs_stored
	TEST_ASSERT(grown > 0, "Test setup: the ovipositor should grow eggs.")
	draught.try_take_effect(body)
	ovipositor.eggs_stored = 1
	pass_time(ovipositor)
	TEST_ASSERT_EQUAL(ovipositor.eggs_stored, 1, "A stilled ovipositor should keep its egg and grow no more.")
	body.remove_status_effect(/datum/status_effect/buff/quiet_nest)
	pass_time(ovipositor)
	TEST_ASSERT(ovipositor.eggs_stored > 1, "A woken ovipositor should grow eggs again.")
	qdel(draught)
