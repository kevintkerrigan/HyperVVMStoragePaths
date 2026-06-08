<#
.SYNOPSIS
    Lists Hyper-V VM details including config path, VHD paths, and guest OS pagefile info.
.REQUIREMENTS
    - Run on a Hyper-V host with the Hyper-V PowerShell module installed.
.OUTPUTS
    The results are currently output to console in a quick table to show it's run and then a .csv is dropped in c:\Temp\.
		
.RESEARCH
	# Run PowerShell as Administrator

        # Try to get guest OS pagefile info if VM is running
        if ($vm.State -eq 'Running') {
            try {
                $pfData = Invoke-Command -VMName $vm.Name -ScriptBlock {
                    Get-WmiObject Win32_PageFileUsage |
                        Select-Object Name, AllocatedBaseSize, CurrentUsage
                } -ErrorAction Stop

                if ($pfData) {
                    $pagefileInfo = ($pfData | ForEach-Object {
                        "$($_.Name) (Allocated: $($_.AllocatedBaseSize)MB, Used: $($_.CurrentUsage)MB)"
                    }) -join "; "
                }
            }
            catch {
                $pagefileInfo = "Access denied or PowerShell Direct not available"
            }
        }
.NOTES
    Written by: KEVIN KERRIGAN
	Github:     https://github.com/kevintkerrigan/HyperVVMStoragePathst-ADHealth.ps1
    LinkedIn:   https://www.linkedin.com/in/kevin-kerrigan-5352a52/

.CHANGELOG
    V1.00, 06/08/2026 - Initial version

#>

# Get all VMs
$vms = Get-VM
$hypervhost = (Get-ComputerInfo).CsName
$timestamp = (Get-Date -Format yyyyMMddhhmm)

# Prepare results
$results = foreach ($vm in $vms) {
    try {
        # VM configuration path
        $configPath = $vm.Path

		# VM checkpoint path
		$checkpointpath = (Get-VM -Name $vm.Name).SnapshotFileLocation

        # All attached VHD/VHDX paths
        $vhdPaths = (Get-VMHardDiskDrive -VMName $vm.Name -ErrorAction Stop |
                     Select-Object -ExpandProperty Path) -join "; "

        # Default pagefile info
        $pagefileInUse = (Get-VM -Name $vm.Name).SmartPagingFileInUse
		$pagefilePath = (Get-VM -Name $vm.Name).SmartPagingFilePath
		
        # Output object
        [PSCustomObject]@{
            VMName        = $vm.Name
            ConfigPath    = $configPath
			SnapshotPath  = $checkpointpath
            VHDPaths      = $vhdPaths
            PageFileInUse = $pagefileInUse
			pagefilePath  = $pagefilePath
        }
		
    }
    catch {
        Write-Warning "Failed to get info for VM '$($vm.Name)': $_"
    }
}

# Display results in a table
$results | Format-Table -AutoSize
$results | Export-csv -path c:\temp\HyperVvmLocations-$hypervhost-$timestamp.csv
