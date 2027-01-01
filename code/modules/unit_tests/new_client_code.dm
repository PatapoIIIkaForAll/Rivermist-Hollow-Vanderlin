#define TEST_CODE_SECRET "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"

/// The new client's server works these out on its own; both sides must agree to the letter.
/datum/unit_test/new_client_code_vectors

/datum/unit_test/new_client_code_vectors/Run()
	var/other_secret = "f0e1d2c3b4a5968778695a4b3c2d1e0ff0e1d2c3b4a5968778695a4b3c2d1e0f"
	TEST_ASSERT_EQUAL(new_client_code(TEST_CODE_SECRET, "adamarsh", 9857), "VFCHZ-KEGEN-6H0RG-0DMY0", "First vector.")
	TEST_ASSERT_EQUAL(new_client_code(TEST_CODE_SECRET, "adamarsh", 9858), "N465P-MWNX2-VZES0-FCB9N", "The next day.")
	TEST_ASSERT_EQUAL(new_client_code(TEST_CODE_SECRET, "adamarsi", 9857), "F64E2-KT4MB-6QYBN-S3C3W", "Another name.")
	TEST_ASSERT_EQUAL(new_client_code(TEST_CODE_SECRET, "x1", 0), "SFQSW-MFYPN-KNHPW-ZP0NK", "A short name on day zero.")
	TEST_ASSERT_EQUAL(new_client_code(TEST_CODE_SECRET, "abcdefghijklmnopqrstuvwxyz0123456789", 10000), "R1E9M-MJPY6-09Q2F-AS374", "A long name.")
	TEST_ASSERT_EQUAL(new_client_code(other_secret, "adamarsh", 9857), "KY2MP-0YCDF-A9VMB-PYW90", "Another secret.")

/// Guests and keys that cannot be a name in the new client get a reason instead of a code.
/datum/unit_test/new_client_code_refusals

/datum/unit_test/new_client_code_refusals/Run()
	var/static/regex/code_format = regex(@"[0-9A-Z]{5}-[0-9A-Z]{5}-[0-9A-Z]{5}-[0-9A-Z]{5}")
	TEST_ASSERT(findtext(new_client_code_page(TEST_CODE_SECRET, "Adam Arsh", 9857), "VFCHZ-KEGEN-6H0RG-0DMY0"), "A normal key should get the code of its ckey.")
	for(var/key in list("Guest-2205320793", "adam@arsh", "@adamarsh", "a", "-!-"))
		TEST_ASSERT(new_client_code_refusal(key), "[key] should be told why there is no code.")
		TEST_ASSERT(!code_format.Find(new_client_code_page(TEST_CODE_SECRET, key, 9857)), "[key] should not get a code.")
	TEST_ASSERT(!code_format.Find(new_client_code_page("", "Adam Arsh", 9857)), "Without a secret nobody should get a code.")

/// The secret stays out of View Variables, and a malformed one is dropped instead of being refused with a log line that quotes it.
/datum/unit_test/new_client_code_secret_entry

/datum/unit_test/new_client_code_secret_entry/Run()
	var/datum/config_entry/string/new_client_code_secret/entry = config.entries_by_type[/datum/config_entry/string/new_client_code_secret]
	var/old_secret = entry.config_entry_value
	TEST_ASSERT(entry.ValidateAndSet(" [uppertext(TEST_CODE_SECRET)] "), "A good secret should be accepted.")
	TEST_ASSERT_EQUAL(entry.config_entry_value, TEST_CODE_SECRET, "A good secret should be kept in lower case.")
	TEST_ASSERT(!entry.can_vv_get(NAMEOF(entry, config_entry_value)), "View Variables should not show the secret.")
	TEST_ASSERT(!entry.vv_edit_var(NAMEOF(entry, config_entry_value), TEST_CODE_SECRET), "View Variables should not change the secret.")
	TEST_ASSERT(!entry.vv_edit_var(NAMEOF(entry, protection), NONE), "View Variables should not lift the protection.")
	for(var/bad_secret in list("[TEST_CODE_SECRET]0", copytext(TEST_CODE_SECRET, 2), "g[copytext(TEST_CODE_SECRET, 2)]", ""))
		TEST_ASSERT(entry.ValidateAndSet(bad_secret), "A malformed secret must not be refused: the loader would write it to the log.")
		TEST_ASSERT_EQUAL(entry.config_entry_value, "", "A malformed secret should leave none.")
	entry.config_entry_value = old_secret

#undef TEST_CODE_SECRET
