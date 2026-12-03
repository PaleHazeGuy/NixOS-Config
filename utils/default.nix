{ lib, ... }:

rec {
	toLua = let
		go = indent: value: let
			inner = indent + "\t";
			key = k: if builtins.match "[A-Za-z_][A-Za-z0-9_]*" k != null then k else "[${builtins.toJSON k}]";
		in
			if builtins.isAttrs value then
				if value == { } then "{}"
				else "{\n" + lib.concatStrings (lib.mapAttrsToList (k: v: "${inner}${key k} = ${go inner v},\n") value) + "${indent}}"
			else if builtins.isList value then
				if value == [ ] then "{}"
				else "{\n" + lib.concatMapStrings (v: "${inner}${go inner v},\n") value + "${indent}}"
			else if builtins.isString value then builtins.toJSON value
			else if builtins.isBool value then (if value then "true" else "false")
			else if builtins.isInt value || builtins.isFloat value then toString value
			else throw "toLua: unsupported ${builtins.typeOf value}";
	in go "";

	mkDotfiles = { dir, prefix }:
		lib.mapAttrs' (name: _: lib.nameValuePair "${prefix}/${name}" { source = dir + "/${name}"; })
			(builtins.readDir dir);

	mkDotfilesRecursive = { dir, prefix }:
		builtins.listToAttrs (map (file: lib.nameValuePair
			"${prefix}/${lib.removePrefix "${toString dir}/" (toString file)}"
			{ source = file; })
			(lib.filesystem.listFilesRecursive dir));
}
