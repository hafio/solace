<#
.SYNOPSIS
Generate a markdown reference of every Spring configuration property (and its
container env var form) accepted by the Solace PubSub+ Connector for IBM MQ.

.DESCRIPTION
Extracts the connector image's /app tree (docker create + docker cp), scans the
exploded classes and every jar -- including jars nested inside a fat jar -- for
META-INF/spring-configuration-metadata.json, merges the results, and renders a
grouped markdown file next to this script.

The metadata catalog is authoritative for declared properties. Map/List-typed
roots (workflows, bindings, api-properties, ...) cannot be enumerated beyond
their root key -- see the caveat section of the generated file. doc.md in this
folder remains the curated human-readable guide.

Requires docker with a running daemon. Network access is only needed when the
image is not already present locally.

.EXAMPLE
powershell -File .\generate-env-reference.ps1

.EXAMPLE
powershell -File .\generate-env-reference.ps1 -Image solace/solace-pubsub-connector-ibmmq:2.9.0 -KeepExtract
#>
[CmdletBinding()]
param(
    # Connector image to introspect.
    [string]$Image = 'solace/solace-pubsub-connector-ibmmq:2.13.0',

    # Output markdown path. Default: env-reference-<tag>.md next to this script.
    [string]$OutFile = '',

    # Working directory for the extracted image tree. Default: short dir under %TEMP%.
    [string]$TempRoot = '',

    # Keep the extracted tree instead of deleting it at the end.
    [switch]$KeepExtract,

    # Also scan the repo's local libs/*.jar (runtime bind mount; normally carries no Spring metadata).
    [switch]$IncludeExternalLibs
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem

$script:MetadataEntryName = 'META-INF/spring-configuration-metadata.json'

# Fixed bucket order keeps regenerated files diffable; first match wins, so the
# more specific spring.cloud.stream.* buckets must precede the generic ones.
$script:GroupBuckets = @(
    'solace.java',
    'ibm.mq',
    'jms-binder',
    'solace.connector',
    'spring.cloud.stream.binders',
    'spring.cloud.stream.bindings',
    'spring.cloud.stream.jms',
    'spring.cloud.stream.solace',
    'spring.cloud.stream',
    'spring.ssl',
    'management',
    'logging',
    'spring',
    'server'
)

function Assert-DockerAvailable {
    if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
        throw 'docker was not found on PATH. Install Docker Desktop (or add docker to PATH), then re-run.'
    }
    docker version | Out-Null
    if ($LASTEXITCODE -ne 0) {
        throw "docker is installed but the daemon did not respond (exit $LASTEXITCODE). Start Docker Desktop, then re-run."
    }
}

function Invoke-ImageExtraction {
    param([string]$Image, [string]$Destination)

    docker image inspect $Image | Out-Null
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Image $Image not found locally, pulling..."
        docker pull $Image
        if ($LASTEXITCODE -ne 0) {
            throw "docker pull $Image failed (exit $LASTEXITCODE). Check the tag and registry access, then re-run."
        }
    }

    $cid = (docker create $Image | Select-Object -Last 1)
    if ($LASTEXITCODE -ne 0 -or -not $cid) {
        throw "docker create $Image failed (exit $LASTEXITCODE)."
    }
    try {
        docker cp "${cid}:/app" $Destination
        if ($LASTEXITCODE -ne 0) {
            throw "docker cp ${cid}:/app failed (exit $LASTEXITCODE). The image may not use /app as its application root; inspect it with 'docker export'."
        }
    } finally {
        docker rm $cid | Out-Null
    }
}

function ConvertTo-DisplayValue {
    param($Value)
    if ($null -eq $Value) { return '' }
    if ($Value -is [bool]) { return $Value.ToString().ToLowerInvariant() }
    if ($Value -is [System.Array]) { return (@($Value | ForEach-Object { "$_" }) -join ', ') }
    return "$Value"
}

