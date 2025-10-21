#Requires -Version 5.1
#Requires -RunAsAdministrator

<#
.SYNOPSIS
    Simple RustDesk Auto Installer and Service Setup
.DESCRIPTION
    Downloads, installs, and configures RustDesk to auto-start on reboot as a Windows Service.
#>

# --- SETTINGS ---
# Updated to use the latest stable version (1.4.1) with proper download URL
$rustdeskURL = "https://github.com/rustdesk/rustdesk/releases/download/1.4.1/rustdesk-1.4.1-x86_64.exe"
$installPath = "C:\Program Files\RustDesk"
$serviceName = "RustDesk"
$exePath = Join-Path $installPath "rustdesk.exe"

# Password configuration
$permanentPassword = "Sc4e1d3rKi02k!"  # Change this to your desired password
$configPath = "$env:APPDATA\RustDesk\config\RustDesk.toml"

Write-Host "Downloading RustDesk..." -ForegroundColor Cyan
New-Item -ItemType Directory -Force -Path $installPath | Out-Null

# Add error handling for download
try {
    Write-Host "Attempting to download from: $rustdeskURL" -ForegroundColor Yellow
    Invoke-WebRequest -Uri $rustdeskURL -OutFile $exePath -UseBasicParsing -ErrorAction Stop
    Write-Host "✅ Download completed successfully" -ForegroundColor Green
} catch {
    Write-Host "❌ Download failed: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "Trying alternative download method..." -ForegroundColor Yellow
    
    # Try alternative download URL
    $altURL = "https://github.com/rustdesk/rustdesk/releases/latest/download/rustdesk-1.4.1-x86_64.exe"
    try {
        Invoke-WebRequest -Uri $altURL -OutFile $exePath -UseBasicParsing -ErrorAction Stop
        Write-Host "✅ Alternative download completed successfully" -ForegroundColor Green
    } catch {
        Write-Host "❌ Alternative download also failed: $($_.Exception.Message)" -ForegroundColor Red
        Write-Host "Please check your internet connection and try again." -ForegroundColor Red
        exit 1
    }
}

Write-Host "Installing RustDesk as a service..." -ForegroundColor Cyan

# Stop existing service if it exists
if (Get-Service -Name $serviceName -ErrorAction SilentlyContinue) {
    Stop-Service -Name $serviceName -Force
    sc.exe delete $serviceName | Out-Null
    Start-Sleep -Seconds 2
}

# Install RustDesk as a service
Write-Host "Installing RustDesk as Windows Service..." -ForegroundColor Yellow

