-- Canonical shared-library loader for EULibCurl (Threaded Euphoria extension).
-- Based on eu-ecosystem/LOADER_TEMPLATE.e.
--
-- Search order:
--   1. <eu_root>/lib/<name>   (Bundle zero-config, relative to executable)
--   2. $EUDIR/lib/<name>      (explicit EUDIR environment variable)
--   3. ./lib/<name>           (local repo / development checkout)
--   4. <name>                 (OS standard library search path)
--
-- Thread-safety note: never calls SetDllDirectoryW (global mutable state).

--**
-- **Portable shared-library and CA bundle loader** (`namespace eulibcurl_loader`).
-- Resolves `libcurl.so.4` / `libcurl.dll` and `cacert.pem` without mutating
-- process-global DLL search state (`SetDllDirectoryW` is never called).
namespace eulibcurl_loader

include std/dll.e
include std/filesys.e
include std/os.e

function parent_dir(sequence path)
	integer n = length(path)
	while n > 0 and path[n] != '/' and path[n] != '\\' do
		n -= 1
	end while
	if n <= 1 then
		return ""
	end if
	return path[1 .. n - 1]
end function

function exe_eu_root()
	sequence cmd = command_line()
	if length(cmd) < 1 or length(cmd[1]) = 0 then
		return ""
	end if
	sequence bin_dir = parent_dir(cmd[1])
	if length(bin_dir) = 0 then
		return ""
	end if
	return parent_dir(bin_dir)
end function

function join_lib_path(sequence base, sequence lib_name)
	if length(base) = 0 then
		return lib_name
	end if
	if base[$] = '/' or base[$] = '\\' then
		return base & "lib" & SLASH & lib_name
	end if
	return base & SLASH & "lib" & SLASH & lib_name
end function

--**
-- Locate and load a shared library from `<eu_root>/lib/`, `$EUDIR/lib/`,
-- `./lib/`, or the OS standard loader search path.
--
-- Parameters:
-- - `candidates`: sequence of candidate library filenames in priority order.
-- - `display_name`: human-readable name for caller diagnostics.
--
-- Returns:
-- Shared library handle (`atom`), or `0` if not found.
public function load_ext_library(sequence candidates, sequence display_name)
	{} = display_name
	sequence roots = {}
	sequence eu_root = exe_eu_root()
	object env_eudir = getenv("EUDIR")

	if length(eu_root) > 0 then
		roots = append(roots, eu_root)
	end if
	if atom(env_eudir) = 0 and length(env_eudir) > 0 then
		roots = append(roots, env_eudir)
	end if
	roots = append(roots, ".")

	-- 1) Explicit <root>/lib/<candidate> paths
	for r = 1 to length(roots) do
		for i = 1 to length(candidates) do
			sequence full_path = join_lib_path(roots[r], candidates[i])
			if file_exists(full_path) then
				atom lib = open_dll(full_path)
				if lib != 0 then
					return lib
				end if
			end if
		end for
	end for

	-- 2) OS standard loader fallback
	for i = 1 to length(candidates) do
		atom lib = open_dll(candidates[i])
		if lib != 0 then
			return lib
		end if
	end for

	-- Not found: return 0 so caller can raise a clear diagnostic message
	return 0
end function

--**
-- Locate a bundled `cacert.pem` CA bundle under `<eu_root>/lib/`,
-- `$EUDIR/lib/`, or `./lib/`.
--
-- Returns:
-- Path string to `cacert.pem`, or `""` if not present.
public function find_ext_cacert()
	sequence roots = {}
	sequence eu_root = exe_eu_root()
	object env_eudir = getenv("EUDIR")

	if length(eu_root) > 0 then
		roots = append(roots, eu_root)
	end if
	if atom(env_eudir) = 0 and length(env_eudir) > 0 then
		roots = append(roots, env_eudir)
	end if
	roots = append(roots, ".")

	for r = 1 to length(roots) do
		sequence ca_path = join_lib_path(roots[r], "cacert.pem")
		if file_exists(ca_path) then
			return ca_path
		end if
	end for

	return ""
end function