function Add-MetadataFromJsonText {
    param(
        [string]$JsonText,
        [string]$SourceLabel,
        [System.Collections.ArrayList]$Results,
        [hashtable]$Hints
    )

    # Single-string parse; never pipe Get-Content line-by-line into ConvertFrom-Json.
    $doc = $JsonText | ConvertFrom-Json

    if ($doc.PSObject.Properties['properties']) {
        foreach ($p in $doc.properties) {
            $type = ''
            if ($p.PSObject.Properties['type']) { $type = [string]$p.type }
            $default = ''
            if ($p.PSObject.Properties['defaultValue']) { $default = ConvertTo-DisplayValue $p.defaultValue }
            $description = ''
            if ($p.PSObject.Properties['description']) { $description = [string]$p.description }
            $deprecation = $null
            if ($p.PSObject.Properties['deprecation']) { $deprecation = $p.deprecation }
            [void]$Results.Add([pscustomobject]@{
                Name        = [string]$p.name
                Type        = $type
                Default     = $default
                Description = $description
                Deprecation = $deprecation
                Source      = $SourceLabel
            })
        }
    }

    if ($doc.PSObject.Properties['hints']) {
        foreach ($h in $doc.hints) {
            if (-not $h.PSObject.Properties['values']) { continue }
            $vals = @()
            foreach ($v in $h.values) {
                if ($v.PSObject.Properties['value']) { $vals += (ConvertTo-DisplayValue $v.value) }
            }
            $vals = @($vals | Where-Object { $_ -ne '' })
            if ($vals.Count -gt 0 -and -not $Hints.ContainsKey([string]$h.name)) {
                $Hints[[string]$h.name] = ($vals -join ', ')
            }
        }
    }
}

function Read-MetadataFromZip {
    param(
        [System.IO.Compression.ZipArchive]$Archive,
        [string]$SourceLabel,
        [System.Collections.ArrayList]$Results,
        [hashtable]$Hints,
        [System.Collections.ArrayList]$ScannedJars
    )

    foreach ($entry in $Archive.Entries) {
        $isMetadata = ($entry.FullName -eq $script:MetadataEntryName) -or
                      ($entry.FullName -like "*/$($script:MetadataEntryName)")
        if ($isMetadata) {
            $entryLabel = $SourceLabel
            if ($entry.FullName -ne $script:MetadataEntryName) {
                # e.g. BOOT-INF/classes/META-INF/... inside a fat jar; keep the
                # path in the label so the merge priority can detect it.
                $entryLabel = $SourceLabel + '!' + $entry.FullName
            }
            try {
                $reader = New-Object System.IO.StreamReader($entry.Open())
                try { $json = $reader.ReadToEnd() } finally { $reader.Dispose() }
                Add-MetadataFromJsonText -JsonText $json -SourceLabel $entryLabel -Results $Results -Hints $Hints
            } catch {
                Write-Warning "Skipping unreadable metadata entry '$($entry.FullName)' in '$SourceLabel': $($_.Exception.Message)"
            }
        }
        elseif ($entry.FullName -like '*.jar') {
            # Nested jar (fat-jar layout). Entry streams are non-seekable, so
            # buffer into memory before opening as a zip -- opening the entry
            # stream directly throws "End of Central Directory record could
            # not be found".
            $buffer = New-Object System.IO.MemoryStream
            $nested = $null
            try {
                $stream = $entry.Open()
                try { $stream.CopyTo($buffer) } finally { $stream.Dispose() }
                $buffer.Position = 0
                $nested = New-Object System.IO.Compression.ZipArchive($buffer)
                $nestedLabel = $SourceLabel + '!' + [System.IO.Path]::GetFileName($entry.FullName)
                [void]$ScannedJars.Add($nestedLabel)
                Read-MetadataFromZip -Archive $nested -SourceLabel $nestedLabel -Results $Results -Hints $Hints -ScannedJars $ScannedJars
            } catch {
                Write-Warning "Skipping unreadable nested jar '$($entry.FullName)' in '$SourceLabel': $($_.Exception.Message)"
            } finally {
                # Disposing the ZipArchive also disposes the MemoryStream.
                if ($nested) { $nested.Dispose() } else { $buffer.Dispose() }
            }
        }
    }
}

function Read-MetadataFromJarFile {
    param(
        [string]$Path,
        [string]$SourceLabel,
        [System.Collections.ArrayList]$Results,
        [hashtable]$Hints,
        [System.Collections.ArrayList]$ScannedJars
    )

    $zip = $null
    try {
        $zip = [System.IO.Compression.ZipFile]::OpenRead($Path)
        Read-MetadataFromZip -Archive $zip -SourceLabel $SourceLabel -Results $Results -Hints $Hints -ScannedJars $ScannedJars
    } catch {
        Write-Warning "Skipping unreadable jar '$Path': $($_.Exception.Message)"
    } finally {
        if ($zip) { $zip.Dispose() }
    }
}

