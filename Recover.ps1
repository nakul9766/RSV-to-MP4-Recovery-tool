param([string]$InputFile, [string]$Reference, [string]$OutputFile)
$ErrorActionPreference = 'Stop'

function Get-VideoInfo($path) {
    $json = & ffprobe.exe -v error -show_entries 'format=duration:stream=codec_type,width,height,codec_name' -of json $path
    if ($LASTEXITCODE -eq 0) {
        $info = ($json -join " ") | ConvertFrom-Json
        if ($info.streams | Where-Object { $_.codec_type -eq 'video' -and $_.width -gt 0 }) {
            return $info
        }
    }
}

function Get-InputPath($value) {
    $item = Get-Item -LiteralPath ($value.Trim().Trim('"')) -ErrorAction Stop
    if ($item -isnot [IO.FileInfo] -or !$item.Length) { throw "Choose a nonempty file: $value" }
    return $item.FullName
}

function Test-FirstFrame($path) {
    if (!(Test-Path -LiteralPath $path -PathType Leaf)) { return $false }
    if (!(Get-VideoInfo $path)) { return $false }
    $frames = & ffmpeg.exe -nostdin -v error -i $path -map 0:v:0 -frames:v 1 -vf scale=16:16 -f framehash -
    return ($LASTEXITCODE -eq 0 -and [bool]($frames -match '^\s*0,'))
}

$stage = $null
try {
    foreach ($name in 'ffmpeg.exe','ffprobe.exe') {
        if (!(Get-Command $name -CommandType Application -ErrorAction SilentlyContinue)) {
            throw "Install FFmpeg using 'winget install --id Gyan.FFmpeg -e', open a new terminal and retry."
        }
    }
    if (!$InputFile) { $InputFile = Read-Host 'Path to the RSV copy on your computer' }
    $source = Get-InputPath $InputFile
    if (!$OutputFile) { $OutputFile = [IO.Path]::ChangeExtension($source,'recovered.mp4') }
    $dest = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputFile.Trim('"'))
    if ([IO.Path]::GetExtension($dest) -ne '.mp4') { throw 'Output filename must end in .mp4' }
    if (Test-Path -LiteralPath $dest) { throw "Output already exists. Choose a new name: $dest" }
    $folder = [IO.Path]::GetDirectoryName($dest)
    if (![IO.Directory]::Exists($folder)) { throw "Output folder does not exist: $folder" }
    $drive = New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($dest))
    $size = (Get-Item -LiteralPath $source).Length
    if ($drive.IsReady -and $drive.DriveFormat -eq 'FAT32' -and $size -ge 4GB) { throw 'Choose an NTFS or exFAT output drive for this large file.' }
    if ($drive.IsReady -and $drive.AvailableFreeSpace -lt $size) { throw 'Allow at least the size of the RSV in free space on the output drive.' }
    $stage = Join-Path $folder ("rsv-" + [guid]::NewGuid().ToString('N') + ".mp4")
    Write-Host 'Checking whether the recording index can be read...'
    $ok = $false
    if (Get-VideoInfo $source) {
        Write-Host 'Copying video and audio into MP4...'
        & ffmpeg.exe -nostdin -hide_banner -v warning -stats -xerror -n -i $source -map 0:v:0 -map '0:a?' -c copy $stage
        $ok = $LASTEXITCODE -eq 0 -and (Test-FirstFrame $stage)
    }
    if (!$ok) {
        if (Test-Path -LiteralPath $stage) { [IO.File]::Delete($stage) }
        if (!$Reference) {
            Write-Host 'Repair needs a playable MP4 from the same camera with matching codec, resolution, frame rate and audio settings.'
            $Reference = Read-Host 'Reference MP4 path'
        }
        $refPath = Get-InputPath $Reference
        if ($refPath -eq $source -or !(Get-VideoInfo $refPath)) { throw 'Select a separate, playable reference clip.' }
        $header = New-Object byte[] 8
        $stream = [IO.File]::OpenRead($source)
        try { $count = $stream.Read($header,0,8) } finally { $stream.Dispose() }
        $atom = [Text.Encoding]::ASCII.GetString($header,4,4)
        $flags = if ($atom -in 'ftyp','mdat','free','wide','skip','moov','styp','moof') { @('-s') } else { @('-rsv-ben') }
        Write-Host "Rebuilding the recording with Untrunc ($flags)..."
        & (Join-Path $PSScriptRoot 'engine\untrunc.exe') -n $flags -dst $stage $refPath $source
        if ($LASTEXITCODE -ne 0 -or !(Test-FirstFrame $stage)) { throw 'Recovery produced no verified video. Check the reference settings and try another matching clip.' }
    }
    $result = Get-VideoInfo $stage
    [IO.File]::Move($stage,$dest)
    Write-Host "Saved: $dest"
    Write-Host "Reported duration: $($result.format.duration) seconds. Streams: $(($result.streams.codec_name) -join ', ')."
    Write-Host 'The first frame decoded. Check the beginning, middle and end for picture, sound and sync before using the footage.'
} catch {
    [Console]::Error.WriteLine("Recovery stopped. " + $_.Exception.Message)
    exit 1
} finally {
    if ($stage -and [IO.File]::Exists($stage)) { [IO.File]::Delete($stage) }
}

