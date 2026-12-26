/datum/enterprise
	var/datum/enterprise_audience/audience = new

/datum/enterprise_audience

/datum/enterprise_audience/proc/is_here(mob/who)
	return !!who?.client

/datum/enterprise_audience/proc/agrees(mob/user, question, title, yes, no)
	return tgui_alert(user, question, title, list(yes, no)) == yes

/datum/enterprise_audience/proc/accepts(mob/user, title, lead, list/rules, question, yes, no)
	if(!user?.client)
		return FALSE
	var/datum/browser/modal/enterprise_rules/window = new(user, title, lead, rules, question, yes, no)
	window.open()
	window.wait()
	. = window.choice == "yes"
	qdel(window)

/datum/browser/modal/enterprise_rules/New(mob/user, title, lead, list/rules, question, yes, no)
	..(user, "enterprise_rules", title, 440, 420, src, TRUE, 3 MINUTES)
	var/list/lines = list()
	for(var/rule in rules)
		lines += "<li style='padding-bottom: 8px'>[rule]</li>"
	var/yes_link = "<a href='byond://?src=[REF(src)];answer=yes'>[yes]</a>"
	var/no_link = "<a href='byond://?src=[REF(src)];answer=no'>[no]</a>"
	set_content("[lead]<ul>[lines.Join()]</ul><center><b>[question]</b><br>[yes_link] [no_link]</center>")

/datum/browser/modal/enterprise_rules/Topic(href, list/href_list)
	if(href_list["answer"])
		set_choice(href_list["answer"])
	close()
