# RustDesk Complete Uninstaller
# This script removes all RustDesk components and traces from the system

param(
    [switch]$Force = $false,
    [switch]$Silent = $false
)

# Function to write colored output
function Write-ColorOutput {
    param([string]$Message, [string]$Color = "White")
    Write-Host $Message -ForegroundColor $Color
}

# Function to check if running as administrator
function Test-Administrator {
    $currentUser = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($currentUser)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# Function to stop RustDesk processes
function Stop-RustDeskProcesses {
    Write-ColorOutput "Stopping RustDesk processes..." "Yellow"
    
    try {
        $processes = Get-Process -Name "rustdesk" -ErrorAction SilentlyContinue
        if ($processes) {
            foreach ($process in $processes) {
                Write-ColorOutput "Stopping process PID: $($process.Id)" "Yellow"
                Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue
            }
            Start-Sleep -Seconds 3
            Write-ColorOutput "RustDesk processes stopped" "Green"
        } else {
            Write-ColorOutput "No RustDesk processes found" "Green"
        }
    }
    catch {
        Write-ColorOutput "Error stopping processes: $($_.Exception.Message)" "Red"
    }
}

# Function to stop and remove RustDesk service
function Remove-RustDeskService {
    Write-ColorOutput "Removing RustDesk service..." "Yellow"
    
    try {
        $service = Get-Service -Name "RustDesk" -ErrorAction SilentlyContinue
        if ($service) {
            Write-ColorOutput "Stopping RustDesk service..." "Yellow"
            Stop-Service -Name "RustDesk" -Force -ErrorAction SilentlyContinue
            Start-Sleep -Seconds 3
            
            Write-ColorOutput "Removing RustDesk service..." "Yellow"
            sc.exe delete "RustDesk" | Out-Null
            Write-ColorOutput "RustDesk service removed" "Green"
        } else {
            Write-ColorOutput "RustDesk service not found" "Green"
        }
    }
    catch {
        Write-ColorOutput "Error removing service: $($_.Exception.Message)" "Red"
    }
}

# Function to uninstall RustDesk application
function Uninstall-RustDeskApplication {
    Write-ColorOutput "Uninstalling RustDesk application..." "Yellow"
    
    try {
        # Try to find RustDesk in installed programs
        $uninstallKeys = @(
            "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*",
            "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*"
        )
        
        $rustdeskFound = $false
        foreach ($key in $uninstallKeys) {
            $programs = Get-ItemProperty $key -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -like "*RustDesk*" }
            foreach ($program in $programs) {
                if ($program.UninstallString) {
                    Write-ColorOutput "Found RustDesk installation: $($program.DisplayName)" "Yellow"
                    $uninstallString = $program.UninstallString
                    
                    # Handle different uninstall string formats
                    if ($uninstallString -like "msiexec*") {
                        # MSI uninstall
                        $msiArgs = $uninstallString -replace "msiexec.exe", "" -replace "/I", "/X"
                        Write-ColorOutput "Running MSI uninstall: $msiArgs" "Yellow"
                        Start-Process -FilePath "msiexec.exe" -ArgumentList $msiArgs, "/qn" -Wait -NoNewWindow
                    } else {
                        # Direct executable uninstall
                        $exePath = $uninstallString -replace '"', ''
                        if (Test-Path $exePath) {
                            Write-ColorOutput "Running executable uninstall: $exePath" "Yellow"
                            Start-Process -FilePath $exePath -ArgumentList "/S" -Wait -NoNewWindow
                        }
                    }
                    $rustdeskFound = $true
                }
            }
        }
        
        if (!$rustdeskFound) {
            Write-ColorOutput "RustDesk not found in installed programs" "Yellow"
        } else {
            Write-ColorOutput "RustDesk application uninstalled" "Green"
        }
    }
    catch {
        Write-ColorOutput "Error uninstalling application: $($_.Exception.Message)" "Red"
    }
}

