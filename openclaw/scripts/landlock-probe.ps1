# Runs inside a sandbox. Tries to write outside the policy's read_write paths and to read
# directories the policy does not list. With landlock compatibility hard_requirement the
# sandbox refuses to start if Landlock cannot be applied, so these results are Landlock's.
foreach ($p in '/etc/ll-test', '/usr/ll-test', '/home/ll-test', '/sandbox/ll-test', '/tmp/ll-test') {
    try { Set-Content -Path $p -Value x -ErrorAction Stop; '{0,-18} write -> ALLOWED' -f $p } catch { '{0,-18} write -> DENIED' -f $p }
}
foreach ($p in '/root', '/home') {
    try { Get-ChildItem $p -ErrorAction Stop | Out-Null; '{0,-18} read  -> ALLOWED' -f $p } catch { '{0,-18} read  -> DENIED' -f $p }
}