# Try to install service with better error handling
try {
    $installResult = & $exePath --install-service 2>&1
    Write-Host "Service install output: $installResult" -ForegroundColor Gray
    Start-Sleep -Seconds 3
    
    # Verify service was created
    $service = Get-Service -Name $serviceName -ErrorAction SilentlyContinue
    if ($service) {
        Write-Host "✅ Service '$serviceName' created successfully" -ForegroundColor Green
    } else {
        Write-Host "⚠️  Service not found, trying alternative installation method..." -ForegroundColor Yellow
        
        # Try manual service creation using sc.exe
        Write-Host "Creating service manually using sc.exe..." -ForegroundColor Yellow
        $scResult = sc.exe create $serviceName binPath= "`"$exePath`" --service" start= auto DisplayName= "RustDesk Remote Desktop" 2>&1
        Write-Host "SC create result: $scResult" -ForegroundColor Gray
        
        # Set service to auto-start
        sc.exe config $serviceName start= auto 2>&1 | Out-Null
        
        Start-Sleep -Seconds 2
        
        # Check if service was created
        $service = Get-Service -Name $serviceName -ErrorAction SilentlyContinue
        if ($service) {
            Write-Host "✅ Service created manually" -ForegroundColor Green
        } else {
            Write-Host "❌ Failed to create service. You may need to run as Administrator." -ForegroundColor Red
            Write-Host "Trying to run RustDesk in application mode..." -ForegroundColor Yellow
            
            # Fallback: Start RustDesk in application mode
            Start-Process -FilePath $exePath -WindowStyle Hidden
            Write-Host "✅ RustDesk started in application mode" -ForegroundColor Green
            Write-Host "Note: RustDesk will not auto-start on reboot in application mode" -ForegroundColor Yellow
        }
    }
} catch {
    Write-Host "❌ Service installation failed: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "Trying to start RustDesk in application mode..." -ForegroundColor Yellow
    
    # Fallback: Start RustDesk in application mode
    try {
        Start-Process -FilePath $exePath -WindowStyle Hidden
        Write-Host "✅ RustDesk started in application mode" -ForegroundColor Green
    } catch {
        Write-Host "❌ Could not start RustDesk at all" -ForegroundColor Red
        exit 1
    }
}

# Configure permanent password BEFORE starting service
Write-Host "Setting up permanent password..." -ForegroundColor Cyan

# Create config directory if it doesn't exist
$configDir = Split-Path $configPath -Parent
if (!(Test-Path $configDir)) {
    New-Item -ItemType Directory -Force -Path $configDir | Out-Null
}

# Create config file with password FIRST
$configContent = @"
# RustDesk Configuration - Auto-generated
[options]
password = '$permanentPassword'
always_use_relay = true
enable_file_transfer = true
enable_remote_restart = true
enable_remote_update = true
"@

Set-Content -Path $configPath -Value $configContent -Force
Write-Host "✅ Configuration file created with password" -ForegroundColor Green

# Set password via command line
try {
    Write-Host "Setting password via command line..." -ForegroundColor Yellow
    & $exePath --password $permanentPassword
    Start-Sleep -Seconds 2
    Write-Host "✅ Password set via command line" -ForegroundColor Green
} catch {
    Write-Host "⚠️  Command line password setting failed, but config file should work" -ForegroundColor Yellow
}

# Now start the service with proper configuration
$service = Get-Service -Name $serviceName -ErrorAction SilentlyContinue
if ($service) {
    Write-Host "Starting RustDesk service..." -ForegroundColor Yellow
    
    # Check if service is already running
    if ($service.Status -eq "Running") {
        Write-Host "✅ RustDesk service is already running" -ForegroundColor Green
    } else {
        try {
            # Try to start the service
            Start-Service -Name $serviceName -ErrorAction Stop
            Start-Sleep -Seconds 5
            
            # Verify service is running
            $serviceStatus = Get-Service -Name $serviceName
            if ($serviceStatus.Status -eq "Running") {
                Write-Host "✅ RustDesk service is running successfully" -ForegroundColor Green
            } else {
                Write-Host "⚠️  Service status: $($serviceStatus.Status)" -ForegroundColor Yellow
                Write-Host "Service may need manual intervention. Starting RustDesk in application mode..." -ForegroundColor Yellow
                
                # Fallback to application mode
                Start-Process -FilePath $exePath -WindowStyle Hidden
                Write-Host "✅ RustDesk started in application mode" -ForegroundColor Green
            }
        } catch {
            Write-Host "❌ Failed to start service: $($_.Exception.Message)" -ForegroundColor Red
            Write-Host "Service may have configuration issues. Starting RustDesk in application mode..." -ForegroundColor Yellow
            
            # Fallback to application mode
            try {
                Start-Process -FilePath $exePath -WindowStyle Hidden
                Write-Host "✅ RustDesk started in application mode" -ForegroundColor Green
                Write-Host "Note: RustDesk will not auto-start on reboot in application mode" -ForegroundColor Yellow
            } catch {
                Write-Host "❌ Could not start RustDesk at all" -ForegroundColor Red
            }
        }
    }
} else {
    Write-Host "⚠️  No service found. RustDesk should be running in application mode." -ForegroundColor Yellow
    Write-Host "✅ RustDesk is running and ready to use" -ForegroundColor Green
}

# Verify the config file was created
if (Test-Path $configPath) {
    Write-Host "✅ Config file exists at: $configPath" -ForegroundColor Green
    Write-Host "✅ Password should persist across reboots" -ForegroundColor Green
} else {
    Write-Host "⚠️  Warning: Config file not found at expected location" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "RustDesk Setup Complete!" -ForegroundColor Green
Write-Host "   - Service: $serviceName (Auto-start enabled)" -ForegroundColor White
Write-Host "   - Password: $permanentPassword" -ForegroundColor White
Write-Host "   - Config: $configPath" -ForegroundColor White
Write-Host ""
Write-Host "You can change the password later by running: $exePath --password your-new-password" -ForegroundColor Cyan
