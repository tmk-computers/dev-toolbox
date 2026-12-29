<#
.SYNOPSIS
    Check TLS certificate expiration dates for a remote host or local cert file.

.EXAMPLE
    .\cert-check.ps1 -HostName example.com
    .\cert-check.ps1 -HostName example.com -Port 443 -WarnDays 30
    .\cert-check.ps1 -CertFile .\my-cert.crt
#>

[CmdletBinding(DefaultParameterSetName = 'Remote')]
param(
    [Parameter(ParameterSetName = 'Remote', Mandatory = $true)]
    [string]$HostName,

    [Parameter(ParameterSetName = 'Remote')]
    [int]$Port = 443,

    [Parameter(ParameterSetName = 'File', Mandatory = $true)]
    [string]$CertFile,

    [int]$WarnDays = 30
)

$cert = $null
if ($PSCmdlet.ParameterSetName -eq 'File') {
    if (-not (Test-Path -LiteralPath $CertFile)) {
        Write-Host "Certificate file not found: $CertFile" -ForegroundColor Red
        exit 1
    }
    $cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2((Resolve-Path -LiteralPath $CertFile).Path)
} else {
    $tcp = New-Object System.Net.Sockets.TcpClient
    $tcp.Connect($HostName, $Port)
    $ssl = New-Object System.Net.Security.SslStream($tcp.GetStream(), $false, { $true })
    try {
        $ssl.AuthenticateAsClient($HostName)
        $cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2($ssl.RemoteCertificate)
    } finally {
        $ssl.Dispose()
        $tcp.Dispose()
    }
}

$daysLeft = [math]::Floor(($cert.NotAfter - (Get-Date)).TotalDays)
$color = if ($daysLeft -lt 0) { 'Red' } elseif ($daysLeft -le $WarnDays) { 'Yellow' } else { 'Green' }

Write-Host "Subject   : $($cert.Subject)"
Write-Host "Issuer    : $($cert.Issuer)"
Write-Host "Valid From: $($cert.NotBefore.ToString('yyyy-MM-dd HH:mm:ss'))"
Write-Host "Expires On: $($cert.NotAfter.ToString('yyyy-MM-dd HH:mm:ss'))"
Write-Host "Days Left : $daysLeft" -ForegroundColor $color

if ($daysLeft -lt 0) { exit 2 }
if ($daysLeft -le $WarnDays) { exit 1 }
exit 0
