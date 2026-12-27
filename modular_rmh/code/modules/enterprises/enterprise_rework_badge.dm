// (Временная) Удалить этот файл, его строку в _enterprises.dm и вызов enterprise_rework_badge в new_player.dm, когда предприятия будут готовы.
/proc/enterprise_rework_badge(datum/job/role, mob/user)
	for(var/enterprise_type in SSenterprises.enterprises)
		var/datum/enterprise/enterprise = SSenterprises.enterprises[enterprise_type]
		if(!enterprise.get_job_rank(role))
			continue
		var/hint = get_preferred_ui_language(user) == "ru" \
			? "Роль серьёзно переработана: таверна теперь настоящее предприятие." \
			: "This role has been heavily reworked: the tavern is a real enterprise now."
		return " <span style='padding: 0 3px; border: 1px solid #d9a441; border-radius: 3px; color: #d9a441; font-size: 9px; font-weight: bold' title='[hint]'>REWORK</span>"
	return ""
