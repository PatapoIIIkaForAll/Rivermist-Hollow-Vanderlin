/// Staff tools must not reach the global procs that read, list, write or delete a file by the caller's path.
/datum/unit_test/admin_proccall_files

/// Calls a global proc as a staff member would. The wrapper forgets the requester after each call and refuses everything without one.
/datum/unit_test/admin_proccall_files/proc/staff_call(proc_name, list/arguments)
	GLOB.AdminProcrequester = "unittest"
	try
		return WrapAdminProcCall(GLOBAL_PROC, proc_name, arguments)
	catch(var/exception/error)
		return "ran into [error.name]"

/datum/unit_test/admin_proccall_files/Run()
	var/list/restricted = list(
		"CallAsync",
		"artifact_read_preset_file",
		"character_creator_delete_export",
		"check_strings",
		"file2book",
		"file2list",
		"generate_and_hash_rsc_file",
		"load_map_config",
		"load_strings_file",
		"pathwalk",
		"rmh_private_decode",
		"rustg_read_toml_file",
		"send_exported_map",
		"start_log",
		"strings",
		"strings_replacement",
		"twitterize",
		"universal_icon_from_list",
	)
	var/test_file = "data/admin_proccall_files_test.txt"
	fdel(test_file)
	text2file("first\nsecond", test_file)

	var/old_requester = GLOB.AdminProcrequester
	var/list/failures = list()
	if(staff_call("_length", list("four")) != 4)
		failures += "An ordinary global proc should still run from the staff tools."
	for(var/proc_name in restricted)
		if(!text2path("/proc/[proc_name]"))
			failures += "/proc/[proc_name] no longer exists; update the list in WrapAdminProcCall()."
			continue
		for(var/spelling in list(proc_name, "/proc/[proc_name]"))
			// The wrapper records every call it lets through.
			GLOB.LastAdminCalledProc = "none"
			var/result = staff_call(spelling, list(test_file))
			if(!isnull(result) || GLOB.LastAdminCalledProc != "none")
				failures += "A staff proc call of [spelling] should be refused."
	GLOB.AdminProcrequester = old_requester

	var/list/lines = file2list(test_file)
	if(lines[1] != "first" || lines[2] != "second")
		failures += "The game's own call of file2list() should still read the file."
	fdel(test_file)
	for(var/failure in failures)
		TEST_FAIL(failure)
