pkill() {
	command pkill "$@"
	local status_code=$?
	local pattern=${@[-1]}
	[[ $pattern == -* || -z $pattern ]] && return $status_code

	local app
	for app in ${(u)${(f)"$(flatpak ps --columns=application 2>/dev/null)"}}; do
		if [[ ${app:l} == *${pattern:l}* ]]; then
			flatpak kill $app && status_code=0
		fi
	done
	return $status_code
}