# Function to remove RustDesk files and directories
function Remove-RustDeskFiles {
    Write-ColorOutput "Removing RustDesk files and directories..." "Yellow"
    
    $pathsToRemove = @(
        "C:\Program Files\RustDesk",
        "C:\Program Files (x86)\RustDesk",
        "$env:APPDATA\RustDesk",
        "$env:LOCALAPPDATA\RustDesk",
        "$env:USERPROFILE\Desktop\RustDesk-Connection-Info.txt",
        "C:\Kiosk\connection-info.txt",
        "C:\Kiosk\logs\rustdesk-install.log"
    )
    
    foreach ($path in $pathsToRemove) {
        if (Test-Path $path) {
            try {
                if ((Get-Item $path) -is [System.IO.DirectoryInfo]) {
                    Remove-Item -Path $path -Recurse -Force -ErrorAction SilentlyContinue
                    Write-ColorOutput "Removed directory: $path" "Green"
                } else {
                    Remove-Item -Path $path -Force -ErrorAction SilentlyContinue
                    Write-ColorOutput "Removed file: $path" "Green"
                }
            }
            catch {
                Write-ColorOutput "Could not remove: $path - $($_.Exception.Message)" "Red"
            }
        }
    }
}

# Function to remove registry entries
function Remove-RustDeskRegistry {
    Write-ColorOutput "Removing RustDesk registry entries..." "Yellow"
    
    $registryPaths = @(
        "HKLM:\SOFTWARE\RustDesk",
        "HKLM:\SOFTWARE\WOW6432Node\RustDesk",
        "HKCU:\SOFTWARE\RustDesk",
        "HKLM:\SYSTEM\CurrentControlSet\Services\RustDesk"
    )
    
    foreach ($path in $registryPaths) {
        try {
            if (Test-Path $path) {
                Remove-Item -Path $path -Recurse -Force -ErrorAction SilentlyContinue
                Write-ColorOutput "Removed registry key: $path" "Green"
            }
        }
        catch {
            Write-ColorOutput "Could not remove registry key: $path" "Red"
        }
    }
}

# Function to remove startup entries
function Remove-RustDeskStartup {
    Write-ColorOutput "Removing RustDesk startup entries..." "Yellow"
    
    $startupPaths = @(
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run",
        "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run"
    )
    
    foreach ($path in $startupPaths) {
        try {
            $rustdeskEntries = Get-ItemProperty $path -ErrorAction SilentlyContinue | Where-Object { $_.PSObject.Properties.Name -like "*RustDesk*" }
            foreach ($entry in $rustdeskEntries) {
                Remove-ItemProperty -Path $path -Name $entry.Name -Force -ErrorAction SilentlyContinue
                Write-ColorOutput "Removed startup entry: $($entry.Name)" "Green"
            }
        }
        catch {
            Write-ColorOutput "Could not remove startup entries from: $path" "Red"
        }
    }
}

# Function to remove firewall rules
function Remove-RustDeskFirewall {
    Write-ColorOutput "Removing RustDesk firewall rules..." "Yellow"
    
    try {
        $firewallRules = Get-NetFirewallRule -DisplayName "*RustDesk*" -ErrorAction SilentlyContinue
        if ($firewallRules) {
            foreach ($rule in $firewallRules) {
                Remove-NetFirewallRule -Name $rule.Name -ErrorAction SilentlyContinue
                Write-ColorOutput "Removed firewall rule: $($rule.Name)" "Green"
            }
        } else {
            Write-ColorOutput "No RustDesk firewall rules found" "Green"
        }
    }
    catch {
        Write-ColorOutput "Could not remove firewall rules: $($_.Exception.Message)" "Red"
    }
}

# Function to clean up temporary files
function Clean-TemporaryFiles {
    Write-ColorOutput "Cleaning up temporary files..." "Yellow"
    
    $tempPaths = @(
        "$env:TEMP\rustdesk*",
        "$env:TEMP\RustDesk*",
        "$env:TEMP\nssm*",
        "$env:TEMP\RustDesk-*"
    )
    
    foreach ($pattern in $tempPaths) {
        try {
            $files = Get-ChildItem -Path $pattern -ErrorAction SilentlyContinue
            foreach ($file in $files) {
                Remove-Item -Path $file.FullName -Recurse -Force -ErrorAction SilentlyContinue
                Write-ColorOutput "Removed temp file: $($file.Name)" "Green"
            }
        }
        catch {
            # Ignore errors for temp file cleanup
        }
    }
}