function ConvertTo-EnvVarName {
    param([string]$PropertyName, [string]$Type = '')

    # doc.md style: uppercase, '.' -> '_', '-' -> '_'. Spring's canonical form
    # removes dashes instead; both spellings bind (noted in the output).
    $envName = $PropertyName.ToUpperInvariant().Replace('.', '_').Replace('-', '_')
    if ($Type -match '^java\.util\.Map') { return $envName + '_<KEY>' }
    if ($Type -match '^java\.util\.(List|Set|Collection)' -or $Type.EndsWith('[]')) { return $envName + '_<N>' }
    return $envName
}

function Format-TypeName {
    param([string]$Type)
    if ([string]::IsNullOrEmpty($Type)) { return '' }
    return $Type.Replace('java.lang.', '').Replace('java.util.', '')
}

function ConvertTo-TableCell {
    param([string]$Text)
    if ([string]::IsNullOrEmpty($Text)) { return '' }
    $t = $Text -replace '\|', '\|'
    $t = $t -replace "(`r`n|`n|`r)", '<br>'
    return $t
}

function Get-GroupLabel {
    param([string]$Name)
    foreach ($prefix in $script:GroupBuckets) {
        if ($Name -eq $prefix -or $Name.StartsWith($prefix + '.', [System.StringComparison]::Ordinal)) {
            return $prefix
        }
    }
    return 'other'
}

function Merge-Properties {
    param([System.Collections.ArrayList]$Entries)

    $byName = @{}
    foreach ($e in $Entries) {
        if (-not $byName.ContainsKey($e.Name)) {
            $byName[$e.Name] = New-Object System.Collections.ArrayList
        }
        [void]$byName[$e.Name].Add($e)
    }

    # Priority: the connector's own BOOT-INF/classes metadata first (most
    # specific to this deployment), then ordinal jar-name order as a
    # deterministic tiebreaker.
    $sourceComparison = [System.Comparison[object]]{
        param($a, $b)
        $aRank = 1
        $bRank = 1
        if ($a.Source -like '*BOOT-INF/classes*') { $aRank = 0 }
        if ($b.Source -like '*BOOT-INF/classes*') { $bRank = 0 }
        if ($aRank -ne $bRank) { return $aRank - $bRank }
        return [string]::CompareOrdinal($a.Source, $b.Source)
    }

    $primary = New-Object System.Collections.ArrayList
    $conflicts = New-Object System.Collections.ArrayList
    foreach ($name in $byName.Keys) {
        $group = $byName[$name].ToArray()
        [System.Array]::Sort($group, $sourceComparison)
        [void]$primary.Add($group[0])
        # NUL delimiter: type/default values may themselves contain '|'.
        $shapes = @($group | ForEach-Object { "$($_.Type)`0$($_.Default)" } | Select-Object -Unique)
        if ($shapes.Count -gt 1) {
            foreach ($e in $group) { [void]$conflicts.Add($e) }
        }
    }
    return [pscustomobject]@{ Primary = $primary; Conflicts = $conflicts }
}

