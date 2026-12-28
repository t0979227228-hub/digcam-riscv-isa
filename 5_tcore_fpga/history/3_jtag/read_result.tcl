# Reads the dot2 test results from the board through the USB-Blaster.
# Usage: quartus_stp -t read_result.tcl
catch {package require ::quartus::insystem_source_probe}

proc word {hex index} {
    # word 0 is the least significant 32 bits
    set last [expr {[string length $hex] - 1 - 8 * $index}]
    return [string range $hex [expr {$last - 7}] $last]
}
proc unsigned32 {h} { scan $h %x v; return [expr {$v & 0xffffffff}] }
proc signed32 {h} {
    set v [unsigned32 $h]
    if {$v >= 0x80000000} { set v [expr {$v - 0x100000000}] }
    return $v
}

proc report {hex} {
    set hex [string range "[string repeat 0 72]$hex" end-71 end]
    set flags [word $hex 8]
    if {![string equal -nocase [string range $flags 0 1] "D2"]} {
        puts "ERROR: unexpected data from the board: $hex"
        return
    }
    set bits [unsigned32 $flags]
    set rx [expr {($bits >> 16) & 0xff}]
    set runs [unsigned32 [word $hex 0]]
    set plain [unsigned32 [word $hex 5]]
    set hw [unsigned32 [word $hex 6]]
    set pass [expr {[unsigned32 [word $hex 7]] == 1 && ($bits & 3) == 1}]
    puts ""
    puts "===== T-Core PicoRV32 + dot2 : results read from the board ====="
    if {$runs == 0} {
        puts "The test has not finished yet. Run this again in a few seconds."
        return
    }
    puts "finished test runs : $runs"
    puts "dot2 test          : [signed32 [word $hex 1]] [signed32 [word $hex 2]]   (expected 28 -28)"
    puts "dot8 plain / hw    : [signed32 [word $hex 3]] / [signed32 [word $hex 4]]   (expected -720 / -720)"
    puts "cycles for 100 dot8: plain=$plain hw=$hw"
    if {$plain > 0 && $hw > 0} {
        puts [format "saving             : %.1f%%  (%.2fx faster)" \
            [expr {100.0 * ($plain - $hw) / $plain}] [expr {double($plain) / $hw}]]
    }
    puts "result             : [expr {$pass ? "PASS" : "FAIL"}]"
    set pins {}
    for {set i 0} {$i < 8} {incr i} { if {($rx >> $i) & 1} { lappend pins "TMD_D\[$i\]" } }
    puts "UART data from PC  : [expr {[llength $pins] ? [join $pins ", "] : "none seen"}]"
    puts "================================================================"
}

proc main {} {
    foreach cable [get_hardware_names] {
        if {[catch {get_device_names -hardware_name $cable} devices]} { continue }
        foreach device $devices {
            if {![string match "*10M50*" $device]} { continue }
            puts "Board: $cable  $device"
            start_insystem_source_probe -hardware_name $cable -device_name $device
            set failed [catch {read_probe_data -instance_index 0 -value_in_hex} data]
            end_insystem_source_probe
            if {$failed} { puts "ERROR: $data"; return }
            report $data
            return
        }
    }
    puts "ERROR: no MAX 10 found. Check the USB cable, SW2 (SW2.1=0, SW2.2=1) and that the VM has not taken the Altera USB device."
}
if {[catch main message]} { puts "ERROR: $message" }