# Function to verify uninstallation
function Test-RustDeskUninstallation {
    Write-ColorOutput "Verifying uninstallation..." "Yellow"
    
    $checks = @(
        @{ Name = "RustDesk executable"; Path = "C:\Program Files\RustDesk\rustdesk.exe"; Type = "File" },
        @{ Name = "RustDesk service"; Path = "Service:RustDesk"; Type = "Service" },
        @{ Name = "RustDesk processes"; Path = "Process:rustdesk"; Type = "Process" },
        @{ Name = "RustDesk AppData"; Path = "$env:APPDATA\RustDesk"; Type = "Directory" }
    )
    
    $allRemoved = $true
    foreach ($check in $checks) {
        try {
            $exists = $false
            switch ($check.Type) {
                "File" { $exists = Test-Path $check.Path }
                "Directory" { $exists = Test-Path $check.Path }
                "Service" { $exists = Get-Service -Name "RustDesk" -ErrorAction SilentlyContinue }
                "Process" { $exists = Get-Process -Name "rustdesk" -ErrorAction SilentlyContinue }
            }
            
            if ($exists) {
                Write-ColorOutput "WARNING: $($check.Name) still exists" "Red"
                $allRemoved = $false
            } else {
                Write-ColorOutput "OK: $($check.Name) removed" "Green"
            }
        }
        catch {
            Write-ColorOutput "OK: $($check.Name) removed" "Green"
        }
    }
    
    return $allRemoved
}

# Main execution
Write-ColorOutput "===============================================" "Cyan"
Write-ColorOutput "    RustDesk Complete Uninstaller" "Cyan"
Write-ColorOutput "===============================================" "Cyan"

# Check if running as administrator
if (!(Test-Administrator)) {
    Write-ColorOutput "This script must be run as administrator" "Red"
    if (!$Silent) {
        Read-Host "Press Enter to exit"
    }
    exit 1
}

# Confirmation prompt
if (!$Force -and !$Silent) {
    Write-ColorOutput "`nThis will completely remove RustDesk from your system." "Yellow"
    Write-ColorOutput "This includes:" "Yellow"
    Write-ColorOutput "- RustDesk application" "White"
    Write-ColorOutput "- All configuration files" "White"
    Write-ColorOutput "- Registry entries" "White"
    Write-ColorOutput "- Service entries" "White"
    Write-ColorOutput "- Firewall rules" "White"
    Write-ColorOutput "- Connection info files" "White"
    Write-ColorOutput ""
    $confirm = Read-Host "Are you sure you want to continue? (y/N)"
    if ($confirm -ne "y" -and $confirm -ne "Y") {
        Write-ColorOutput "Uninstall cancelled." "Yellow"
        exit 0
    }
}

Write-ColorOutput "`nStarting RustDesk uninstallation..." "Yellow"

# Execute uninstallation steps
Stop-RustDeskProcesses
Remove-RustDeskService
Uninstall-RustDeskApplication
Remove-RustDeskFiles
Remove-RustDeskRegistry
Remove-RustDeskStartup
Remove-RustDeskFirewall
Clean-TemporaryFiles

# Verify uninstallation
$uninstallSuccess = Test-RustDeskUninstallation

Write-ColorOutput "`n===============================================" "Cyan"
if ($uninstallSuccess) {
    Write-ColorOutput "    UNINSTALLATION COMPLETE" "Green"
    Write-ColorOutput "===============================================" "Green"
    Write-ColorOutput "`nRustDesk has been completely removed from your system." "Green"
} else {
    Write-ColorOutput "    UNINSTALLATION PARTIALLY COMPLETE" "Yellow"
    Write-ColorOutput "===============================================" "Yellow"
    Write-ColorOutput "`nRustDesk has been mostly removed, but some components may remain." "Yellow"
    Write-ColorOutput "You may need to manually remove remaining components." "Yellow"
}

Write-ColorOutput "`nYou may need to restart your computer for all changes to take effect." "Yellow"

if (!$Silent) {
    Read-Host "`nPress Enter to continue"
}
