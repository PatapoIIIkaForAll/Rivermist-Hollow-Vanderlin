GLOBAL_DATUM(enterprise_check_run, /datum/enterprise_check_run)

/datum/enterprise_check_run
	var/list/plan = list()
	var/list/results = list()
	var/running = FALSE
	var/stopped = FALSE
	var/current
	var/current_ru
	var/started_at = 0
	var/seconds = 0
	var/datum/enterprise/shown_in

/datum/enterprise_check_run/New(datum/enterprise/shown_in)
	src.shown_in = shown_in
	var/list/wanted = splittext(world.params["checks"] || "", ",")
	for(var/place in list(CHECK_ON_PAPER, CHECK_ON_POLYGON, CHECK_ON_PREMISES))
		for(var/datum/enterprise/enterprise_type as anything in subtypesof(/datum/enterprise))
			if(IS_ABSTRACT(enterprise_type))
				continue
			for(var/datum/enterprise_check/check_type as anything in subtypesof(/datum/enterprise_check))
				if(!IS_ABSTRACT(check_type) && (initial(check_type.place) & place) && is_wanted(check_type, wanted))
					plan += list(list(enterprise_type, check_type, place))

/datum/enterprise_check_run/proc/is_wanted(datum/enterprise_check/check_type, list/wanted)
	if(!length(wanted) || !length(wanted[1]))
		return !findtext("[check_type]", "/live/") && (CHECK_SLOW_TOO || !initial(check_type.slow))
	for(var/word in wanted)
		if(findtext("[check_type]", "/enterprise_check/[word]"))
			return TRUE
	return FALSE

/datum/enterprise_check_run/Destroy()
	shown_in = null
	if(GLOB.enterprise_check_run == src)
		GLOB.enterprise_check_run = null
	return ..()

/datum/enterprise_check_run/proc/conduct()
	if(running)
		return FALSE
	running = TRUE
	started_at = REALTIMEOFDAY
	for(var/list/step as anything in plan)
		if(stopped)
			break
		results += list(perform(step[1], step[2], step[3]))
		show_progress()
	running = FALSE
	current = null
	current_ru = null
	seconds = round((REALTIMEOFDAY - started_at) / (1 SECONDS))
	write_report()
	show_progress()
	return !count_results(CHECK_FAILED)

/datum/enterprise_check_run/proc/perform(datum/enterprise/enterprise_type, check_type, place)
	var/datum/enterprise_check/check = new check_type
	current = check.name
	current_ru = check.name_ru
	show_progress()
	var/started = REALTIMEOFDAY
	var/list/errors_before = count_errors()
	var/datum/enterprise_stage/stage = make_stage(place)
	if(stage.open(enterprise_type, check.get_extras()))
		check.attach(stage)
		check.skip_reason = check.find_lack()
		if(!check.skip_reason)
			check.conduct()
			check.check_integrity()
	else if(stage.lack)
		check.skip_reason = stage.lack
	else
		check.failures += "The stage did not open: see the runtime errors."
	stage.close()
	check.failures += list_new_errors(errors_before)
	var/status = CHECK_PASSED
	if(length(check.failures))
		status = CHECK_FAILED
	else if(check.skip_reason)
		status = CHECK_SKIPPED
	else if(!check.asserted)
		status = CHECK_FAILED
		check.failures += "The check has not checked anything."
	. = list(
		"enterprise" = initial(enterprise_type.name),
		"check" = "[check_type]",
		"name" = check.name,
		"name_ru" = check.name_ru,
		"place" = get_place_name(place),
		"status" = status,
		"asserted" = check.asserted,
		"seconds" = round((REALTIMEOFDAY - started) / (1 SECONDS), 0.1),
		"failures" = check.failures,
		"reason" = check.skip_reason,
	)
	log_world("ENTERPRISE CHECK: [status] - [check.name] ([initial(enterprise_type.name)], [get_place_name(place)])[check.skip_reason ? ": [check.skip_reason]" : ""]")
	for(var/failure in check.failures)
		log_world("ENTERPRISE CHECK:     [failure]")
	qdel(check)
	qdel(stage)
	CHECK_TICK

