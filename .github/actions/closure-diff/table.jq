def hsize:
  if . == 0 then "0 B"
  elif . < 0 then "-" + (- . | hsize)
  elif . < 1024 then "\(.) B"
  elif . < 1048576 then "\((./1024*10|round)/10) KiB"
  elif . < 1073741824 then "\((./1048576*10|round)/10) MiB"
  else "\((./1073741824*10|round)/10) GiB" end;

def vers:
  [ .versions[]
    | if .kind == "changed" then "\(.old.name // "?") -> \(.new.name // "?")"
      elif .kind == "added" then (.version.name // .new.name // "?")
      else (.version.name // .old.name // "?") end
  ] | unique | join(", ");

.diffs as $d
| ($d | map(select(.kind == "version"))) as $v
| "| Change | Package | Version | Size |",
  "| --- | --- | --- | --- |",
  ( $v[0:120][]
    | "| \(.status) | `\(.name)` | \(vers)\(if .has_omitted_versions then ", ..." else "" end) | \(.size_delta | hsize) |"
  ),
  ( if ($v | length) == 0 then "No version changes." else empty end ),
  ( if ($v | length) > 120 then "\n_\($v | length) rows total, see job summary_" else empty end ),
  "",
  "> closure: \(.paths.old) -> \(.paths.new) paths, \(.paths.added) added, \(.paths.removed) removed, \(.size_new - .size_old | hsize) size"