function New-EnvReferenceMarkdown {
    param(
        [object[]]$Primary,
        [object[]]$Conflicts,
        [hashtable]$Hints,
        [string]$Image,
        [string]$ComposeImage,
        [int]$JarCount,
        [int]$SourceCount
    )

    $rows = New-Object System.Collections.ArrayList
    foreach ($e in $Primary) {
        $desc = $e.Description
        if ($e.Deprecation) {
            $note = 'DEPRECATED'
            if ($e.Deprecation.PSObject.Properties['replacement'] -and $e.Deprecation.replacement) {
                $note = $note + ', use `' + $e.Deprecation.replacement + '`'
            }
            if ($e.Deprecation.PSObject.Properties['reason'] -and $e.Deprecation.reason) {
                $note = $note + ' -- ' + $e.Deprecation.reason
            }
            if ($desc) { $desc = "$note. $desc" } else { $desc = "$note." }
        }
        if ($Hints.ContainsKey($e.Name)) {
            $vals = 'Values: ' + $Hints[$e.Name] + '.'
            if ($desc) { $desc = "$desc $vals" } else { $desc = $vals }
        }
        [void]$rows.Add([pscustomobject]@{
            Name    = $e.Name
            Group   = Get-GroupLabel $e.Name
            EnvVar  = ConvertTo-EnvVarName -PropertyName $e.Name -Type $e.Type
            Type    = Format-TypeName $e.Type
            Default = $e.Default
            Source  = $e.Source
            Desc    = $desc
        })
    }

    $conflictNames = @($Conflicts | Select-Object -ExpandProperty Name -Unique)
    $rowComparison = [System.Comparison[object]]{ param($a, $b) [string]::CompareOrdinal($a.Name, $b.Name) }

    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine('# Solace PubSub+ Connector for IBM MQ -- generated configuration and env var reference')
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('> GENERATED FILE -- do not hand-edit. Regenerate with')
    [void]$sb.AppendLine("> ``powershell -File .\generate-env-reference.ps1 -Image $Image``")
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('| | |')
    [void]$sb.AppendLine('|---|---|')
    [void]$sb.AppendLine("| Source image | ``$Image`` |")
    [void]$sb.AppendLine('| Generated (UTC) | ' + [DateTime]::UtcNow.ToString('yyyy-MM-dd HH:mm:ss') + ' |')
    [void]$sb.AppendLine("| Jars scanned | $JarCount |")
    [void]$sb.AppendLine("| Metadata sources found | $SourceCount |")
    [void]$sb.AppendLine("| Properties | $($rows.Count) |")
    [void]$sb.AppendLine("| Multi-source conflicts | $($conflictNames.Count) |")
    if ($ComposeImage -and $ComposeImage -ne $Image) {
        [void]$sb.AppendLine('')
        [void]$sb.AppendLine("> Note: this folder's docker-compose.yml currently pins ``$ComposeImage``.")
    }
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('## How properties map to container env vars')
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('Any property below can be supplied as a container environment variable; env')
    [void]$sb.AppendLine('vars override the mounted application.yml (Spring property precedence).')
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('| Rule | Example |')
    [void]$sb.AppendLine('|---|---|')
    [void]$sb.AppendLine('| Uppercase everything | `solace.java.host` -> `SOLACE_JAVA_HOST` |')
    [void]$sb.AppendLine('| Replace `.` with `_` | `ibm.mq.user` -> `IBM_MQ_USER` |')
    [void]$sb.AppendLine('| Replace `-` with `_` (form shown below) | `ibm.mq.conn-name` -> `IBM_MQ_CONN_NAME` |')
    [void]$sb.AppendLine('| List index becomes `_N_` | `solace.connector.security.users[0].name` -> `SOLACE_CONNECTOR_SECURITY_USERS_0_NAME` |')
    [void]$sb.AppendLine('| Map key becomes a segment | `logging.level.root` -> `LOGGING_LEVEL_ROOT` |')
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine("Spring's canonical form removes dashes instead (``ibm.mq.conn-name`` ->")
    [void]$sb.AppendLine('`IBM_MQ_CONNNAME`, as used in docker-compose.yml). Both spellings bind to the')
    [void]$sb.AppendLine('same property. `_<KEY>` / `_<N>` in the tables mark Map / List typed properties')
    [void]$sb.AppendLine('whose env vars take a key or index segment (plus further `_FIELD` segments for')
    [void]$sb.AppendLine('nested fields).')
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('## What this file cannot capture')
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('- Map- and List-typed roots (for example `spring.cloud.stream.bindings.<name>.*`,')
    [void]$sb.AppendLine('  `spring.cloud.stream.binders.<name>.environment.*`, `solace.connector.workflows.<N>.*`,')
    [void]$sb.AppendLine('  `logging.level.<logger>`, `*.api-properties.*`, `*.additional-properties.*`) appear')
    [void]$sb.AppendLine("  below only as their root entry. Spring's metadata format cannot enumerate dynamic")
    [void]$sb.AppendLine('  keys or per-index sub-fields.')
    [void]$sb.AppendLine('- Keys inside `api-properties` and `additional-properties` are passed verbatim to the')
    [void]$sb.AppendLine('  Solace JCSMP / IBM MQ client APIs and are NOT relaxed-bound; the env var conversion')
    [void]$sb.AppendLine('  above does not apply to their contents (see doc.md, "Relaxed Binding").')
    [void]$sb.AppendLine('- Properties bound via constructor binding or read programmatically without a matching')
    [void]$sb.AppendLine('  metadata contribution do not appear at all.')
    [void]$sb.AppendLine('- JVM system properties (`-D` flags via `JDK_JAVA_OPTIONS` / `JAVA_TOOL_OPTIONS`) are')
    [void]$sb.AppendLine('  out of scope; see doc.md section 14.')
    [void]$sb.AppendLine('- doc.md in this folder is the curated, human-readable complement (workflows, security,')
    [void]$sb.AppendLine('  transforms, actuator endpoints, worked examples).')

    $groupOrder = $script:GroupBuckets + @('other')
    foreach ($g in $groupOrder) {
        $groupRows = @($rows | Where-Object { $_.Group -eq $g })
        if ($groupRows.Count -eq 0) { continue }
        [System.Array]::Sort($groupRows, $rowComparison)
        [void]$sb.AppendLine('')
        if ($g -eq 'other') {
            [void]$sb.AppendLine('## other')
        } else {
            [void]$sb.AppendLine('## `' + $g + '.*`')
        }
        [void]$sb.AppendLine('')
        [void]$sb.AppendLine('| Property | Env Var | Type | Default | Source | Description |')
        [void]$sb.AppendLine('|---|---|---|---|---|---|')
        foreach ($r in $groupRows) {
            $line = '| `' + $r.Name + '` | `' + $r.EnvVar + '` | ' +
                (ConvertTo-TableCell $r.Type) + ' | ' +
                (ConvertTo-TableCell $r.Default) + ' | ' +
                (ConvertTo-TableCell $r.Source) + ' | ' +
                (ConvertTo-TableCell $r.Desc) + ' |'
            [void]$sb.AppendLine($line)
        }
    }

    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('## Appendix: multi-source conflicts')
    [void]$sb.AppendLine('')
    if ($Conflicts.Count -eq 0) {
        [void]$sb.AppendLine('None.')
    } else {
        [void]$sb.AppendLine('Properties declared by more than one metadata source with a differing type or')
        [void]$sb.AppendLine('default. The row shown in the tables above is the first by priority')
        [void]$sb.AppendLine('(BOOT-INF/classes first, then ordinal source name).')
        [void]$sb.AppendLine('')
        [void]$sb.AppendLine('| Property | Source | Type | Default |')
        [void]$sb.AppendLine('|---|---|---|---|')
        $conflictComparison = [System.Comparison[object]]{
            param($a, $b)
            $byProp = [string]::CompareOrdinal($a.Name, $b.Name)
            if ($byProp -ne 0) { return $byProp }
            return [string]::CompareOrdinal($a.Source, $b.Source)
        }
        $sortedConflicts = @($Conflicts)
        [System.Array]::Sort($sortedConflicts, $conflictComparison)
        foreach ($c in $sortedConflicts) {
            [void]$sb.AppendLine('| `' + $c.Name + '` | ' + (ConvertTo-TableCell $c.Source) + ' | ' +
                (ConvertTo-TableCell (Format-TypeName $c.Type)) + ' | ' + (ConvertTo-TableCell $c.Default) + ' |')
        }
    }

    return $sb.ToString()
}

