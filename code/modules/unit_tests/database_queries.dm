/// An empty list has no rows to insert; it must not become a query, which would fail here for want of a database.
/datum/unit_test/mass_insert_nothing

/datum/unit_test/mass_insert_nothing/Run()
	TEST_ASSERT(SSdbcore.MassInsert("no_such_table", list(), duplicate_key = TRUE), "Inserting no rows should succeed without asking the database.")

/// A book that finds nothing in the database leaves one of its category instead of vanishing.
/datum/unit_test/random_book_without_database

/datum/unit_test/random_book_without_database/Run()
	for(var/book_type in list(/obj/item/book/random_book/apocrypha, /obj/item/book/random_book/myths, /obj/item/book/random_book/legends, /obj/item/book/random_book/thesis))
		var/obj/item/book/random_book/placeholder = new book_type(run_loc_floor_bottom_left)
		var/give_up = world.time + 10 SECONDS
		while(!QDELETED(placeholder) && placeholder.name == initial(placeholder.name) && world.time < give_up)
			sleep(1)
		var/obj/item/book/book = locate(/obj/item/book) in run_loc_floor_bottom_left
		TEST_ASSERT_NOTNULL(book, "[book_type] left no book.")
		TEST_ASSERT(book.name != initial(placeholder.name), "[book_type] stayed a nameless book.")
		qdel(book)

/// Overwatch waits for its lookups, so whoever it checks may have left by the time they end.
/datum/unit_test/overwatch_ignores_who_left

/datum/unit_test/overwatch_ignores_who_left/Run()
	TEST_ASSERT(!SSoverwatch.HandleClientAccessCheck(null), "Someone who left should not fail the access check.")
	TEST_ASSERT(!SSoverwatch.HandleASNbanCheck(null), "Someone who left should not fail the provider check.")

/// With the web lookup turned off, which is the default, Overwatch asks nobody about an address.
/datum/unit_test/overwatch_lookup_off

/datum/unit_test/overwatch_lookup_off/Run()
	var/datum/config_entry/flag/overwatch_web_lookup/entry = config.entries_by_type[/datum/config_entry/flag/overwatch_web_lookup]
	TEST_ASSERT(!entry.default, "The web lookup should be off by default.")
	var/old_setting = entry.config_entry_value
	var/old_active = SSoverwatch.is_active
	entry.config_entry_value = FALSE
	SSoverwatch.is_active = TRUE
	var/started = world.time
	var/response = SSoverwatch.GetAPIresponse("192.0.2.1")
	var/still_active = SSoverwatch.is_active
	entry.config_entry_value = old_setting
	SSoverwatch.is_active = old_active
	TEST_ASSERT_NULL(response, "An address was looked up with the web lookup turned off.")
	TEST_ASSERT_EQUAL(world.time, started, "The lookup waited for an answer with the web lookup turned off.")
	TEST_ASSERT(still_active, "Overwatch turned itself off over a lookup it should not have tried.")

/// The queue for later holds nobody who left, nobody twice, and stays empty when there will be no later.
/datum/unit_test/overwatch_queue_forgets

/datum/unit_test/overwatch_queue_forgets/Run()
	var/datum/config_entry/flag/sql_enabled/entry = config.entries_by_type[/datum/config_entry/flag/sql_enabled]
	var/old_setting = entry.config_entry_value
	var/list/old_queue = SSoverwatch.postponed_client_queue
	var/datum/stand_in = allocate(/datum) // A test has no client
	SSoverwatch.postponed_client_queue = list(null, null)
	entry.config_entry_value = TRUE
	SSoverwatch.postpone_check(stand_in)
	SSoverwatch.postpone_check(stand_in)
	var/with_database = length(SSoverwatch.postponed_client_queue)
	entry.config_entry_value = FALSE
	SSoverwatch.postpone_check(stand_in)
	var/without_database = length(SSoverwatch.postponed_client_queue)
	entry.config_entry_value = old_setting
	SSoverwatch.postponed_client_queue = old_queue
	TEST_ASSERT_EQUAL(with_database, 1, "The queue should hold the one person who is here, once.")
	TEST_ASSERT_EQUAL(without_database, 0, "Without a database nobody should be queued.")

/// The staff's note panel asks for a picture for each severity a note can have.
/datum/unit_test/note_severity_pictures

/datum/unit_test/note_severity_pictures/Run()
	for(var/severity in list("high", "medium", "minor", "none"))
		TEST_ASSERT(SSassets.transport.get_asset_url("[severity]_button.png"), "There is no picture for a note of severity [severity].")
