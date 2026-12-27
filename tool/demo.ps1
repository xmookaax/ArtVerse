param([string]$Encoder='ffmpeg')
$ErrorActionPreference='Stop'
$inputFiles = Get-ChildItem screenshots/*.png | Sort-Object Name
if ($inputFiles.Count -lt 13) { throw "Run the screenshot tests first." }
$clips = @()
$filters = @()
$joins = ''
for ($i=0; $i -lt $inputFiles.Count; $i++) {
    $file=$inputFiles[$i]
    $clips += @('-loop','1','-framerate','24','-t','2.25','-i',$file.FullName)
    $filters += "[${i}:v]scale=720:1558,setsar=1,format=yuv420p,fade=t=in:st=0:d=0.16,fade=t=out:st=2.10:d=0.15[clip$i]"
    $joins += "[clip$i]"
}
$filters += "$($joins)concat=n=$($inputFiles.Count):v=1:a=0[out]"
& $Encoder -hide_banner -loglevel error -y @clips -filter_complex ($filters -join ';') -map '[out]' -c:v libx264 -threads 4 -preset veryfast -crf 18 -movflags +faststart ArtVerse-demo.mp4
if ($LASTEXITCODE -ne 0) { throw 'Could not render video' }

