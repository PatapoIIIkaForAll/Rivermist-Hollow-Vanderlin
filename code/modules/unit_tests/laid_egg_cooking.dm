/// Plain shelled eggs a body laid count as a hen's egg in recipes; creature eggs and eggs with young inside do not.
/datum/unit_test/laid_egg_recipe_type

/datum/unit_test/laid_egg_recipe_type/Run()
	var/hen_egg = /obj/item/reagent_containers/food/snacks/egg
	var/obj/item/oviposition_egg/egg = allocate(/obj/item/oviposition_egg)
	for(var/kind in list(OVI_EGG_NORMAL, OVI_EGG_AVIAN, OVI_EGG_HARPY))
		egg.set_egg_type(kind)
		TEST_ASSERT_EQUAL(egg.get_recipe_type(), hen_egg, "[kind]: a plain shelled egg should cook as a hen's egg.")
		TEST_ASSERT(egg.reagents.has_reagent(/datum/reagent/consumable/eggyolk, 3), "[kind]: a plain shelled egg should hold a yolk.")
		TEST_ASSERT(length(egg.get_preparation_lines()), "[kind]: examining the egg should list what it cooks into.")
	for(var/kind in list(OVI_EGG_SOFTSHELL, OVI_EGG_PARASITIC, OVI_EGG_SPIDER, OVI_EGG_BOG_BUG, OVI_EGG_TENTACLE, OVI_EGG_MANEATER, OVI_EGG_EMBRYO, OVI_EGG_LEECH, OVI_EGG_MOTHBUG))
		egg.set_egg_type(kind)
		TEST_ASSERT_EQUAL(egg.get_recipe_type(), egg.type, "[kind]: a creature egg should not cook as a hen's egg.")

	egg.set_egg_type(OVI_EGG_AVIAN)
	egg.hold_gestation(null, null, TRUE)
	TEST_ASSERT_EQUAL(egg.get_recipe_type(), egg.type, "An egg with young inside should not cook.")
	egg.clear_gestation_hold()
	TEST_ASSERT_EQUAL(egg.get_recipe_type(), hen_egg, "An egg that lost its young should cook again.")

/// A harpy's egg fries on a lit hearth into the same dish a hen's egg does.
/datum/unit_test/laid_egg_fries_in_pan

/datum/unit_test/laid_egg_fries_in_pan/Run()
	var/obj/machinery/light/fueled/hearth/hearth = allocate(/obj/machinery/light/fueled/hearth)
	hearth.on = TRUE
	var/obj/item/cooking/pan/pan = allocate(/obj/item/cooking/pan)
	pan.forceMove(hearth)
	var/obj/item/oviposition_egg/egg = allocate(/obj/item/oviposition_egg)
	egg.set_egg_type(OVI_EGG_AVIAN)
	TEST_ASSERT(SEND_SIGNAL(pan, COMSIG_TRY_STORAGE_INSERT, egg, null, TRUE, TRUE), "The pan should take a harpy's egg.")

	var/datum/component/container_craft/crafting = pan.GetComponent(/datum/component/container_craft)
	crafting.attempt_crafts(pan, null)
	var/datum/container_craft_operation/frying
	for(var/datum/container_craft_operation/operation as anything in GLOB.active_container_crafts)
		if(operation.crafter == pan)
			frying = operation
			break
	TEST_ASSERT_NOTNULL(frying, "The egg should start to fry.")
	TEST_ASSERT(istype(frying.recipe, /datum/container_craft/pan/egg), "The egg should fry as an egg, not as [frying.recipe.name].")
	TEST_ASSERT(egg in frying.stored_items, "The frying should reserve the egg.")
	TEST_ASSERT_EQUAL(egg.icon_state, "rawegg", "The egg should look cracked in the pan.")
	TEST_ASSERT(frying.add_progress(frying.target_time), "A lit hearth should let the frying go on.")
	frying.process()

	TEST_ASSERT(QDELETED(egg), "The frying should use up the egg.")
	var/obj/item/reagent_containers/food/snacks/cooked/egg/fried = locate() in pan
	TEST_ASSERT_NOTNULL(fried, "The pan should hold a fried egg.")
	TEST_ASSERT(fried.reagents.has_reagent(/datum/reagent/consumable/eggyolk), "The yolk should end up in the dish.")

/// Table recipes and pie fillings take a harpy's egg, and it cracks into a vessel.
/datum/unit_test/laid_egg_worked_by_hand

