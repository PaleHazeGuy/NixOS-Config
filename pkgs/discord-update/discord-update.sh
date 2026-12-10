manifest_url="https://updates.discord.com/distributions/app/manifests/latest?channel=stable&platform=linux&arch=x64"

manifest() {
	curl -fsS --max-time "${DISCORD_UPDATE_TIMEOUT:-20}" -A "Discord-Updater/1" "$manifest_url"
}

sri() {
	printf '%s' "$1" | sed 's/../\\x&/g' | { read -r escaped; printf '%b' "$escaped"; } | base64 -w0 | sed 's/^/sha256-/'
}

latest() {
	manifest | jq -r '.full.host_version | map(tostring) | join(".")'
}

write() {
	local file=$1 data version
	data=$(manifest)
	version=$(jq -r '.full.host_version | map(tostring) | join(".")' <<<"$data")

	if [[ -f $file && $(jq -r '.version' "$file") == "$version" ]]; then
		echo "$version"
		return 3
	fi

	local modules=""
	while IFS=$'\t' read -r name number url hex; do
		modules+=$(printf '%s\t%s\t%s\t%s' "$name" "$number" "$url" "$(sri "$hex")")$'\n'
	done < <(jq -r '.modules | to_entries[] | [.key, (.value.full.module_version | tostring), .value.full.url, .value.full.package_sha256] | @tsv' <<<"$data")

	local modules_json
	modules_json=$(jq -R -s '[split("\n")[] | select(length > 0) | split("\t") | {key: .[0], value: {hash: .[3], url: .[2], version: (.[1] | tonumber)}}] | from_entries' <<<"$modules")

	jq -S -n \
		--arg version "$version" \
		--arg url "$(jq -r '.full.url' <<<"$data")" \
		--arg hash "$(sri "$(jq -r '.full.package_sha256' <<<"$data")")" \
		--argjson modules "$modules_json" \
		'{version: $version, kind: "distro", distro: {hash: $hash, url: $url}, modules: $modules}' >"$file.new"
	mv "$file.new" "$file"
	echo "$version"
}

case ${1:-} in
	latest) latest ;;
	write) write "${2:?usage: discord-update write <file>}" ;;
	*) echo "usage: discord-update latest | write <file>" >&2; exit 2 ;;
esac