# ---------------- main ----------------

Assert-DockerAvailable

$tag = 'latest'
$colonIdx = $Image.LastIndexOf(':')
$slashIdx = $Image.LastIndexOf('/')
if ($colonIdx -gt $slashIdx) { $tag = $Image.Substring($colonIdx + 1) }
$safeTag = $tag -replace '[^A-Za-z0-9._-]', '_'

if (-not $OutFile) { $OutFile = Join-Path $PSScriptRoot "env-reference-$safeTag.md" }
if (-not [System.IO.Path]::IsPathRooted($OutFile)) { $OutFile = Join-Path (Get-Location).Path $OutFile }

if (-not $TempRoot) {
    # Short temp root: BOOT-INF dependency jar names are long and PS 5.1 has
    # no long-path support by default.
    $TempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('ibmmq-env-ref-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
}

$composeImage = ''
$composePath = Join-Path $PSScriptRoot 'docker-compose.yml'
if (Test-Path $composePath) {
    $composeMatch = Select-String -Path $composePath -Pattern '^\s*image:\s*(\S+)' | Select-Object -First 1
    if ($composeMatch) { $composeImage = $composeMatch.Matches[0].Groups[1].Value }
}
if ($composeImage -and $composeImage -ne $Image) {
    Write-Warning "Generating for $Image but docker-compose.yml pins $composeImage. Pass -Image to match if intended."
}

New-Item -ItemType Directory -Force -Path $TempRoot | Out-Null
try {
    Write-Host "Extracting $Image ..."
    Invoke-ImageExtraction -Image $Image -Destination $TempRoot

    $entries = New-Object System.Collections.ArrayList
    $hints = @{}
    $scannedJars = New-Object System.Collections.ArrayList

    # Exploded-layout classes: loose metadata files on disk.
    $looseFiles = @(Get-ChildItem -Path $TempRoot -Recurse -File -Filter 'spring-configuration-metadata.json' -ErrorAction SilentlyContinue)
    foreach ($file in $looseFiles) {
        $label = ($file.FullName.Substring($TempRoot.Length).TrimStart('\', '/')) -replace '\\', '/'
        try {
            Add-MetadataFromJsonText -JsonText ([System.IO.File]::ReadAllText($file.FullName)) -SourceLabel $label -Results $entries -Hints $hints
        } catch {
            Write-Warning "Skipping unreadable metadata file '$label': $($_.Exception.Message)"
        }
    }

    # Every jar on disk; jars nested inside a fat jar are handled recursively.
    $diskJars = @(Get-ChildItem -Path $TempRoot -Recurse -File -Filter '*.jar' -ErrorAction SilentlyContinue)
    foreach ($jar in $diskJars) {
        [void]$scannedJars.Add($jar.Name)
        Read-MetadataFromJarFile -Path $jar.FullName -SourceLabel $jar.Name -Results $entries -Hints $hints -ScannedJars $scannedJars
    }

    if ($IncludeExternalLibs) {
        $libsDir = Join-Path $PSScriptRoot 'libs'
        foreach ($jar in @(Get-ChildItem -Path $libsDir -File -Filter '*.jar' -ErrorAction SilentlyContinue)) {
            $label = 'external-libs (repo): ' + $jar.Name
            [void]$scannedJars.Add($label)
            Read-MetadataFromJarFile -Path $jar.FullName -SourceLabel $label -Results $entries -Hints $hints -ScannedJars $scannedJars
        }
    }

    if ($entries.Count -eq 0) {
        throw "No Spring configuration metadata found in $Image (scanned $($scannedJars.Count) jars). Re-run with -KeepExtract and inspect the extracted tree."
    }

    $merged = Merge-Properties -Entries $entries
    $sourceCount = @($entries | Select-Object -ExpandProperty Source -Unique).Count

    $markdown = New-EnvReferenceMarkdown -Primary $merged.Primary.ToArray() -Conflicts $merged.Conflicts.ToArray() `
        -Hints $hints -Image $Image -ComposeImage $composeImage -JarCount $scannedJars.Count -SourceCount $sourceCount

    # Explicit no-BOM UTF8; Set-Content/Out-File default to the ANSI codepage
    # in Windows PowerShell 5.1.
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($OutFile, $markdown, $utf8NoBom)

    $conflictCount = @($merged.Conflicts | Select-Object -ExpandProperty Name -Unique).Count
    Write-Host ''
    Write-Host "Wrote $OutFile"
    Write-Host ("Jars scanned: {0}  Metadata sources: {1}  Properties: {2}  Conflicts: {3}" -f $scannedJars.Count, $sourceCount, $merged.Primary.Count, $conflictCount)
} finally {
    if ($KeepExtract) {
        Write-Host "Extracted tree kept at $TempRoot"
    } else {
        try {
            Remove-Item -Recurse -Force -Path $TempRoot -ErrorAction Stop
        } catch {
            Write-Warning "Could not remove temp dir '$TempRoot': $($_.Exception.Message)"
        }
    }
}