/datum/unit_test/laid_egg_worked_by_hand/Run()
	var/turf/cook_spot = run_loc_floor_bottom_left
	var/turf/table_spot = locate(cook_spot.x + 1, cook_spot.y, cook_spot.z)
	var/mob/living/carbon/human/cook = allocate(/mob/living/carbon/human, cook_spot)
	cook.set_skillrank(/datum/attribute/skill/craft/cooking/baking, SKILL_RANK_MASTER)
	// Lucky enough never to fumble.
	cook.set_stat_modifier("unit_test", STATKEY_LCK, 10)
	allocate(/obj/structure/table/wood, table_spot)

	var/obj/item/reagent_containers/food/snacks/butterdough_slice/dough = allocate(/obj/item/reagent_containers/food/snacks/butterdough_slice, table_spot)
	var/obj/item/oviposition_egg/egg = allocate(/obj/item/oviposition_egg, cook_spot)
	egg.set_egg_type(OVI_EGG_AVIAN)
	cook.put_in_active_hand(egg)
	var/datum/repeatable_crafting_recipe/cooking/raw_griddle_cake/griddlecake = locate() in cook.try_repeatable_craft(dough, egg)
	TEST_ASSERT_NOTNULL(griddlecake, "Dough and a harpy's egg on a table should offer a griddlecake.")
	griddlecake.start_recipe(dough, egg, cook)
	TEST_ASSERT(QDELETED(egg) && QDELETED(dough), "The griddlecake should use up the egg and the dough.")
	var/obj/item/reagent_containers/food/snacks/foodbase/griddlecake_raw/cake = locate() in (cook.held_items + cook_spot.contents + table_spot.contents)
	TEST_ASSERT_NOTNULL(cake, "The egg and the dough should make a raw griddlecake.")
	qdel(cake)

	// Recipes started on a structure go through the same matching.
	var/obj/item/oviposition_egg/offering = allocate(/obj/item/oviposition_egg, cook_spot)
	offering.set_egg_type(OVI_EGG_HARPY)
	cook.try_repeatable_craft(locate(/obj/structure/table) in table_spot, offering)

	var/obj/item/reagent_containers/food/snacks/foodbase/piebottom/crust = allocate(/obj/item/reagent_containers/food/snacks/foodbase/piebottom, table_spot)
	var/datum/orderless_slapcraft/food/pie/meat/pie = new(null, crust)
	TEST_ASSERT(pie.check_start(offering, crust, cook), "A harpy's egg should start a meat pie.")
	TEST_ASSERT(pie.try_process_item(offering, cook), "A harpy's egg should go into a meat pie.")
	TEST_ASSERT_EQUAL(length(pie.requirements), 1, "The egg should fill the pie's egg slot and leave the mince.")
	qdel(pie)

	var/obj/item/oviposition_egg/cracked = allocate(/obj/item/oviposition_egg, cook_spot)
	cracked.set_egg_type(OVI_EGG_AVIAN)
	var/obj/item/reagent_containers/glass/carafe/carafe = allocate(/obj/item/reagent_containers/glass/carafe, cook_spot)
	carafe.reagents.clear_reagents()
	TEST_ASSERT_EQUAL(carafe.item_interaction(cook, cracked, list()), ITEM_INTERACT_SUCCESS, "A harpy's egg should crack into a carafe.")
	TEST_ASSERT(carafe.reagents.has_reagent(/datum/reagent/consumable/eggyolk, 3), "The yolk should end up in the carafe.")

/// An egg clicked onto a pot goes in whole and boils into egg soup, a hen's and a harpy's alike.
/datum/unit_test/laid_egg_boils_into_soup

/datum/unit_test/laid_egg_boils_into_soup/Run()
	var/mob/living/carbon/human/cook = allocate(/mob/living/carbon/human)
	for(var/egg_path in list(/obj/item/reagent_containers/food/snacks/egg, /obj/item/oviposition_egg))
		var/obj/machinery/light/fueled/hearth/hearth = allocate(/obj/machinery/light/fueled/hearth)
		hearth.on = TRUE
		var/obj/item/reagent_containers/glass/bucket/pot/pot = allocate(/obj/item/reagent_containers/glass/bucket/pot)
		var/obj/item/egg = allocate(egg_path)
		cook.put_in_active_hand(egg)
		egg.melee_attack_chain(cook, pot)
		TEST_ASSERT_EQUAL(egg.loc, pot, "[egg_path]: an egg clicked onto a pot should go in whole.")

		var/datum/container_craft/cooking/egg_soup/soup = GLOB.container_craft_to_singleton[/datum/container_craft/cooking/egg_soup]
		pot.reagents.clear_reagents()
		for(var/reagent_type in soup.reagent_requirements)
			pot.reagents.add_reagent(reagent_type, soup.reagent_requirements[reagent_type])
		pot.reagents.chem_temp = soup.required_chem_temp + 10
		pot.forceMove(hearth)
		var/datum/component/container_craft/crafting = pot.GetComponent(/datum/component/container_craft)
		crafting.attempt_crafts(pot, null)
		var/datum/container_craft_operation/boiling
		for(var/datum/container_craft_operation/operation as anything in GLOB.active_container_crafts)
			if(operation.crafter == pot)
				boiling = operation
				break
		TEST_ASSERT_EQUAL(boiling?.recipe, soup, "[egg_path]: the egg should start to boil into egg soup.")
		TEST_ASSERT(boiling.add_progress(boiling.target_time), "[egg_path]: a hot pot should let the soup boil on.")
		boiling.process()
		TEST_ASSERT(QDELETED(egg), "[egg_path]: the soup should use up the egg.")
		TEST_ASSERT(pot.reagents.has_reagent(/datum/reagent/consumable/soup/egg), "[egg_path]: the pot should hold egg soup.")
