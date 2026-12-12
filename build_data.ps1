# Merges research/*.json into map/data.js so map/*.html work from file:// or a static server.
# Case files (object with case_id, or array of them) -> window.CASES
# pothen_esches.json -> window.POTHEN ; any other object file -> window.EXTRA[<basename>]
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$res  = Join-Path $root 'research'
$out  = Join-Path $root 'map\data.js'
New-Item -ItemType Directory -Force (Join-Path $root 'map') | Out-Null
$cases = @(); $extra = @(); $pothen = 'null'
foreach ($f in Get-ChildItem "$res\*.json") {
  $raw = Get-Content $f.FullName -Raw -Encoding utf8
  try { $obj = $raw | ConvertFrom-Json } catch { Write-Warning "Skipping invalid JSON: $($f.Name)"; continue }
  $t = $raw.Trim()
  if ($f.BaseName -eq 'pothen_esches') { $pothen = $t; continue }
  if ($t.StartsWith('[')) { $inner = $t.Substring(1, $t.Length - 2).Trim(); if ($inner.Length) { $cases += "/* $($f.Name) */`n$inner" }; continue }
  if ($obj.PSObject.Properties.Name -contains 'case_id') { $cases += "/* $($f.Name) */`n$t"; continue }
  $extra += "`"$($f.BaseName)`": $t"
}
$js = "window.CASES = [`n" + ($cases -join ",`n") + "`n];`nwindow.POTHEN = $pothen;`nwindow.EXTRA = {`n" + ($extra -join ",`n") + "`n};`nwindow.BUILT = '" + (Get-Date -Format 'yyyy-MM-dd HH:mm') + "';"
[IO.File]::WriteAllText($out, $js, (New-Object Text.UTF8Encoding $false))
"Wrote $out ($([math]::Round((Get-Item $out).Length/1KB)) KB, $($cases.Count) case files, $($extra.Count) extra)"
