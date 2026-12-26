# Pakuje Windows build backoffice-a u MSIX i potpisuje ga probnim sertifikatom.
# Pre toga: flutter build windows --release
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path -Parent $PSScriptRoot)

$publisher = 'CN=Terenzo Test'
$release = 'build\windows\x64\runner\Release'
$layout = 'build\windows\layout'
$output = 'build\windows\msix'
$package = "$output\terenzo-backoffice.msix"

if (-not (Test-Path "$release\backoffice.exe")) { throw 'Prvo pokreni: flutter build windows --release' }
Remove-Item $layout, $output -Recurse -Force -ErrorAction SilentlyContinue
New-Item $output -ItemType Directory | Out-Null

# Verzija se cita iz programa, pa se paket i build ne mogu razici.
$info = (Get-Item "$release\backoffice.exe").VersionInfo
$version = '{0}.{1}.{2}.{3}' -f $info.FileMajorPart, $info.FileMinorPart, $info.FileBuildPart, $info.FilePrivatePart

Copy-Item $release $layout -Recurse
Copy-Item windows\packaging\Assets "$layout\Assets" -Recurse
$manifest = Get-Content windows\packaging\AppxManifest.xml -Raw -Encoding utf8
$manifest.Replace('Version="$(Version)"', "Version=`"$version`"").Replace('Publisher="$(Publisher)"', "Publisher=`"$publisher`"") |
  Set-Content "$layout\AppxManifest.xml" -Encoding utf8

$kit = Get-ChildItem 'C:\Program Files (x86)\Windows Kits\10\bin\10.*\x64\makeappx.exe' |
  Sort-Object FullName | Select-Object -Last 1 | Split-Path
& "$kit\makeappx.exe" pack /o /d $layout /p $package
if ($LASTEXITCODE) { throw 'makeappx nije uspeo' }

# Privatni kljuc ostaje u Windows skladistu i ne moze da se izveze; izlazi samo javni .cer.
$certificate = New-SelfSignedCertificate -Type Custom -Subject $publisher -KeyUsage DigitalSignature `
  -KeyExportPolicy NonExportable -FriendlyName 'Terenzo probni potpis' -CertStoreLocation Cert:\CurrentUser\My `
  -TextExtension @('2.5.29.37={text}1.3.6.1.5.5.7.3.3', '2.5.29.19={text}')
Export-Certificate -Cert $certificate -FilePath "$output\terenzo-test.cer" | Out-Null
& "$kit\signtool.exe" sign /fd SHA256 /sha1 $certificate.Thumbprint /s My $package
if ($LASTEXITCODE) { throw 'signtool nije uspeo' }

Write-Output "Napravljen $package, verzija $version"