/datum/enterprise_check_run/proc/make_stage(place)
	RETURN_TYPE(/datum/enterprise_stage)
	switch(place)
		if(CHECK_ON_POLYGON)
			return new /datum/enterprise_stage/polygon
		if(CHECK_ON_PREMISES)
			return new /datum/enterprise_stage/premises
	return new /datum/enterprise_stage

/datum/enterprise_check_run/proc/get_place_name(place)
	switch(place)
		if(CHECK_ON_POLYGON)
			return "polygon"
		if(CHECK_ON_PREMISES)
			return "premises"
	return "paper"

/datum/enterprise_check_run/proc/count_errors()
	var/list/counts = list()
	for(var/source in GLOB.error_cache?.error_sources)
		var/datum/error_viewer/error_source/entry = GLOB.error_cache.error_sources[source]
		counts[source] = length(entry.errors)
	return counts

/datum/enterprise_check_run/proc/list_new_errors(list/before)
	var/list/fresh = list()
	for(var/source in GLOB.error_cache?.error_sources)
		var/datum/error_viewer/error_source/entry = GLOB.error_cache.error_sources[source]
		var/count = length(entry.errors) - before[source]
		if(count > 0 && !findtext(entry.name, "turfs_by_zlevel"))
			fresh += "[count] x [strip_html(entry.name)]"
	return fresh

/datum/enterprise_check_run/proc/count_results(status)
	. = 0
	for(var/list/result as anything in results)
		if(result["status"] == status)
			.++

/datum/enterprise_check_run/proc/write_report()
	fdel(CHECK_REPORT_PATH)
	text2file(json_encode(list(
		"map" = SSmapping.config?.map_name,
		"seconds" = seconds,
		"passed" = count_results(CHECK_PASSED),
		"failed" = count_results(CHECK_FAILED),
		"skipped" = count_results(CHECK_SKIPPED),
		"results" = results,
	), JSON_PRETTY_PRINT), CHECK_REPORT_PATH)
	log_world("ENTERPRISE CHECK: [count_results(CHECK_PASSED)] passed, [count_results(CHECK_FAILED)] failed, [count_results(CHECK_SKIPPED)] skipped in [seconds] s. The report is in [CHECK_REPORT_PATH].")

/datum/enterprise_check_run/proc/show_progress()
	if(!QDELETED(shown_in))
		SStgui.update_uis(shown_in)

/datum/enterprise_check_run/proc/get_data()
	return list(
		"running" = running,
		"current" = current,
		"current_ru" = current_ru,
		"done" = length(results),
		"total" = length(plan),
		"seconds" = seconds,
		"results" = results,
	)

/datum/enterprise/proc/start_check()
	if(GLOB.enterprise_check_run?.running)
		return FALSE
	QDEL_NULL(GLOB.enterprise_check_run)
	GLOB.enterprise_check_run = new(src)
	INVOKE_ASYNC(GLOB.enterprise_check_run, TYPE_PROC_REF(/datum/enterprise_check_run, conduct))
	return TRUE

/datum/enterprise/proc/stop_check()
	if(!GLOB.enterprise_check_run?.running)
		return FALSE
	GLOB.enterprise_check_run.stopped = TRUE
	return TRUE

/datum/unit_test/enterprise_checks
	priority = TEST_LONGER
#ifdef ENTERPRISE_CHECK_ONLY
	focus = TRUE
#endif

/datum/unit_test/enterprise_checks/Run()
	if(!CHECK_ON_ANY_MAP && SSmapping.config?.map_name != CHECK_MAP)
		log_for_test("The enterprise checks build their own houses, so they run on the map [CHECK_MAP] only.", "notice", __FILE__, __LINE__)
		return
	var/datum/enterprise_check_run/checks = allocate(/datum/enterprise_check_run)
	checks.conduct()
	for(var/list/result as anything in checks.results)
		for(var/failure in result["failures"])
			Fail("[result["enterprise"]], [result["name"]] ([result["place"]]): [failure]", __FILE__, __LINE__)
